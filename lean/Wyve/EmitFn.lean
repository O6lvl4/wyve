import Wyve.Flow
import Wyve.Opt
import Wyve.Emit
import Wyve.EmitSme
/-
  LLVM IR text for functions: the blocks of `lowerFn`, spelled out. An
  instruction that may trap prints as its test, a branch to `.trap`, and a
  label to go on from. Trusted, like `Emit`, and tested by `wyvec oracle`.
-/
namespace Wyve

def GTy.text : GTy → String
  | .i32 => "i32" | .u64 | .i64 => "i64" | .f32 => "float" | .f64 => "double" | .bool => "i1" | .u8 => "i8"

/-- Bytes per element. -/
def GTy.bytes : GTy → Nat
  | .u8 | .bool => 1 | .i32 | .f32 => 4 | .u64 | .i64 | .f64 => 8

/-- An element in memory. A `BOOL` there is a byte, as C's `_Bool` is. -/
def GTy.stored (t : GTy) : String := if t = .bool then "i8" else t.text

/-- How a value crosses a call: C leaves widening a `WYVByte` or a `BOOL` to whoever
    passes it, and to whoever returns it. -/
def GTy.passed (t : GTy) : String := if t = .u8 || t = .bool then s!"{t.text} zeroext" else t.text
def GTy.returned (t : GTy) : String := if t = .u8 || t = .bool then s!"zeroext {t.text}" else t.text

/-- A variable's stack slot. Scopes may use one name for different types. -/
def slot (t : GTy) (x : String) : String :=
  s!"%.s.{if t = .i64 then "long" else t.text}.{x}"

/-- `l` is the block: registers are numbered within it. -/
def Opnd.text (l : Nat) : {t : GTy} → Opnd t → String
  | _, .reg _ n => s!"%.r{l}.{n}"
  | _, .i32 v => toString v.toInt
  | _, .u64 v => toString v.toNat
  | _, .f32 b => hex64 (Float32.ofBits b).toFloat.toBits
  | _, .i64 v => toString v.toInt
  | _, .f64 v => hex64 (UInt64.ofNat v.toNat)
  | _, .u8 v => toString v.toNat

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
    [s!"%.m{tag} = icmp eq {ty} {a}, {if ty = "i32" then "-2147483648" else "-9223372036854775808"}", s!"%.n{tag} = icmp eq {ty} {b}, -1",
     s!"%.o{tag} = and i1 %.m{tag}, %.n{tag}"] ++ guard s!"%.o{tag}" s!"{tag}b" else []) ++
  [s!"{d} = {op} {ty} {a}, {b}"]

/-- A length: a parameter, a buffer's, or a product computed on entry. -/
def lenText (n : String) : String :=
  match factors n with
  | none => if n == "1" then "1" else s!"%{n}"
  | some (a, b) => s!"%.size.{a}.{b}"

/-- `a * b`, or the largest number if that does not fit. -/
def product (d a b : String) : List String :=
  [d ++ ".w = call {i64, i1} @llvm.umul.with.overflow.i64(i64 " ++ s!"{a}, i64 {b})",
   d ++ ".l = extractvalue {i64, i1} " ++ d ++ ".w, 0", d ++ ".o = extractvalue {i64, i1} " ++ d ++ ".w, 1",
   s!"{d} = select i1 {d}.o, i64 -1, i64 {d}.l"]

/-- A struct as LLVM lays it out, which is as C does. -/
def Record.text (r : Record) : String := "{ " ++ ", ".intercalate (r.fields.map (·.2.stored)) ++ " }"

def Record.bytes (r : Record) : Nat :=
  let up (n k : Nat) := (n + k - 1) / k * k
  let ts := r.fields.map (·.2.bytes)
  up (ts.foldl (fun n k => up n k + k) 0) (ts.foldl max 1)

/-- Where a field's array really is: in which array of structs, and which field.
    In columns it is an array like any other. -/
def Fn.home (f : Fn) (x : String) : Option (Record × Nat) :=
  f.records.findSome? fun r => if r.columns then none else (r.names.findIdx? (· == x)).map (r, ·)

/-- The address of `arr[i]`. -/
def Fn.address (f : Fn) (elem arr i : String) : String :=
  match f.home arr with
  | none => s!"getelementptr inbounds {elem}, ptr %{arr}, i64 {i}"
  | some (r, k) => s!"getelementptr inbounds {r.text}, ptr %{r.base}, i64 {i}, i32 {k}"

def indexing (f : Fn) (elem arr len i tag : String) : List String :=
  [s!"%.o{tag} = icmp uge i64 {i}, {lenText len}"] ++ guard s!"%.o{tag}" tag ++
  [s!"%.p{tag} = {f.address elem arr i}"]

def IOp.name : IOp → String
  | .add => "add" | .sub => "sub" | .mul => "mul" | .div => "div" | .rem => "rem"
  | .and => "and" | .or => "or" | .xor => "xor" | .shl => "shl" | .shr => "shr" | .wadd => "add"
def Cmp.name : Cmp → String
  | .lt => "lt" | .le => "le" | .gt => "gt" | .ge => "ge" | .eq => "eq" | .ne => "ne"
def Cmp.order (sign : String) (c : Cmp) : String :=
  match c with | .eq | .ne => c.name | _ => sign ++ c.name

def shifting (op ty d a b tag : String) (width : Nat) : List String :=
  [s!"%.o{tag} = icmp uge {ty} {b}, {width}"] ++ guard s!"%.o{tag}" tag ++ [s!"{d} = {op} {ty} {a}, {b}"]

def GTy.isFloat (t : GTy) : Bool := t matches .f32 | .f64

/-- `convert`: the test, then LLVM's instruction, which is only defined if the value fits. -/
def converting (a b : GTy) (d v tag : String) : List String :=
  let (from', to) := (a.text, b.text)
  let signed (t : GTy) : Bool := t matches .i32 | .i64
  -- `bad` tells that the value does not fit
  let checked (bad : List String) (last : String) := bad ++ guard s!"%.o{tag}" tag ++ [last]
  let copy := s!"{d} = add {to} {v}, 0"
  if a.isFloat && b.isFloat then [s!"{d} = {if a = .f32 then "fpext" else "fptrunc"} {from'} {v} to {to}"]
  else if b.isFloat then [s!"{d} = {if signed a then "sitofp" else "uitofp"} {from'} {v} to {to}"]
  else if a.isFloat then
    -- the nearest bounds that the type itself can hold; the high one is always excluded
    let (low, high) := match b with
      | .i32 => (if a == GTy.f32 then "oge float %, -2147483648.0" else "ogt double %, -2147483649.0", "2147483648.0")
      | .i64 => (s!"oge {from'} %, -9223372036854775808.0", "9223372036854775808.0")
      | .u64 => (s!"ogt {from'} %, -1.0", "18446744073709551616.0")
      | _ => (s!"ogt {from'} %, -1.0", "256.0")
    checked [s!"%.lo{tag} = fcmp {low.replace "%" v}", s!"%.hi{tag} = fcmp olt {from'} {v}, {high}",
      s!"%.in{tag} = and i1 %.lo{tag}, %.hi{tag}", s!"%.o{tag} = xor i1 %.in{tag}, true"]
      s!"{d} = {if signed b then "fptosi" else "fptoui"} {from'} {v} to {to}"
  else match a, b with
    | .u8, _ => [s!"{d} = zext i8 {v} to {to}"]
    | .i32, .i64 => [s!"{d} = sext i32 {v} to i64"]
    | .i32, .u64 => checked [s!"%.o{tag} = icmp slt i32 {v}, 0"] s!"{d} = zext i32 {v} to i64"
    | .i64, .u64 | .u64, .i64 => checked [s!"%.o{tag} = icmp slt i64 {v}, 0"] copy
    | .i64, .i32 =>
      [s!"%.t{tag} = trunc i64 {v} to i32", s!"%.x{tag} = sext i32 %.t{tag} to i64"] ++
        checked [s!"%.o{tag} = icmp ne i64 %.x{tag}, {v}"] s!"{d} = add i32 %.t{tag}, 0"
    | .u64, .i32 => checked [s!"%.o{tag} = icmp ugt i64 {v}, 2147483647"] s!"{d} = trunc i64 {v} to i32"
    | _, .u8 => checked [s!"%.o{tag} = icmp ugt {from'} {v}, 255"] s!"{d} = trunc {from'} {v} to i8"
    | _, _ => ["; no such cast"]

/-- `arith`, for each type. -/
def calculating (t : GTy) (op : IOp) (d a b tag : String) : List String :=
  let ty := t.text
  let width := 8 * t.bytes
  let sign := if t = .u64 then "u" else "s"
  if t.isFloat then [s!"{d} = f{op.name} {ty} {a}, {b}"] else
  match op with
  | .add | .sub | .mul => overflowing sign op.name ty d a b tag
  | .div | .rem => dividing s!"{sign}{op.name}" ty d a b tag (t ≠ .u64)
  | .and | .or | .xor | .wadd => [s!"{d} = {op.name} {ty} {a}, {b}"]
  | .shl => shifting "shl" ty d a b tag width
  | .shr => shifting (if t = .u64 then "lshr" else "ashr") ty d a b tag width

def GI.text (f : Fn) (l j : Nat) (i : GI) : List String :=
  let r (n : Nat) := s!"%.r{l}.{n}"
  let tag := s!"{l}.{j}"
  match i with
  | .getvar t d x => [s!"{r d} = load {t.text}, ptr {slot t x}"]
  | .setvar t x v => [s!"store {t.text} {v.text l}, ptr {slot t x}"]
  | .bin t op d a b => calculating t op (r d) (a.text l) (b.text l) tag
  | .neg t d a => [s!"{r d} = fneg {t.text} {a.text l}"]
  | .fma d a b c =>
    [s!"{r d} = call float @llvm.fma.f32(float {a.text l}, float {b.text l}, float {c.text l})"]
  | .conv a b d v => converting a b (r d) (v.text l) tag
  | .cmp t c d a b =>
    let (ins, cond) := if t.isFloat then ("fcmp", (if c = .ne then "u" else "o") ++ c.name)
      else ("icmp", c.order (if t = .i32 || t = .i64 then "s" else "u"))
    [s!"{r d} = {ins} {cond} {t.text} {a.text l}, {b.text l}"]
  | .load t d arr len i => indexing f t.stored arr len (i.text l) tag ++
      if t = .bool then [s!"%.y{tag} = load i8, ptr %.p{tag}, align 1", s!"{r d} = icmp ne i8 %.y{tag}, 0"]
      else [s!"{r d} = load {t.text}, ptr %.p{tag}, align {t.bytes}"]
  | .store t arr len i v => indexing f t.stored arr len (i.text l) tag ++
      if t = .bool then [s!"%.y{tag} = zext i1 {v.text l} to i8", s!"store i8 %.y{tag}, ptr %.p{tag}, align 1"]
      else [s!"store {t.text} {v.text l}, ptr %.p{tag}, align {t.bytes}"]
  | .assume a b => [s!"%.a{tag} = load i64, ptr {slot .u64 a}", s!"%.b{tag} = load i64, ptr {slot .u64 b}",
      s!"%.c{tag} = icmp ule i64 %.a{tag}, %.b{tag}", s!"call void @llvm.assume(i1 %.c{tag})"]
  -- pools have no runtime yet, and nothing in the language reaches these
  | .alloc .. | .lit .. | .open _ | .close _ => ["call void @llvm.trap()"]

def GT.text (l : Nat) : GT → String
  | .jmp t => s!"br label %.L{t}"
  | .cbr c t e => s!"br i1 {c.text l}, label %.L{t}, label %.L{e}"
  | .ret => "ret void"
  | .retv t v => s!"ret {t.text} {v.text l}"
  | .trap | .call .. | .retp .. => "br label %.trap"

/-- A buffer of a fixed, small size, which can live on the stack: how many elements,
    and one's type. -/
def Fn.onStack (f : Fn) (b : Buf) : Option (Nat × String) :=
  if !b.data.isEmpty then none else
  let (type, bytes) := match f.home b.name with
    | some (r, _) => (r.text, r.bytes)
    | none => (b.elem.stored, b.elem.bytes)
  match b.elem, b.len with
  | _, .u64 n => if n.toNat * bytes ≤ 4096 then some (max n.toNat 1, type) else none
  | _, _ => none

/-- A call: the length checks, the call, and its result into its slot. -/
def callText (f : Fn) (l : Nat) (c : CallNode) (args : List OArg) (next : Nat) : List String :=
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
      | none => ([], if n == "1" then n else size n)
      | some (a, b) => (product s!"%.k{tag}" (size a) (size b), s!"%.k{tag}")
    code ++ [s!"%.f{tag} = icmp ugt i64 {off}, {lenText len}"] ++ guard s!"%.f{tag}" s!"{tag}a" ++
    [s!"%.e{tag} = sub i64 {lenText len}, {off}", s!"%.g{tag} = icmp ugt i64 {n}, %.e{tag}"] ++ guard s!"%.g{tag}" s!"{tag}b"
  -- fields of one array of structs go together, as the pointer to its first
  let first (x : String) : Bool := match f.home x with | some (_, k) => k == 0 | none => true
  let moved := args.mapIdx fun j a => match a with
    | .ptr x v =>
      let v := match v with | .reg _ n => s!"%.r{l}.{n}" | .u64 v => toString v.toNat
      if first x then [s!"%.a{l}.{j} = {f.address (((f.elem x).map GTy.stored).getD "; no such array") x v}"] else []
    | .val _ _ => []
  let arg (j : Nat) : OArg → List String
    | .val t v => [s!"{t.passed} {v.text l}"]
    | .ptr x _ => if first x then [s!"ptr %.a{l}.{j}"] else []
  let ty := (c.ret.map GTy.returned).getD "void"
  let call := s!"call {ty} @{c.fn}({", ".intercalate (args.mapIdx arg).flatten})"
  checks.flatten ++ moved.flatten ++ (match c.dst with
    | some (t, x) => [s!"%.v{l} = {call}", s!"store {t.text} %.v{l}, ptr {slot t x}"]
    | none => [call]) ++ [s!"br label %.L{next}"]

def GBlock.text (f : Fn) (b : GBlock) : String :=
  let lines := (b.code.mapIdx fun j i => i.text f b.label j).flatten ++ match b.term with
    | .call c args next => callText f b.label c args next
    | .ret | .retv .. => ((f.bufs.filter (fun x => x.data.isEmpty && (f.onStack x).isNone)).filterMap fun x => match f.home x.name with
        | none => some s!"call void @free(ptr %{x.name})"
        | some (r, k) => if k = 0 then some s!"call void @free(ptr %{r.base})" else none) ++ [b.term.text b.label]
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

/-- A parameter; the fields of a struct after its first come with that. -/
def Param.textFn (f : Fn) (p : Param) : Option String :=
  match p.ty.scalar with
  | some t => some s!"{t.passed} %{p.name}"
  | none =>
    let (name, fields, first) : String × List String × Bool := match f.home p.name with
      | some (r, k) => (r.base, r.names, k == 0)
      | none => (p.name, [p.name], true)
    let ro := match f.effect with | some (_, ws) => fields.all (!ws.contains ·) | none => false
    if first then some s!"ptr{if p.noalias then " noalias" else ""}{if ro then " readonly" else ""} %{name}" else none

/-- Allocate a buffer on entry: its length, computed as any expression is, then
    zeroed memory. Running out of memory traps, which the model leaves out. -/
def Buf.text (f : Fn) (l : Nat) (b : Buf) : List String :=
  if !b.data.isEmpty then
    [s!"%{b.size} = add i64 {b.data.length}, 0", s!"%{b.name} = getelementptr i8, ptr @{f.symbol}{b.name}, i64 0"] else
  let (name, bytes, first) := match f.home b.name with
    | some (r, k) => (r.base, r.bytes, if k = 0 then none else r.names.head?)
    | none => (b.name, b.elem.bytes, none)
  if let some x := first then [s!"%{b.size} = add i64 %.n.{x}, 0"] else
  if let some (n, type) := f.onStack b then
    let v := match b.elem, b.len with | _, .u64 v => v.toNat | _, _ => 0
    [s!"%{b.size} = add i64 {v}, 0", s!"store [{n} x {type}] zeroinitializer, ptr %{name}"] else
  let (code, r, _) := lowerE b.len 0
  (code.mapIdx fun j i => i.text f l j).flatten ++
  [s!"%{b.size} = add i64 {r.text l}, 0", s!"%.b{l} = icmp uge i64 %{b.size}, 4611686018427387904"] ++
  guard s!"%.b{l}" s!"b{l}" ++
  -- one element more, so that an empty buffer still has an address
  [s!"%.m{l} = add i64 %{b.size}, 1", s!"%{name} = call ptr @calloc(i64 %.m{l}, i64 {bytes})",
   s!"%.e{l} = icmp eq ptr %{name}, null"] ++ guard s!"%.e{l}" s!"e{l}"

/-- A constant buffer, outside the function. -/
def Buf.constant (f : Fn) (b : Buf) : String :=
  let digit (n : Nat) := (hexDigitRepr n).toUpper
  s!"@{f.symbol}{b.name} = private unnamed_addr constant [{b.data.length} x i8] c\"" ++
    String.join (b.data.map fun x => s!"\\{digit (x.toNat / 16)}{digit (x.toNat % 16)}") ++ "\"\n"

/-- Locals start at zero, as in the model; every use follows an assignment. -/
def emitFn (f : Fn) (sme : Bool) : String :=
  let args := f.params.filterMap fun p => p.ty.scalar.map fun t => (t, p.name)
  let locals := f.body.locals.eraseDups
  let blocks := lowerFn f
  let top := (blocks.map (·.label)).foldl max 0 + 1
  let sizes := (f.bounds.map (·.2)).eraseDups.flatMap fun n => match factors n with
    | none => []
    | some (a, b) => product (lenText n) s!"%{a}" s!"%{b}"
  let alloc := sizes ++ (f.bufs.mapIdx fun i b => b.text f (top + i)).flatten
  let params := ", ".intercalate (f.params.filterMap (Param.textFn f))
  let unit := if sme then f.toSme? else none
  let passed := ", ".intercalate (f.params.map fun (p : Param) => (p.ty.scalar.map GTy.passed).getD "ptr" ++ " %" ++ p.name)
  let way := (unit.map (emitGuard · passed)).getD ""
  let zero : GTy → String | .f32 | .f64 => "0.0" | .bool => "false" | _ => "0"
  let entry := (args ++ locals).map (fun (t, x) => s!"  {slot t x} = alloca {t.text}\n") ++
    args.map (fun (t, x) => s!"  store {t.text} %{x}, ptr {slot t x}\n") ++
    locals.map (fun (t, x) => s!"  store {t.text} {zero t}, ptr {slot t x}\n")
  let entry := (f.bufs.filterMap fun b => (f.onStack b).bind fun (n, type) =>
    let line (x : String) := s!"  %{x} = alloca [{n} x {type}], align 16\n"
    match f.home b.name with
    | none => some (line b.name)
    | some (r, k) => if k = 0 then some (line r.base) else none) ++ entry
  let shared := if preludeNames.contains f.iface then "weak_odr " else ""
  s!"\n; function {f.iface} [{f.selector}]\n" ++ String.join ((f.bufs.filter (!·.data.isEmpty)).map (·.constant f)) ++ s!"define {shared}{(f.ret.map GTy.returned).getD "void"} @{f.symbol}(" ++
    params ++ ") nounwind " ++ (if unit.isSome then "\"target-features\"=\"+sme\" " else "") ++ "{\n.entry:\n" ++
    String.join entry ++
    way ++ String.join (alloc.map fun s => if s.endsWith ":" then s ++ "\n" else s!"  {s}\n") ++
    "  br label %.L0\n" ++ String.join (blocks.map (GBlock.text f)) ++
    ".trap:\n  call void @llvm.trap()\n  unreachable\n}\n" ++ (unit.map (emitUnit · params)).getD ""

/-- `Def.print`: hand the bytes to the system, which may take them in parts. An
    output that takes no more traps. -/
def emitPrint : String :=
  s!"\n; standard output\ndefine weak_odr void @{outputName}_print(ptr %text.bytes, i64 %text.length) nounwind " ++ "{
.entry:
  br label %.next
.next:
  %.p = phi ptr [ %text.bytes, %.entry ], [ %.p2, %.on ]
  %.n = phi i64 [ %text.length, %.entry ], [ %.n2, %.on ]
  %.done = icmp eq i64 %.n, 0
  br i1 %.done, label %.end, label %.more
.more:
  %.w = call i64 @write(i32 1, ptr %.p, i64 %.n)
  %.ok = icmp sgt i64 %.w, 0
  br i1 %.ok, label %.on, label %.trap
.on:
  %.p2 = getelementptr i8, ptr %.p, i64 %.w
  %.n2 = sub i64 %.n, %.w
  br label %.next
.end:
  ret void
.trap:
  call void @llvm.trap()
  unreachable
}
"

/-- What makes a program of a module with `int main(void)`: the system calls this. -/
def emitMain : String :=
  s!"\ndefine i32 @main() \{\n  %r = call i32 @{programName}_main()\n  ret i32 %r\n}\n"

def intrinsics : List (String × String) :=
  ("@llvm.trap", "declare void @llvm.trap()") ::
  ("@llvm.assume", "declare void @llvm.assume(i1)") ::
  ("@llvm.fma.f32", "declare float @llvm.fma.f32(float, float, float)") ::
  ("@calloc", "declare noalias ptr @calloc(i64, i64)") ::
  ("@free", "declare void @free(ptr)") ::
  ("@write", "declare i64 @write(i32, ptr, i64)") ::
  (["add", "sub", "mul"].flatMap fun op => [("s", "i32"), ("u", "i64"), ("s", "i64")].map fun (s, t) =>
    let n := s!"@llvm.{s}{op}.with.overflow.{t}"
    (n, "declare {" ++ s!"{t}, i1" ++ "} " ++ s!"{n}({t}, {t})"))

/-- The way to LLVM IR for a whole module, and it asks for a verified one. -/
def emit (file : String) (p : VerifiedProg) (sme : Bool := false) : String := Id.run do
  let mut out := s!"; generated by wyvec (Lean core)\n; source: {file.map fun c => if c == '\n' || c == '\r' then ' ' else c}\n"
  let mut mds : List String := []
  -- `compiled_correct`: optimized, it means the same
  for (_, i) in p.1.opt do
    match i with
    | .kernel k =>
      let (t, m) := emitKernel k mds.length
      out := out ++ t
      mds := mds ++ m
    | .fn f => out := out ++ emitFn f sme
    | .print => out := out ++ emitPrint
  let used := (intrinsics ++ smeIntrinsics).filter fun (n, _) => (out.splitOn (n ++ "(")).length > 1
  if !used.isEmpty then out := out ++ "\n" ++ String.join (used.map (·.2 ++ "\n"))
  if !mds.isEmpty then
    out := out ++ "\n" ++ String.join (mds.mapIdx fun i m => s!"!{i} = {m}\n")
  return out

end Wyve
