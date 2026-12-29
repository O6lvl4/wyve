import Wyve
open Wyve

/-! `wyvec check|build|talk|run|oracle|peak <file.wyv>`, plus `build … -o out.ll` and
`oracle … --ir other.ll`, which holds someone else's IR to the kernel's meaning.
`wyvec exe <file.wyv> -o program` makes a program of a file with `int main(void)`; `run` runs it.
`wyvec lib <file.wyv> -o out` makes a shared library, or an object if `out` ends in `.o`.
`exe`, `run` and `lib` compile a large file in pieces and keep them for the next time:
`WYVE_CACHE` says where, and `WYVE_CPU=native` compiles for this machine only.
`wyvec header <file.wyv> -o out.h` writes what C and Swift see of it, and
`wyvec xcode <file.wyv> -o Name.xcodeproj` a project to open in Xcode.
`wyvec evidence <file.wyv> -o dir` writes the IR, the object and what is known of them.

Exit codes: 0 fine, 1 refused or failed, 3 valid Wyve this core does not implement. -/

/-- What `wyvec --version` says. A release is tagged `v` and this: release.yml compares them. -/
def version : String := "0.3.0"

def tool (cmd : String) (args : Array String) : IO String := do
  let r ← IO.Process.output { cmd, args }
  if r.exitCode != 0 then throw <| .userError s!"{cmd} failed:\n{r.stderr}"
  return r.stdout

def Kernel.loops (k : Wyve.Kernel) : Nat := (k.body.filter Stmt.isLoop).length


/-- Apple's `/usr/bin/clang` only looks for the clang that is chosen and starts it, each time anew. This finds
    it as that does, and the SDK. `none` where something else is asked for, or in the way. -/
def appleClang : IO (Option (String × String)) := do
  if !System.Platform.isOSX then return none
  for x in ["DEVELOPER_DIR", "TOOLCHAINS", "SDKROOT"] do if (← IO.getEnv x).isSome then return none
  for dir in ((← IO.getEnv "PATH").getD "").splitOn ":" do
    if ← (System.FilePath.mk dir / "clang").pathExists then
      if dir != "/usr/bin" then return none
      break
  let chosen := System.FilePath.mk "/var/db/xcode_select_link"
  let xcode := System.FilePath.mk "/Applications/Xcode.app/Contents/Developer"
  let dev ← if ← chosen.pathExists then IO.FS.realPath chosen else if ← xcode.pathExists then pure xcode else pure "/Library/Developer/CommandLineTools"
  for (clang, sdk) in [("Toolchains/XcodeDefault.xctoolchain/usr/bin/clang", "Platforms/MacOSX.platform/Developer/SDKs/MacOSX.sdk"), ("usr/bin/clang", "SDKs/MacOSX.sdk")] do
    if (← (dev / clang).pathExists) && (← (dev / sdk).pathExists) then return some ((dev / clang).toString, (dev / sdk).toString)
  return none

/-- The clang to start, and what it has to find in its environment. -/
def clangCommand : IO (String × Array (String × Option String)) := do
  if let some c ← IO.getEnv "WYVE_CLANG" then return (c, #[])
  if let some (c, sdk) ← appleClang then return (c, #[("SDKROOT", some sdk)])
  return ("clang", #[])

def clangPath : IO String := return (← clangCommand).1
/-- Older ones do not read the IR printed here. Apple counts in its own way: its 17 is LLVM 19. -/
def oldestClang (apple : Bool) : Nat := if apple then 17 else 18

/-- Is the clang behind `cmd` too old? Then what to say of it. -/
def tooOld (cmd : String) : IO (Option String) := do
  let r ← IO.Process.output { cmd, args := #["--version"] }
  let line := (r.stdout.splitOn "\n").headD ""
  let some after := (line.splitOn "clang version ")[1]? | return none
  let some major := ((after.splitOn ".").headD "").toNat? | return none
  return if major < oldestClang (line.startsWith "Apple") then
    some s!"wyvec needs clang {oldestClang false} or later, or Apple's {oldestClang true}. This is: {line}" else none

/-- What to say when clang did not do it. -/
def clangFailed {α} (cmd stderr : String) : IO α := do
  if (stderr.splitOn "could not execute external process").length > 1 then throw <| .userError <|
    s!"cannot run `{cmd}`. wyvec needs clang to compile. To get it:\n" ++
    "  macOS           xcode-select --install\n  Debian, Ubuntu  sudo apt install clang\n  Fedora          sudo dnf install clang\n" ++
    s!"It has to be {oldestClang false} or later, or Apple's {oldestClang true}. If it has another name, set WYVE_CLANG to it."
  if let some why ← tooOld cmd then throw <| .userError s!"{cmd} failed. {why}"
  throw <| .userError s!"{cmd} failed:\n{stderr}"

def clang (args : Array String) : IO Unit := do
  let (cmd, env) ← clangCommand
  let r ← IO.Process.output { cmd, args, env }
  if r.exitCode != 0 then clangFailed cmd r.stderr

/-- A clang that is getting ready while the source is still being checked, and waits for the IR. -/
structure Early where
  cmd : String
  child : IO.Process.Child { stdin := .null, stdout := .null, stderr := .piped }
  /-- The way to it. It is closed when nobody has it any more, so it is here and nowhere else. -/
  way : IO.Ref (Option IO.FS.Handle)

/-- `before` and `after` are around the IR, which comes by the standard input. Half a sentence is sent at once:
    should this program be ended from outside, clang finds it broken off there, and not a module without
    anything in it, which it would compile. -/
def Early.start (before after : Array String) : IO Early := do
  let (cmd, env) ← clangCommand
  let child ← IO.Process.spawn { cmd, args := before ++ #["-x", "ir", "-"] ++ after, env, stdin := .piped, stdout := .null, stderr := .piped }
  let (stdin, child) ← child.takeStdin
  try stdin.putStr "source_filename"; stdin.flush catch _ => pure ()
  return { cmd, child, way := ← IO.mkRef (some stdin) }

/-- Hand over `text`, and wait: how it ended, and what it said. -/
def Early.give (e : Early) (text : String) : IO (UInt32 × String) := do
  -- one that has ended already does not read; what it said tells why
  if let some stdin ← e.way.modifyGet fun h => (h, none) then
    try stdin.putStr text; stdin.flush catch _ => pure ()
  let said ← e.child.stderr.readToEnd
  return (← e.child.wait, said)

def Early.finish (e : Early) (ir : String) : IO Unit := do
  let (code, said) ← e.give (" = \"wyve\"\n" ++ ir)
  if code != 0 then clangFailed e.cmd said

/-- There is nothing to compile after all: it stops at the half sentence, before it writes anything. -/
def Early.cancel (e : Early) : IO Unit := discard <| e.give "\n"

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

/-- A pointer parameter as C sees it: an array, or an array of structs with the
    model's arrays for its fields. -/
structure Pointer where
  name : String
  noalias : Bool
  record : Option Wyve.Record
  fields : List (String × GTy)

def _root_.Wyve.Fn.pointers (f : Fn) : List Pointer :=
  f.params.filterMap fun p => p.ty.elem.bind fun t => match f.home p.name with
    | none => some ⟨p.name, p.noalias, none, [(p.name, t)]⟩
    | some (r, 0) => some ⟨r.base, p.noalias, some r, r.names.zip (r.fields.map (·.2))⟩
    | some _ => none

def prototype : Def → String
  | .kernel ⟨k, _⟩ => s!"extern void {k.symbol}({", ".intercalate (k.params.map (cType ·.ty))});\n"
  | .fn f => if !f.hands.isEmpty || !f.also.isEmpty then "" else s!"extern {if f.gives.isSome then "Slice" else (f.ret.map cName).getD "void"} {f.symbol}({", ".intercalate (f.params.filterMap fun p => match f.home p.name with
      | none => some (cType p.ty) | some (_, 0) => some "void*" | some _ => none)});\n"
  | .sys .print => s!"extern void {Sys.print.symbol}(const unsigned char*, size_t);\n"
  | .sys _ => ""

/-- A C program that calls each kernel once, on sample data. -/
def runDriver (ks : List Verified) : String :=
  "#include <stdio.h>\n#include <stdlib.h>\n" ++ String.join (ks.map (prototype <| .kernel ·)) ++
  "int main(void) {\n  size_t n = 1024;\n" ++ String.join (ks.map fun ⟨k, _⟩ =>
    let ptrs := (k.params.mapIdx fun i p => (i, p)).filter fun p => p.2.ty matches .ptr _
    let written := k.params.filter fun p => match p.ty, k.effect with
      | .ptr _, some e => e.writes.contains p.name
      | .ptr c, none => !c
      | _, _ => false
    "  {\n" ++ String.join (ptrs.map fun (i, p) =>
      s!"    float* b_{p.name.replace "." "_"} = aligned_alloc(4096, n * n * sizeof(float));\n    for (size_t i = 0; i < n * n; i++) b_{p.name.replace "." "_"}[i] = (float)(i % n) * 0.5f + {i}.0f;\n") ++
    s!"    {k.symbol}({", ".intercalate (k.params.map fun p => match p.ty with
      | .float => "2.0f" | .usize => "n" | .ptr _ => s!"b_{p.name.replace "." "_"}" | _ => "0")});\n" ++
    String.join (written.map fun p =>
      let b := s!"b_{p.name.replace "." "_"}"
      s!"    \{ double s = 0; for (size_t i = 0; i < n; i++) s += {b}[i];\n      printf(\"{k.symbol}: {p.name}[0..3] = %g %g %g %g  checksum = %g\\n\", {b}[0], {b}[1], {b}[2], {b}[3], s); }\n") ++
    "  }\n") ++ "  return 0;\n}\n"

/-! ## Exact `fma`

Lean has none for 32-bit floats. The product of two of them is exact as a
`Float`; the sum is rounded to odd there, which makes the second rounding, to 32
bits, come out as if it were the only one. -/

def fma32 (a b c : Float32) : Float32 :=
  let p := a.toFloat * b.toFloat
  let c := c.toFloat
  let s := p + c
  if !s.isFinite then s.toFloat32 else
    let t := s - p
    let rest := (p - (s - t)) + (c - t)
    if rest == 0 || s.toBits % 2 == 1 then s.toFloat32
    else (Float.ofBits (if (rest > 0) == (s > 0) then s.toBits + 1 else s.toBits - 1)).toFloat32

/-- The steps of `expText`, for `Exp.lean`. -/
def exp32 (x : Float32) : Float32 :=
  let c := Float32.ofBits
  let y := if x < c 0xC2D00000 then c 0xC2D00000 else x
  let y := if y > c 0x42B20000 then c 0x42B20000 else y
  let t := fma32 y (c 0x3FB8AA3B) (c 0x4B400000)
  let k := t - c 0x4B400000
  let r := fma32 k (c 0xB5BFBE8E) (fma32 k (c 0xBF317200) y)
  let p := fma32 r (c 0x3AB5858D) (c 0x3C091DEA)
  let p := [0x3D2AAE2F, 0x3E2AAA48, 0x3EFFFFFF, 0x3F800000, 0x3F800000].foldl (fun p b => fma32 p r (c b)) p
  let n : Int := (BitVec.ofNat 32 (t.toBits.toNat + (2 ^ 32 - 0x4B400000))).toInt
  let h := n >>> 1
  let power (n : Int) : Float32 := c (UInt32.ofNat ((n + 127) * 2 ^ 23 % 2 ^ 32).toNat)
  p * power h * power (n - h)

/-! ## The oracle: LLVM's machine code against `Wyve.run`, bit for bit -/

def f32 : Ops Float32 where
  lit := Float32.ofBits
  bin | .add => (· + ·) | .sub => (· - ·) | .mul => (· * ·) | .div => (· / ·)
  neg := (- ·)
  exp := exp32
  fma := fma32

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

/-- Where each pointer goes. `shared` puts every pointer that is not `restrict`
    into one block, each an element further on, so that they overlap. -/
def layout (params : List Param) (shared : Bool) (pad : Nat) : List (String × Loc) :=
  let ptrs := params.filter (·.ty.elem.isSome)
  let free := (ptrs.filter (!·.noalias)).map (·.name)
  ptrs.zipIdx.map fun (p, i) =>
    if shared && !p.noalias then (p.name, (0, Int.ofNat (pad + free.findIdx (· == p.name))))
    else (p.name, (i + 1, Int.ofNat pad))

/-- Arrays of different types never share memory. -/
def mayOverlap (free : List (Option Wyve.Record × Option GTy)) : Bool :=
  free.length ≥ 2 && (free.map fun ((r, t) : Option Wyve.Record × Option GTy) => (r.map Wyve.Record.type, t)).eraseDups.length == 1

def _root_.Wyve.Fn.overlaps (f : Fn) : Bool :=
  mayOverlap ((f.pointers.filter (!·.noalias)).map fun q => (q.record, q.fields.head?.map (·.2)))

def oracleDriver (k : Wyve.Kernel) (case n : Nat) (shared : Bool) : Except String String := Id.run do
  let pad := ((k.assigns.flatMap Assign.touches).map (·.2.off.natAbs)).foldl max 0 + 16
  -- a pointer with an `@align` has to go where it says
  let pad := match (k.aligns.map (·.2 / 4)).max? with | some n => (pad + n - 1) / n * n | none => pad
  let shared := shared && k.aligns.isEmpty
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
      s!"    static {if k.aligns.isEmpty then "" else "__attribute__((aligned(4096))) "}uint32_t b{b}[] = \{{cells m₀ b}};\n    static const uint32_t w{b}[] = \{{cells m₁ b}};\n") ++
    s!"    {k.symbol}({", ".intercalate (k.params.map fun p => match p.ty with
      | .float => s!"bits({(env.scalar p.name).toBits}u)" | .usize => s!"{env.size p.name}"
      | _ => s!"(void*)((float*)b{(env.ptr p.name).1} + {(env.ptr p.name).2})")});\n" ++
    String.join (blocks.map fun b =>
      s!"    bad += diff(\"{k.symbol} n={n}{if shared then " overlapping" else ""} block {b}\", b{b}, w{b}, {len}, 4, 4, 1);\n") ++ "  }\n"

/-! ### Functions: any arguments, and traps -/

def bits32 : FOps where
  -- nothing that asks for more than to be printed is run here
  world _ := ⟨-1, []⟩
  lit b := BitVec.ofNat 32 b.toNat
  bin op a b := to (f32.bin op (of a) (of b))
  neg a := to (-(of a))
  exp a := to (exp32 (of a))
  fma a b c := to (fma32 (of a) (of b) (of c))
  cmp c a b := match c with
    | .lt => of a < of b | .le => of a ≤ of b | .gt => of b < of a | .ge => of b ≤ of a
    | .eq => of a == of b | .ne => of a != of b
  ofInt n := to (if n < 0 then -(UInt64.ofNat n.natAbs).toFloat32 else (UInt64.ofNat n.natAbs).toFloat32)
  toInt b :=
    let x := of b
    let r : Int := x.abs.toUInt64.toNat
    if x.abs < 18446744073709551616.0 then some (if x < 0 then -r else r) else none
  dbin op a b := match op with
    | .add => dto (dof a + dof b) | .sub => dto (dof a - dof b)
    | .mul => dto (dof a * dof b) | .div => dto (dof a / dof b)
  dneg a := dto (-(dof a))
  dcmp c a b := match c with
    | .lt => dof a < dof b | .le => dof a ≤ dof b | .gt => dof b < dof a | .ge => dof b ≤ dof a
    | .eq => dof a == dof b | .ne => dof a != dof b
  dofInt n := dto (if n < 0 then -(UInt64.ofNat n.natAbs).toFloat else (UInt64.ofNat n.natAbs).toFloat)
  dtoInt b :=
    let x := dof b
    let r : Int := x.abs.toUInt64.toNat
    if x.abs < 18446744073709551616.0 then some (if x < 0 then -r else r) else none
  widen a := dto (of a).toFloat
  narrow a := to (dof a).toFloat32
where
  dof (b : BitVec 64) : Float := Float.ofBits (UInt64.ofNat b.toNat)
  dto (x : Float) : BitVec 64 := BitVec.ofNat 64 x.toBits.toNat
  of (b : BitVec 32) : Float32 := Float32.ofBits (UInt32.ofNat b.toNat)
  to (x : Float32) : BitVec 32 := BitVec.ofNat 32 x.toBits.toNat

/-- Mostly small integers, with the edges of the type mixed in. -/
def sampleInt (seed : Nat) : BitVec 32 :=
  let h := (seed * 2654435761 + 12345) % 4294967296 / 256
  let edges : List Int := [-(2 ^ 31), 2 ^ 31 - 1, -1, 0, 1, 65536, -46341]
  if h % 11 == 0 then BitVec.ofInt 32 (edges[h / 11 % edges.length]!)
  else BitVec.ofInt 32 (Int.ofNat (h / 11 % 25) - 12)

/-- A cell for an element of type `t`. -/
def sampleCell (t : GTy) (seed : Nat) : Cell :=
  let h := (seed * 2654435761 + 12345) % 4294967296 / 256
  match t with
  | .f32 => BitVec.ofNat 64 (sample seed).toBits.toNat
  | .i32 => GTy.i32.toCell (sampleInt seed)
  | .i64 | .u64 =>
    let edges : List Int := [-(2 ^ 63), 2 ^ 63 - 1, -(2 ^ 31) - 1, 2 ^ 32, 3037000500]
    if h % 13 == 0 then BitVec.ofInt 64 edges[h / 13 % edges.length]! else BitVec.ofInt 64 (sampleInt seed).toInt
  | .f64 =>
    let edges : List Float := [2147483647.5, 2147483648.0, -2147483648.5, -2147483649.0, 9.3e18, -9.3e18, 1.9e19, 1e300, -0.75, 255.5, 256.0]
    let x := if h % 7 == 0 then edges[h / 7 % edges.length]! else (sample seed).toFloat * 1.1
    BitVec.ofNat 64 x.toBits.toNat
  -- any byte, or often one of `,-./0123456789`, so that text has something to find in it
  | .u8 => BitVec.ofNat 64 (match h % 5 with | 0 => h / 5 % 256 | 1 | 2 => 44 + h / 5 % 14 | _ => 32 + h / 5 % 96)
  | .bool => BitVec.ofNat 64 (h % 2)

def _root_.Wyve.GTy.cell : GTy → String
  | .u8 | .bool => "uint8_t" | .i32 | .f32 => "uint32_t" | _ => "uint64_t"

/-- The last arguments of `diff`: bytes per element, and whether NaNs count as equal. -/
def _root_.Wyve.GTy.kind (t : GTy) : String := s!"{t.bytes}, {if t.isFloat then 1 else 0}"

def fnCases : Nat := 96

/-- One call in a child process, or nothing if it is still running after many
    iterations. Also says whether it traps. -/
def fnCase (p : Prog) (f : Fn) (case : Nat) (shared prints : Bool) : Option (String × Bool) := Id.run do
  let lens := (f.bounds.map (·.2)).eraseDups
  let dims := (lens.flatMap fun n => match factors n with | none => [n] | some (a, b) => [a, b]).eraseDups
  let square := lens.any fun n => (factors n).isSome
  let length (p : String) : Nat :=
    (if square then [3, 0, 1, 9, 2, 5, 4, 17] else [0, 1, 2, 3, 5, 8, 13, 40])[(case + dims.findIdx (· == p) * (1 + case / 8)) % 8]!
  let total (n : String) := match factors n with | none => if n == "1" then 1 else length n | some (a, b) => length a * length b
  let len := (lens.map total).foldl max 0 + 32 + f.params.length
  -- which C array each pointer goes to, and where in it; its fields are blocks of their own
  let pointers := f.pointers
  let free := pointers.filter (!·.noalias)
  let place : List (Pointer × Nat × Nat) := pointers.zipIdx.map fun (q, i) =>
    if shared && !q.noalias then (q, 0, 16 + free.findIdx (fun (z : Pointer) => z.name == q.name)) else (q, i + 1, 16)
  let block (array field : Nat) : Nat := array * 32 + field + 1
  let ptrs : List (String × Loc) := place.flatMap fun (q, a, at') =>
    q.fields.mapIdx fun k (x, _) => (x, (block a k, Int.ofNat at'))
  let ints (p : String) := f.params.findIdx (·.name == p) + 1 + case * 31
  let size (p : String) : BitVec 64 :=
    if dims.contains p then BitVec.ofNat 64 (length p)
    else if case % 13 == 0 then BitVec.ofInt 64 (sampleInt (ints p)).toInt
    else BitVec.ofNat 64 (ints p * 7919 % 97)
  let value (p : String) (t : GTy) : t.den := match t with
    | .u64 => size p
    | t => t.ofCell (sampleCell t (ints p))
  let elem (b : Nat) : GTy :=
    ((f.params.find? fun p => (ptrs.lookup p.name).any (·.1 == b)).bind (·.ty.elem)).getD .f32
  let blocks := (ptrs.map (·.2.1)).eraseDups
  let m₀ : Mem Cell :=
    { get := fun (b, i) => sampleCell (elem b) ((b + 1) * 100003 + case * 7919 + i.toNat)
      size := fun b => if blocks.contains b then some len else none, next := (pointers.length + 1) * 32 + 1 }
  let ptr (x : String) : Loc := (ptrs.lookup x).getD (0, 0)
  let vs : List ArgV := f.params.map fun p => match p.ty.scalar with
    | some t => .val t (value p.name t)
    | none => .ptr (ptr p.name) 0
  let some r := p.call bits32 300 f.symbol vs m₀ | return none
  let cells (m : Mem Cell) (b : Nat) :=
    ",".intercalate ((List.range len).map fun i => toString (m.get (b, Int.ofNat i)).toNat ++ "ull")
  let args := ", ".intercalate (f.params.filterMap fun p => match p.ty.scalar with
    | some t =>
      let v := (t.toCell (value p.name t)).toNat
      some (if t = .f32 then s!"bits({v}u)" else if t = .f64 then s!"dbits({v}ull)" else s!"({cName t}){v}ull")
    | none => (place.find? fun (q, _) => q.fields.head?.any (·.1 == p.name)).map fun (_, a, at') => s!"(void*)(b{a} + {at'})")
  let name := s!"{f.symbol} case {case}{if shared then " overlapping" else ""}"
  -- one C array per place, of structs where the pointer is to structs
  let homes : List (Pointer × Nat × Nat) :=
    (place.map fun (_, a, _) => a).eraseDups.filterMap fun a => place.find? fun (_, a', _) => a' == a
  let arrays := String.join (homes.map fun (q, a, _) =>
    let ts : List GTy := q.fields.map (·.2)
    let whole : String := match q.record.bind (·.layout) with
      | none => "struct { " ++ String.join (ts.mapIdx fun k (t : GTy) => s!"{t.cell} f{k}; ") ++ "}"
      -- with what lies between the fields
      | some (os, size) =>
        let ends := (os.zip ts).map fun ((o, t) : Nat × GTy) => o + t.bytes
        "struct __attribute__((packed)) { " ++ String.join ((ts.zip (os.zip (0 :: ends))).mapIdx fun k ((t, o, e) : GTy × Nat × Nat) =>
          (if o > e then s!"uint8_t p{k}[{o - e}]; " else "") ++ s!"{t.cell} f{k}; ") ++ (if size > ends.getLast?.getD 0 then s!"uint8_t end[{size - ends.getLast?.getD 0}]; " else "") ++ "}"
    let rows := (List.range len).map fun i => "{" ++ ",".intercalate (ts.mapIdx fun k _ => s!".f{k}=" ++
      s!"{(m₀.get (block a k, Int.ofNat i)).toNat}ull") ++ "}"
    s!"    static __attribute__((aligned(16))) {whole} b{a}[] = \{{",".intercalate rows}};\n")
  let call := s!"{f.symbol}({args})"
  let (traps, body) := match r with
    -- the model does not say what was printed before a trap
    | .error _ => (true, (if prints then "hush(); " else "") ++ s!"{call};")
    | .ok (v, m) =>
      let heard := if !prints then "" else
        s!" static const uint8_t said[] = \{{String.join ((m.out.reverse.flatMap Event.bytes).map fun (b : BitVec 8) => s!"{b.toNat},")}0}; bad += heard(\"{name}\", keep, said, {(m.out.reverse.flatMap Event.bytes).length});"
      (false, (if prints then "int keep = listen(); " else "") ++ (match v with
        -- only functions that the oracle does not run by themselves hand anything back
        | some (.many ..) => s!"{call};"
        | none => s!"{call};" ++ heard
        | some (.arr l n) =>
          let t := f.gives.getD .u8
          let want := ",".intercalate ((List.range n.toNat).map fun i => toString (m.get (l.1, l.2 + Int.ofNat i)).toNat ++ "ull")
          s!"Slice r = {call};{heard} const uint64_t wn = {n.toNat}ull; bad += diff(\"{name} length\", &r.n, &wn, 1, 8, 8, 0); static const {t.cell} w[] = \{{want}{if n.toNat = 0 then "0" else ""}}; if (!bad) bad += diff(\"{name} result\", r.p, w, {n.toNat}, {t.bytes}, {t.kind});"
        | some (.val t v) => s!"{cName t} r = {call};{heard} const {t.cell} w = {(t.toCell v).toNat}ull; bad += diff(\"{name} result\", &r, &w, 1, sizeof r, {t.kind});") ++
        String.join (homes.flatMap fun ((q, a, _) : Pointer × Nat × Nat) => q.fields.mapIdx fun k ((x, t) : String × GTy) =>
          s!" static const {t.cell} w{a}_{k}[] = \{{cells m (block a k)}}; bad += diff(\"{name}, array of {x}\", &b{a}[0].f{k}, w{a}_{k}, {len}, sizeof *b{a}, {t.kind});"))
  return some ("  {\n" ++ arrays ++
    "    fflush(stdout); pid_t pid = fork();\n    if (!pid) { int bad = 0; catch(); " ++ body ++
    s!" fflush(stdout); _exit(bad != 0); }\n    bad += verdict(\"{name}\", pid, {if traps then 42 else 0});\n  }\n", traps)

structure Tally where
  runs : Nat := 0
  traps : Nat := 0
  unfinished : Nat := 0
  /-- functions that were not run, as they use files, input or arguments -/
  outside : Nat := 0

def Tally.text (t : Tally) : String :=
  s!"{t.runs} runs" ++ (if t.traps > 0 then s!", {t.traps} of them traps" else "") ++
    (if t.unfinished > 0 then s!"; {t.unfinished} more did not finish in the model and were left out" else "") ++
    (if t.outside > 0 then s!"; {t.outside} functions use files, input or arguments and were not run" else "")

def oracleSupport : String := "#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include <stddef.h>
#include <signal.h>
#include <unistd.h>
#include <stdlib.h>
#include <fcntl.h>
#include <sys/wait.h>
#include <sys/mman.h>
typedef struct { const void* p; size_t n; } Slice;
/* Every array from a pool gets a chunk, and so a page nobody may touch after it. */
size_t wyve_pool_chunk = 0;
/* The compiled code's buffers: each ends where a page nobody may touch begins, and
   becomes one when freed. So running past the end, or a use after free, always shows. */
static struct { char *at, *from; size_t size; } blocks[4096];
static int used;
void* calloc(size_t n, size_t size) {
  size_t page = (size_t)sysconf(_SC_PAGESIZE), bytes;
  if (__builtin_mul_overflow(n, size, &bytes) || bytes > (1u << 28) || used == 4096) return 0;
  size_t whole = (bytes + page - 1) / page * page + page;
  char* from = mmap(0, whole, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANON, -1, 0);
  if (from == MAP_FAILED || mprotect(from + whole - page, page, PROT_NONE)) return 0;
  char* at = from + whole - page - (bytes + 7) / 8 * 8;
  blocks[used].at = at; blocks[used].from = from; blocks[used++].size = whole;
  return at;
}
void free(void* p) {
  for (int i = used; i-- > 0;) if (p && blocks[i].at == p) {
    mprotect(blocks[i].from, blocks[i].size, PROT_NONE); blocks[i].at = 0;
    while (used && !blocks[used - 1].at) used--;
    return; }
}
static float bits(uint32_t b) { float f; memcpy(&f, &b, 4); return f; }
static double dbits(uint64_t b) { double f; memcpy(&f, &b, 8); return f; }
/* step: bytes from one `got` to the next; size: bytes per element; fp: any NaN is as good as another */
static int diff(const char* what, const void* got, const void* want, int n, int step, int size, int fp) {
  for (int i = 0; i < n; i++) {
    uint64_t g = 0, w = 0;
    memcpy(&g, (const char*)got + i * step, size); memcpy(&w, (const char*)want + i * size, size);
    const uint64_t inf = size == 4 ? 0x7f800000u : 0x7ff0000000000000ull, mag = size == 4 ? 0x7fffffffu : ~0ull >> 1;
    if (g != w && !(fp && (g & mag) > inf && (w & mag) > inf)) {
      printf(\"MISMATCH %s[%d]: LLVM %llx, semantics %llx\\n\", what, i, (unsigned long long)g, (unsigned long long)w); return 1; }
  }
  return 0;
}
/* Standard output goes to a file while the compiled code runs. */
static int listen(void) {
  fflush(stdout);
  int keep = dup(1); FILE* f = tmpfile();
  if (keep < 0 || !f || dup2(fileno(f), 1) < 0) _exit(45);
  return keep;
}
static void hush(void) { fflush(stdout); if (dup2(open(\"/dev/null\", O_WRONLY), 1) < 0) _exit(45); }
static int heard(const char* what, int keep, const uint8_t* want, size_t n) {
  size_t size = (size_t)lseek(1, 0, SEEK_END), k = 0;
  uint8_t* got = malloc(size + 1);
  if (!got || pread(1, got, size, 0) != (ssize_t)size || dup2(keep, 1) < 0) _exit(45);
  while (k < n && k < size && got[k] == want[k]) k++;
  if (k == n && k == size) return 0;
  printf(\"MISMATCH %s: printed %zu bytes, semantics %zu; they differ from byte %zu on\\n\", what, size, n, k);
  return 1;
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

/-- Work out what the semantics expects of every case, as a C object that checks
    it. It gives up after `patience` mismatches. -/
def expectations (dir : System.FilePath) (p : Prog) (patience : Nat) : IO (Tally × String) := do
  let mut cases : Array String := #[]
  let mut t : Tally := {}
  -- the cases do not depend on each other
  let prints := p.any (·.2 matches .sys .print)
  let outside (f : Fn) := (p.reach p.length [f.symbol]).any fun g => match p.lookup g with | some (.sys op) => op != .print | _ => false
  -- the prelude is the same in every program; WYVE_OWN=1 leaves it to those that test it
  let own := (← IO.getEnv "WYVE_OWN") == some "1"
  -- but for those named here, by their symbols
  let also := ((← IO.getEnv "WYVE_ALSO").getD "").splitOn ","
  let fnRuns := p.flatMap fun d => match d.2 with
    | .kernel _ | .sys _ => []
    -- without parameters there is but one way to call it
    | .fn f => if outside f || !f.hands.isEmpty || !f.also.isEmpty || (own && preludeNames.contains f.iface && !also.contains f.symbol) then [] else (List.range (if f.params.isEmpty then 1 else fnCases)).flatMap fun c =>
        (if f.overlaps then [false, true] else [false]).map fun shared => Task.spawn fun _ => fnCase p f c shared prints
  for (_, i) in p do
    match i with
    | .kernel ⟨k, _⟩ =>
      for (n, c) in (oracleSizes k).zipIdx do
        for shared in if mayOverlap ((k.params.filter fun p => p.ty.elem.isSome && !p.noalias).map fun p => (none, p.ty.elem)) then [false, true] else [false] do
          match oracleDriver k c n shared with
          | .ok s => cases := cases.push s; t := { t with runs := t.runs + 1 }
          | .error e => throw <| .userError e
    | .fn f => if outside f then t := { t with outside := t.outside + 1 }
    | .sys _ => pure ()
  for r in fnRuns do
    match r.get with
    | some (s, traps) =>
      cases := cases.push s
      t := { t with runs := t.runs + 1, traps := t.traps + if traps then 1 else 0 }
    | none => t := { t with unfinished := t.unfinished + 1 }
  IO.FS.writeFile (dir / "o.c") (oracleSupport ++ String.join (p.map (prototype ·.2)) ++
    "int main(void) {\n  int bad = 0;\n" ++ s!"  if (bad > {patience}) return 1;\n".intercalate cases.toList ++ "  return bad != 0;\n}\n")
  let driver := (dir / "o.o").toString
  clang #["-O0", "-fno-strict-aliasing", "-c", "-o", driver, (dir / "o.c").toString]
  return (t, driver)

/-- Hold each compiled object to the semantics: what was run, and whether all
    of it agreed. -/
def oracle (dir : System.FilePath) (p : Prog) (objs : List (String × System.FilePath)) :
    IO (Tally × Bool) := do
  let (t, driver) ← expectations dir p 4
  let mut ok := decide (t.runs > 0)
  for (label, obj) in objs do
    let exe := (dir / s!"o{label}").toString
    clang #["-o", exe, driver, obj.toString, "-lm"]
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

/-- The same for IR from elsewhere, any number of files: each is held to the
    semantics until it fails once. -/
def oracleOthers (dir : System.FilePath) (p : Prog) (files : List String) : IO Bool := do
  let (t, driver) ← expectations dir p 0
  let runs ← files.zipIdx.mapM fun (file, i) => IO.asTask do
    for opt in ["-O0", "-O2", "-O3"] do
      let obj := (dir / s!"other{i}{opt}.o").toString
      let exe := (dir / s!"other{i}{opt}").toString
      clang #[opt, "-c", "-Wno-override-module", "-o", obj, "-x", "ir", file]
      clang #["-o", exe, driver, obj, "-lm"]
      let r ← IO.Process.output { cmd := exe }
      if r.exitCode != 0 then return (false, s!"{r.stdout}oracle {file}: FAILED at {opt} ({t.text})")
    return (t.runs > 0, s!"oracle {file}: bit-exact ({t.text})")
  let mut ok := true
  for r in runs do
    let (fine, said) ← IO.ofExcept r.get
    IO.println said
    ok := ok && fine
  return ok

/-! ## Peak -/

/-- Decimals, for people. -/
def shown (x : Float) (digits : Nat := 2) : String :=
  let k := (10 : Nat) ^ digits
  let n := (x * k.toFloat).round.toUInt64.toNat
  if digits = 0 then toString n
  else
    let frac := toString (n % k)
    s!"{n / k}.{String.ofList (List.replicate (digits - frac.length) '0')}{frac}"

/-- What LLVM's own table for this CPU says the mix costs, in cycles per `unroll`
    vectors, if `llvm-mca` is at hand (on the path, or named by WYVE_MCA). -/
def mcaCycles (dir : System.FilePath) (m : Mix) (arm : Bool) : IO (Option Float) := do
  let file := dir / "mix.s"
  -- in the measuring program these are C's operands; here, plain registers
  let plain := (m.asm m.unroll arm).map fun l =>
    ((l.replace "%[a]" (if arm then "x0" else "%rdi")).replace "%[b]" (if arm then "x1" else "%rsi")).replace "%%" "%"
  IO.FS.writeFile file ("\n".intercalate plain ++ "\n")
  try
    let r ← IO.Process.output
      { cmd := (← IO.getEnv "WYVE_MCA").getD "llvm-mca", args := #["-mcpu=native", file.toString] }
    if r.exitCode != 0 then return none
    return (r.stdout.splitOn "\n").findSome? fun l =>
      match l.splitOn "Block RThroughput:" with
      | [_, v] => match v.trimAscii.toString.splitOn "." with
        | [a, b] => do return Float.ofScientific ((← a.toNat?) * 10 ^ b.length + (← b.toNat?)) true b.length
        | _ => none
      | _ => none
  catch _ => return none

/-- Something to measure: a loop, or a product on the matrix unit. -/
inductive PeakRow
  /-- `n` elements per array -/
  | loop (kernel : Verified) (body : List Assign) (n : Nat)
  /-- `n` rows and columns -/
  | product (k : ProductFn) (n : Nat)

/-- For each kernel with one loop: the ceiling for its mix of instructions, and
    what it reaches, by itself with all data in the first-level cache. For each product: what
    the matrix unit can do. Gives back which `@peak` is missed. -/
def peak (dir : System.FilePath) (items : Prog) (ir : String) (sme : Bool) : IO (Bool × List Diag) := do
  let arch := (← tool (← clangPath) #["-dumpmachine"]).trimAscii.toString
  let arm := arch.startsWith "arm64" || arch.startsWith "aarch64"
  unless arm || arch.startsWith "x86_64" do throw <| .userError s!"peak knows arm64 and x86_64, not {arch}"
  let lanes := if arm then 4 else 8
  let mut rows : List PeakRow := []
  let mut missed : List Diag := []
  for (_, item) in items do
    match item with
    | .kernel vk =>
      let k := vk.1
      match k.body with
      | [.loop _ _ (.param _ _) body _] =>
        let arrays := (k.params.filter (·.ty.elem.isSome)).length
        let cap := (k.limits.map (·.2)).foldl min (16384 / max 1 arrays)
        let n := (k.peak.bind (·.size)).getD (cap / 64 * 64)
        if n > 0 then rows := rows ++ [.loop vk body n]
      | _ => IO.println s!"{k.symbol}: skipped, `peak` measures kernels that are one loop over a parameter"
    | .fn f =>
      if f.accel == some .product then
        if sme then
          if let some k := f.toProduct? then rows := rows ++ [.product k ((f.peak.bind (·.size)).getD 1000)]
        else if let some g := f.peak then
          missed := missed ++ [{ code := "WVN090", line := g.line, msg := s!"`{f.symbol}` is to reach {g.percent}% of the matrix unit's peak, and this machine has no such unit" }]
        else IO.println s!"{f.symbol}: skipped, there is no matrix unit here"
    | .sys _ => pure ()
  if rows.isEmpty then return (false, missed)
  let loops := rows.filterMap fun | .loop k b n => some (k, b, n) | _ => none
  let products := rows.filterMap fun | .product k n => some (k, n) | _ => none
  let probes : List (String × Mix) := if loops.isEmpty then [] else [("loads", { loads := 1 }), ("stores", { stores := 1 }), ("fp", { adds := 1 })]
  let all := probes ++ loops.map fun (k, b, _) => (k.1.symbol, mixOf b)
  let mixes := all.mapIdx fun i (_, m) => asmLoop s!"mix{i}" (m.asm m.unroll arm) arm
  -- floats that a call needs, each array apart from the next
  let room := rows.foldl (fun most r => max most <| match r with
    | .loop k _ n => (k.1.params.length + 1) * (n + 80) + 64
    | .product k n => (k.fn.params.length + 1) * (n * n + 80) + 64) (2 ^ 18)
  let given (params : List Param) (one : Nat) (count : Nat) := ", ".intercalate <| params.mapIdx fun i p => match p.ty with
    | .float => "1.0000001f" | .usize => s!"{count}"
    | .val .f32 => "1.0f" | .val _ => "1"
    | _ => s!"(void*)(arena + {(i + 1) * (one + 80)} + 64)"
  let calls := loops.map fun (k, _, n) => s!"{k.1.symbol}({given k.1.params n n})"
  let wholes := products.map fun (k, n) => s!"{k.fn.symbol}({given k.fn.params (n * n) n})"
  let src := peakSupport ++ (if products.isEmpty then "" else unitSupport) ++
    String.join (loops.map fun (k, _, _) => prototype (.kernel k)) ++ String.join (products.map fun (k, _) => prototype (.fn k.fn)) ++
    String.join mixes ++
    "int main(void) {\n  settle(); calibrate();\n  pa = aligned_alloc(16384, 16384); pb = aligned_alloc(16384, 16384);\n" ++
    s!"  float* arena = aligned_alloc(16384, {(room * 4 + 16383) / 16384 * 16384});\n  if (!pa || !pb || !arena) return 1;\n  for (int i = 0; i < 4096; i++) pa[i] = pb[i] = 1.0f;\n" ++
    s!"  for (long i = 0; i < {room}; i++) arena[i] = 1.0f + (float)(i % 7) * 0.01f;\n" ++
    String.join (all.mapIdx fun i _ => s!"  BEST(m{i}, mix{i}(r), r); printf(\"%.6f\\n\", m{i});\n") ++
    String.join (calls.mapIdx fun i c =>
      s!"  BEST(k{i}, for (uint64_t j = 0; j < r; j++) {c}, r); printf(\"%.6f\\n\", k{i});\n") ++
    (if products.isEmpty then "" else
      "  uint64_t w = unit_lanes();\n  BESTNS(u, unit(r), r); printf(\"%.6f\\n\", u / (64.0 * w * w));\n") ++
    String.join (wholes.mapIdx fun i c =>
      s!"  BESTNS(q{i}, for (uint64_t j = 0; j < r; j++) {c}, r); printf(\"%.6f\\n\", q{i});\n") ++ "  return 0;\n}\n"
  IO.FS.writeFile (dir / "p.c") src
  IO.FS.writeFile (dir / "k.ll") ir
  clang #["-O2", "-c", "-Wno-override-module", "-o", (dir / "k.o").toString, (dir / "k.ll").toString]
  clang (#["-O1", "-w", "-o", (dir / "p").toString, (dir / "p.c").toString, (dir / "k.o").toString, "-lm"] ++ if arm then #[] else #["-mavx2", "-mfma"])
  let ask : IO (List Float) := do
    let out ← tool (dir / "p").toString #[]
    let nums := (out.splitOn "\n").filterMap fun l =>
      match l.splitOn "." with
      | [a, b] => do return Float.ofScientific ((← a.toNat?) * 10 ^ b.length + (← b.toNat?)) true b.length
      | _ => none
    if nums.length != all.length + rows.length + (if products.isEmpty then 0 else 1) then
      throw <| .userError s!"unexpected output from the measuring program:\n{out}"
    return nums
  -- how much of its ceiling each row reaches: loops, then products
  let units := all.length + loops.length
  let reached (nums : List Float) : List Float :=
    (loops.mapIdx fun i (_, b, n) =>
      (n.toFloat / nums[all.length + i]!) / ((mixOf b).unroll.toFloat * lanes.toFloat / nums[probes.length + i]!)) ++
    products.mapIdx fun i (k, n) => (n * n * n).toFloat * nums[units]! / nums[units + 1 + i]! / (max 1 k.fn.threads).toFloat
  let goals : List (Option Goal × String) := loops.map (fun (k, _, _) => (k.1.peak, k.1.symbol)) ++ products.map fun (k, _) => (k.fn.peak, k.fn.symbol)
  let met (nums : List Float) := (goals.zip (reached nums)).all fun ((g, _), r) => g.all fun g => r * 100 ≥ g.percent.toFloat
  -- other work on the machine only ever makes a time longer: keep the shortest of a few
  let mut nums ← ask
  for _ in List.range 3 do
    if !met nums then nums := (nums.zip (← ask)).map fun (a, b) => if b < a then b else a
  -- vector instructions of the mix per cycle
  let rate (i : Nat) := let m := (all[i]!).2; m.unroll.toFloat * (m.loads + m.stores + m.fp).toFloat / nums[i]!
  if !loops.isEmpty then
    IO.println s!"{arch}, vectors of {lanes} floats, measured per cycle: {shown (rate 0)} loads, {shown (rate 1)} stores, {shown (rate 2)} float operations"
  let mut notes : List (List String) := []
  for ((vk, body, n), i) in loops.zipIdx do
    let m := mixOf body
    let lone (count : Nat) (k : Nat) := if count = 0 then 1e9 else rate k / count.toFloat * lanes.toFloat
    let limits := [("loads", lone m.loads 0), ("stores", lone m.stores 1), ("arithmetic", lone (m.adds + m.muls + m.fmas) 2)]
    let (what, least) := limits.foldl (fun a b => if b.2 < a.2 then b else a) limits.head!
    let ceiling := m.unroll.toFloat * lanes.toFloat / nums[probes.length + i]!
    let now := n.toFloat / nums[all.length + i]!
    IO.println s!"{vk.1.symbol}: {m.loads} loads, {m.stores} stores, {m.fp} float operations per vector"
    IO.println s!"  tightest single limit   {shown least} elements per cycle ({what})"
    IO.println s!"  ceiling for the mix     {shown ceiling} elements per cycle"
    match ← mcaCycles dir m arm with
    | some c => if c > 0 then
        IO.println s!"  LLVM's table expects    {shown (m.unroll.toFloat * lanes.toFloat / c)} elements per cycle"
    | none => pure ()
    IO.println s!"  now, {n} elements     {shown now} elements per cycle, {shown (now / ceiling * 100) 0}% of the ceiling"
    let arrays := (vk.1.params.filter (·.ty.elem.isSome)).length
    notes := notes ++ [[s!"{shown now} elements per cycle, where its {m.loads} loads, {m.stores} stores and {m.fp} float operations per vector allow {shown ceiling}"] ++
      (if vk.1.vectorize.isNone then ["nothing makes sure that LLVM vectorizes it: see @vectorize(require)"] else []) ++
      (if n * arrays > 32768 then [s!"{n} elements in each of {arrays} arrays do not fit the first-level cache, for which the ceiling is"] else [])]
  for ((k, n), i) in products.zipIdx do
    let most := 2 / nums[units]! * k.fn.threads.toFloat
    let now := 2 * (n * n * n).toFloat / nums[units + 1 + i]!
    let who := if k.fn.threads > 1 then s!", with {k.fn.threads} threads" else ""
    IO.println s!"{k.fn.symbol}: a product of {n} by {n} on the matrix unit{who}"
    IO.println s!"  ceiling                 {shown most 0} GFLOPS{if k.fn.threads > 1 then ", if there is a unit for each thread" else ""}"
    IO.println s!"  now                     {shown now 0} GFLOPS, {shown (now / most * 100) 0}% of the ceiling"
    notes := notes ++ [[s!"{shown now 0} GFLOPS, where the unit's multiply-add instruction alone allows {shown most 0}"] ++
      (if n < 256 then ["a small product spends much of its time on copies"] else []) ++
      (if k.fn.threads > 1 then ["the ceiling takes for granted that the machine has a matrix unit for each thread"] else [])]
  for (((g, name), r), why) in (goals.zip (reached nums)).zip notes do
    if let some g := g then
      if r * 100 < g.percent.toFloat then
        missed := missed ++ [{ code := "WVN090", line := g.line, notes := why
                               msg := s!"`{name}` reaches {shown (r * 100) 1}% of the ceiling on this machine, and @peak asks for {g.percent}%" }]
  return (true, missed)

/-- `@peak` is only looked at by `wyvec peak`. Say so wherever it could be taken for granted. -/
def unmeasured (items : Prog) : List String := items.filterMap fun (_, d) => match d with
  | .kernel k => k.1.peak.map fun _ => k.1.symbol
  | .fn f => f.peak.map fun _ => f.symbol
  | .sys _ => none

/-! ## Evidence -/

def sha256 (f : System.FilePath) : IO String := do
  let out ← try tool "sha256sum" #[f.toString] catch _ => tool "shasum" #["-a", "256", f.toString]
  -- GNU prefixes a backslash when it has to escape the file name.
  let h := ((out.dropWhile (· == '\\')).takeWhile (· != ' ')).toString
  if h.length != 64 then throw <| .userError "could not read a SHA-256" else return h

structure Claim where
  claim : String
  /-- `proven` in Lean for all inputs; `checked` as it runs, with a trap; `tested` on this very object file;
      `validated`: this very object file was compared with the IR by outside checkers, within the limits the claim names;
      `assumed` of the caller; `open`: nobody has shown it. -/
  status : String
  by_ : String

/-- What is known about a kernel from its source alone. Theorem names are
    checked by the compiler, so this list cannot cite one that is gone. -/
def goalClaim (g : Option Goal) : List Claim :=
  g.toList.map fun g => ⟨s!"it reaches {g.percent}% of what the machine can do", "open", "@peak: `wyvec peak` measures it, on the machine it runs on"⟩

def sourceClaims (k : Wyve.Kernel) : List Claim :=
  let touched := ((k.assigns.flatMap Assign.touches).map (·.1)).eraseDups
  let thm (n : Lean.Name) := n.toString
  let list := ", ".intercalate
  let written := (k.assigns.map (·.arr)).eraseDups
  -- Only what `restrict` promises. Without it, overlap is allowed and has a defined result.
  let pairs := written.flatMap fun w => (touched.filter fun q => q != w &&
    (k.isNoalias w || k.isNoalias q) && !(written.contains q && q < w)).map fun q => s!"`{w}` and `{q}` do not overlap"
  goalClaim k.peak ++ (match k.effect with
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
  k.aligns.map (fun (x, n) => ⟨s!"`{x}` begins at a multiple of {n} bytes", "checked", "traps at run time"⟩) ++
  k.body.filterMap (fun
    | .loop iv lo hi _ line => some <| match k.maxIters lo hi with
      | some c => ⟨s!"the loop over `{iv}` at {lineText line} runs at most {c} times", "proven", thm ``Wyve.loop_limited⟩
      | none => ⟨s!"a ceiling on the loop over `{iv}` at {lineText line}", "open", "no @limit contract"⟩
    | _ => none) ++
  (if k.vectorize.isSome then
    [⟨"vectorizing at any width leaves every result bit unchanged", "proven", thm ``Wyve.verified_vectorize_exact⟩] else []) ++
  [⟨"the lowered control-flow graph halts, without undefined arithmetic, in the memory the source specifies",
      "proven", thm ``Wyve.lowerKernel_correct⟩] ++
  (k.params.filter fun p => p.ty == .usize && !(k.limits.lookup p.name).any (· < 2 ^ 62)).map (fun p => ⟨s!"`{p.name}` is below 2^62", "assumed", "caller"⟩)

def kernels (p : Prog) : List Verified :=
  p.filterMap fun d => match d.2 with | .kernel k => some k | .fn _ | .sys _ => none

def fnClaims (f : Fn) (sme poolless : Bool) : List Claim :=
  let code := (lowerFn f).flatMap (·.code)
  let arith := (code.filter (· matches .bin .i32 .. | .bin .i64 .. | .bin .u64 ..)).length
  let index := (code.filter (· matches .load .. | .store ..)).length
  let list := ", ".intercalate
  let thm (n : Lean.Name) := n.toString
  [⟨"the lowered blocks return, trap or run on exactly when the source does, with the same result", "proven", thm ``Wyve.best_correct⟩,
   ⟨"no access leaves live memory, whatever the arguments", "proven", thm ``Wyve.program_safe⟩] ++
  (if f.accel = some .scan ∨ f.accel = some .near ∨ f.accel = some .order then
    [⟨"many bytes at a time, it reads only live memory and returns what the loop would", "proven", thm ``Wyve.scan_correct⟩,
     ⟨"the vectors' IR spells the stages proven", "open", "trusted: Wyve.EmitScan"⟩]
   else if f.accel.isNone then [] else if !sme && f.accel == some .product then
     [⟨"on vectors of four, matrices of any size give the memory the loops would", "proven", thm ``Wyve.product_correct⟩,
      ⟨"the vectors' IR spells the program proven", "open", "trusted: Wyve.EmitVec"⟩]
   else if !sme then [⟨"runs as ordinary loops: built for a machine without a matrix unit", "checked", "WYVE_SME, or this machine"⟩] else
    [⟨if f.accel = some .product then "on the matrix unit, matrices of any size give the memory the loops would" else "on the matrix unit, a block that fits it leaves the memory the loops would", "proven", thm (if f.accel = some .outer then ``Wyve.outer_correct else if f.accel = some .product then ``Wyve.product_correct else ``Wyve.transpose_correct)⟩,
     ⟨"the matrix unit's IR spells the program proven", "open", "trusted: Wyve.EmitSme"⟩] ++
     (if f.threads < 2 then [] else
       [⟨s!"done in {f.threads} shares of the rows, one after the other in any order, it gives the same", "proven", thm ``Wyve.product_parts⟩,
        ⟨"threads that write apart from what the others touch do at once what they would do one after the other", "open", "trusted: Wyve.Team, the memory model"⟩])) ++
  goalClaim f.peak ++ (if f.bufs.isEmpty then [] else
    [⟨s!"its buffers ({list (f.bufs.map (·.name))}) are never used after it returns", "proven", thm ``Wyve.program_safe⟩,
     if poolless then ⟨"its buffers are freed on return", "proven", thm ``Wyve.program_frees⟩
     else ⟨"its buffers are freed on return", "open", "proven only for programs without pools and string constants"⟩,
     ⟨"there is memory for its buffers", "checked", "traps at run time"⟩]) ++
  (if f.body.binds.isEmpty then [] else
    [⟨"no array or string is used after the pool it lives in closes", "proven", thm ``Wyve.program_safe⟩,
     ⟨"a pool that closes ends everything allocated since it was opened", "proven", thm ``Wyve.pool_frees⟩,
     ⟨"the memory behind pools behaves as the model says", "open", "trusted: poolRuntime in Wyve.EmitFn"⟩]) ++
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
     ⟨"no two pointers passed on break a callee's `restrict`", "open", "checked by the compiler, not proven"⟩,
     ⟨"the stack is deep enough for every call", "open", "not shown"⟩]) ++
  (if f.symbol == s!"{programName}_main" then [⟨"what it printed before a trap, or in a run without end", "open", "the theorems speak of runs that return"⟩] else []) ++
  if f.body.loops || !f.body.calls.isEmpty then [⟨"it always ends", "open", "not shown"⟩] else []

/-- What `experiment/tv/tv.py` found out about this very object and IR, by kernel, if its
    `validation.json` is there. One about other files says nothing about these. -/
def validation (out : System.FilePath) (ir obj : String) : IO (String → List Claim) := do
  let f := out / "validation.json"
  if !(← f.pathExists) then return fun _ => []
  let text ← IO.FS.readFile f
  let read : Except String (String × String × Json) := do
    let j ← Json.parse text
    let hash (part : String) := do (← (← j.field? part).field? "sha256").str?
    return (← hash "ir", ← hash "object", ← j.field? "kernels")
  match read with
  | .error e => throw <| .userError s!"cannot read {f}: {e}"
  | .ok (ir', obj', ks) =>
    if ir' != ir || obj' != obj then
      IO.eprintln s!"{f} is about other files, and is left out"
      return fun _ => []
    return fun symbol =>
      let lengths (v : String) : List String := (do
        let o ← (← (ks.field? symbol).toOption).field? "obj" |>.toOption
        let .arr ns := ← (o.field? v).toOption | none
        return ns.map fun (x : Json) => x.pretty).getD []
      let claim (v status says : String) : List Claim := match lengths v with
        | [] => []
        | ns => [⟨s!"for lengths {", ".intercalate ns}, {says}", status, "Alive2 and arm-tv: validation.json"⟩]
      claim "correct" "validated" "kernels.o loads, combines and stores the values the IR says, whatever the arrays hold; rounding is not covered, and `restrict` is assumed" ++
      claim "refused" "failed" "kernels.o was found to differ from the IR" ++
      claim "undecided" "open" "the checkers did not decide whether kernels.o does what the IR says"

/-- Build the deliverables into `out` and record what is known about them. -/
def evidence (file : String) (fs : Files) (out : System.FilePath) (p : Prog) (ir : String) : IO Bool := do
  let ks := kernels p
  let files := fs.files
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
       ⟨"LLVM preserves the IR's meaning on every input", "open", "not shown; `validated` claims, if any, are for some lengths only"⟩]
    let shared := if ks.any (·.1.vectorize.isSome) then
        ⟨"LLVM vectorized each required loop as asked", tested honored, "LLVM optimization record"⟩ :: shared
      else shared
    let json (cs : List Claim) := Json.arr (cs.map fun c =>
      .obj [("claim", c.claim), ("status", c.status), ("by", c.by_)])
    let hashed (f : System.FilePath) (name : String) : IO Json :=
      return .obj [("file", name), ("sha256", ← sha256 f)]
    let poolless := p.all fun d => match d.2 with | .fn f => f.body.binds.isEmpty | _ => true
    let validated ← validation out (← sha256 (out / "kernels.ll")) (← sha256 (out / "kernels.o"))
    let sme := (ir.splitOn "@llvm.aarch64.sme.mopa").length > 1
    let claims : Def → List Claim
      | .sys .print => [⟨"the bytes it is given reach standard output, once each and in order", "open", "trusted: Wyve.EmitFn and the system's `write`"⟩]
      | .sys op => [⟨s!"`{op.home.2}` asks the system for what it says, and hands on the answer", "open", "trusted: Wyve.EmitFn and the system; the theorems hold for any answer"⟩]
      | .kernel k => sourceClaims k.1 ++ validated k.1.symbol | .fn f => fnClaims f sme poolless
    let each := p.map fun d => (d, claims d.2)
    let all := shared ++ each.flatMap (·.2)
    let count st := (all.filter (·.status == st)).length
    let doc := Json.obj [
      ("source", ← hashed file file), ("ir", ← hashed (out / "kernels.ll") "kernels.ll"),
      ("object", ← hashed (out / "kernels.o") "kernels.o"),
      ("wyvec", ← hashed (← IO.appPath) "wyvec"), ("lean", Lean.versionString),
      ("clang", (((← tool (← clangPath) #["--version"]).splitOn "\n").take 2 |> "; ".intercalate)),
      ("imports", Json.arr (← (files.drop 1).mapM fun f => hashed f.shown f.shown.toString).toList),
      ("module", json shared),
      ("kernels", Json.arr (each.map fun ((symbol, i), claimed) =>
        let (kind, line, air) := match i with
          | .kernel k => ("kernel", k.1.line, k.1.airborne)
          | .fn f => ("function", f.line, false)
          | .sys _ => ("system", 1, false)
        Json.obj [("symbol", symbol), ("kind", kind), ("file", (files[line / fileLines]?.map (·.shown.toString)).getD file), ("line", line % fileLines), ("airborne", air),
          ("claims", json claimed)])),
      ("totals", Json.obj (["proven", "checked", "tested", "validated", "assumed", "open", "failed"].map fun st => (st, (count st : Json))))]
    IO.FS.writeFile (out / "evidence.json") (fs.fill doc.pretty ++ "\n")
    IO.println s!"{out / "evidence.json"}: {count "proven"} proven, {count "checked"} checked at run time, {count "tested"} tested, {count "validated"} validated, {count "assumed"} assumed of the caller, {count "open"} open, {count "failed"} failed"
    return count "failed" == 0

/-- Has this machine a matrix unit? `WYVE_SME=0` or `1` overrides the answer. -/
def hasSme : IO Bool := do
  if let some v ← IO.getEnv "WYVE_SME" then return v == "1"
  if System.Platform.isOSX then
    let r ← IO.Process.output { cmd := "sysctl", args := #["-n", "hw.optional.arm.FEAT_SME2"] }
    return r.stdout.trimAscii.toString == "1"
  let info : System.FilePath := "/proc/cpuinfo"
  if ← info.pathExists then
    return (← IO.FS.lines info).any fun l => l.startsWith "Features" && (l.splitOn " ").contains "sme2"
  return false

/-- Where compiled pieces are kept: `WYVE_CACHE`, which may be empty for nowhere, or the
    user's cache directory. -/
def cacheDir : IO (Option System.FilePath) := do
  if let some d ← IO.getEnv "WYVE_CACHE" then return if d.isEmpty then none else some d
  if let some d ← IO.getEnv "XDG_CACHE_HOME" then
    if !d.isEmpty then return some (System.FilePath.mk d / "wyve")
  return (← IO.getEnv "HOME").map fun h => System.FilePath.mk h / ".cache" / "wyve"

/-- Forget pieces made more than a week ago, once there are many. -/
def sweep (dir : System.FilePath) : IO Unit := do
  let all ← dir.readDir
  if all.size < 4000 then return
  let now ← IO.FS.withTempFile fun _ f => return (← f.metadata).modified.sec
  for e in all do
    -- another `wyvec` may have been here first
    try
      if (← e.path.metadata).modified.sec + 7 * 86400 < now then IO.FS.removeFile e.path
    catch _ => pure ()

/-- How hard clang works on programs and libraries. `-O3` copies the ways through a loop's branches
    and puts more calls in place, but it also writes out all rounds of a loop of up to twenty, such as
    one that makes digits, which is slower: the limit for that is the one of `-O2`. Only scans carry
    LLVM's hint to be put in place, and they are to be: a call costs as much as comparing 32 bytes. -/
def level : Array String := #["-O3", "-mllvm", "-unroll-threshold=150", "-mllvm", "-inlinehint-threshold=700"]

/-- Compile `ir` to `obj`, or take what an earlier run made of the very same text with the
    same compiler and flags. The name of the kept file is only a hash, so the text is
    kept with it and compared. True if it had to be compiled. -/
def compilePiece (cache : Option System.FilePath) (how : String) (flags : Array String) (ir : String)
    (obj : System.FilePath) : IO Bool := do
  let ll := obj.withExtension "ll"
  let make : IO Unit := do
    IO.FS.writeFile ll ir
    clang (level ++ #["-Wno-override-module"] ++ flags ++ #["-c", "-o", obj.toString, ll.toString])
  let some dir := cache | make; return true
  let text := s!"; {how}\n{ir}"
  let kept := dir / s!"{String.ofList (Nat.toDigits 16 text.hash.toNat)}-{text.length}"
  let (keptText, keptObj) := (kept.addExtension "ll", kept.addExtension "o")
  try
    if (← IO.FS.readFile keptText) == text then
      IO.FS.writeBinFile obj (← IO.FS.readBinFile keptObj)
      return false
  catch _ => pure ()
  make
  -- each file appears whole or not at all, the text last; a cache that cannot be written is no error
  try
    let mine := s!"{← IO.Process.getPID}-{obj.fileName.getD ""}"
    for (file, bytes) in [(keptObj, ← IO.FS.readBinFile obj), (keptText, text.toUTF8)] do
      let tmp := dir / s!"{mine}.tmp"
      IO.FS.writeBinFile tmp bytes
      IO.FS.rename tmp file
  catch _ => pure ()
  return true

/-- clang takes the name of the processor by `-mcpu`, but on x86 by `-march`. -/
def cpuFlag (cpu : String) : String :=
  let target := System.Platform.target
  if target.startsWith "x86_64" || target.startsWith "i686" then s!"-march={cpu}" else s!"-mcpu={cpu}"

/-- How many compilers run at the same time. -/
def workers : Nat := 8

def targetFlags (main : Bool) : IO (Array String) := do
  let flags := match ← IO.getEnv "WYVE_CPU" with | some c => if c.isEmpty then #[] else #[cpuFlag c] | none => #[]
  -- on Linux a shared library has to be made of code that can lie anywhere
  return if main || System.Platform.isOSX then flags else flags.push "-fPIC"

def parts (prog : VerifiedProg) (main : Bool) (many : Nat := 1) : IO (Array Part) := do
  let total := (prog.1.map (·.2.weight)).sum
  -- a smaller number is for tests: with 1, every function is a piece
  let full := ((← IO.getEnv "WYVE_PIECE").bind String.toNat?).getD (max 1500 (total / 64))
  return (pieces prog full main many).toArray

/-- The words of a command as `clang -###` prints them, each in quotes. -/
def quoted : List Char → Option (List String)
  | [] => some []
  | ' ' :: cs => quoted cs
  | '"' :: cs => word [] cs
  | _ => none
where
  word (seen : List Char) : List Char → Option (List String)
    | '"' :: cs => (quoted cs).map (String.ofList seen.reverse :: ·)
    | '\\' :: c :: cs => word (c :: seen) cs
    | c :: cs => word (c :: seen) cs
    | [] => none

/-- To link, clang only works out how to call the linker. That does not depend on what is linked, so it is
    asked while the source is still being checked, with the file `here.o` in the place of all others. -/
structure Linker where
  place : String
  words : Task (Except IO.Error (Option (List String)))

/-- What stands around the files for the linker. -/
def around (main : Bool) (out : System.FilePath) : Array String × Array String :=
  if main then (#["-o", out.toString], #["-lm"])
  else if out.extension == some "o" then (#["-r", "-nostdlib", "-o", out.toString], #[])
  else (#["-shared", "-o", out.toString], #["-lm"])

def Linker.ask (dir out : System.FilePath) (main : Bool) : IO Linker := do
  let place := (dir / "here.o").toString
  IO.FS.writeFile place ""
  let (before, after) := around main out
  let words ← IO.asTask (prio := .dedicated) do
    let (cmd, env) ← clangCommand
    let r ← IO.Process.output { cmd, args := #["-###"] ++ before ++ #[place] ++ after, env }
    -- one command, or it is not as simple as that
    let [line] := (r.stderr.splitOn "\n").filter (·.startsWith " \"") | return none
    let some words := quoted line.toList | return none
    return if r.exitCode == 0 && words.count place == 1 then some words else none
  return { place, words }

/-- Link `objs`. If the linker cannot be called as clang said, or finds something wrong, clang does it, and
    has the say. -/
def linked (linker : Option Linker) (main : Bool) (out : System.FilePath) (objs : Array String) : IO Unit := do
  if let some l := linker then
    -- by itself, a single piece is still IR
    if objs.all (·.endsWith ".o") then
      if let .ok (some (cmd :: args)) := l.words.get then
        let done ← try
            let r ← IO.Process.output { cmd, args := (args.flatMap fun a => if a == l.place then objs.toList else [a]).toArray }
            pure (r.exitCode == 0 && r.stderr.isEmpty)
          catch _ => pure false
        if done then return
  let (before, after) := around main out
  clang (before ++ objs ++ after)

/-- What was started before the source was checked. -/
structure Waiting where
  clangs : Array Early := #[]
  linker : Option Linker := none

/-- Start clang early for a program at `out`, or a library. An object file is not made in this way: when
    clang fails there, it may take away the one that was there before. -/
def early (dir out : System.FilePath) (main : Bool) (many : Nat) : IO Waiting := do
  let before := level ++ #["-Wno-override-module"] ++ (← targetFlags main)
  if many > 1 then
    let clangs ← (Array.range many).mapM fun k => Early.start (before ++ #["-c", "-o", (dir / s!"{k}.o").toString]) #[]
    return { clangs, linker := some (← Linker.ask dir out main) }
  if !main && out.extension == some "o" then return {}
  return { clangs := #[← Early.start (before ++ (if main then #[] else #["-shared"]) ++ #["-o", out.toString]) #["-lm"]] }

/-- If there are enough clangs that wait, they get the pieces, and the others are told that there is nothing. -/
def Early.takes (es : Array Early) (file : String) (todo : Array Part) : IO Bool := do
  if es.isEmpty then return false
  if es.size < todo.size then
    for e in es do e.cancel
    return false
  let sme ← hasSme
  let running ← es.mapIdxM fun k e => IO.asTask (prio := .dedicated) do
    match todo[k]? with | some q => e.finish (emitPart file q sme) | none => e.cancel
  for t in running do IO.ofExcept t.get
  return true

/-- Compile the module in pieces, some at a time, to files in `dir` for the linker, with
    the flags it needs for them. A single piece is left to it as IR: there is nothing to
    gain from others, and one run of clang is saved. -/
def objects (dir : System.FilePath) (file : String) (todo : Array Part) (main : Bool) : IO (Array String) := do
  let flags ← targetFlags main
  let sme ← hasSme
  if let #[q] := todo then
    let ll := dir / "0.ll"
    IO.FS.writeFile ll (emitPart file q sme)
    return level ++ #["-Wno-override-module"] ++ flags ++ #[ll.toString]
  let version ← IO.asTask (prio := .dedicated) (tool (← clangPath) #["--version"])
  let cache ← cacheDir
  if let some d := cache then
    try IO.FS.createDirAll d catch _ => pure ()
  let next ← IO.mkRef 0
  let made ← IO.mkRef false
  let work : IO Unit := do
    let how := s!"{← IO.ofExcept version.get} {level} {flags}"
    repeat
      let k ← next.modifyGet fun k => (k, k + 1)
      let some q := todo[k]? | break
      if ← compilePiece cache how flags (emitPart file q sme) (dir / s!"{k}.o") then made.set true
  let running ← (List.range (min workers todo.size)).mapM fun _ => IO.asTask (prio := .dedicated) work
  for t in running do IO.ofExcept t.get
  if ← made.get then
    if let some d := cache then sweep d
  return (Array.range todo.size).map fun k => (dir / s!"{k}.o").toString

/-- The files to link. `none`: the clang that waited has done that too. -/
def compiled (dir : System.FilePath) (file : String) (prog : VerifiedProg) (main : Bool) (waiting : Array Early) : IO (Option (Array String)) := do
  let todo ← parts prog main waiting.size
  if ← Early.takes waiting file todo then
    return if waiting.size == 1 then none else some ((Array.range todo.size).map fun k => (dir / s!"{k}.o").toString)
  return some (← objects dir file todo main)

/-- Make a program of the module at `exe`. -/
def link (dir exe : System.FilePath) (file : String) (prog : VerifiedProg) (waiting : Waiting := {}) : IO Unit := do
  let some objs ← compiled dir file prog true waiting.clangs | return
  linked waiting.linker true exe objs

/-- Make a library: an object file if the name ends in `.o`, else a shared one. -/
def library (dir out : System.FilePath) (file : String) (prog : VerifiedProg) (waiting : Waiting := {}) : IO Unit := do
  let some objs ← compiled dir file prog false waiting.clangs | return
  if out.extension == some "o" && objs.back?.any (·.endsWith ".ll") then
    clang (objs ++ #["-c", "-o", out.toString])
    return
  linked waiting.linker false out objs

/-- `path` as seen from the folder `base`; both are absolute, without links. -/
def pathFrom (base path : System.FilePath) : String :=
  let rec go : List String → List String → List String
    | a :: as, b :: bs => if a == b then go as bs else (a :: as).map (fun _ => "..") ++ b :: bs
    | as, bs => as.map (fun _ => "..") ++ bs
  "/".intercalate (go base.components path.components)

/-- Make `out`, an Xcode project, and beside it a folder with a Swift file if the program needs one. -/
def xcode (out : System.FilePath) (files : Files) (items declared : Prog) : IO Unit := do
  let some name := out.fileStem | throw <| .userError s!"`{out}` is not a name for a project"
  if out.extension != some "xcodeproj" then throw <| .userError s!"the name of an Xcode project ends in `.xcodeproj`, unlike `{out}`"
  if ← out.pathExists then
    throw <| .userError s!"`{out}` is there already, perhaps with changes of yours. Remove it first to have it made again"
  IO.FS.createDirAll out
  let folder ← IO.FS.realPath (match out.parent with | some p => if p.toString.isEmpty then "." else p | none => ".")
  let fromHere := (files.files.toList.filter (·.shown.fileName != some manifest)).map (pathFrom folder ·.real)
  let program := (items.lookup s!"{programName}_main").isSome
  let swift := s!"{name}/main.swift"
  unless program do
    IO.FS.createDirAll (folder / name)
    unless ← (folder / swift).pathExists do IO.FS.writeFile (folder / swift) (swiftSample declared.seenFromC)
  let wyvec ← IO.FS.realPath (← IO.appPath)
  let swift := if program then none else some swift
  let project : XcodeProject := { name, wyvec := wyvec.toString, sources := fromHere, swift }
  for (path, text) in project.files do
    let f := out / path
    if let some d := f.parent then IO.FS.createDirAll d
    IO.FS.writeFile f text
  IO.println s!"{out}: open it, and press ⌘R to run"

/-! ## Why, and what changed -/

/-- A check, or the same one in several copies of a loop. -/
structure Fate where
  line : Nat
  what : String
  copies : Nat
  /-- how many of them LLVM left in -/
  left : Nat

structure Report where
  name : String
  kind : String
  proven : Bool := false
  fates : List Fate
  /-- how many loops LLVM made work on vectors -/
  vectors : Nat
  /-- what the caller has to see to -/
  promises : List String
  /-- its checks are only those of the plain loops, for when the fast way is not taken -/
  aside : Bool := false
  /-- what the source asks the compiler to hold it to -/
  demands : List String := []

def Report.stays (r : Report) : List Fate := r.fates.filter (·.left > 0)

def promisesOf (params : List Param) (bounds : Lengths) (limits : List (String × Nat)) : List String :=
  (params.filter (·.noalias)).map (fun p => s!"`{p.name}` overlaps no other array") ++
  bounds.map (fun (x, n) => s!"`{x}` holds `{n.replace "*" " * "}` elements") ++ limits.map fun (n, m) => s!"`{n}` is at most {m}"

/-- For every function and kernel of the module's own: its checks, and which of them LLVM took out. -/
def reports (dir : System.FilePath) (m : Module) (file : String) (sme : Bool) : IO (List Report) := do
  let some' {α} (e : E α) : IO α := match e with
    | .ok p => return p
    | .error ds => throw <| .userError s!"`why` could not mark this program (a bug in wyvec): {"; ".intercalate (ds.map (·.msg))}"
  let prog ← some' (elabModule m)
  let told ← some' (elabProg m true)
  -- the passes after the first keep marks as they are
  let all : Prog := Prog.rounds (told.map fun d => (d.1, d.2.optMarked))
  let part (own : Prog) : Part := { own, prints := prog.1.prints }
  if emitPart file (part (all.map fun d => (d.1, d.2.unmarked))) sme != emit file prog sme then
    throw <| .userError "the marked program is not the one that is compiled, so `why` cannot speak of it (a bug in wyvec)"
  let (text, checks) := separate (emitPart file (part all) sme)
  let (input, output) := (dir / "why.ll", dir / "why.opt.ll")
  IO.FS.writeFile input text
  clang #["-O2", "-S", "-emit-llvm", "-Wno-override-module", "-o", output.toString, input.toString]
  let kept := survivors (← IO.FS.readFile output)
  return prog.1.filterMap fun (symbol, d) =>
    if preludeNames.contains d.iface || symbol.contains '$' then none else
    let (left, vectors) := (kept[symbol]?).getD ({}, 0)
    let mine := checks.filter fun c => c.symbol == symbol && c.line != nowhere
    let keys := (mine.map fun c => (c.line, c.what)).eraseDups
    let fates := keys.map fun (line, what) =>
      let same := mine.filter fun c => c.line == line && c.what == what
      let ids := (same.map (·.id)).eraseDups
      { line := line.toNat?.getD 0, what, copies := ids.length, left := (ids.filter left.contains).length : Fate }
    let shown (iface selector : String) : String := if iface == programName then "int main(void)" else s!"{if symbol == symbolOf iface true selector then "-" else "+"}[{if iface == addedToStrings then "String" else iface} {selector}]"
    match d with
    | .kernel k => some { name := shown k.1.iface k.1.selector, kind := "kernel", proven := true, fates := [], vectors
                          demands := (if k.1.vectorize.isSome then ["@vectorize"] else []) ++ (if k.1.airborne then ["@profile(airborne)"] else []) ++
                            (if k.1.effect.isSome then ["@effect"] else []) ++ if k.1.peak.isSome then ["@peak"] else []
                          promises := promisesOf k.1.params k.1.bounds k.1.limits }
    | .fn f => some { name := shown f.iface f.selector, aside := f.accel.isSome, fates
                      demands := (if f.effect.isSome then ["@effect"] else []) ++ if f.peak.isSome then ["@peak"] else []
                      vectors, promises := promisesOf f.params f.bounds []
                      kind := match f.accel with
                        | some .scan | some .near | some .order => "function, by vectors"
                        | some _ => if sme then "function, on the matrix unit" else "function"
                        | none => "function" }
    | .sys _ => none

def Fate.said (f : Fate) : String :=
  (if f.line = 0 then "" else s!"{lineText f.line}: ") ++ f.what ++
    if f.left > 0 && f.left < f.copies then s!" (in {f.left} of {f.copies} copies of the loop)" else ""

def plural (n : Nat) (one : String) : String := if n == 1 then s!"1 {one}" else s!"{n} {one}s"

def why (dir : System.FilePath) (m : Module) (files : Files) (file : String) (sme : Bool) (only : Option String) : IO UInt32 := do
  let all ← reports dir m file sme
  let some' := all.filter fun r => only.all fun o => (r.name.splitOn o).length > 1
  if some'.isEmpty then
    IO.eprintln s!"wyvec: nothing here is called `{only.getD ""}`; there is {", ".intercalate (all.map (·.name))}"
    return 1
  for r in some' do
    let (stays, gone) := r.fates.partition (·.left > 0)
    let loops := if r.vectors = 0 then "" else s!"; {plural r.vectors "loop"} on vectors"
    if r.proven then IO.println s!"{r.name}: a kernel. Nothing is checked as it runs: every access is proven, or refused{loops}"
    else IO.println s!"{r.name}: a {r.kind}. {plural r.fates.length "check"} written, {gone.length} shown to be idle and gone, {stays.length} left{loops}"
    for a in m.asking do
      if r.name.endsWith s!" {a.2.1.selector}]" then for q in a.2.2 do
        IO.println (files.fill (asWritten s!"  {lineText q.line}: {q.shown}: {if q.holds m.here then "taken" else "not taken"} here; {if q.tested then "that it does the same is tested by `wyvec oracle`, and not proven" else "it does the same"}"))
    if r.aside then IO.println "  the checks are those of the plain loops, which run only when the call does not fit the fast way"
    if !r.aside || only.isSome then for f in stays do IO.println (files.fill (asWritten s!"  stays  {f.said}"))
    -- all of them only when asked for one function
    if only.isSome then for f in gone do IO.println (files.fill (asWritten s!"  gone   {f.said}"))
    for p in r.promises do IO.println s!"  the caller sees to it that {p}"
  return 0

/-- What got worse, and what got better, from one version to the other. -/
def compared (old new : List Report) : List String × List String := Id.run do
  let mut worse := []
  let mut better := []
  for n in new do
    let some o := old.find? (·.name == n.name)
      | continue
    if o.proven && !n.proven then worse := worse ++ [s!"{n.name}: was a kernel, with everything proven, and is a function that checks as it runs"]
    if !o.proven && n.proven then better := better ++ [s!"{n.name}: is a kernel now, with everything proven"]
    if o.kind != n.kind && o.proven == n.proven then
      if n.kind == "function" then worse := worse ++ [s!"{n.name}: was a {o.kind}, and is a plain function"]
      else better := better ++ [s!"{n.name}: is a {n.kind} now"]
    -- a line moves with every edit: a check is known by what it says, and how often
    let whats := ((o.stays ++ n.stays).map (·.what)).eraseDups
    for w in whats do
      let (a, b) := (o.stays.filter (·.what == w), n.stays.filter (·.what == w))
      if b.length > a.length then
        let before := (o.fates.filter fun f => f.what == w && f.left = 0).length
        let how := if before > 0 && a.isEmpty then "was gone, and stays now" else "is new, and stays"
        worse := worse ++ [s!"{n.name}: a check {how}: {", ".intercalate (b.map (·.said))}"]
      else if b.length < a.length then
        better := better ++ [s!"{n.name}: {plural (a.length - b.length) "check"} less: {w}"]
    if n.vectors < o.vectors then worse := worse ++ [s!"{n.name}: {plural o.vectors "loop"} ran on vectors, and now {n.vectors}"]
    if n.vectors > o.vectors then better := better ++ [s!"{n.name}: {plural n.vectors "loop"} on vectors, up from {o.vectors}"]
    for d in o.demands do
      if !n.demands.contains d then worse := worse ++ [s!"{n.name}: no longer asks for {d}, so nothing holds it to that"]
    for d in n.demands do
      if !o.demands.contains d then better := better ++ [s!"{n.name}: is held to {d} now"]
    for p in n.promises do
      if !o.promises.contains p then worse := worse ++ [s!"{n.name}: the caller has to see to one thing more, that {p}"]
    for p in o.promises do
      if !n.promises.contains p then better := better ++ [s!"{n.name}: the caller no longer has to see to it that {p}"]
  return (worse, better)

/-- All Wyve files of a commit, in a folder of their own. Nothing of the repository is run. -/
def filesAt (dir root : System.FilePath) (commit : String) : IO Unit := do
  let names := ((← tool "git" #["-C", root.toString, "ls-tree", "-r", "-z", "--name-only", "--end-of-options", commit]).splitOn "\x00").filter fun n =>
    n.endsWith ".wyv" || n.endsWith "Package.lock"
  for n in names do
    let to := dir / n
    if let some p := to.parent then IO.FS.createDirAll p
    IO.FS.writeFile to (← tool "git" #["-C", root.toString, "show", s!"{commit}:{n}"])

/-- With what the CPU has that is compiled for, if `@available` asks. -/
def onThisCpu (m : Except Diag Module) : IO (Except Diag Module) := do
  match m with
  | .ok m =>
    if m.asking.isEmpty then return .ok m
    let here ← cpuPresent
    return .ok { m with here }
  | e => return e

/-- Fails with 1 if something got worse, and with 2 if the two cannot be compared. -/
def diff (dir : System.FilePath) (sme : Bool) (first second : System.FilePath) (firstName : String) : IO UInt32 := do
  let read (tag : String) (f : System.FilePath) : IO (Option (Files × List Report)) := do
    let (files, wrong) ← load f
    let m ← onThisCpu (match wrong with | some d => .error d | none => files.join)
    match (m.mapError ([·])).bind fun m => (elabModule m).map fun _ => m with
    | .error ds =>
      for d in ds do IO.eprint (d.renderIn files f.toString)
      return none
    | .ok m =>
      let at_ := dir / tag
      IO.FS.createDirAll at_
      return some (files, ← reports at_ m f.toString sme)
  let some (files, new) ← read "b" second | return 2
  let some (_, old) ← read "a" first
    | do IO.eprintln s!"wyvec: {firstName} does not compile, so there is nothing to compare with"
         return 2
  let (worse, better) := compared old new
  for b in better do IO.println (files.fill (asWritten s!"better  {b}"))
  for w in worse do IO.println (files.fill (asWritten s!"WORSE   {w}"))
  for n in new do
    if !old.any (·.name == n.name) then IO.println s!"new     {n.name}: {if n.proven then "a kernel, with everything proven" else s!"{plural n.stays.length "check"} left of {n.fates.length}"}"
  for o in old do
    if !new.any (·.name == o.name) then IO.println s!"gone    {o.name}"
  if worse.isEmpty then IO.println s!"nothing got worse since {firstName}"
  return if worse.isEmpty then 0 else 1

/-- Each version of a program with `@available` next to what it means, on any machine. Fails too if there is a
    method that the oracle cannot call. -/
def oracleCpus (dir : System.FilePath) (m : Module) (file : String) (sme : Bool) : IO Bool := do
  let get (e : E VerifiedProg) : IO VerifiedProg := match e with
    | .ok p => return p
    | .error ds => throw <| .userError ("; ".intercalate (ds.map (·.msg)))
  let base ← get (elabModule { m with here := [] })
  let (t, driver) ← expectations dir base.1 4
  let mut ok := true
  for (cpu, has) in m.cpus m.here do
    let ll := dir / "cpu.ll"
    -- that all of them are allowed was looked at before
    IO.FS.writeFile ll (emit file (← get (elabOne { m.on has with here := [] })) sme)
    let mut failed := []
    let runs ← ["-O0", "-O2", "-O3"].mapM fun opt => IO.asTask do
      let (obj, exe) := ((dir / s!"cpu{opt}.o").toString, (dir / s!"cpu{opt}").toString)
      clang #[opt, "-c", "-Wno-override-module", "-o", obj, ll.toString]
      clang #["-o", exe, driver, obj, "-lm"]
      return (opt, ← IO.Process.output { cmd := exe })
    for run in runs do
      let (opt, r) ← IO.ofExcept run.get
      IO.print r.stdout
      if r.exitCode != 0 then failed := failed ++ [opt]
    IO.println s!"oracle, as on {cpu}: {if failed.isEmpty then "bit-exact at -O0, -O2 and -O3" else s!"FAILED at {", ".intercalate failed}"} ({t.text})"
    ok := ok && failed.isEmpty
  for (n, d, _) in m.asking do
    let symbol := symbolOf n d.method d.selector
    let own : Prog := base.1
    let called : Bool := match own.lookup symbol with
      | some (.fn f) => f.hands.isEmpty && f.also.isEmpty && !((own.reach own.length [symbol]).any fun g => match own.lookup g with | some (.sys op) => op != .print | _ => false)
      | some (.kernel _) => true
      | _ => false
    unless called do
      IO.println s!"oracle: `{d.selector}` of {n} differs with the CPU and cannot be called from here, so it is NOT compared"
      ok := false
  return ok

/-- `dir` is for what `lib`, `exe` and `run` need on the way. -/
def dispatchIn (dir : System.FilePath) (cmd file : String) (opt : Option String) (asClang : Bool) : IO UInt32 := do
  let (files, wrong) ← load file
  -- if this is likely to be compiled in one piece, clang starts now, as that takes as long as all the rest here
  let hasMain := files.files.any fun f => (f.text.splitOn "int main").length > 1
  let size := (files.files.map (·.text.utf8ByteSize)).sum
  let many := if size > 2000 then 3 else 1
  let waiting : Waiting ← if wrong.isSome || size > 20000 then pure {} else match cmd, opt with
    | "lib", some out => early dir out false many
    | "exe", some out => if hasMain then early dir out true many else pure {}
    | "run", _ => if hasMain then early dir (dir / "p") true many else pure {}
    | _, _ => pure {}
  let nothing : IO Unit := for e in waiting.clangs do e.cancel
  let read ← onThisCpu (match wrong with | some d => .error d | none => files.join)
  match (read.mapError ([·])).bind elabModule with
  | .error ds =>
    for d in ds do IO.eprint (d.renderIn files file asClang)
    nothing
    return if ds.all (·.unsupported) then 3 else 1
  | .ok prog =>
    let sme ← hasSme
    -- only some of the commands need it
    let ir := emit file prog sme
    let items := prog.1
    let declared := match read with | .ok m => items.declared m | .error _ => items
    let ks := kernels items
    let code (b : Bool) : UInt32 := if b then 0 else 1
    let goals := unmeasured items
    if ["check", "build", "lib", "exe"].contains cmd && !goals.isEmpty then
      IO.eprintln s!"note: @peak of {", ".intercalate goals} is not looked at here: only `wyvec peak` measures it"
    match cmd, opt with
    | "check", _ =>
      let fns := (items.filter (·.2 matches .fn _)).length
      IO.println (s!"ok: {ks.length} kernel(s), contracts verified" ++
        if fns > 0 then s!"; {fns} function(s), checked as they run" else "")
      if let .ok m := read then
        let some' := m.asking.filter fun a => a.2.2.any (·.tested)
        if !some'.isEmpty then IO.println s!"note: {", ".intercalate (some'.map fun a => s!"`{a.2.1.selector}`")} may differ with the CPU, which is not proven: `wyvec oracle` compares"
      return 0
    | "build", some o => IO.FS.writeFile o ir; return 0
    | "build", none => IO.print ir; return 0
    -- the IR with the `main` that the system calls, if there is one; `exe` adds it by itself
    | "program", some o =>
      let main := (items.lookup s!"{programName}_main").isSome
      IO.FS.writeFile o (emitPart file { own := items.best, prints := items.prints, main } (← hasSme)); return 0
    | "header", some o => IO.FS.writeFile o (header file declared); return 0
    | "header", none => IO.print (header file declared); return 0
    | "xcode", some o => xcode o files items declared; return 0
    | "why", only => match read with
      | .ok m => IO.FS.withTempDir fun dir => do why dir m files file (← hasSme) only
      | .error _ => return 1
    | "talk", _ => IO.FS.withTempDir fun dir => return code (← talk dir ks ir)
    | "peak", _ => IO.FS.withTempDir fun dir => do
      let (some', missed) ← peak dir items ir (← hasSme)
      for d in missed do IO.eprint (d.renderIn files file asClang)
      return code (some' && missed.isEmpty)
    | "oracle", some others => IO.FS.withTempDir fun dir => return code (← oracleOthers dir items (others.splitOn "\n"))
    | "oracle", none => IO.FS.withTempDir fun dir => do
      if let .ok m := read then if !m.asking.isEmpty then
        let same ← oracleCpus dir m file sme
        return code ((← oracleLevels dir items ir) && same)
      return code (← oracleLevels dir items ir)
    | "exe", some out =>
      if (items.lookup s!"{programName}_main").isNone then
        IO.eprintln "wyvec: a program needs `int main(void) { … }`"
        nothing
        return 1
      link dir out file prog waiting
      return 0
    | "lib", some out =>
      library dir out file prog waiting
      return 0
    | "evidence", some out => return code (← evidence file files out items ir)
    | _, _ =>
      if (items.lookup s!"{programName}_main").isSome then
        let run : IO UInt32 := do
          let exe := dir / "p"
          link dir exe file prog waiting
          let code ← (← IO.Process.spawn { cmd := exe.toString }).wait
          -- 128 and the signal: an illegal instruction, or a trap
          if code == 132 || code == 133 then
            IO.eprintln "wyvec: the program was stopped by one of its run-time checks"
          return code
        return ← run
      nothing
      if ks.length < items.length then
        IO.eprintln "wyvec: there is no `int main(void)` to run; use `oracle`, or link the object"
        return 1
      IO.FS.withTempDir fun dir => do
        let honored ← talk dir ks ir
        IO.FS.writeFile (dir / "d.c") (runDriver ks)
        let exe := (dir / "d").toString
        clang #["-O2", "-Wno-override-module", "-o", exe, (dir / "d.c").toString, (dir / "k.ll").toString, "-lm"]
        let r ← IO.Process.output { cmd := exe }
        IO.print r.stdout
        return code (honored && r.exitCode == 0)

def dispatch (cmd file : String) (opt : Option String) (asClang : Bool := false) : IO UInt32 :=
  if ["lib", "exe", "run"].contains cmd then IO.FS.withTempDir fun dir => dispatchIn dir cmd file opt asClang else dispatchIn "." cmd file opt asClang

def main (args : List String) : IO UInt32 := do
  let (asClang, args) := match args with | "--diagnostics=clang" :: rest => (true, rest) | _ => (false, args)
  let usage : IO UInt32 := do
    IO.eprintln "usage: wyvec check|build|talk|run|oracle|peak <file.wyv> [-o out.ll | --ir other.ll …]\n       wyvec exe <file.wyv> -o <program>\n       wyvec lib <file.wyv> -o <library.dylib|.so|.o>\n       wyvec header <file.wyv> [-o out.h]\n       wyvec xcode <file.wyv> -o <Name.xcodeproj>\n       wyvec evidence <file.wyv> -o <dir>\n       wyvec why <file.wyv> [function] | wyvec diff <file.wyv> [commit or other.wyv]\n       wyvec add <address> [version] | wyvec fetch\n       wyvec --version\n       wyvec --diagnostics=clang … writes errors as clang does, for editors"; return 2
  let go (cmd file : String) (out : Option String) : IO UInt32 := do
    if !["check", "build", "talk", "run", "oracle", "peak", "evidence", "exe", "lib", "header", "xcode", "program", "why"].contains cmd then usage
    else
      tryCatch (dispatch cmd file out asClang) fun e => do
        IO.eprintln s!"{if asClang then "error: " else ""}wyvec: {e}"
        return 1
  let about (what : IO Unit) : IO UInt32 := do
    try what; return 0
    catch e => IO.eprintln s!"wyvec: {e}"; return 1
  match args with
  | ["--version"] => IO.println s!"wyvec {version} (Lean {Lean.versionString})"; return 0
  | ["fetch"] => about do fetch (← ownPackage (← IO.currentDir))
  | ["add", a] => about do add (← ownPackage (← IO.currentDir)) a none
  | ["add", a, v] => about do add (← ownPackage (← IO.currentDir)) a (some v)
  | "diff" :: f :: rest =>
    if rest.length > 1 then usage else
    let work : IO UInt32 := do
      let sme ← hasSme
      let since := rest.head?.getD "HEAD"
      IO.FS.withTempDir fun dir => show IO UInt32 from do
        if since.endsWith ".wyv" then diff dir sme since f since else
        let folder := ((f : System.FilePath).parent.map toString).getD "."
        let folder := if folder.isEmpty then "." else folder
        let root := (← tool "git" #["-C", folder, "rev-parse", "--show-toplevel"]).trimAscii.toString
        let here := (← tool "git" #["-C", folder, "rev-parse", "--show-prefix"]).trimAscii.toString
        filesAt (dir / "old") root since
        let before : System.FilePath := dir / "old" / here / ((f : System.FilePath).fileName.getD f)
        if !(← before.pathExists) then
          IO.eprintln s!"wyvec: {since} has no {f}"
          return 2
        diff dir sme before f since
    tryCatch work fun e => do
      IO.eprintln s!"wyvec: {e}"
      return 2
  | [c, f] => if c == "evidence" || c == "exe" || c == "lib" || c == "xcode" || c == "program" then usage else go c f none
  | ["why", f, only] => go "why" f (some only)
  | ["build", f, "-o", o] => go "build" f (some o)
  | ["build", f, "--program", "-o", o] => go "program" f (some o)
  | ["header", f, "-o", o] => go "header" f (some o)
  | ["xcode", f, "-o", o] => go "xcode" f (some o)
  | "oracle" :: f :: "--ir" :: files => if files.isEmpty then usage else go "oracle" f (some ("\n".intercalate files))
  | ["exe", f, "-o", d] => go "exe" f (some d)
  | ["lib", f, "-o", d] => go "lib" f (some d)
  | ["evidence", f, "-o", d] => go "evidence" f (some d)
  | _ => usage
