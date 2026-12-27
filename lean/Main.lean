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
  | .float => "float" | .usize => "size_t" | .ptr true => "const float*" | .ptr false => "float*"

def prototype (k : Wyve.Kernel) : String :=
  s!"extern void {k.symbol}({", ".intercalate (k.params.map (cType ·.ty))});\n"

/-- Same inputs and output format as the Racket `run`, so the two can be diffed. -/
def runDriver (ks : List Verified) : String :=
  "#include <stdio.h>\n#include <stdlib.h>\n" ++ String.join (ks.map (prototype ·.1)) ++
  "int main(void) {\n  size_t n = 1024;\n" ++ String.join (ks.map fun ⟨k, _⟩ =>
    let ptrs := (k.params.mapIdx fun i p => (i, p)).filter fun p => p.2.ty matches .ptr _
    let written := k.params.filter fun p => match p.ty, k.effect with
      | .ptr _, some e => e.writes.contains p.name
      | .ptr c, none => !c
      | _, _ => false
    "  {\n" ++ String.join (ptrs.map fun (i, p) =>
      s!"    float* b_{p.name} = malloc(n * n * sizeof(float));\n    for (size_t i = 0; i < n * n; i++) b_{p.name}[i] = (float)(i % n) * 0.5f + {i}.0f;\n") ++
    s!"    {k.symbol}({", ".intercalate (k.params.map fun p => match p.ty with
      | .float => "2.0f" | .usize => "n" | .ptr _ => s!"b_{p.name}")});\n" ++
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
def layout (k : Wyve.Kernel) (shared : Bool) (pad : Nat) : List (String × Loc) :=
  let ptrs := k.params.filter (·.ty matches .ptr _)
  let free := (ptrs.filter (!·.noalias)).map (·.name)
  ptrs.zipIdx.map fun (p, i) =>
    if shared && !p.noalias then (p.name, (0, Int.ofNat (pad + free.findIdx (· == p.name))))
    else (p.name, (i + 1, Int.ofNat pad))

def mayOverlap (k : Wyve.Kernel) : Bool :=
  (k.params.filter fun p => p.ty matches .ptr _ && !p.noalias).length ≥ 2

def oracleDriver (k : Wyve.Kernel) (case n : Nat) (shared : Bool) : Except String String := Id.run do
  let pad := ((k.assigns.flatMap Assign.touches).map (·.2.off.natAbs)).foldl max 0 + 16
  let lits := k.body.map fun | .loop _ _ (.lit h) _ _ => h | _ => 0
  let len := lits.foldl max n + 2 * pad + k.params.length
  if len > 4096 then return .error "subscripts or literal bounds too large for the oracle"
  let ptrs := layout k shared pad
  let env : Env Float32 :=
    { scalar := fun x => sample (k.params.findIdx (·.name == x) + 77 + case), size := fun _ => n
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
      | .float => s!"bits({(env.scalar p.name).toBits}u)" | .usize => s!"{n}"
      | .ptr _ => s!"(float*)b{(env.ptr p.name).1} + {(env.ptr p.name).2}")});\n" ++
    String.join (blocks.map fun b =>
      s!"    bad += diff(\"{k.symbol} n={n}{if shared then " overlapping" else ""} block {b}\", b{b}, w{b}, {len});\n") ++ "  }\n"

/-- Hold each compiled object to the semantics. Returns the number of runs per
    object, and whether all agreed. -/
def oracle (dir : System.FilePath) (ks : List Verified) (objs : List (String × System.FilePath)) :
    IO (Nat × Bool) := do
  let mut cases := ""
  let mut count := 0
  for ⟨k, _⟩ in ks do
    for (n, c) in (oracleSizes k).zipIdx do
      for shared in if mayOverlap k then [false, true] else [false] do
        match oracleDriver k c n shared with
        | .ok s => cases := cases ++ s; count := count + 1
        | .error e => throw <| .userError e
  let src := "#include <stdio.h>\n#include <stdint.h>\n#include <string.h>\n#include <stddef.h>\n" ++
    String.join (ks.map (prototype ·.1)) ++
    "static float bits(uint32_t b) { float f; memcpy(&f, &b, 4); return f; }\n" ++
    "static int nan32(uint32_t b) { return (b & 0x7fffffffu) > 0x7f800000u; }\n" ++
    "static int diff(const char* what, const uint32_t* got, const uint32_t* want, int n) {\n" ++
    "  for (int i = 0; i < n; i++) if (got[i] != want[i] && !(nan32(got[i]) && nan32(want[i]))) {\n" ++
    "    printf(\"MISMATCH %s[%d]: LLVM %08x, semantics %08x\\n\", what, i, got[i], want[i]); return 1; }\n" ++
    "  return 0;\n}\nint main(void) {\n  int bad = 0;\n" ++ cases ++ "  return bad != 0;\n}\n"
  IO.FS.writeFile (dir / "o.c") src
  let driver := (dir / "o.o").toString
  clang #["-O0", "-fno-strict-aliasing", "-c", "-o", driver, (dir / "o.c").toString]
  let mut ok := true
  for (label, obj) in objs do
    let exe := (dir / s!"o{label}").toString
    clang #["-o", exe, driver, obj.toString]
    let r ← IO.Process.output { cmd := exe }
    IO.print r.stdout
    IO.println s!"oracle {label}: {if r.exitCode == 0 then "bit-exact" else "FAILED"} ({count} runs)"
    ok := ok && r.exitCode == 0
  return (count, ok)

def oracleLevels (dir : System.FilePath) (ks : List Verified) (ir : String) : IO Bool := do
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
  /-- `proven` in Lean for all inputs; `tested` on this very object file;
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

/-- Build the deliverables into `out` and record what is known about them. -/
def evidence (file : String) (out : System.FilePath) (ks : List Verified) (ir : String) : IO Bool := do
  IO.FS.createDirAll out
  -- Stale evidence must not survive a failed run.
  if ← (out / "evidence.json").pathExists then IO.FS.removeFile (out / "evidence.json")
  IO.FS.withTempDir fun dir => do
    let honored ← talk dir ks ir
    let obj := dir / "k.o"
    let (runs, exact) ← oracle dir ks [("-O2", obj)]
    let externals := ((← tool "nm" #["-u", obj.toString]).splitOn "\n").map (·.trimAscii.toString)
      |>.filter (· != "")
    IO.FS.writeFile (out / "kernels.ll") ir
    IO.FS.writeBinFile (out / "kernels.o") (← IO.FS.readBinFile obj)
    let airborne := ks.any (·.1.airborne)
    let tested (b : Bool) := if b then "tested" else "failed"
    let shared : List Claim :=
      [⟨s!"kernels.o agrees with the source's meaning in every bit, on {runs} runs", tested exact, "oracle"⟩,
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
    let all := shared ++ ks.flatMap (sourceClaims ·.1)
    let count st := (all.filter (·.status == st)).length
    let doc := Lean.Json.mkObj [
      ("source", ← hashed file file), ("ir", ← hashed (out / "kernels.ll") "kernels.ll"),
      ("object", ← hashed (out / "kernels.o") "kernels.o"),
      ("wyvec", ← hashed (← IO.appPath) "wyvec"), ("lean", Lean.versionString),
      ("clang", (((← tool (← clangPath) #["--version"]).splitOn "\n").take 2 |> "; ".intercalate)),
      ("module", json shared),
      ("kernels", Lean.Json.arr (ks.map fun ⟨k, _⟩ => Lean.Json.mkObj
        [("symbol", k.symbol), ("line", k.line), ("airborne", k.airborne), ("claims", json (sourceClaims k))]).toArray),
      ("totals", Lean.Json.mkObj (["proven", "tested", "assumed", "open", "failed"].map fun st => (st, count st)))]
    IO.FS.writeFile (out / "evidence.json") (doc.pretty ++ "\n")
    IO.println s!"{out / "evidence.json"}: {count "proven"} proven, {count "tested"} tested, {count "assumed"} assumed of the caller, {count "open"} open, {count "failed"} failed"
    return count "failed" == 0

def dispatch (cmd file : String) (opt : Option String) : IO UInt32 := do
  match compile (← IO.FS.readFile file) with
  | .error ds =>
    for d in ds do IO.eprint (d.render file)
    return if ds.all (·.unsupported) then 3 else 1
  | .ok ks =>
    let ir := emit file ks
    let code (b : Bool) : UInt32 := if b then 0 else 1
    match cmd, opt with
    | "check", _ => IO.println s!"ok: {ks.length} kernel(s), contracts verified"; return 0
    | "build", some o => IO.FS.writeFile o ir; return 0
    | "build", none => IO.print ir; return 0
    | "talk", _ => IO.FS.withTempDir fun dir => return code (← talk dir ks ir)
    | "oracle", some other =>
      let ir ← IO.FS.readFile other
      IO.FS.withTempDir fun dir => return code (← oracleLevels dir ks ir)
    | "oracle", none => IO.FS.withTempDir fun dir => return code (← oracleLevels dir ks ir)
    | "evidence", some out => return code (← evidence file out ks ir)
    | _, _ => IO.FS.withTempDir fun dir => do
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
