import Wyve.Flow
import Wyve.Emit
import Wyve.EmitSme
/-
  LLVM IR text for functions: the blocks of `lowerFn`, spelled out. An
  instruction that may trap prints as its test, a branch to `.trap`, and a
  label to go on from. Trusted, like `Emit`, and tested by `wyvec oracle`.
-/
namespace Wyve

def GTy.text : GTy → String
  | .i32 => "i32" | .u64 => "i64" | .f32 => "float" | .bool => "i1"

def slot (t : GTy) (x : String) : String := s!"%.s.{t.text}.{x}"

/-- `l` is the block: registers are numbered within it. -/
def Opnd.text (l : Nat) : {t : GTy} → Opnd t → String
  | _, .reg _ n => s!"%.r{l}.{n}"
  | _, .i32 v => toString v.toInt
  | _, .u64 v => toString v.toNat
  | _, .f32 b => hex64 (Float32.ofBits b).toFloat.toBits

/-- Trap if `%bad`, else go on at a new label. -/
def guard (bad tag : String) : List String :=
  [s!"br i1 {bad}, label %.trap, label %.go{tag}", s!".go{tag}:"]

/-- `op` with an overflow test, through LLVM's intrinsic. -/
def overflowing (sign op ty d a b tag : String) : List String :=
  let pair := "{" ++ s!"{ty}, i1" ++ "}"
  [s!"%.w{tag} = call {pair} @llvm.{sign}{op}.with.overflow.{ty}({ty} {a}, {ty} {b})",
   s!"%.o{tag} = extractvalue {pair} %.w{tag}, 1"] ++ guard s!"%.o{tag}" tag ++
  [s!"{d} = extractvalue {pair} %.w{tag}, 0"]

def dividing (op ty d a b tag : String) (signed : Bool) : List String :=
  [s!"%.z{tag} = icmp eq {ty} {b}, 0"] ++ guard s!"%.z{tag}" tag ++
  (if signed then
    [s!"%.m{tag} = icmp eq {ty} {a}, -2147483648", s!"%.n{tag} = icmp eq {ty} {b}, -1",
     s!"%.o{tag} = and i1 %.m{tag}, %.n{tag}"] ++ guard s!"%.o{tag}" s!"{tag}b" else []) ++
  [s!"{d} = {op} {ty} {a}, {b}"]

/-- A length: a parameter, a buffer's, or a product computed on entry. -/
def lenText (n : String) : String :=
  match factors n with
  | none => s!"%{n}"
  | some (a, b) => s!"%.size.{a}.{b}"

/-- `a * b`, or the largest number if that does not fit. -/
def product (d a b : String) : List String :=
  [d ++ ".w = call {i64, i1} @llvm.umul.with.overflow.i64(i64 " ++ s!"{a}, i64 {b})",
   d ++ ".l = extractvalue {i64, i1} " ++ d ++ ".w, 0", d ++ ".o = extractvalue {i64, i1} " ++ d ++ ".w, 1",
   s!"{d} = select i1 {d}.o, i64 -1, i64 {d}.l"]

def indexing (elem arr len i tag : String) : List String :=
  [s!"%.o{tag} = icmp uge i64 {i}, {lenText len}"] ++ guard s!"%.o{tag}" tag ++
  [s!"%.p{tag} = getelementptr inbounds {elem}, ptr %{arr}, i64 {i}"]

def IOp.name : IOp → String
  | .add => "add" | .sub => "sub" | .mul => "mul" | .div => "div" | .rem => "rem"
  | .and => "and" | .or => "or" | .xor => "xor" | .shl => "shl" | .shr => "shr"
def Cmp.name : Cmp → String
  | .lt => "lt" | .le => "le" | .gt => "gt" | .ge => "ge" | .eq => "eq" | .ne => "ne"
def Cmp.order (sign : String) (c : Cmp) : String :=
  match c with | .eq | .ne => c.name | _ => sign ++ c.name

def shifting (op ty d a b tag : String) (width : Nat) : List String :=
  [s!"%.o{tag} = icmp uge {ty} {b}, {width}"] ++ guard s!"%.o{tag}" tag ++ [s!"{d} = {op} {ty} {a}, {b}"]

/-- `convert`: the test, then LLVM's instruction, which is only defined if the value fits. -/
def converting (a b : GTy) (d v tag : String) : List String :=
  let floating (op low : String) (high : String) :=
    [s!"%.lo{tag} = fcmp {low} float {v}, {if b = .i32 then "-2147483648.0" else "-1.0"}",
     s!"%.hi{tag} = fcmp olt float {v}, {high}", s!"%.in{tag} = and i1 %.lo{tag}, %.hi{tag}",
     s!"%.o{tag} = xor i1 %.in{tag}, true"] ++ guard s!"%.o{tag}" tag ++ [s!"{d} = {op} float {v} to {b.text}"]
  match a, b with
  | .i32, .u64 => [s!"%.o{tag} = icmp slt i32 {v}, 0"] ++ guard s!"%.o{tag}" tag ++ [s!"{d} = zext i32 {v} to i64"]
  | .u64, .i32 => [s!"%.o{tag} = icmp ugt i64 {v}, 2147483647"] ++ guard s!"%.o{tag}" tag ++ [s!"{d} = trunc i64 {v} to i32"]
  | .i32, .f32 => [s!"{d} = sitofp i32 {v} to float"]
  | .u64, .f32 => [s!"{d} = uitofp i64 {v} to float"]
  | .f32, .i32 => floating "fptosi" "oge" "2147483648.0"
  | .f32, .u64 => floating "fptoui" "ogt" "18446744073709551616.0"
  | _, _ => ["; no such cast"]

def GI.text (l j : Nat) (i : GI) : List String :=
  let r (n : Nat) := s!"%.r{l}.{n}"
  let tag := s!"{l}.{j}"
  match i with
  | .getvar t d x => [s!"{r d} = load {t.text}, ptr {slot t x}"]
  | .setvar t x v => [s!"store {t.text} {v.text l}, ptr {slot t x}"]
  | .ibin op d a b => match op with
    | .div | .rem => dividing s!"s{op.name}" "i32" (r d) (a.text l) (b.text l) tag true
    | .and | .or | .xor => [s!"{r d} = {op.name} i32 {a.text l}, {b.text l}"]
    | .shl => shifting "shl" "i32" (r d) (a.text l) (b.text l) tag 32
    | .shr => shifting "ashr" "i32" (r d) (a.text l) (b.text l) tag 32
    | _ => overflowing "s" op.name "i32" (r d) (a.text l) (b.text l) tag
  | .ubin op d a b => match op with
    | .div | .rem => dividing s!"u{op.name}" "i64" (r d) (a.text l) (b.text l) tag false
    | .and | .or | .xor => [s!"{r d} = {op.name} i64 {a.text l}, {b.text l}"]
    | .shl => shifting "shl" "i64" (r d) (a.text l) (b.text l) tag 64
    | .shr => shifting "lshr" "i64" (r d) (a.text l) (b.text l) tag 64
    | _ => overflowing "u" op.name "i64" (r d) (a.text l) (b.text l) tag
  | .fbin op d a b => [s!"{r d} = {op.text} float {a.text l}, {b.text l}"]
  | .fneg d a => [s!"{r d} = fneg float {a.text l}"]
  | .fma d a b c =>
    [s!"{r d} = call float @llvm.fma.f32(float {a.text l}, float {b.text l}, float {c.text l})"]
  | .conv a b d v => converting a b (r d) (v.text l) tag
  | .icmp c d a b => [s!"{r d} = icmp {c.order "s"} i32 {a.text l}, {b.text l}"]
  | .ucmp c d a b => [s!"{r d} = icmp {c.order "u"} i64 {a.text l}, {b.text l}"]
  | .fcmp c d a b => [s!"{r d} = fcmp {if c = .ne then "u" else "o"}{c.name} float {a.text l}, {b.text l}"]
  | .load t d arr len i => indexing t.text arr len (i.text l) tag ++
      [s!"{r d} = load {t.text}, ptr %.p{tag}, align 4"]
  | .store t arr len i v => indexing t.text arr len (i.text l) tag ++
      [s!"store {t.text} {v.text l}, ptr %.p{tag}, align 4"]

def GT.text (l : Nat) : GT → String
  | .jmp t => s!"br label %.L{t}"
  | .cbr c t e => s!"br i1 {c.text l}, label %.L{t}, label %.L{e}"
  | .ret => "ret void"
  | .retv t v => s!"ret {t.text} {v.text l}"
  | .trap | .call .. => "br label %.trap"

/-- A call: the length checks, the call, and its result into its slot. -/
def callText (l : Nat) (c : CallNode) (args : List OArg) (next : Nat) : List String :=
  let size (x : String) := match argOf c.names args x with
    | some (.val .u64 v) => v.text l
    | _ => "; no such length"
  let checks := c.checks.mapIdx fun j (x, n, len) =>
    let tag := s!"{l}.q{j}"
    let off := match argOf c.names args x with
      | some (.ptr _ v) => v.text l
      | _ => "; no such pointer"
    -- off + n <= len, without overflow
    let (code, n) := match factors n with
      | none => ([], size n)
      | some (a, b) => (product s!"%.k{tag}" (size a) (size b), s!"%.k{tag}")
    code ++ [s!"%.f{tag} = icmp ugt i64 {off}, {lenText len}"] ++ guard s!"%.f{tag}" s!"{tag}a" ++
    [s!"%.e{tag} = sub i64 {lenText len}, {off}", s!"%.g{tag} = icmp ugt i64 {n}, %.e{tag}"] ++ guard s!"%.g{tag}" s!"{tag}b"
  -- both element types are four bytes wide
  let moved := args.mapIdx fun j a => match a with
    | .ptr x (.reg _ n) => [s!"%.a{l}.{j} = getelementptr inbounds float, ptr %{x}, i64 %.r{l}.{n}"]
    | .ptr x (.u64 v) => [s!"%.a{l}.{j} = getelementptr inbounds float, ptr %{x}, i64 {v.toNat}"]
    | .val _ _ => []
  let arg (j : Nat) : OArg → String
    | .val t v => s!"{t.text} {v.text l}"
    | .ptr _ _ => s!"ptr %.a{l}.{j}"
  let ty := (c.ret.map GTy.text).getD "void"
  let call := s!"call {ty} @{c.fn}({", ".intercalate (args.mapIdx arg)})"
  checks.flatten ++ moved.flatten ++ (match c.dst with
    | some (t, x) => [s!"%.v{l} = {call}", s!"store {t.text} %.v{l}, ptr {slot t x}"]
    | none => [call]) ++ [s!"br label %.L{next}"]

def GBlock.text (bufs : List Buf) (b : GBlock) : String :=
  let lines := (b.code.mapIdx fun j i => i.text b.label j).flatten ++ match b.term with
    | .call c args next => callText b.label c args next
    | .ret | .retv .. => (bufs.map fun x => s!"call void @free(ptr %{x.name})") ++ [b.term.text b.label]
    | t => [t.text b.label]
  s!".L{b.label}:\n" ++ String.join (lines.map fun s => if s.endsWith ":" then s ++ "\n" else s!"  {s}\n")

def GS.locals : GS → List (GTy × String)
  | .set t x _ => [(t, x)]
  | .call c => c.dst.toList
  | .seq a b | .ite _ a b => a.locals ++ b.locals
  | .while _ b => b.locals
  | _ => []

def GS.loops : GS → Bool
  | .while .. => true
  | .seq a b | .ite _ a b => a.loops || b.loops
  | _ => false

def Param.textFn (e : Option (List String × List String)) (p : Param) : String :=
  match p.ty.scalar with
  | some t => s!"{t.text} %{p.name}"
  | none =>
    let ro := match e with | some (_, ws) => !ws.contains p.name | none => false
    s!"ptr{if p.noalias then " noalias" else ""}{if ro then " readonly" else ""} %{p.name}"

/-- Allocate a buffer on entry: its length, computed as any expression is, then
    zeroed memory. Running out of memory traps, which the model leaves out. -/
def Buf.text (l : Nat) (b : Buf) : List String :=
  let (code, r, _) := lowerE b.len 0
  (code.mapIdx fun j i => i.text l j).flatten ++
  [s!"%{b.size} = add i64 {r.text l}, 0", s!"%.b{l} = icmp uge i64 %{b.size}, 4611686018427387904"] ++
  guard s!"%.b{l}" s!"b{l}" ++
  -- one element more, so that an empty buffer still has an address
  [s!"%.m{l} = add i64 %{b.size}, 1", s!"%{b.name} = call ptr @calloc(i64 %.m{l}, i64 4)",
   s!"%.e{l} = icmp eq ptr %{b.name}, null"] ++ guard s!"%.e{l}" s!"e{l}"

/-- Locals start at zero, as in the model; every use follows an assignment. -/
def emitFn (f : Fn) (sme : Bool) : String :=
  let args := f.params.filterMap fun p => p.ty.scalar.map fun t => (t, p.name)
  let locals := f.body.locals.eraseDups
  let blocks := lowerFn f
  let top := (blocks.map (·.label)).foldl max 0 + 1
  let sizes := (f.bounds.map (·.2)).eraseDups.flatMap fun n => match factors n with
    | none => []
    | some (a, b) => product (lenText n) s!"%{a}" s!"%{b}"
  let alloc := sizes ++ (f.bufs.mapIdx fun i b => b.text (top + i)).flatten
  let params := ", ".intercalate (f.params.map (Param.textFn f.effect))
  let unit := if sme then f.toSme? else none
  let passed := ", ".intercalate (f.params.map fun (p : Param) => (p.ty.scalar.map GTy.text).getD "ptr" ++ " %" ++ p.name)
  let way := (unit.map (emitGuard · passed)).getD ""
  let zero : GTy → String | .f32 => "0.0" | .bool => "false" | _ => "0"
  let entry := (args ++ locals).map (fun (t, x) => s!"  {slot t x} = alloca {t.text}\n") ++
    args.map (fun (t, x) => s!"  store {t.text} %{x}, ptr {slot t x}\n") ++
    locals.map (fun (t, x) => s!"  store {t.text} {zero t}, ptr {slot t x}\n")
  s!"\n; function {f.iface} [{f.selector}]\ndefine {(f.ret.map GTy.text).getD "void"} @{f.symbol}(" ++
    params ++ ") nounwind " ++ (if unit.isSome then "\"target-features\"=\"+sme\" " else "") ++ "{\n.entry:\n" ++
    String.join entry ++
    way ++ String.join (alloc.map fun s => if s.endsWith ":" then s ++ "\n" else s!"  {s}\n") ++
    "  br label %.L0\n" ++ String.join (blocks.map (GBlock.text f.bufs)) ++
    ".trap:\n  call void @llvm.trap()\n  unreachable\n}\n" ++ (unit.map (emitUnit · params)).getD ""

def intrinsics : List (String × String) :=
  ("@llvm.trap", "declare void @llvm.trap()") ::
  ("@llvm.fma.f32", "declare float @llvm.fma.f32(float, float, float)") ::
  ("@calloc", "declare noalias ptr @calloc(i64, i64)") ::
  ("@free", "declare void @free(ptr)") ::
  (["add", "sub", "mul"].flatMap fun op => [("s", "i32"), ("u", "i64")].map fun (s, t) =>
    let n := s!"@llvm.{s}{op}.with.overflow.{t}"
    (n, "declare {" ++ s!"{t}, i1" ++ "} " ++ s!"{n}({t}, {t})"))

/-- The way to LLVM IR for a whole module, and it asks for a verified one. -/
def emit (file : String) (p : VerifiedProg) (sme : Bool := false) : String := Id.run do
  let mut out := s!"; generated by wyvec (Lean core)\n; source: {file.map fun c => if c == '\n' || c == '\r' then ' ' else c}\n"
  let mut mds : List String := []
  for (_, i) in p.1 do
    match i with
    | .kernel k =>
      let (t, m) := emitKernel k mds.length
      out := out ++ t
      mds := mds ++ m
    | .fn f => out := out ++ emitFn f sme
  let used := (intrinsics ++ smeIntrinsics).filter fun (n, _) => (out.splitOn (n ++ "(")).length > 1
  if !used.isEmpty then out := out ++ "\n" ++ String.join (used.map (·.2 ++ "\n"))
  if !mds.isEmpty then
    out := out ++ "\n" ++ String.join (mds.mapIdx fun i m => s!"!{i} = {m}\n")
  return out

end Wyve
