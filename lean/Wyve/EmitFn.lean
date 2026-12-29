import Std.Data.HashSet
import Std.Data.HashMap
import Wyve.EmitScan
import Wyve.Flow
import Wyve.Opt
import Wyve.Emit
import Wyve.EmitSme
import Wyve.EmitVec
import Wyve.Team
import Wyve.Tell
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
/-- The fields of a returned struct. -/
def aggregate (ts : List GTy) : String := "{" ++ ", ".intercalate (ts.map GTy.text) ++ "}"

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
  -- of a subtraction without a sign, LLVM can only drop the test if it is a comparison
  if sign == "u" && op == "sub" then
    s!"%.o{tag} = icmp ult {ty} {a}, {b}" :: guard s!"%.o{tag}" tag ++ [s!"{d} = sub nuw {ty} {a}, {b}"] else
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
def Record.text (r : Record) : String := if let some (_, size) := r.layout then s!"[{size} x i8]" else "{ " ++ ", ".intercalate (r.fields.map (·.2.stored)) ++ " }"

def Record.bytes (r : Record) : Nat :=
  if let some (_, size) := r.layout then size else
  let up (n k : Nat) := (n + k - 1) / k * k
  let ts := r.fields.map (·.2.bytes)
  up (ts.foldl (fun n k => up n k + k) 0) (ts.foldl max 1)

/-- Where a field's array really is: in which array of structs, and which field.
    In columns it is an array like any other. -/
def Fn.home (f : Fn) (x : String) : Option (Record × Nat) :=
  f.records.findSome? fun r => if r.columns then none else (r.names.findIdx? (· == x)).map (r, ·)

/-- The one pointer behind an array: its own, or that of the structs it is a field of. -/
def Fn.base (f : Fn) (arr : String) : String := match f.home arr with | some (r, _) => r.base | none => arr

/-- Where an array starts and how long it is. One bound along the way is in slots, which
    this loads. -/
def Fn.fetch (f : Fn) (arr len tag : String) : List String × String × String :=
  if f.isBound arr then
    ([s!"%.d{tag} = load ptr, ptr %.ptr.{f.base arr}", s!"%.z{tag} = load i64, ptr %.len.{f.base arr}"], s!"%.d{tag}", s!"%.z{tag}")
  else ([], s!"%{f.base arr}", lenText len)

/-- The address of `arr[i]`, from where `arr` starts. -/
def Fn.address (f : Fn) (elem arr start i : String) : String :=
  match f.home arr with
  | none => s!"getelementptr inbounds {elem}, ptr {start}, i64 {i}"
  | some (r, k) => match r.layout with
    | none => s!"getelementptr inbounds {r.text}, ptr {start}, i64 {i}, i32 {k}"
    | some (os, _) => s!"getelementptr inbounds {r.text}, ptr {start}, i64 {i}, i64 {os.getD k 0}"

def indexing (f : Fn) (elem arr len i tag : String) : List String :=
  let (code, start, len) := f.fetch arr len tag
  code ++ [s!"%.o{tag} = icmp uge i64 {i}, {len}"] ++ guard s!"%.o{tag}" tag ++
  [s!"%.p{tag} = {f.address elem arr start i}"]

def IOp.name : IOp → String
  | .add => "add" | .sub => "sub" | .mul => "mul" | .div => "div" | .rem => "rem"
  | .and => "and" | .or => "or" | .xor => "xor" | .shl => "shl" | .shr => "shr" | .wadd => "add" | .wsub => "sub" | .wmul => "mul"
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
  | .and | .or | .xor | .wadd | .wsub | .wmul => [s!"{d} = {op.name} {ty} {a}, {b}"]
  | .shl => shifting "shl" ty d a b tag width
  | .shr => shifting (if t = .u64 then "lshr" else "ashr") ty d a b tag width

/-- Does nothing but the name `x` lead to its memory? An array gets a second name from a call that is
    passed it and returns one, and from a string variable that is pointed at it. -/
def Fn.alone (f : Fn) (x : String) : Bool :=
  !(f.params.any (·.name == x)) && (f.body.named.all fun q => q.1.1 != x && q.2.1 != x) && f.body.calls.all fun c => c.bind.isNone || c.args.all fun | .ptr a _ => a != x | _ => true

def Fn.aloneText (f : Fn) (x : String) : String :=
  -- the fields of a struct lie together: a second name for one is a second name for all
  let names := match f.home x with | some (r, _) => r.names | none => [x]
  if names.all f.alone then "true" else "false"

/-- `rebits`. Only the first four are ever asked for. -/
def rebitting (a b : GTy) (d v tag : String) : List String :=
  let number (t int nan : String) := [s!"%.q{tag} = fcmp oeq {t} {v}, {v}", s!"%.b{tag} = bitcast {t} {v} to {int}",
    s!"%.s{tag} = select i1 %.q{tag}, {int} %.b{tag}, {int} {nan}"]
  match a, b with
  | .f64, .u64 => number "double" "i64" "9221120237041090560" ++ [s!"{d} = add i64 %.s{tag}, 0"]
  | .f32, .u64 => number "float" "i32" "2143289344" ++ [s!"{d} = zext i32 %.s{tag} to i64"]
  | .u64, .f64 => [s!"{d} = bitcast i64 {v} to double"]
  | .u64, .f32 => [s!"%.o{tag} = icmp ugt i64 {v}, 4294967295"] ++ guard s!"%.o{tag}" tag ++
      [s!"%.s{tag} = trunc i64 {v} to i32", s!"{d} = bitcast i32 %.s{tag} to float"]
  | _, _ => guard "true" tag ++ [s!"{d} = freeze {b.text} poison"]

def GS.litData : GS → List (String × List (BitVec 8))
  | .lit _ x d => [(x, d)]
  | .seq a b | .ite _ a b => a.litData ++ b.litData
  | .while _ b => b.litData
  | _ => []

/-- The constant for the literal `d` that the array `x` is given: a string variable can have several. -/
def Fn.litName (f : Fn) (x : String) (d : List (BitVec 8)) : String :=
  match ((f.body.litData.filter (·.1 == x)).eraseDups.map (·.2)).idxOf d with
  | 0 => x
  | k => s!"{x}.{k}"

def GI.text (f : Fn) (l j : Nat) (i : GI) : List String :=
  let r (n : Nat) := s!"%.r{l}.{n}"
  let tag := s!"{l}.{j}"
  match i with
  | .getvar t d x => [s!"{r d} = load {t.text}, ptr {slot t x}"]
  | .size d arr len =>
    let (code, _, n) := f.fetch arr len tag
    code ++ [s!"{r d} = add i64 {n}, 0"]
  | .setvar t x v => [s!"store {t.text} {v.text l}, ptr {slot t x}"]
  | .bin t op d a b => calculating t op (r d) (a.text l) (b.text l) tag
  | .neg t d a => [s!"{r d} = fneg {t.text} {a.text l}"]
  | .fma d a b c =>
    [s!"{r d} = call float @llvm.fma.f32(float {a.text l}, float {b.text l}, float {c.text l})"]
  | .conv a b d v => converting a b (r d) (v.text l) tag
  | .bits a b d v => rebitting a b (r d) (v.text l) tag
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
  | .alloc _ t x n =>
    -- the fields of an array of structs come from one allocation, made for the first
    let (bytes, first) := match f.home x with | some (r, k) => (r.bytes, k == 0) | none => (t.bytes, true)
    if !first then [] else
    [s!"%.o{tag} = icmp uge i64 {n.text l}, 4611686018427387904"] ++ guard s!"%.o{tag}" tag ++
    overflowing "u" "mul" "i64" s!"%.y{tag}" (n.text l) (toString bytes) (tag ++ "y") ++
    [s!"%.d{tag} = call ptr @wyve_pool_alloc(i64 %.y{tag})", s!"store ptr %.d{tag}, ptr %.ptr.{f.base x}",
     s!"store i64 {n.text l}, ptr %.len.{f.base x}"]
  | .name _ _ x a an =>
    if (match f.home x with | some (_, k) => k != 0 | none => false) then [] else
    let (code, start, len) := f.fetch a an tag
    code ++ [s!"store ptr {start}, ptr %.ptr.{f.base x}", s!"store i64 {len}, ptr %.len.{f.base x}"]
  | .lit _ x d => [s!"store ptr @{f.symbol}{f.litName x d}, ptr %.ptr.{x}", s!"store i64 {d.length}, ptr %.len.{x}"]
  | .join _ x a an b bn =>
    let (n, m) := (lenText an, lenText bn)
    [s!"%.y{tag} = add i64 {n}, {m}", s!"%.o{tag} = icmp uge i64 %.y{tag}, 4611686018427387904"] ++ guard s!"%.o{tag}" tag ++
    [s!"%.d{tag} = call ptr @wyve_pool_alloc_raw(i64 %.y{tag})", s!"%.e{tag} = getelementptr inbounds i8, ptr %.d{tag}, i64 {n}",
     s!"call void @llvm.memcpy.p0.p0.i64(ptr %.d{tag}, ptr %{a}, i64 {n}, i1 false)",
     s!"call void @llvm.memcpy.p0.p0.i64(ptr %.e{tag}, ptr %{b}, i64 {m}, i1 false)",
     s!"store ptr %.d{tag}, ptr %.ptr.{x}", s!"store i64 %.y{tag}, ptr %.len.{x}"]
  | .grow _ t x n =>
    -- as with `alloc`, the fields of a struct move together, with the first
    let (bytes, first) := match f.home x with | some (r, k) => (r.bytes, k == 0) | none => (t.bytes, true)
    if !first then [] else
    [s!"%.n{tag} = load i64, ptr {slot .u64 n}", s!"%.o{tag} = icmp uge i64 %.n{tag}, 4611686018427387904"] ++ guard s!"%.o{tag}" tag ++
    [s!"%.h{tag} = load i64, ptr %.len.{f.base x}", s!"%.u{tag} = icmp ugt i64 %.h{tag}, %.n{tag}"] ++ guard s!"%.u{tag}" (tag ++ "u") ++
    -- null after its pool has closed
    [s!"%.f{tag} = load ptr, ptr %.ptr.{f.base x}", s!"%.w{tag} = icmp eq ptr %.f{tag}, null"] ++ guard s!"%.w{tag}" (tag ++ "w") ++
    overflowing "u" "mul" "i64" s!"%.y{tag}" s!"%.n{tag}" (toString bytes) (tag ++ "y") ++
    [s!"%.g{tag} = mul i64 %.h{tag}, {bytes}",
     s!"%.d{tag} = call ptr @wyve_pool_stretch(ptr %.f{tag}, i64 %.g{tag}, i64 %.y{tag}, i1 {f.aloneText x})",
     s!"store ptr %.d{tag}, ptr %.ptr.{f.base x}", s!"store i64 %.n{tag}, ptr %.len.{f.base x}"]
  | .open k => [s!"%.d{tag} = call \{ptr, ptr} @wyve_pool_open()", s!"store \{ptr, ptr} %.d{tag}, ptr %.mark.{k}"]
  | .close k => [s!"%.d{tag} = load \{ptr, ptr}, ptr %.mark.{k}", s!"call void @wyve_pool_close(\{ptr, ptr} %.d{tag})"] ++
    ((f.body.binds.filterMap fun (x, _, level) => if level > k then some [s!"store i64 0, ptr %.len.{f.base x}", s!"store ptr null, ptr %.ptr.{f.base x}"] else none).eraseDups.flatten)

def GT.text (l : Nat) : GT → String
  | .jmp t => s!"br label %.L{t}"
  | .cbr c t e => s!"br i1 {c.text l}, label %.L{t}, label %.L{e}"
  | .ret => "ret void"
  | .retv t v => s!"ret {t.text} {v.text l}"
  | .trap | .call .. | .retp .. | .hand .. => "br label %.trap"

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

/-- An array handed back: where it is, how much there is room for, and how much is in it. -/
def handed : String := "{ptr, i64, i64}"

/-- Those of these arrays that stand for all fields of their struct. -/
def Fn.firsts (f : Fn) (xs : List (String × String)) : List (String × String) :=
  xs.filter fun (x, _) => match f.home x with | some (_, k) => k == 0 | none => true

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
    let (fetched, _, len) := match c.passed x with
      | some a => f.fetch a len tag
      | none => ([], "", lenText len)
    let (code, n) := match factors n with
      | none => ([], if n == "1" then n else size n)
      | some (a, b) => (product s!"%.k{tag}" (size a) (size b), s!"%.k{tag}")
    fetched ++ code ++ [s!"%.f{tag} = icmp ugt i64 {off}, {len}"] ++ guard s!"%.f{tag}" s!"{tag}a" ++
    [s!"%.e{tag} = sub i64 {len}, {off}", s!"%.g{tag} = icmp ugt i64 {n}, %.e{tag}"] ++ guard s!"%.g{tag}" s!"{tag}b"
  -- fields of one array of structs go together, as the pointer to its first
  let first (x : String) : Bool := match f.home x with | some (_, k) => k == 0 | none => true
  let moved := args.mapIdx fun j a => match a with
    | .ptr x v =>
      let v := match v with | .reg _ n => s!"%.r{l}.{n}" | .u64 v => toString v.toNat
      let (code, start, _) := f.fetch x "" s!"{l}.p{j}"
      if first x then code ++ [s!"%.a{l}.{j} = {f.address (((f.elem x).map GTy.stored).getD "; no such array") x start v}"] else []
    | .val _ _ => []
  let arg (j : Nat) : OArg → List String
    | .val t v => [s!"{t.passed} {v.text l}"]
    | .ptr x _ => if first x then [s!"ptr %.a{l}.{j}"] else []
  let ty := if c.bind.isSome then "{ptr, i64}" else if let (some t, _ :: _) := (c.ret, c.also) then aggregate (t :: c.also.map (·.1)) else (c.ret.map GTy.returned).getD "void"
  -- where the callee puts what it hands back
  let backs := (c.takes.filter fun t => first t.1.1).mapIdx fun j t => (s!"%.back.{j}", t)
  let call := s!"call {ty} @{c.fn}({", ".intercalate ((args.mapIdx arg).flatten ++ backs.map fun (b, _) => s!"ptr {b}")})"
  let took := backs.mapIdx fun j (b, (x, _, _), n) =>
    [s!"%.tp{l}.{j} = load ptr, ptr {b}", s!"%.tn{l}.{j}.p = getelementptr {handed}, ptr {b}, i64 0, i32 1", s!"%.tn{l}.{j} = load i64, ptr %.tn{l}.{j}.p",
     s!"%.tc{l}.{j}.p = getelementptr {handed}, ptr {b}, i64 0, i32 2", s!"%.tc{l}.{j} = load i64, ptr %.tc{l}.{j}.p",
     s!"store ptr %.tp{l}.{j}, ptr %.ptr.{f.base x}", s!"store i64 %.tn{l}.{j}, ptr %.len.{f.base x}", s!"store i64 %.tc{l}.{j}, ptr {slot .u64 n}"]
  checks.flatten ++ moved.flatten ++ (if let some (x, _, _) := c.bind then
      [s!"%.v{l} = {call}", s!"%.vp{l} = extractvalue \{ptr, i64} %.v{l}, 0", s!"%.vn{l} = extractvalue \{ptr, i64} %.v{l}, 1",
       s!"store ptr %.vp{l}, ptr %.ptr.{x}", s!"store i64 %.vn{l}, ptr %.len.{x}", s!"store i64 %.vn{l}, ptr {slot .u64 (lengthName x)}"]
    else match c.dst with
    -- in registers, as far as there are enough
    | some (t, x) => if !c.also.isEmpty then s!"%.v{l} = {call}" :: (((t, x) :: c.also).mapIdx fun j (t, x) =>
        [s!"%.v{l}.{j} = extractvalue {ty} %.v{l}, {j}", s!"store {t.text} %.v{l}.{j}, ptr {slot t x}"]).flatten else [s!"%.v{l} = {call}", s!"store {t.text} %.v{l}, ptr {slot t x}"]
    | none => [call]) ++ took.flatten ++ [s!"br label %.L{next}"]

def GBlock.text (f : Fn) (b : GBlock) : String :=
  let frees := (f.bufs.filter (fun x => x.data.isEmpty && (f.onStack x).isNone)).filterMap fun x => match f.home x.name with
    | none => some s!"call void @free(ptr %{x.name})"
    | some (r, k) => if k = 0 then some s!"call void @free(ptr %{r.base})" else none
  let l := b.label
  let told := if f.marked then tellAll b.code else []
  let say (s : String) := if f.marked then ["; ?" ++ s] else []
  let lines := (b.code.mapIdx fun j i => told[j]?.getD [] ++ (if f.marked then (match i with | .assume a _ => if a.startsWith "@" then [] else i.text f l j | _ => i.text f l j) else i.text f l j)).flatten ++ match b.term with
    | .call c args next => say (if c.checks.isEmpty then "" else s!"`{c.fn.replace "$" "."}` gets as much of each array as it asks for") ++ callText f l c args next
    | .hand v xs more =>
      let puts := (f.firsts xs).mapIdx fun j (x, n) =>
        let t := s!"{l}.{j}"
        [s!"%.hp{t} = load ptr, ptr %.ptr.{f.base x}", s!"%.hg{t} = icmp eq ptr %.hp{t}, null"] ++ guard s!"%.hg{t}" s!"{l}.h{j}" ++
        [s!"%.hn{t} = load i64, ptr %.len.{f.base x}", s!"%.hc{t} = load i64, ptr {slot .u64 n}", s!"store ptr %.hp{t}, ptr %.hand.{j}",
         s!"%.hn{t}.p = getelementptr {handed}, ptr %.hand.{j}, i64 0, i32 1", s!"store i64 %.hn{t}, ptr %.hn{t}.p",
         s!"%.hc{t}.p = getelementptr {handed}, ptr %.hand.{j}, i64 0, i32 2", s!"store i64 %.hc{t}, ptr %.hc{t}.p"]
      puts.flatten ++ frees ++ (match v with
        | none => ["ret void"]
        | some (t, x) => if !more.isEmpty then
            let all := (t, x) :: more
            let ty := aggregate (all.map (·.1))
            (all.mapIdx fun j (t, x) => [s!"%.hv{l}.{j} = load {t.text}, ptr {slot t x}",
              s!"%.hw{l}.{j} = insertvalue {ty} {if j = 0 then "poison" else s!"%.hw{l}.{j - 1}"}, {t.text} %.hv{l}.{j}, {j}"]).flatten ++
            [s!"ret {ty} %.hw{l}.{more.length}"]
          else [s!"%.hv{l} = load {t.text}, ptr {slot t x}", s!"ret {t.text} %.hv{l}"])
    | .ret | .retv .. => frees ++ [b.term.text l]
    | .retp arr len off n =>
      let (code, start, len) := f.fetch arr len s!"{l}.r"
      let elem := ((f.elem arr).map GTy.stored).getD "; no such array"
      say s!"what is returned lies within `{shownName arr}`" ++ code ++ [s!"%.off{l} = load i64, ptr {slot .u64 off}", s!"%.n{l} = load i64, ptr {slot .u64 n}",
        s!"%.f{l} = icmp ugt i64 %.off{l}, {len}"] ++ guard s!"%.f{l}" s!"{l}.ra" ++
      [s!"%.e{l} = sub i64 {len}, %.off{l}", s!"%.g{l} = icmp ugt i64 %.n{l}, %.e{l}"] ++ guard s!"%.g{l}" s!"{l}.rb" ++
      frees ++ [s!"%.at{l} = {f.address elem arr start s!"%.off{l}"}", s!"%.r1{l} = insertvalue \{ptr, i64} undef, ptr %.at{l}, 0",
        s!"%.r2{l} = insertvalue \{ptr, i64} %.r1{l}, i64 %.n{l}, 1", s!"ret \{ptr, i64} %.r2{l}"]
    | t => [t.text l]
  s!".L{l}:\n" ++ String.join (lines.map fun s => if s.endsWith ":" then s ++ "\n" else s!"  {s}\n")

def GS.locals : GS → List (GTy × String)
  | .set t x _ => [(t, x)]
  | .hand _ _ more => more
  | .call c => c.dst.toList ++ c.also ++ (c.bind.toList.map fun (x, _, _) => (.u64, lengthName x)) ++ c.takes.map fun t => (.u64, t.2)
  | .retp _ _ off n => [(.u64, off), (.u64, n)]
  | .seq a b | .ite _ a b => a.locals ++ b.locals
  | .while _ b => b.locals
  | _ => []

/-- How deep its pools go. -/
def GS.pools : GS → Nat
  | .open k => k + 1
  | .seq a b | .ite _ a b => max a.pools b.pools
  | .while _ b => b.pools
  | _ => 0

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
  (if f.marked then [s!"; @{f.line}", s!"; ?there is memory for `{shownName b.name}`"] else []) ++ (code.mapIdx fun j i => i.text f l j).flatten ++
  [s!"%{b.size} = add i64 {r.text l}, 0", s!"%.b{l} = icmp uge i64 %{b.size}, 4611686018427387904"] ++
  guard s!"%.b{l}" s!"b{l}" ++
  -- one element more, so that an empty buffer still has an address
  [s!"%.m{l} = add i64 %{b.size}, 1", s!"%{name} = call ptr @calloc(i64 %.m{l}, i64 {bytes})",
   s!"%.e{l} = icmp eq ptr %{name}, null"] ++ guard s!"%.e{l}" s!"e{l}"

/-- Constant bytes, outside the function. -/
def constant (f : Fn) (name : String) (data : List (BitVec 8)) : String :=
  let digit (n : Nat) := (hexDigitRepr n).toUpper
  s!"@{f.symbol}{name} = private unnamed_addr constant [{data.length} x i8] c\"" ++
    String.join (data.map fun x => s!"\\{digit (x.toNat / 16)}{digit (x.toNat % 16)}") ++ "\"\n"

/-- The loops that write some fields of structs and not the others, by the block that jumps back. LLVM
    may gather the fields into vectors there, only to take them apart again for each struct; four
    rounds side by side are faster. That is asked for by metadata, which changes no meaning. -/
def Fn.scattered (f : Fn) (blocks : List GBlock) : List Nat :=
  blocks.zipIdx.filterMap fun (b, q) => match b.term with
    | .jmp s => do
      let p ← blocks.findIdx? (·.label == s)
      if p > q then none else
      let round := (blocks.drop p).take (q + 1 - p)
      let straight := (round.drop 1).all fun x => match x.term with
        | .jmp t => (x.label == b.label) || (blocks.findIdx? (·.label == t)).any (· > p)
        | _ => false
      let simple := round.all fun x => x.code.all fun | .alloc .. | .grow .. | .join .. | .lit .. | .name .. | .open _ | .close _ => false | _ => true
      let stored := round.flatMap fun x => x.code.filterMap fun | .store _ arr _ _ _ => some arr | _ => none
      let some' := !stored.isEmpty && stored.all fun a => match f.home a with
        | some (r, _) => r.fields.length ≥ 3 && !r.names.all stored.contains
        | none => false
      if straight && simple && some' then some b.label else none
    | _ => none

/-- The blocks that jump back: one for each loop that is not of the prelude. How fast the very same loop is
    depends on where it comes to lie, by up to a half, and so on whatever stands before it. These start at a
    multiple of 32 bytes. Not so the comparisons in the prelude, which mostly end in their first round: the way
    to it would be longer. -/
def Fn.loops (f : Fn) (blocks : List GBlock) : List Nat :=
  if preludeNames.contains f.iface then [] else
  let place := Std.HashMap.ofList (blocks.mapIdx fun k b => (b.label, k))
  blocks.zipIdx.filterMap fun (b, q) => match b.term with
    | .jmp s => if (place[s]?).any (· ≤ q) then some b.label else none
    | _ => none

/-- Does it end with the question of `GS.brief`, whether a number is small? Nearly all are. -/
def GBlock.asksSmall (b : GBlock) : Bool :=
  match b.term, b.code.reverse with
  | .cbr .., .cmp .i64 .eq _ _ (.i64 z) :: .bin .i64 .shr _ _ (.i64 n) :: _ => z == 0 && n == 48
  | _, _ => false

/-- Or with that of `GS.calmly`, whether numbers are from 0 to 2^31 or 2^23, before several rounds? -/
def GBlock.asksMany (b : GBlock) : Bool :=
  match b.term, b.code.reverse with
  | .cbr .., .cmp .i64 .eq _ _ (.i64 z) :: .bin .i64 .shr _ _ (.i64 n) :: _ => z == 0 && (n == 31 || n == 23)
  | _, _ => false

/-- The loops with that question in them, by the block that jumps back. LLVM does not make several rounds of
    one that may trap by itself, and on x86 two rounds are felt where one is so short. -/
def askingLoops (blocks : List GBlock) (loops : List Nat) : List Nat :=
  loops.filter fun l => match blocks.findIdx? (·.label == l) with
    | none => false
    | some q => (blocks.drop q).head?.any fun b => match b.term with
      | .jmp s => match blocks.findIdx? (·.label == s) with
        | some p => let inside := (blocks.drop p).take (q + 1 - p); inside.any (·.asksSmall) && !inside.any (·.asksMany)
        | none => false
      | _ => false

/-- Functions of the prelude that are always put in place. LLVM takes the reading of eight bytes for
    eight times the work it turns out to be, and so would call them. -/
def alwaysInPlace : List String := ["WYVString__isEqualToString_", "WYVString__orderBefore_", "WYVString__orderShort_", "WYVBytes_manySame_and_count_"]

/-- Never put in place: what is seldom needed, and would make its caller save registers each time. -/
def neverInPlace : List String := ["WYVString__orderUneven_", "WYVBytes_same_and_count_", "WYVBytes_restSame_and_count_"]

/-- The first bytes of a string as one number, by one load. The prelude says it byte by byte, with a check of each;
    LLVM makes the same of that, but it took a third of the time that a comparison of strings takes to compile.
    That this spells the text of the prelude, on a little-endian machine, is trusted, and tested. -/
def wholeLoads : List (String × Nat × Bool) :=
  [("WYVString__eight", 8, false), ("WYVString__eightInOrder", 8, true), ("WYVString__fourInOrder", 4, true)]

def wholeLoad (f : Fn) (bytes : Nat) (turned : Bool) : String :=
  let t := s!"i{8 * bytes}"
  (if f.marked then s!"; @{f.line}\n; ?there are {bytes} bytes\n" else "") ++
  s!"  %.few = icmp ult i64 %self.length, {bytes}\n  br i1 %.few, label %.trap, label %.there\n.there:\n  %.v = load {t}, ptr %self.bytes, align 1\n" ++
  (if turned then s!"  %.t = call {t} @llvm.bswap.{t}({t} %.v)\n" else s!"  %.t = add {t} %.v, 0\n") ++
  (if bytes = 8 then "  ret i64 %.t\n" else s!"  %.w = zext {t} %.t to i64\n  ret i64 %.w\n") ++
  ".trap:\n  call void @llvm.trap()\n  unreachable\n}\n"

/-- Locals start at zero, as in the model; every use follows an assignment. -/
def emitFn (f : Fn) (sme : Bool) (md : Option Nat := none) : String × List String :=
  let args := f.params.filterMap fun p => p.ty.scalar.map fun t => (t, p.name)
  -- a parameter that is assigned to has its place already
  let locals := f.body.locals.eraseDups.filter (!args.contains ·)
  let blocks := lowerFn f
  let scattered := if md.isSome then f.scattered blocks else []
  let loops := if md.isSome then f.loops blocks ++ scattered.filter (fun l => !(f.loops blocks).contains l) else []
  let block (b : GBlock) : String :=
    let t := b.text f
    match loops.findIdx? (· == b.label) with
    | some k => (t.dropEnd 1).toString ++ s!", !llvm.loop !{md.getD 0 + k}\n"
    | none => if md.isSome && b.asksSmall then (t.dropEnd 1).toString ++ s!", !prof !{md.getD 0 + loops.length + 4}\n" else t
  let knobs := md.getD 0 + loops.length
  let twoRounds := askingLoops blocks loops
  let marks := if loops.isEmpty && !(md.isSome && blocks.any (·.asksSmall)) then [] else
    loops.mapIdx (fun k l => s!"distinct !\{!{md.getD 0 + k}, !{knobs}{if scattered.contains l && scatter != .free then s!", !{knobs + 1}, !{knobs + 2}" else ""}{if twoRounds.contains l then s!", !{knobs + 3}" else ""}}") ++
      [s!"!\{!\"llvm.loop.align\", i32 {if x86 && blocks.any (·.asksMany) then 64 else 32}}", "!{!\"llvm.loop.vectorize.width\", i32 1}", s!"!\{!\"llvm.loop.interleave.count\", i32 {if scatter = .four then 4 else 1}}",
       "!{!\"llvm.loop.unroll.count\", i32 2}", "!{!\"branch_weights\", i32 1000, i32 1}"]
  let top := (blocks.map (·.label)).foldl max 0 + 1
  let sizes := (f.bounds.map (·.2)).eraseDups.flatMap fun n => match factors n with
    | none => []
    | some (a, b) => product (lenText n) s!"%{a}" s!"%{b}"
  let alloc := sizes ++ (f.bufs.mapIdx fun i b => b.text f (top + i)).flatten
  let backs := (f.body.calls.map fun c => (f.firsts (c.takes.map fun t => (t.1.1, t.2))).length).foldl max 0
  let params := ", ".intercalate (f.params.filterMap (Param.textFn f) ++ (f.firsts f.hands).mapIdx fun j _ => s!"ptr noalias %.hand.{j}")
  let unit := if sme then f.toSme? else none
  let passed := ", ".intercalate (f.params.map fun (p : Param) => (p.ty.scalar.map GTy.passed).getD "ptr" ++ " %" ++ p.name)
  let plain := if unit.isSome then none else match f.accel with | some (.product ..) => f.toProduct? | _ => none
  let way := (unit.map (emitGuard · passed)).getD ((plain.map (emitVecGuard · passed)).getD "")
  let zero : GTy → String | .f32 | .f64 => "0.0" | .bool => "false" | _ => "0"
  let entry := (args ++ locals).map (fun (t, x) => s!"  {slot t x} = alloca {t.text}\n") ++
    args.map (fun (t, x) => s!"  store {t.text} %{x}, ptr {slot t x}\n") ++
    locals.map (fun (t, x) => s!"  store {t.text} {zero t}, ptr {slot t x}\n") ++
    ((f.body.binds.map fun b => f.base b.1).eraseDups.map fun x =>
      s!"  %.ptr.{x} = alloca ptr\n  store ptr null, ptr %.ptr.{x}\n  %.len.{x} = alloca i64\n  store i64 0, ptr %.len.{x}\n") ++
    (List.range f.body.pools).map fun k => s!"  %.mark.{k} = alloca \{ptr, ptr}\n"
  let entry := entry ++ (List.range backs).map fun j => s!"  %.back.{j} = alloca {handed}\n"
  let entry := (f.bufs.filterMap fun b => (f.onStack b).bind fun (n, type) =>
    let line (x : String) := s!"  %{x} = alloca [{n} x {type}], align 16\n"
    match f.home b.name with
    | none => some (line b.name)
    | some (r, k) => if k = 0 then some (line r.base) else none) ++ entry
  -- one for all objects of a program or library, and not to be seen outside: then a call goes there directly.
  -- What prints may be asked for by C as well.
  let shared := if f.iface == outputName then "weak_odr " else if preludeNames.contains f.iface then "weak_odr hidden " else ""
  (s!"\n; function {f.iface} [{f.selector}]\n" ++ String.join (((f.bufs.filter fun b => !b.data.isEmpty).map fun b => constant f b.name b.data) ++ f.body.litData.eraseDups.map fun (x, d) => constant f (f.litName x d) d) ++ s!"define {shared}{if f.gives.isSome then "{ptr, i64}" else if let (some t, _ :: _) := (f.ret, f.also) then aggregate (t :: f.also) else (f.ret.map GTy.returned).getD "void"} @{f.symbol}(" ++
    params ++ ") nounwind " ++ (if f.accel == some .near || f.accel == some .order then "inlinehint " else "") ++ (if alwaysInPlace.contains f.symbol then "alwaysinline " else if neverInPlace.contains f.symbol then "noinline " else "") ++ (if unit.isSome then "\"target-features\"=\"+sme\" " else "") ++
    -- x86 keeps what it has decoded by blocks of 64 bytes: a loop took up to 15% longer, or not, by what stood before the function
    (if x86 then "align 64 " else "") ++ "{\n.entry:\n" ++
    if let some k := f.toScan? then k.u.text k.wide k.far ++ "}\n" else
    if let some (_, bytes, turned) := wholeLoads.find? (·.1 == f.symbol) then wholeLoad f bytes turned else
    String.join entry ++
    way ++ String.join (alloc.map fun s => if s.endsWith ":" then s ++ "\n" else s!"  {s}\n") ++
    "  br label %.L0\n" ++ String.join (blocks.map block) ++
    ".trap:\n  call void @llvm.trap()\n  unreachable\n}\n" ++ (unit.map (emitUnits · params passed)).getD ((plain.map (emitVec · params)).getD ""), marks)

/-- `Sys.print`: hand the bytes to the system, which may take them in parts. An
    output that takes no more traps.

    A program of its own that does not write to a terminal collects them first, 64 kB at a
    time. They are written when `main` returns and before a trap, by `wyve_stop`. Called
    from another language, nothing is collected, as that may print too: then the memory for
    it counts as full, so that one comparison decides. Pieces of a line are short, so they
    are copied by two moves that overlap, without a call. -/
def emitPrint : String :=
  let two (w : Nat) (next : String) :=
    let l := s!"w{w}"
    let t := s!"i{8 * w}"
    s!"{l}:\n  %{l}.c = icmp uge i64 %n, {w}\n  br i1 %{l}.c, label %{l}.y, label %{next}\n{l}.y:\n" ++
    s!"  %{l}.o = sub i64 %n, {w}\n  %{l}.from = getelementptr i8, ptr %from, i64 %{l}.o\n  %{l}.to = getelementptr i8, ptr %to, i64 %{l}.o\n" ++
    s!"  %{l}.a = load {t}, ptr %from, align 1\n  %{l}.b = load {t}, ptr %{l}.from, align 1\n" ++
    s!"  store {t} %{l}.a, ptr %to, align 1\n  store {t} %{l}.b, ptr %{l}.to, align 1\n  ret void\n"
  "
define internal void @wyve_out_copy(ptr noalias %to, ptr %from, i64 %n) nounwind alwaysinline {
  %long = icmp ugt i64 %n, 32
  br i1 %long, label %call, label %w16
call:
  call void @llvm.memcpy.p0.p0.i64(ptr %to, ptr %from, i64 %n, i1 false)
  ret void
" ++ two 16 "w8" ++ two 8 "w4" ++ two 4 "w2" ++ two 2 "w1" ++ "w1:
  %one = icmp eq i64 %n, 1
  br i1 %one, label %w1.y, label %none
w1.y:
  %byte = load i8, ptr %from
  store i8 %byte, ptr %to
  ret void
none:
  ret void
}
" ++ "
; standard output
@wyve_out_on = weak global i8 0
@wyve_out_used = weak global i64 65536
@wyve_out = weak global [65536 x i8] zeroinitializer, align 16

define weak_odr void @wyve_out_write(ptr %text.bytes, i64 %text.length) nounwind noinline {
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

; empty before it is written: if that traps, it is not tried again
define weak_odr void @wyve_out_flush() nounwind noinline {
  %on = load i8, ptr @wyve_out_on
  %direct = icmp eq i8 %on, 0
  br i1 %direct, label %done, label %some
some:
  %n = load i64, ptr @wyve_out_used
  store i64 0, ptr @wyve_out_used
  call void @wyve_out_write(ptr @wyve_out, i64 %n)
  ret void
done:
  ret void
}

define weak_odr void @wyve_stop() nounwind noinline cold noreturn {
  call void @wyve_out_flush()
  call void @llvm.trap()
  unreachable
}

; there is no room, or nothing is collected
define weak_odr void @wyve_out_full(ptr %text.bytes, i64 %text.length) nounwind noinline cold {
  call void @wyve_out_flush()
  %used = load i64, ptr @wyve_out_used
  %then = add i64 %used, %text.length
  %fits = icmp ule i64 %then, 65536
  br i1 %fits, label %add, label %now
add:
  call void @llvm.memcpy.p0.p0.i64(ptr @wyve_out, ptr %text.bytes, i64 %text.length, i1 false)
  store i64 %then, ptr @wyve_out_used
  ret void
now:
  call void @wyve_out_write(ptr %text.bytes, i64 %text.length)
  ret void
}

define weak_odr void @WYVOutput_print_(ptr %text.bytes, i64 %text.length) nounwind {
  %used = load i64, ptr @wyve_out_used
  %then = add i64 %used, %text.length
  %fits = icmp ule i64 %then, 65536
  br i1 %fits, label %add, label %full
add:
  %to = getelementptr inbounds i8, ptr @wyve_out, i64 %used
  call void @wyve_out_copy(ptr %to, ptr %text.bytes, i64 %text.length)
  store i64 %then, ptr @wyve_out_used
  ret void
full:
  call void @wyve_out_full(ptr %text.bytes, i64 %text.length)
  ret void
}
"

/-- The program's arguments, which `main` leaves there. -/
def emitArguments : String := "\n@wyve_argc = weak global i64 0\n@wyve_argv = weak global ptr null\n"

/-- The other requests, by name. Standard output comes first if some was collected, so that
    the system sees everything in the order in which it was asked. An answer below 0 says
    that it could not be done. A path with a zero byte in it, or of 4096 bytes and more, is
    none. -/
def emitSystem (prints : Bool) : List (String × String) :=
  let flush := if prints then "  call void @wyve_out_flush()\n" else ""
  let text := "ptr %text.bytes, i64 %text.length"
  let opening (op : Sys) (call : String) := (op.symbol, s!"
define weak_odr i64 @{op.symbol}({text}) nounwind noinline \{
  %path = alloca [4096 x i8]
{flush}  %short = icmp ult i64 %text.length, 4096
  br i1 %short, label %look, label %none
look:
  %zero = call ptr @memchr(ptr %text.bytes, i32 0, i64 %text.length)
  %clean = icmp eq ptr %zero, null
  br i1 %clean, label %copy, label %none
copy:
  call void @llvm.memcpy.p0.p0.i64(ptr %path, ptr %text.bytes, i64 %text.length, i1 false)
  %end = getelementptr i8, ptr %path, i64 %text.length
  store i8 0, ptr %end
{call}
  %r = sext i32 %fd to i64
  ret i64 %r
none:
  ret i64 -1
}
")
  let reading (op : Sys) (params : String) (from' : String) := (op.symbol, s!"
define weak_odr i64 @{op.symbol}({params}ptr %into, i64 %count) nounwind noinline \{
{flush}  %some = icmp ult i64 %count, 1073741824
  %n = select i1 %some, i64 %count, i64 1073741824
  %r = call i64 @read(i32 {from'}, ptr %into, i64 %n)
  ret i64 %r
}
")
  let writing (head : String) (fd : String) (good bad : String) := s!"
{head} nounwind noinline \{
entry:
{flush}  br label %next
next:
  %p = phi ptr [ %text.bytes, %entry ], [ %p2, %on ]
  %n = phi i64 [ %text.length, %entry ], [ %n2, %on ]
  %done = icmp eq i64 %n, 0
  br i1 %done, label %end, label %more
more:
  %some = icmp ult i64 %n, 1073741824
  %now = select i1 %some, i64 %n, i64 1073741824
  %w = call i64 @write(i32 {fd}, ptr %p, i64 %now)
  %ok = icmp sgt i64 %w, 0
  br i1 %ok, label %on, label %bad
on:
  %p2 = getelementptr i8, ptr %p, i64 %w
  %n2 = sub i64 %n, %w
  br label %next
end:
  {good}
bad:
  {bad}
}
"
  let argument (op : Sys) (params rest : String) := (op.symbol, s!"
define weak_odr i64 @{op.symbol}(i64 %index{params}) nounwind noinline \{
  %argc = load i64, ptr @wyve_argc
  %there = icmp ult i64 %index, %argc
  br i1 %there, label %look, label %none
look:
  %argv = load ptr, ptr @wyve_argv
  %at = getelementptr ptr, ptr %argv, i64 %index
  %from = load ptr, ptr %at
  %length = call i64 @strlen(ptr %from)
{rest}none:
  ret i64 -1
}
")
  [opening .openToRead "  %fd = call i32 (ptr, i32, ...) @open(ptr %path, i32 0)",
   opening .create "  %fd = call i32 @creat(ptr %path, i32 438)",
   -- `fopen`, as the numbers that `open` takes differ between systems
   opening .openToAppend "  %file = call ptr @fopen(ptr %path, ptr @wyve_append)
  %opened = icmp ne ptr %file, null
  br i1 %opened, label %keep, label %none
keep:
  %its = call i32 @fileno(ptr %file)
  %fd = call i32 @dup(i32 %its)
  %closed = call i32 @fclose(ptr %file)",
   reading .read "i64 %file, " "%fd" |> fun (n, t) => (n, t.replace "  %r = call" "  %fd = trunc i64 %file to i32\n  %r = call"),
   reading .input "" "0",
   (Sys.write.symbol, writing s!"define weak_odr i64 @{Sys.write.symbol}(i64 %file, {text})" "%fd" "ret i64 0" "ret i64 -1"
      |>.replace "entry:\n" "entry:\n  %fd = trunc i64 %file to i32\n"),
   (Sys.complain.symbol, writing s!"define weak_odr void @{Sys.complain.symbol}({text})" "2" "ret void" "ret void"),
   -- from here to the end; what has no end to go to, like a pipe, says -1
   (Sys.left.symbol, s!"
define weak_odr i64 @{Sys.left.symbol}(i64 %file) nounwind noinline \{
{flush}  %fd = trunc i64 %file to i32
  %here = call i64 @lseek(i32 %fd, i64 0, i32 1)
  %seeks = icmp sge i64 %here, 0
  br i1 %seeks, label %look, label %none
look:
  %end = call i64 @lseek(i32 %fd, i64 0, i32 2)
  %back = call i64 @lseek(i32 %fd, i64 %here, i32 0)
  %r = sub i64 %end, %here
  ret i64 %r
none:
  ret i64 -1
}
"),
   (Sys.close.symbol, s!"
define weak_odr i64 @{Sys.close.symbol}(i64 %file) nounwind noinline \{
{flush}  %fd = trunc i64 %file to i32
  %c = call i32 @close(i32 %fd)
  %r = sext i32 %c to i64
  ret i64 %r
}
"),
   (Sys.argumentCount.symbol, s!"
define weak_odr i64 @{Sys.argumentCount.symbol}() nounwind noinline \{
  %argc = load i64, ptr @wyve_argc
  ret i64 %argc
}
"),
   argument .argumentLength "" "  ret i64 %length\n",
   argument .argument ", ptr %into, i64 %count" "  %some = icmp ult i64 %count, %length
  %n = select i1 %some, i64 %count, i64 %length
  call void @llvm.memcpy.p0.p0.i64(ptr %into, ptr %from, i64 %n, i1 false)
  ret i64 %n
"]

def systemDeclarations : List (String × String) :=
  [("@memchr", "declare ptr @memchr(ptr, i32, i64)"), ("@open", "declare i32 @open(ptr, i32, ...)"), ("@creat", "declare i32 @creat(ptr, i32)"),
   ("@fopen", "declare ptr @fopen(ptr, ptr)"), ("@fileno", "declare i32 @fileno(ptr)"), ("@dup", "declare i32 @dup(i32)"), ("@fclose", "declare i32 @fclose(ptr)"),
   ("@lseek", "declare i64 @lseek(i32, i64, i32)"), ("@read", "declare i64 @read(i32, ptr, i64)"), ("@close", "declare i32 @close(i32)"), ("@strlen", "declare i64 @strlen(ptr)"),
   ("@wyve_append", "@wyve_append = private unnamed_addr constant [3 x i8] c\"ab\\00\"")]

/-- What makes a program of a module with `int main(void)`: the system calls this. -/
def emitMain (prints args : Bool) : String :=
  let head := if args then "i32 %argc, ptr %argv" else ""
  let keep := if args then "  %count = sext i32 %argc to i64\n  store i64 %count, ptr @wyve_argc\n  store ptr %argv, ptr @wyve_argv\n" else ""
  if !prints then
    s!"\ndefine i32 @main({head}) \{\n{keep}  %r = call i32 @{programName}_main()\n  ret i32 %r\n}\n"
  else
    s!"\ndefine i32 @main({head}) \{\n{keep}  %tty = call i32 @isatty(i32 1)\n  %file = icmp eq i32 %tty, 0\n  %on = zext i1 %file to i8\n" ++
    s!"  store i8 %on, ptr @wyve_out_on\n  %used = select i1 %file, i64 0, i64 65536\n  store i64 %used, ptr @wyve_out_used\n  %r = call i32 @{programName}_main()\n  call void @wyve_out_flush()\n  ret i32 %r\n}\ndeclare i32 @isatty(i32)\n"

/-- The pools' memory: chunks, each used from its start on, the newest first in a list.
    A mark is how far the newest had come. Closing a pool frees the chunks since and takes
    up the rest where it was, so nothing is freed one by one. Each thread has its own.

    A chunk is `{chunk before it, its own end}` and then what it holds. It is zero when it is
    new, and `high` says how far it has been used since, so that only what is used again has
    to be zeroed. One large chunk is kept for whoever needs one next, in the whole program
    and not in each thread, which might end without giving it back. The size of a chunk can be set from outside, which the oracle does to give
    every array a chunk to itself. -/
def poolRuntime : String := "
; pools
%wyve.pool = type { ptr, ptr, ptr, ptr } ; next free byte, end, newest chunk, zero from here on
@wyve_pool = weak_odr thread_local global %wyve.pool zeroinitializer
@wyve_pool_chunk = weak global i64 65536
@wyve_pool_spare = weak global ptr null

define weak_odr void @wyve_pool_keep(ptr %c) nounwind noinline cold {
  %least = load i64, ptr @wyve_pool_chunk
  %c.end = getelementptr i8, ptr %c, i64 8
  %end = load ptr, ptr %c.end
  %a = ptrtoint ptr %c to i64
  %b = ptrtoint ptr %end to i64
  %size = sub i64 %b, %a
  %each = icmp eq i64 %least, 0
  %much = icmp ugt i64 %size, 67108864
  %no = or i1 %each, %much
  br i1 %no, label %give, label %swap
swap:
  %old = atomicrmw xchg ptr @wyve_pool_spare, ptr %c acq_rel
  %none = icmp eq ptr %old, null
  br i1 %none, label %done, label %which
which:
  %o.end = getelementptr i8, ptr %old, i64 8
  %oe = load ptr, ptr %o.end
  %oa = ptrtoint ptr %old to i64
  %ob = ptrtoint ptr %oe to i64
  %osize = sub i64 %ob, %oa
  %larger = icmp ugt i64 %osize, %size
  br i1 %larger, label %again, label %drop
again:
  %other = atomicrmw xchg ptr @wyve_pool_spare, ptr %old acq_rel
  br label %drop
drop:
  %out = phi ptr [ %old, %which ], [ %other, %again ]
  call void @free(ptr %out)
  ret void
give:
  call void @free(ptr %c)
  ret void
done:
  ret void
}

; a chunk of at least so many bytes
define weak_odr ptr @wyve_pool_get(i64 %size) nounwind noinline cold {
  %spare = atomicrmw xchg ptr @wyve_pool_spare, ptr null acq_rel
  %none = icmp eq ptr %spare, null
  br i1 %none, label %new, label %look
look:
  %s.end = getelementptr i8, ptr %spare, i64 8
  %end = load ptr, ptr %s.end
  %a = ptrtoint ptr %spare to i64
  %b = ptrtoint ptr %end to i64
  %has = sub i64 %b, %a
  %will = icmp uge i64 %has, %size
  br i1 %will, label %use, label %back
use:
  ret ptr %spare
back:
  call void @wyve_pool_keep(ptr %spare)
  br label %new
new:
  %c = call ptr @calloc(i64 1, i64 %size)
  %empty = icmp eq ptr %c, null
  br i1 %empty, label %trap, label %fill
fill:
  %c.end = getelementptr i8, ptr %c, i64 8
  %e = getelementptr i8, ptr %c, i64 %size
  store ptr %e, ptr %c.end
  %c.high = getelementptr i8, ptr %c, i64 16
  %at = getelementptr i8, ptr %c, i64 32
  store ptr %at, ptr %c.high
  ret ptr %c
trap:
  call void @llvm.trap()
  unreachable
}

; `up` bytes in a new chunk, with room for `want` in all
define weak_odr noalias ptr @wyve_pool_grow(ptr %s, i64 %up, i64 %want, i1 %zeroed) nounwind noinline cold {
  %least = load i64, ptr @wyve_pool_chunk
  %few = icmp ult i64 %want, %least
  %most = select i1 %few, i64 %least, i64 %want
  %alone = icmp eq i64 %least, 0
  %room = select i1 %alone, i64 %up, i64 %most
  %size = add i64 %room, 32
  %bad = icmp ult i64 %size, %room
  br i1 %bad, label %trap, label %get
get:
  %c = call ptr @wyve_pool_get(i64 %size)
  %newest = getelementptr %wyve.pool, ptr %s, i64 0, i32 2
  %old = load ptr, ptr %newest
  store ptr %old, ptr %c
  %c.end = getelementptr i8, ptr %c, i64 8
  %end = load ptr, ptr %c.end
  store ptr %c, ptr %newest
  %at = getelementptr i8, ptr %c, i64 32
  %cur = getelementptr i8, ptr %at, i64 %up
  store ptr %cur, ptr %s
  %s.end = getelementptr %wyve.pool, ptr %s, i64 0, i32 1
  store ptr %end, ptr %s.end
  %c.high = getelementptr i8, ptr %c, i64 16
  %zero = load ptr, ptr %c.high
  %high = getelementptr %wyve.pool, ptr %s, i64 0, i32 3
  store ptr %zero, ptr %high
  %used = icmp ult ptr %at, %zero
  %must = and i1 %used, %zeroed
  br i1 %must, label %clear, label %done
clear:
  call void @llvm.memset.p0.i64(ptr align 16 %at, i8 0, i64 %up, i1 false)
  br label %done
done:
  ret ptr %at
trap:
  call void @llvm.trap()
  unreachable
}

define weak_odr noalias ptr @wyve_pool_alloc(i64 %bytes) nounwind {
  %s = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool)
  %more = add i64 %bytes, 15
  %bad = icmp ult i64 %more, %bytes
  br i1 %bad, label %trap, label %fine
fine:
  %up = and i64 %more, -16
  %cur = load ptr, ptr %s
  %s.end = getelementptr %wyve.pool, ptr %s, i64 0, i32 1
  %end = load ptr, ptr %s.end
  %a = ptrtoint ptr %cur to i64
  %b = ptrtoint ptr %end to i64
  %left = sub i64 %b, %a
  ; also for nothing at all when there is no chunk yet: null is for an array that is gone
  %full = icmp ule i64 %left, %up
  br i1 %full, label %grow, label %take
take:
  %next = getelementptr i8, ptr %cur, i64 %up
  store ptr %next, ptr %s
  %high = getelementptr %wyve.pool, ptr %s, i64 0, i32 3
  %zero = load ptr, ptr %high
  %used = icmp ult ptr %cur, %zero
  br i1 %used, label %clear, label %clean
clear:
  call void @llvm.memset.p0.i64(ptr align 16 %cur, i8 0, i64 %up, i1 false)
  br label %clean
clean:
  ret ptr %cur
grow:
  %new = call ptr @wyve_pool_grow(ptr %s, i64 %up, i64 %up, i1 true)
  ret ptr %new
trap:
  call void @llvm.trap()
  unreachable
}

; the first one makes the first chunk, or every pool would make and free its own
define weak_odr {ptr, ptr} @wyve_pool_open() nounwind {
  %s = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool)
  %newest = getelementptr %wyve.pool, ptr %s, i64 0, i32 2
  %have = load ptr, ptr %newest
  %none = icmp eq ptr %have, null
  br i1 %none, label %first, label %mark
first:
  %new = call ptr @wyve_pool_grow(ptr %s, i64 0, i64 0, i1 true)
  br label %mark
mark:
  %cur = load ptr, ptr %s
  %c = load ptr, ptr %newest
  %m = insertvalue {ptr, ptr} undef, ptr %cur, 0
  %m2 = insertvalue {ptr, ptr} %m, ptr %c, 1
  ret {ptr, ptr} %m2
}

define weak_odr void @wyve_pool_close({ptr, ptr} %m) nounwind {
  %s = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool)
  %cur = extractvalue {ptr, ptr} %m, 0
  %chunk = extractvalue {ptr, ptr} %m, 1
  %newest = getelementptr %wyve.pool, ptr %s, i64 0, i32 2
  %high = getelementptr %wyve.pool, ptr %s, i64 0, i32 3
  %came = load ptr, ptr %s
  store ptr %cur, ptr %s
  %first = load ptr, ptr %newest
  %same = icmp eq ptr %first, %chunk
  %was = load ptr, ptr %high
  %past = icmp ugt ptr %came, %was
  %now = select i1 %past, ptr %came, ptr %was
  br i1 %same, label %here, label %newer
here:
  store ptr %now, ptr %high
  ret void
newer:
  br label %drop
drop:
  %c = phi ptr [ %first, %newer ], [ %before, %drop ]
  ; of the newest it is known how far it was used
  %c.used = phi ptr [ %now, %newer ], [ null, %drop ]
  %before = load ptr, ptr %c
  %d.end = getelementptr i8, ptr %c, i64 8
  %all = load ptr, ptr %d.end
  %unknown = icmp eq ptr %c.used, null
  %until = select i1 %unknown, ptr %all, ptr %c.used
  %c.high = getelementptr i8, ptr %c, i64 16
  store ptr %until, ptr %c.high
  call void @wyve_pool_keep(ptr %c)
  %last = icmp eq ptr %before, %chunk
  br i1 %last, label %back, label %drop
back:
  store ptr %chunk, ptr %newest
  %c.end = getelementptr i8, ptr %chunk, i64 8
  %end = load ptr, ptr %c.end
  %s.end = getelementptr %wyve.pool, ptr %s, i64 0, i32 1
  store ptr %end, ptr %s.end
  ; how far that one was used, nobody has kept
  store ptr %end, ptr %high
  ret void
}
"

/-- `wyve_pool_alloc` for memory that is written before anything reads it: not zeroed. -/
def poolRaw : String :=
  let name := "define weak_odr noalias ptr @wyve_pool_alloc("
  let alloc := ((poolRuntime.splitOn name)[1]!.splitOn "\n}\n").head!
  "\n" ++ (name.replace "alloc(" "alloc_raw(") ++ "\n".intercalate (((alloc.replace "i1 true)" "i1 false)").splitOn "\n").filter fun l => (l.splitOn "@llvm.memset").length == 1) ++ "\n}\n"

/-- An array gets longer. If it is the last thing in its chunk and there is room after it, it
    stays where it is: only for an array that nothing else leads to, for which it makes no
    difference (`Fn.alone`). Else it moves, to a chunk with room to go on like this. -/
def poolMove : String :=
  "
define weak_odr ptr @wyve_pool_stretch(ptr %from, i64 %had, i64 %bytes, i1 %alone) nounwind noinline cold {
  %s = call ptr @llvm.threadlocal.address.p0(ptr @wyve_pool)
  %more = add i64 %bytes, 15
  %bad = icmp ult i64 %more, %bytes
  br i1 %bad, label %trap, label %fine
fine:
  %up = and i64 %more, -16
  ; its memory was zeroed up to here, whatever its length
  %had.more = add i64 %had, 15
  %had.up = and i64 %had.more, -16
  %after = getelementptr i8, ptr %from, i64 %had.up
  %rest = sub i64 %up, %had.up
  %cur = load ptr, ptr %s
  %s.end = getelementptr %wyve.pool, ptr %s, i64 0, i32 1
  %end = load ptr, ptr %s.end
  %a = ptrtoint ptr %cur to i64
  %b = ptrtoint ptr %end to i64
  %left = sub i64 %b, %a
  %last = icmp eq ptr %after, %cur
  %room = icmp ule i64 %rest, %left
  %may = and i1 %last, %room
  %stay = and i1 %may, %alone
  br i1 %stay, label %longer, label %move
longer:
  %next = getelementptr i8, ptr %cur, i64 %rest
  store ptr %next, ptr %s
  %high = getelementptr %wyve.pool, ptr %s, i64 0, i32 3
  %zero = load ptr, ptr %high
  %used = icmp ult ptr %cur, %zero
  br i1 %used, label %clear, label %done
clear:
  call void @llvm.memset.p0.i64(ptr align 16 %cur, i8 0, i64 %rest, i1 false)
  br label %done
done:
  ret ptr %from
move:
  %fits = icmp ule i64 %up, %left
  br i1 %fits, label %here, label %new
here:
  %h = call ptr @wyve_pool_alloc(i64 %bytes)
  br label %copy
new:
  %huge = icmp ugt i64 %up, 1099511627776
  %times = shl i64 %up, 2
  ; twice the length, and a little, twice
  %four = add i64 %times, 4096
  %want = select i1 %huge, i64 %up, i64 %four
  %n = call ptr @wyve_pool_grow(ptr %s, i64 %up, i64 %want, i1 true)
  br label %copy
copy:
  %to = phi ptr [ %h, %here ], [ %n, %new ]
  call void @llvm.memcpy.p0.p0.i64(ptr %to, ptr %from, i64 %had, i1 false)
  ret ptr %to
trap:
  call void @llvm.trap()
  unreachable
}
"

/-- See `Exp.lean`. -/
def expText : String := "
; e to the power of x, in steps that every machine does alike: x is k times the logarithm of 2 and a rest,
; the rest goes through a polynomial, and 2^k is made of two factors, so that results near 0 come out right
define internal float @wyve_expf(float %x) nounwind alwaysinline {
  %under = fcmp olt float %x, 0xC05A000000000000
  %y0 = select i1 %under, float 0xC05A000000000000, float %x
  %over = fcmp ogt float %y0, 0x4056400000000000
  %y = select i1 %over, float 0x4056400000000000, float %y0
  %t = call float @llvm.fma.f32(float %y, float 0x3FF7154760000000, float 0x4168000000000000)
  %k = fsub float %t, 0x4168000000000000
  %r0 = call float @llvm.fma.f32(float %k, float 0xBFE62E4000000000, float %y)
  %r = call float @llvm.fma.f32(float %k, float 0xBEB7F7D1C0000000, float %r0)
  %p5 = call float @llvm.fma.f32(float %r, float 0x3F56B0B1A0000000, float 0x3F8123BD40000000)
  %p4 = call float @llvm.fma.f32(float %p5, float %r, float 0x3FA555C5E0000000)
  %p3 = call float @llvm.fma.f32(float %p4, float %r, float 0x3FC5554900000000)
  %p2 = call float @llvm.fma.f32(float %p3, float %r, float 0x3FDFFFFFE0000000)
  %p1 = call float @llvm.fma.f32(float %p2, float %r, float 0x3FF0000000000000)
  %p0 = call float @llvm.fma.f32(float %p1, float %r, float 0x3FF0000000000000)
  %bits = bitcast float %t to i32
  %n = sub i32 %bits, 1262485504
  %h = ashr i32 %n, 1
  %g = sub i32 %n, %h
  %h1 = add i32 %h, 127
  %g1 = add i32 %g, 127
  %h2 = shl i32 %h1, 23
  %g2 = shl i32 %g1, 23
  %a = bitcast i32 %h2 to float
  %b = bitcast i32 %g2 to float
  %s = fmul float %p0, %a
  %e = fmul float %s, %b
  ret float %e
}
"

def intrinsics : List (String × String) :=
  ("@llvm.trap", "declare void @llvm.trap()") ::
  ("@llvm.assume", "declare void @llvm.assume(i1)") ::
  ("@llvm.threadlocal.address.p0", "declare nonnull ptr @llvm.threadlocal.address.p0(ptr nonnull)") ::
  ("@llvm.memset.p0.i64", "declare void @llvm.memset.p0.i64(ptr nocapture writeonly, i8, i64, i1 immarg)") ::
  ("@llvm.memcpy.p0.p0.i64", "declare void @llvm.memcpy.p0.p0.i64(ptr noalias nocapture writeonly, ptr noalias nocapture readonly, i64, i1 immarg)") ::
  ("@llvm.fma.f32", "declare float @llvm.fma.f32(float, float, float)") ::
  ("@llvm.bswap.i32", "declare i32 @llvm.bswap.i32(i32)") ::
  ("@llvm.bswap.i64", "declare i64 @llvm.bswap.i64(i64)") ::
  ("@calloc", "declare noalias ptr @calloc(i64, i64)") ::
  ("@free", "declare void @free(ptr)") ::
  ("@write", "declare i64 @write(i32, ptr, i64)") ::
  (["add", "sub", "mul"].flatMap fun op => [("s", "i32"), ("u", "i64"), ("s", "i64")].map fun (s, t) =>
    let n := s!"@llvm.{s}{op}.with.overflow.{t}"
    (n, "declare {" ++ s!"{t}, i1" ++ "} " ++ s!"{n}({t}, {t})"))

/-- What goes into one piece of a module. A piece is compiled by itself. -/
structure Part where
  /-- on its way to the linker, and not to somebody who may call what is in the prelude -/
  linked : Bool := false
  /-- defined here, and seen from outside -/
  own : Prog
  /-- defined elsewhere, and repeated here only so that calls to them can be inlined -/
  copied : Prog := []
  /-- defined elsewhere -/
  declared : Prog := []
  /-- does the whole module print? Then what was printed has to come out before a trap. -/
  prints : Bool
  /-- does the whole module look at the program's arguments? -/
  args : Bool := false
  /-- does it have the program's `main`? -/
  main : Bool := false

/-- The declaration that goes with a definition's text. -/
def declaration (text : String) : String :=
  match (text.splitOn "\ndefine ")[1]? with
  | some d => s!"\ndeclare {(d.splitOn " {\n").head!}\n"
  | none => ""

def GE.weight : {t : GTy} → GE t → Nat
  | _, .bin _ _ a b | _, .cmp _ _ a b => a.weight + b.weight + 3
  | _, .neg _ a | _, .conv _ _ a | _, .bits _ _ a => a.weight + 2
  | _, .fma a b c => a.weight + b.weight + c.weight + 1
  | _, .load _ _ _ i => i.weight + 5
  | _, _ => 1

/-- About how much there is to compile. -/
def GS.weight : GS → Nat
  | .seq a b => a.weight + b.weight
  | .ite c a b => c.weight + a.weight + b.weight + 3
  | .while c b => c.weight + b.weight + 3
  | .set _ _ e | .retv _ e => e.weight + 1
  | .store _ _ _ i e => i.weight + e.weight + 5
  | .call c => c.args.foldl (fun n a => n + match a with | .val _ e | .ptr _ e => e.weight + 2) (5 + 4 * c.checks.length)
  | _ => 5

/-- A small function that calls itself gets a copy of itself to call, which LLVM puts in place:
    half of the calls or more are gone, and where two of them ask the same, it asks once. The copy
    is the same text, so nothing changes in what is computed or in what traps. On x86, where a call costs more,
    the copy calls a copy, and that another, if there are not too many calls for that. -/
def Fn.copies (f : Fn) : Nat := if x86 && (f.body.calls.filter (·.fn == f.symbol)).length ≤ 2 then 3 else 1

def Fn.twice (f : Fn) : Bool :=
  f.body.calls.any (·.fn == f.symbol) && f.body.weight ≤ 80 && f.bufs.isEmpty && f.body.pools == 0 &&
    f.body.litData.isEmpty && f.accel.isNone && !f.marked

def emitTwice (f : Fn) (text : String) : String :=
  let to (name : String) (t : String) := s!"@{name}(".intercalate (t.splitOn s!"@{f.symbol}(")
  match text.splitOn "\ndefine " with
  | [before, body] => match body.splitOn ") nounwind " with
    | head :: rest =>
      let rest := ") nounwind ".intercalate rest
      let own := head.splitOn s!"@{f.symbol}("
      let name (k : Nat) := if k = 0 || k > f.copies then f.symbol else s!"{f.symbol}.again{if k = 1 then "" else toString k}"
      if own.length != 2 then text else
      let linkage (t : String) := if t.startsWith "weak_odr hidden " then (t.drop 16).toString else t
      before ++ "\ndefine " ++ head ++ ") nounwind " ++ to (name 1) rest ++ String.join ((List.range f.copies).map fun k =>
        "\ndefine private " ++ linkage (to (name (k + 1)) head) ++ ") alwaysinline nounwind " ++ to (name (k + 2)) rest)
    | [] => text
  | _ => text

/-- The text of a definition, with metadata from number `md` on. `whole` is for the one place
    where it is defined, and not for a copy that is only there to be put in place. -/
def Def.text (sme : Bool) (md : Nat) (whole : Bool := false) : Def → String × List String
  | .kernel k => emitKernel k md
  | .fn f => if whole && f.twice then (emitTwice f (emitFn f sme).1, []) else emitFn f sme (if whole then some md else none)
  | .sys _ => ("", [])

/-- Every `@name` in a text, read once from start to end. -/
def globals (seen : Std.HashSet String) (text : String) : Std.HashSet String :=
  (text.splitOn "@").tail.foldl (fun s t =>
    s.insert (t.takeWhile fun c => c.isAlphanum || c == '_' || c == '.' || c == '$').toString) seen

def emitPart (file : String) (q : Part) (sme : Bool) : String := Id.run do
  let mut texts := #[s!"; generated by wyvec (Lean core)\n; source: {file.map fun c => if c == '\n' || c == '\r' then ' ' else c}\n"]
  let mut mds : List String := []
  for (_, d) in q.own do
    let (t, m) := d.text sme mds.length (whole := true)
    -- once it is in place wherever it is called, nobody needs the function itself
    texts := texts.push (if q.linked then "\ndefine linkonce_odr hidden ".intercalate (t.splitOn "\ndefine weak_odr hidden ") else t)
    mds := mds ++ m
  for (_, d) in q.copied do
    let (t, m) := d.text false mds.length
    texts := texts.push ("\ndefine available_externally ".intercalate (t.splitOn "\ndefine "))
    mds := mds ++ m
  for (_, d) in q.declared do texts := texts.push (declaration (d.text false 0).1)
  let mut names := texts.foldl globals {}
  let mut more : List String := []
  if names.any (·.startsWith "wyve_pool_") then
    let moves := names.contains "wyve_pool_stretch"
    more := [poolRuntime] ++ (if names.contains "wyve_pool_alloc_raw" then [poolRaw] else []) ++ if moves then [poolMove] else []
    names := more.foldl globals names
  if names.any (·.startsWith "wyve_team_") then
    more := more ++ [teamRuntime]
    names := globals names teamRuntime
  if names.contains "wyve_expf" then
    more := more ++ [expText]
    names := globals names expText
  let asked := (emitSystem q.prints).filter fun (n, _) => names.contains n
  more := more ++ asked.map (·.2)
  names := (asked.map (·.2)).foldl globals names
  if names.contains "wyve_argc" || (q.main && q.args) then more := more ++ [emitArguments]
  if q.prints then
    -- what was printed before a trap has to come out
    let stop (t : String) := "call void @wyve_stop()".intercalate (t.splitOn "call void @llvm.trap()")
    let traps := names.contains "llvm.trap"
    texts := texts.map stop
    more := more.map stop
    if q.main || names.contains Sys.print.symbol || names.contains "wyve_out_flush" then
      more := more ++ [emitPrint]
      names := globals names emitPrint
    else
      names := names.erase "llvm.trap"
      if traps then more := more ++ ["\ndeclare void @wyve_stop() nounwind cold noreturn\n"]
  if q.main then more := more ++ [emitMain q.prints q.args]
  let used := (intrinsics ++ smeIntrinsics ++ vecIntrinsics ++ scanIntrinsics ++ teamIntrinsics ++ systemDeclarations).filter fun (n, _) => names.contains (n.drop 1).toString
  if !used.isEmpty then more := more ++ ["\n"] ++ used.map (·.2 ++ "\n")
  if !mds.isEmpty then more := more ++ ["\n"] ++ mds.mapIdx fun i m => s!"!{i} = {m}\n"
  return String.join (texts.toList ++ more)

def Prog.prints (p : Prog) : Bool := p.any (·.2 matches .sys .print)
def Prog.args (p : Prog) : Bool := p.any fun d => d.2 matches .sys .argumentCount | .sys .argumentLength | .sys .argument

/-- The way to LLVM IR for a whole module, and it asks for a verified one. What is
    printed is the optimized program: `best_correct`. -/
def emit (file : String) (p : VerifiedProg) (sme : Bool := false) : String :=
  emitPart file { own := p.1.best, prints := p.1.prints, args := p.1.args } sme

/-! ## In pieces

    A large module is compiled in pieces, at the same time. How it is cut changes no
    meaning, only what LLVM can inline; so that this stays as it was, small functions are
    repeated wherever they are called. -/

def Def.weight : Def → Nat
  | .fn f => f.body.weight + 10 * f.bufs.length + 10
  | .kernel _ => 40
  | .sys _ => 0

def Def.iface : Def → String
  | .fn f => f.iface | .kernel k => k.1.iface | .sys op => op.home.1

/-- Cut a list where a piece is full. Where that is depends on a name now and then, so that
    after a change the later cuts soon are where they were. `weight` is that of the source: a loop that is
    written out eight times makes little work for LLVM, and none that another piece should be made for. -/
def cut (weight : String → Nat) (full : Nat) (p : Prog) : List Prog := Id.run do
  let mut done : Array Prog := #[]
  let mut now : Array (String × Def) := #[]
  let mut n := 0
  for d in p do
    now := now.push d
    n := n + weight d.1
    if n ≥ 2 * full || (n ≥ full && d.1.hash % 4 == 0) then
      done := done.push now.toList
      now := #[]
      n := 0
  if !now.isEmpty then done := done.push now.toList
  return done.toList

/-- What a piece needs besides its own: the parts of the prelude it reaches, which every piece
    has for itself; small functions; and the names of the others. -/
def surround (find : String → Option Def) (prints : Bool) (own : Prog) : Part := Id.run do
  let mut q : Part := { own, prints }
  let mut seen : List String := own.map (·.1)
  let mut todo := own.flatMap (·.2.calls)
  -- every step takes one off, and no name puts its calls there twice
  while !todo.isEmpty do
    let f := todo.head!
    todo := todo.tail
    if seen.contains f then continue
    seen := f :: seen
    let some d := find f | continue
    if preludeNames.contains d.iface then
      q := { q with own := q.own ++ [(f, d)] }
      todo := d.calls ++ todo
    else if d.weight ≤ 150 && !(d matches .fn { accel := some .outer, .. } | .fn { accel := some .product, .. } | .fn { accel := some .transpose, .. }) then
      q := { q with copied := q.copied ++ [(f, d)] }
      todo := d.calls ++ todo
    else q := { q with declared := q.declared ++ [(f, d)] }
  return q

/-- What LLVM has to do for a definition, going by its text: a scan has a short source, and many stages. -/
def Def.work : Def → Nat
  | .fn f => (Def.fn f).weight + (match f.accel with | some .scan => 400 | some .near | some .order => 250 | _ => 0)
  | d => d.weight

/-- A small module in up to `many` parts, for as many clangs at the same time. Functions stay together if one
    calls the other and does not get a copy of it, so that LLVM knows as much about each as before. -/
def share (find : String → Option Def) (many : Nat) (p : Prog) : List Prog := Id.run do
  let names := Std.HashSet.ofList (p.map (·.1))
  let big (f : String) := names.contains f && ((find f).map (·.weight)).getD 0 > 150
  -- the groups: each with its functions
  let mut groups : List (List String) := []
  for (f, d) in p do
    let near := f :: d.calls.filter big
    let (with', others) := groups.partition fun g => g.any near.contains
    groups := (near ++ with'.flatten).eraseDups :: others
  -- what each needs of the prelude, which every part has for itself
  let weigh (g : List String) : Nat × List (String × Nat) := Id.run do
    let mut own := 0
    let mut seen : List String := []
    let mut lib : List (String × Nat) := []
    let mut todo := g
    while !todo.isEmpty do
      let f := todo.head!
      todo := todo.tail
      if seen.contains f then continue
      seen := f :: seen
      let some d := find f | continue
      if preludeNames.contains d.iface then lib := (f, d.work) :: lib else if g.contains f then own := own + d.work else continue
      todo := d.calls ++ todo
    return (own, lib)
  let all := (groups.map fun g => (g, weigh g)).toArray.qsort fun a b => a.2.1 + (a.2.2.map (·.2)).sum > b.2.1 + (b.2.2.map (·.2)).sum
  -- the largest first, each to where the least is then to be done
  let mut bins : Array (List String × Nat × List String) := Array.replicate many ([], 0, [])
  for (g, own, lib) in all do
    let after (b : List String × Nat × List String) := b.2.1 + own + ((lib.filter fun l => !b.2.2.contains l.1).map (·.2)).sum
    let mut best := 0
    for k in [1:many] do if after bins[k]! < after bins[best]! then best := k
    let b := bins[best]!
    bins := bins.set! best (g ++ b.1, after b, lib.map (·.1) ++ b.2.2)
  return (bins.toList.map fun b => p.filter fun d => b.1.contains d.1).filter (!·.isEmpty)

/-- The module in pieces of about the weight `full`, for a program with its `main`. One that is a single
    piece is shared by `many`. -/
def pieces (p : VerifiedProg) (full : Nat) (main : Bool) (many : Nat := 1) : List Part :=
  let all := p.1.best
  let names := Std.HashMap.ofList all
  let own := all.filter fun d => !preludeNames.contains d.2.iface
  let weights := Std.HashMap.ofList (p.1.map fun d => (d.1, d.2.weight))
  let cuts := match cut (fun f => weights.getD f 0) full own with | [one] => if many ≤ 1 then [one] else share (names[·]?) many one | cuts => cuts
  cuts.map fun own =>
    { surround (names[·]?) p.1.prints own with linked := true, args := p.1.args, main := main && own.any (·.1 == s!"{programName}_main") }

end Wyve
