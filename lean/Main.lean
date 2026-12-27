import Wyve
import Lean.Data.Json
open Wyve

/-! `wyvec check|build|talk|run|oracle <file.wyv>`, plus `build … -o out.ll` and
`oracle … --ir other.ll`, which holds someone else's IR to the kernel's meaning.
`wyvec evidence <file.wyv> -o dir` writes the IR, the object and what is known of them.

Exit codes: 0 fine, 1 refused or failed, 3 valid Wyve this core does not implement. -/

def tool (cmd : String) (args : Array String) : IO String := do
  let r ← IO.Process.output { cmd, args }
  if r.exitCode != 0 then throw <| .userError s!"{cmd} failed:\n{r.stderr}"
  return r.stdout

def Kernel.loops (k : Wyve.Kernel) : Nat := (k.body.filter Stmt.isLoop).length


def clangPath : IO String := return (← IO.getEnv "WYVE_CLANG").getD "clang"
def clang (args : Array String) : IO Unit := do discard <| tool (← clangPath) args

/-- Compile to `dir/k.o`. Does LLVM's own optimization record say each required
    loop was vectorized as asked? -/
def talk (dir : System.FilePath) (ks : List Verified) (ir : String) : IO Bool := do
  let ll := dir / "k.ll"
  let yaml := dir / "k.yaml"
  IO.FS.writeFile ll ir
  clang #["-O2", "-c", "-Wno-override-module", s!"-foptimization-record-file={yaml}",
    "-foptimization-record-passes=loop-vectorize", "-o", (dir / "k.o").toString, ll.toString]
  let record ← if ← yaml.pathExists then IO.FS.readFile yaml else pure ""
  let docs := record.splitOn "--- !"
  let field (d key : String) : Option String :=
    (d.splitOn "\n").findSome? fun l =>
      match (((l.trimAscii.toString.dropPrefix "- ").toString).splitOn ":") with
      | k :: v => if k == key then
          some ((":".intercalate v).toList.filter (fun c => c != ' ' && c != '\'') |> String.ofList)
        else none
      | [] => none
  let mut all := true
  for ⟨k, _⟩ in ks do
    let some v := k.vectorize | continue
    let done := docs.filter fun d =>
      d.startsWith "Passed" && field d "Name" == some "Vectorized" && field d "Function" == some k.symbol
    let fits d (want : Option Nat) key := want.all fun w => field d key == some (toString w)
    let ok := done.length == Kernel.loops k &&
      done.all fun d => fits d v.width "VectorizationFactor" && fits d v.interleave "InterleaveCount"
    let got := done.map fun d =>
      s!"width {(field d "VectorizationFactor").getD "?"}, interleave {(field d "InterleaveCount").getD "?"}"
    IO.println s!"{k.symbol}: @vectorize(require) {if ok then "honored" else "NOT honored"} by LLVM: {if got.isEmpty then "no loop vectorized" else "; ".intercalate got}"
    all := all && ok
  return all

def cType : Ty → String
  | .float => "float" | .int => "int" | .iptr true => "const int*" | .iptr false => "int*" | .usize => "size_t" | .ptr true => "const float*" | .ptr false => "float*"

def prototype : Def → String
  | .kernel ⟨k, _⟩ => s!"extern void {k.symbol}({", ".intercalate (k.params.map (cType ·.ty))});\n"
  | .fn f =>
    let ret := match f.ret with
      | none => "void" | some .i32 => "int" | some .u64 => "size_t" | some .f32 => "float" | some .bool => "_Bool"
    s!"extern {ret} {f.symbol}({", ".intercalate (f.params.map (cType ·.ty))});\n"

/-- Same inputs and output format as the Racket `run`, so the two can be diffed. -/
def runDriver (ks : List Verified) : String :=
  "#include <stdio.h>\n#include <stdlib.h>\n" ++ String.join (ks.map (prototype <| .kernel ·)) ++
  "int main(void) {\n  size_t n = 1024;\n" ++ String.join (ks.map fun ⟨k, _⟩ =>
    let ptrs := (k.params.mapIdx fun i p => (i, p)).filter fun p => p.2.ty matches .ptr _
    let written := k.params.filter fun p => match p.ty, k.effect with
      | .ptr _, some e => e.writes.contains p.name
      | .ptr c, none => !c
      | _, _ => false
    "  {\n" ++ String.join (ptrs.map fun (i, p) =>
      s!"    float* b_{p.name} = malloc(n * n * sizeof(float));\n    for (size_t i = 0; i < n * n; i++) b_{p.name}[i] = (float)(i % n) * 0.5f + {i}.0f;\n") ++
    s!"    {k.symbol}({", ".intercalate (k.params.map fun p => match p.ty with
      | .float => "2.0f" | .usize => "n" | _ => s!"b_{p.name}")});\n" ++
    String.join (written.map fun p =>
      let b := s!"b_{p.name}"
      s!"    \{ double s = 0; for (size_t i = 0; i < n; i++) s += {b}[i];\n      printf(\"{k.symbol}: {p.name}[0..3] = %g %g %g %g  checksum = %g\\n\", {b}[0], {b}[1], {b}[2], {b}[3], s); }\n") ++
    "  }\n") ++ "  return 0;\n}\n"

/-! ## The oracle: LLVM's machine code against `Wyve.run`, bit for bit -/

def f32 : Ops Float32 where
  lit := Float32.ofBits
  bin | .add => (· + ·) | .sub => (· - ·) | .mul => (· * ·) | .div => (· / ·)
  neg := (- ·)

/-- Values that make rounding, and so any reordering or fusing, visible. -/
def sample (seed : Nat) : Float32 :=
  let h := (seed * 2654435761 + 12345) % 4294967296
  let m := Float32.ofNat (h % 16777213 + 1) / 1048573.0
  if h / 16777216 % 2 == 0 then m else -m

/-- Lengths to try: around the vector widths, and up to what `@limit` allows. -/
def oracleSizes (k : Wyve.Kernel) : List Nat :=
  let all := List.range 18 ++ [31, 32, 33, 63, 64, 65, 100, 257]
  match (k.limits.map (·.2)).min? with
  | none => all
  | some l => (all.filter (· < l)) ++ [min l 1024]

/-- Where each pointer goes. `shared` puts every pointer that is not `@noalias`
    into one block, each an element further on, so that they overlap. -/
def layout (params : List Param) (shared : Bool) (pad : Nat) : List (String × Loc) :=
  let ptrs := params.filter (·.ty.elem.isSome)
  let free := (ptrs.filter (!·.noalias)).map (·.name)
  ptrs.zipIdx.map fun (p, i) =>
    if shared && !p.noalias then (p.name, (0, Int.ofNat (pad + free.findIdx (· == p.name))))
    else (p.name, (i + 1, Int.ofNat pad))

def mayOverlap (params : List Param) : Bool :=
  (params.filter fun p => p.ty.elem.isSome && !p.noalias).length ≥ 2

def oracleDriver (k : Wyve.Kernel) (case n : Nat) (shared : Bool) : Except String String := Id.run do
  let pad := ((k.assigns.flatMap Assign.touches).map (·.2.off.natAbs)).foldl max 0 + 16
  let lits := k.body.map fun | .loop _ _ (.lit h) _ _ => h | _ => 0
  -- lengths differ from one parameter to the next, within what @limit allows
  let sizes := (k.params.filter (·.ty == .usize)).mapIdx fun i p =>
    (p.name, min (n + 3 * i) ((k.limits.lookup p.name).getD (n + 3 * i)))
  let len := (lits ++ sizes.map (·.2)).foldl max n + 2 * pad + k.params.length
  if len > 4096 then return .error "subscripts or literal bounds too large for the oracle"
  let ptrs := layout k.params shared pad
  let env : Env Float32 :=
    { scalar := fun x => sample (k.params.findIdx (·.name == x) + 77 + case), size := fun x => (sizes.lookup x).getD n
      ptr := fun x => (ptrs.lookup x).getD (0, 0) }
  let blocks := (ptrs.map (·.2.1)).eraseDups
  let m₀ : Mem Float32 :=
    { get := fun (b, i) => sample ((b + 1) * 100003 + case * 7919 + i.toNat)
      size := fun b => if blocks.contains b then some len else none, next := k.params.length + 1 }
  let m₁ := Wyve.run f32 env k.body m₀
  let cells (m : Mem Float32) (b : Nat) :=
    ",".intercalate ((List.range len).map fun i => toString (m.get (b, Int.ofNat i)).toBits)
  return .ok <| "  {\n" ++ String.join (blocks.map fun b =>
      s!"    static uint32_t b{b}[] = \{{cells m₀ b}};\n    static const uint32_t w{b}[] = \{{cells m₁ b}};\n") ++
    s!"    {k.symbol}({", ".intercalate (k.params.map fun p => match p.ty with
      | .float => s!"bits({(env.scalar p.name).toBits}u)" | .usize => s!"{env.size p.name}"
      | _ => s!"(float*)b{(env.ptr p.name).1} + {(env.ptr p.name).2}")});\n" ++
    String.join (blocks.map fun b =>
      s!"    bad += diff(\"{k.symbol} n={n}{if shared then " overlapping" else ""} block {b}\", b{b}, w{b}, {len});\n") ++ "  }\n"

/-! ### Functions: any arguments, and traps -/

def bits32 : FOps where
  lit b := BitVec.ofNat 32 b.toNat
  bin op a b := to (f32.bin op (of a) (of b))
  neg a := to (-(of a))
  cmp c a b := match c with
    | .lt => of a < of b | .le => of a ≤ of b | .gt => of b < of a | .ge => of b ≤ of a
    | .eq => of a == of b | .ne => of a != of b
where
  of (b : BitVec 32) : Float32 := Float32.ofBits (UInt32.ofNat b.toNat)
  to (x : Float32) : BitVec 32 := BitVec.ofNat 32 x.toBits.toNat

/-- Mostly small integers, with the edges of the type mixed in. -/
def sampleInt (seed : Nat) : BitVec 32 :=
  let h := (seed * 2654435761 + 12345) % 4294967296 / 256
  let edges : List Int := [-(2 ^ 31), 2 ^ 31 - 1, -1, 0, 1, 65536, -46341]
  if h % 11 == 0 then BitVec.ofInt 32 (edges[h / 11 % edges.length]!)
  else BitVec.ofInt 32 (Int.ofNat (h / 11 % 25) - 12)

def fnCases : Nat := 96

/-- One call in a child process, or nothing if it is still running after many
    iterations. Also says whether it traps. -/
def fnCase (p : Prog) (f : Fn) (case : Nat) (shared : Bool) : Option (String × Bool) := Id.run do
  let lens := (f.bounds.map (·.2)).eraseDups
  let length (p : String) : Nat :=
    [0, 1, 2, 3, 5, 8, 13, 40][(case + lens.findIdx (· == p) * (1 + case / 8)) % 8]!
  let len := (lens.map length).foldl max 0 + 32 + f.params.length
  let ptrs := layout f.params shared 16
  let ints (p : String) := f.params.findIdx (·.name == p) + 1 + case * 31
  let size (p : String) : BitVec 64 :=
    if lens.contains p then BitVec.ofNat 64 (length p)
    else if case % 13 == 0 then BitVec.ofInt 64 (sampleInt (ints p)).toInt
    else BitVec.ofNat 64 (ints p * 7919 % 97)
  let value (p : String) : (t : GTy) → t.den
    | .i32 => sampleInt (ints p)
    | .f32 => BitVec.ofNat 32 (sample (ints p)).toBits.toNat
    | .u64 => size p
    | .bool => false
  let isInt (b : Nat) := f.params.any fun p => p.ty.elem == some .i32 && (ptrs.lookup p.name).any (·.1 == b)
  let blocks := (ptrs.map (·.2.1)).eraseDups
  let m₀ : Mem (BitVec 32) :=
    { get := fun (b, i) =>
        let seed := (b + 1) * 100003 + case * 7919 + i.toNat
        if isInt b then sampleInt seed else BitVec.ofNat 32 (sample seed).toBits.toNat
      size := fun b => if blocks.contains b then some len else none, next := f.params.length + 1 }
  let ptr (x : String) : Loc := (ptrs.lookup x).getD (0, 0)
  let vs : List ArgV := f.params.map fun p => match p.ty.scalar with
    | some t => .val t (value p.name t)
    | none => .ptr (ptr p.name)
  let some r := p.call bits32 300 f.symbol vs m₀ | return none
  let cells (m : Mem (BitVec 32)) (b : Nat) :=
    ",".intercalate ((List.range len).map fun i => toString (m.get (b, Int.ofNat i)).toNat ++ "u")
  let args := ", ".intercalate (f.params.map fun p => match p.ty with
    | .float => s!"bits({(value p.name .f32).toNat}u)"
    | .int => s!"(int){(value p.name .i32).toNat}u"
    | .usize => s!"(size_t){(size p.name).toNat}ull"
    | t => s!"({cType t})b{(ptr p.name).1} + {(ptr p.name).2}")
  let name := s!"{f.symbol} case {case}{if shared then " overlapping" else ""}"
  let arrays := String.join (blocks.map fun b => s!"    static uint32_t b{b}[] = \{{cells m₀ b}};\n")
  let call := s!"{f.symbol}({args})"
  let (traps, body) := match r with
    | .error _ => (true, s!"{call};")
    | .ok (v, m) => (false, (match v with
        | none => s!"{call};"
        | some ⟨.u64, v⟩ => s!"size_t r = {call}; bad += r != {v.toNat}ull;"
        | some ⟨.i32, v⟩ => s!"int r = {call}; bad += (uint32_t)r != {v.toNat}u;"
        | some ⟨.f32, v⟩ => s!"float r = {call}; uint32_t q; memcpy(&q, &r, 4); const uint32_t w = {v.toNat}u; bad += diff(\"{name} result\", &q, &w, 1);"
        | some ⟨.bool, _⟩ => "bad++;") ++
        String.join (blocks.map fun b =>
          s!" static const uint32_t w{b}[] = \{{cells m b}}; bad += diff(\"{name} block {b}\", b{b}, w{b}, {len});"))
  return some ("  {\n" ++ arrays ++
    "    fflush(stdout); pid_t pid = fork();\n    if (!pid) { int bad = 0; catch(); " ++ body ++
    s!" fflush(stdout); _exit(bad != 0); }\n    bad += verdict(\"{name}\", pid, {if traps then 42 else 0});\n  }\n", traps)

structure Tally where
  runs : Nat := 0
  traps : Nat := 0
  unfinished : Nat := 0

def Tally.text (t : Tally) : String :=
  s!"{t.runs} runs" ++ (if t.traps > 0 then s!", {t.traps} of them traps" else "") ++
    (if t.unfinished > 0 then s!"; {t.unfinished} more did not finish in the model and were left out" else "")

def oracleSupport : String := "#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include <stddef.h>
#include <signal.h>
#include <unistd.h>
#include <sys/wait.h>
static float bits(uint32_t b) { float f; memcpy(&f, &b, 4); return f; }
static int nan32(uint32_t b) { return (b & 0x7fffffffu) > 0x7f800000u; }
static int diff(const char* what, const uint32_t* got, const uint32_t* want, int n) {
  for (int i = 0; i < n; i++) if (got[i] != want[i] && !(nan32(got[i]) && nan32(want[i]))) {
    printf(\"MISMATCH %s[%d]: LLVM %08x, semantics %08x\\n\", what, i, got[i], want[i]); return 1; }
  return 0;
}
static void trapped(int s) { _exit(s == SIGTRAP || s == SIGILL ? 42 : s == SIGALRM ? 44 : 43); }
static void catch(void) {
  signal(SIGTRAP, trapped); signal(SIGILL, trapped); signal(SIGSEGV, trapped);
  signal(SIGBUS, trapped); signal(SIGALRM, trapped); alarm(2);
}
static int verdict(const char* what, pid_t pid, int want) {
  int st = 0;
  if (pid < 0 || waitpid(pid, &st, 0) != pid) { printf(\"MISMATCH %s: could not run\\n\", what); return 1; }
  int got = WIFEXITED(st) ? WEXITSTATUS(st) : 99;
  if (got == want) return 0;
  const char* said = got == 0 || got == 1 ? \"returned\" : got == 42 ? \"trapped\" : got == 44 ? \"hung\" : \"crashed\";
  printf(\"MISMATCH %s: LLVM %s, semantics %s\\n\", what, said, want ? \"traps\" : \"returns otherwise\");
  return 1;
}
"

/-- Hold each compiled object to the semantics: what was run, and whether all
    of it agreed. -/
def oracle (dir : System.FilePath) (p : Prog) (objs : List (String × System.FilePath)) :
    IO (Tally × Bool) := do
  let mut cases : Array String := #[]
  let mut t : Tally := {}
  for (_, i) in p do
    match i with
    | .kernel ⟨k, _⟩ =>
      for (n, c) in (oracleSizes k).zipIdx do
        for shared in if mayOverlap k.params then [false, true] else [false] do
          match oracleDriver k c n shared with
          | .ok s => cases := cases.push s; t := { t with runs := t.runs + 1 }
          | .error e => throw <| .userError e
    | .fn f =>
      for c in List.range fnCases do
        for shared in if mayOverlap f.params then [false, true] else [false] do
          match fnCase p f c shared with
          | some (s, traps) =>
            cases := cases.push s
            t := { t with runs := t.runs + 1, traps := t.traps + if traps then 1 else 0 }
          | none => t := { t with unfinished := t.unfinished + 1 }
  IO.FS.writeFile (dir / "o.c") (oracleSupport ++ String.join (p.map (prototype ·.2)) ++
    "int main(void) {\n  int bad = 0;\n" ++ "  if (bad > 4) return 1;\n".intercalate cases.toList ++ "  return bad != 0;\n}\n")
  let driver := (dir / "o.o").toString
  clang #["-O0", "-fno-strict-aliasing", "-c", "-o", driver, (dir / "o.c").toString]
  let mut ok := decide (t.runs > 0)
  for (label, obj) in objs do
    let exe := (dir / s!"o{label}").toString
    clang #["-o", exe, driver, obj.toString]
    let r ← IO.Process.output { cmd := exe }
    IO.print r.stdout
    IO.println s!"oracle {label}: {if r.exitCode == 0 then "bit-exact" else "FAILED"} ({t.text})"
    ok := ok && r.exitCode == 0
  return (t, ok)

def oracleLevels (dir : System.FilePath) (ks : Prog) (ir : String) : IO Bool := do
  IO.FS.writeFile (dir / "o.ll") ir
  let objs ← ["-O0", "-O2", "-O3"].mapM fun opt => do
    let obj := dir / s!"k{opt}.o"
    clang #[opt, "-c", "-Wno-override-module", "-o", obj.toString, (dir / "o.ll").toString]
    return (opt, obj)
  return (← oracle dir ks objs).2

/-! ## Evidence -/

def sha256 (f : System.FilePath) : IO String := do
  let out ← try tool "sha256sum" #[f.toString] catch _ => tool "shasum" #["-a", "256", f.toString]
  -- GNU prefixes a backslash when it has to escape the file name.
  let h := ((out.dropWhile (· == '\\')).takeWhile (· != ' ')).toString
  if h.length != 64 then throw <| .userError "could not read a SHA-256" else return h

structure Claim where
  claim : String
  /-- `proven` in Lean for all inputs; `checked` as it runs, with a trap; `tested` on this very object file;
      `assumed` of the caller; `open`: nobody has shown it. -/
  status : String
  by_ : String

/-- What is known about a kernel from its source alone. Theorem names are
    checked by the compiler, so this list cannot cite one that is gone. -/
def sourceClaims (k : Wyve.Kernel) : List Claim :=
  let touched := ((k.assigns.flatMap Assign.touches).map (·.1)).eraseDups
  let thm (n : Lean.Name) := n.toString
  let list := ", ".intercalate
  let written := (k.assigns.map (·.arr)).eraseDups
  -- Only what `@noalias` promises. Without it, overlap is allowed and has a defined result.
  let pairs := written.flatMap fun w => (touched.filter fun q => q != w &&
    (k.isNoalias w || k.isNoalias q) && !(written.contains q && q < w)).map fun q => s!"`{w}` and `{q}` do not overlap"
  (match k.effect with
    | some e => [⟨s!"writes nothing but {list e.writes}", "proven", thm ``Wyve.effect_writes⟩,
        ⟨s!"results depend on no array but {list e.reads}", "proven", thm ``Wyve.effect_reads⟩]
    | none => [⟨"which arrays are read and written", "open", "no @effect contract"⟩]) ++
  k.bounds.flatMap (fun (p, n) =>
    [⟨s!"every access to `{p}` is inside live memory, within its {n} elements", "proven", thm ``Wyve.bounds_safe⟩,
     ⟨s!"`{p}` points at `{n}` or more elements of live memory", "assumed", "caller"⟩]) ++
  (touched.filter fun p => (k.bounds.lookup p).isNone).map (fun p =>
    ⟨s!"every access to `{p}` is within its buffer", "open", "no @bounds contract"⟩) ++
  pairs.map (⟨·, "assumed", "caller"⟩) ++
  k.limits.map (fun (n, l) => ⟨s!"`{n}` is at most {l}", "assumed", "caller"⟩) ++
  k.body.filterMap (fun
    | .loop iv lo hi _ line => some <| match k.maxIters lo hi with
      | some c => ⟨s!"the loop over `{iv}` at line {line} runs at most {c} times", "proven", thm ``Wyve.loop_limited⟩
      | none => ⟨s!"a ceiling on the loop over `{iv}` at line {line}", "open", "no @limit contract"⟩
    | _ => none) ++
  (if k.vectorize.isSome then
    [⟨"vectorizing at any width leaves every result bit unchanged", "proven", thm ``Wyve.verified_vectorize_exact⟩] else []) ++
  [⟨"the lowered control-flow graph halts, without undefined arithmetic, in the memory the source specifies",
      "proven", thm ``Wyve.lowerKernel_correct⟩] ++
  (k.params.filter fun p => p.ty == .usize && !(k.limits.lookup p.name).any (· < 2 ^ 62)).map (fun p => ⟨s!"`{p.name}` is below 2^62", "assumed", "caller"⟩)

def kernels (p : Prog) : List Verified :=
  p.filterMap fun d => match d.2 with | .kernel k => some k | .fn _ => none

def fnClaims (f : Fn) : List Claim :=
  let code := (lowerFn f).flatMap (·.code)
  let arith := (code.filter (· matches .ibin .. | .ubin ..)).length
  let index := (code.filter (· matches .load .. | .store ..)).length
  let list := ", ".intercalate
  let thm (n : Lean.Name) := n.toString
  [⟨"the lowered blocks return, trap or run on exactly when the source does, with the same result", "proven", thm ``Wyve.program_correct⟩,
   ⟨"no access leaves live memory, whatever the arguments", "proven", thm ``Wyve.program_safe⟩] ++
  (if f.bufs.isEmpty then [] else
    [⟨s!"its buffers ({list (f.bufs.map (·.name))}) are freed on return, and never used after", "proven", thm ``Wyve.program_frees⟩,
     ⟨"there is memory for its buffers", "checked", "traps at run time"⟩]) ++
  (if index > 0 then [⟨s!"{index} array accesses are within the declared length", "checked", "traps at run time"⟩] else []) ++
  (if arith > 0 then [⟨s!"{arith} integer operations neither overflow nor divide by zero", "checked", "traps at run time"⟩] else []) ++
  (match f.effect with
    | some (_, ws) => [⟨s!"writes nothing but {list ws}", "proven", thm ``Wyve.program_writes⟩,
        ⟨"reads only what @effect names", "open", "checked by the compiler, not proven"⟩]
    | none => [⟨"which arrays are read and written", "open", "no @effect contract"⟩]) ++
  f.bounds.map (fun (p, n) => ⟨s!"`{p}` points at `{n}` or more elements of live memory, fewer than 2^62", "assumed", "caller"⟩) ++
  (f.params.filter (·.noalias)).map (fun p => ⟨s!"nothing written is reached both through `{p.name}` and another pointer", "assumed", "caller"⟩) ++
  (if f.body.calls.isEmpty then [] else
    [⟨"every buffer passed on is as long as the callee expects", "checked", "traps at run time"⟩,
     ⟨"no two pointers passed on break a callee's @noalias", "open", "checked by the compiler, not proven"⟩,
     ⟨"the stack is deep enough for every call", "open", "not shown"⟩]) ++
  if f.body.loops || !f.body.calls.isEmpty then [⟨"it always ends", "open", "not shown"⟩] else []

/-- Build the deliverables into `out` and record what is known about them. -/
def evidence (file : String) (out : System.FilePath) (p : Prog) (ir : String) : IO Bool := do
  let ks := kernels p
  IO.FS.createDirAll out
  -- Stale evidence must not survive a failed run.
  if ← (out / "evidence.json").pathExists then IO.FS.removeFile (out / "evidence.json")
  IO.FS.withTempDir fun dir => do
    let honored ← talk dir ks ir
    let obj := dir / "k.o"
    let (tally, exact) ← oracle dir p [("-O2", obj)]
    let externals := ((← tool "nm" #["-u", obj.toString]).splitOn "\n").map (·.trimAscii.toString)
      |>.filter (· != "")
    IO.FS.writeFile (out / "kernels.ll") ir
    IO.FS.writeBinFile (out / "kernels.o") (← IO.FS.readBinFile obj)
    let airborne := ks.any (·.1.airborne)
    let tested (b : Bool) := if b then "tested" else "failed"
    let shared : List Claim :=
      [⟨s!"kernels.o agrees with the source's meaning in every bit, on {tally.text}", tested exact, "oracle"⟩,
       ⟨if externals.isEmpty then "kernels.o calls no outside code"
          else s!"kernels.o needs outside code: {", ".intercalate externals}",
        if externals.isEmpty then "tested" else if airborne then "failed" else "open", "nm -u"⟩,
       ⟨"the parser reads the source as its author meant it", "open", "trusted: Wyve.Parse, Wyve.Elab"⟩,
       ⟨"the IR text spells the lowered control-flow graph", "open", "trusted: Wyve.Emit"⟩,
       ⟨"LLVM preserves the IR's meaning on every input", "open", "no translation validation yet"⟩]
    let shared := if ks.any (·.1.vectorize.isSome) then
        ⟨"LLVM vectorized each required loop as asked", tested honored, "LLVM optimization record"⟩ :: shared
      else shared
    let json (cs : List Claim) := Lean.Json.arr (cs.map fun c =>
      Lean.Json.mkObj [("claim", c.claim), ("status", c.status), ("by", c.by_)]).toArray
    let hashed (f : System.FilePath) (name : String) : IO Lean.Json :=
      return Lean.Json.mkObj [("file", name), ("sha256", ← sha256 f)]
    let claims : Def → List Claim | .kernel k => sourceClaims k.1 | .fn f => fnClaims f
    let all := shared ++ p.flatMap (claims ·.2)
    let count st := (all.filter (·.status == st)).length
    let doc := Lean.Json.mkObj [
      ("source", ← hashed file file), ("ir", ← hashed (out / "kernels.ll") "kernels.ll"),
      ("object", ← hashed (out / "kernels.o") "kernels.o"),
      ("wyvec", ← hashed (← IO.appPath) "wyvec"), ("lean", Lean.versionString),
      ("clang", (((← tool (← clangPath) #["--version"]).splitOn "\n").take 2 |> "; ".intercalate)),
      ("module", json shared),
      ("kernels", Lean.Json.arr (p.map fun (symbol, i) =>
        let (kind, line, air) := match i with
          | .kernel k => ("kernel", k.1.line, k.1.airborne)
          | .fn f => ("function", f.line, false)
        Lean.Json.mkObj [("symbol", symbol), ("kind", kind), ("line", line), ("airborne", air),
          ("claims", json (claims i))]).toArray),
      ("totals", Lean.Json.mkObj (["proven", "checked", "tested", "assumed", "open", "failed"].map fun st => (st, count st)))]
    IO.FS.writeFile (out / "evidence.json") (doc.pretty ++ "\n")
    IO.println s!"{out / "evidence.json"}: {count "proven"} proven, {count "checked"} checked at run time, {count "tested"} tested, {count "assumed"} assumed of the caller, {count "open"} open, {count "failed"} failed"
    return count "failed" == 0

def dispatch (cmd file : String) (opt : Option String) : IO UInt32 := do
  match compile (← IO.FS.readFile file) with
  | .error ds =>
    for d in ds do IO.eprint (d.render file)
    return if ds.all (·.unsupported) then 3 else 1
  | .ok prog =>
    let ir := emit file prog
    let items := prog.1
    let ks := kernels items
    let code (b : Bool) : UInt32 := if b then 0 else 1
    match cmd, opt with
    | "check", _ =>
      let fns := items.length - ks.length
      IO.println (s!"ok: {ks.length} kernel(s), contracts verified" ++
        if fns > 0 then s!"; {fns} function(s), checked as they run" else "")
      return 0
    | "build", some o => IO.FS.writeFile o ir; return 0
    | "build", none => IO.print ir; return 0
    | "talk", _ => IO.FS.withTempDir fun dir => return code (← talk dir ks ir)
    | "oracle", some other =>
      let ir ← IO.FS.readFile other
      IO.FS.withTempDir fun dir => return code (← oracleLevels dir items ir)
    | "oracle", none => IO.FS.withTempDir fun dir => return code (← oracleLevels dir items ir)
    | "evidence", some out => return code (← evidence file out items ir)
    | _, _ =>
      if ks.length < items.length then
        IO.eprintln "wyvec: `run` has no arguments to give a function; use `oracle`, or link the object"
        return 1
      IO.FS.withTempDir fun dir => do
        let honored ← talk dir ks ir
        IO.FS.writeFile (dir / "d.c") (runDriver ks)
        let exe := (dir / "d").toString
        clang #["-O2", "-Wno-override-module", "-o", exe, (dir / "d.c").toString, (dir / "k.ll").toString]
        let r ← IO.Process.output { cmd := exe }
        IO.print r.stdout
        return code (honored && r.exitCode == 0)

def main (args : List String) : IO UInt32 := do
  let usage : IO UInt32 := do
    IO.eprintln "usage: wyvec check|build|talk|run|oracle <file.wyv> [-o out.ll | --ir other.ll]\n       wyvec evidence <file.wyv> -o <dir>"; return 2
  let go (cmd file : String) (out : Option String) : IO UInt32 := do
    if !["check", "build", "talk", "run", "oracle", "evidence"].contains cmd then usage
    else
      tryCatch (dispatch cmd file out) fun e => do
        IO.eprintln s!"wyvec: {e}"
        return 1
  match args with
  | [c, f] => if c == "evidence" then usage else go c f none
  | ["build", f, "-o", o] => go "build" f (some o)
  | ["oracle", f, "--ir", i] => go "oracle" f (some i)
  | ["evidence", f, "-o", d] => go "evidence" f (some d)
  | _ => usage
