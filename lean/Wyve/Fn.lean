import Wyve.Verify
/-
  Ordinary functions: integers, locals, `if`, `while`, `return`.

  Kernels must be proven before they compile. Functions need not be: whatever
  could go wrong is checked as it runs, and a failed check traps. Overflow,
  division by zero and an index past the declared length all trap.

  Expressions are typed by construction, so evaluation has no type errors.
-/
namespace Wyve

/-- A float is its bit pattern; `FOps` says what arithmetic does to it. -/
abbrev GTy.den : GTy → Type
  | .i32 | .f32 => BitVec 32
  | .u64 | .i64 | .f64 => BitVec 64
  | .u8 => BitVec 8
  | .bool => Bool

def GTy.zero : (t : GTy) → t.den
  | .i32 | .f32 => (0 : BitVec 32)
  | .u64 | .i64 | .f64 => (0 : BitVec 64)
  | .u8 => (0 : BitVec 8)
  | .bool => false

/-- Every cell of memory has room for 64 bits, and smaller elements leave the rest
    zero. An array has one element per cell, whatever its type: a pointer never
    changes its type, so how elements are laid out in bytes cannot be seen. -/
abbrev Cell := BitVec 64

def GTy.ofCell : (t : GTy) → Cell → t.den
  | .i32, b | .f32, b => b.setWidth 32
  | .u64, b | .i64, b | .f64, b => b
  | .u8, b => b.setWidth 8
  | .bool, b => b != 0

def GTy.toCell : (t : GTy) → t.den → Cell
  | .i32, b | .f32, b => b.setWidth 64
  | .u64, b | .i64, b | .f64, b => b
  | .u8, b => b.setWidth 64
  | .bool, b => if b then 1 else 0

/-- Typed storage: one value per type and key. `log` has those that were set, each once,
    so that looking one up takes no longer the longer a run goes on. -/
structure Store (K : Type) where
  base : (t : GTy) → K → t.den
  log : List (K × Sigma GTy.den) := []

def Store.look {K} [DecidableEq K] (t : GTy) (k : K) (d : t.den) : List (K × Sigma GTy.den) → t.den
  | [] => d
  | (k', ⟨t', v⟩) :: r => if h : k' = k ∧ t' = t then h.2 ▸ v else look t k d r

def Store.put {K} [DecidableEq K] (t : GTy) (k : K) (v : t.den) : List (K × Sigma GTy.den) → List (K × Sigma GTy.den)
  | [] => [(k, ⟨t, v⟩)]
  | e :: r => if e.1 = k ∧ e.2.1 = t then (k, ⟨t, v⟩) :: r else e :: put t k v r

def Store.get {K} [DecidableEq K] (s : Store K) (t : GTy) (k : K) : t.den := look t k (s.base t k) s.log

def Store.set {K} [DecidableEq K] (s : Store K) (t : GTy) (k : K) (v : t.den) : Store K :=
  { s with log := put t k v s.log }

/-- `wadd`, `wsub` and `wmul` drop what does not fit. No source asks for them: see `Opt`. -/
inductive IOp | add | sub | mul | div | rem | and | or | xor | shl | shr | wadd | wsub | wmul
  deriving DecidableEq, Repr
inductive Cmp | lt | le | gt | ge | eq | ne
  deriving DecidableEq, Repr

/-- What the system answers: a number, below 0 if it could not be done, and bytes. -/
structure Answer where
  ret : BitVec 64
  data : List (BitVec 8) := []

/-- What the machine does with floats. Nothing is assumed of any of it. -/
structure FOps extends Ops (BitVec 32) where
  /-- The world outside: its answer to the first of these, which came last. The theorems hold for any world,
      so for one that gives another answer each time it is asked the same. -/
  world : List Event → Answer
  cmp : Cmp → BitVec 32 → BitVec 32 → Bool
  /-- the nearest float -/
  ofInt : Int → BitVec 32
  /-- towards zero; `none` for what is not a number, or has 2^64 or more in it -/
  toInt : BitVec 32 → Option Int
  /-- the same for `double` -/
  dbin : BinOp → BitVec 64 → BitVec 64 → BitVec 64
  dneg : BitVec 64 → BitVec 64
  dcmp : Cmp → BitVec 64 → BitVec 64 → Bool
  dofInt : Int → BitVec 64
  dtoInt : BitVec 64 → Option Int
  widen : BitVec 32 → BitVec 64
  narrow : BitVec 64 → BitVec 32

/-- `float` arithmetic on cells, for the kernels: their theorems hold for any
    arithmetic, so for this. -/
def FOps.cells (o : FOps) : Ops Cell where
  lit b := GTy.f32.toCell (o.lit b)
  bin op a b := GTy.f32.toCell (o.bin op (GTy.f32.ofCell a) (GTy.f32.ofCell b))
  neg a := GTy.f32.toCell (o.neg (GTy.f32.ofCell a))
  exp a := GTy.f32.toCell (o.exp (GTy.f32.ofCell a))
  fma a b c := GTy.f32.toCell (o.fma (GTy.f32.ofCell a) (GTy.f32.ofCell b) (GTy.f32.ofCell c))

inductive GE : GTy → Type
  | var (t : GTy) (x : String) : GE t
  | i32 (v : BitVec 32) : GE .i32
  | u64 (v : BitVec 64) : GE .u64
  | f32 (bits : UInt32) : GE .f32
  | i64 (v : BitVec 64) : GE .i64
  | f64 (v : BitVec 64) : GE .f64
  | u8 (v : BitVec 8) : GE .u8
  | bin (t : GTy) (op : IOp) (a b : GE t) : GE t
  | neg (t : GTy) (a : GE t) : GE t
  | fma (a b c : GE .f32) : GE .f32
  | cmp (t : GTy) (c : Cmp) (a b : GE t) : GE .bool
  | conv (a b : GTy) (e : GE a) : GE b
  /-- the bits of a float as a number, or the float with these bits -/
  | bits (a b : GTy) (e : GE a) : GE b
  /-- `arr[idx]`, checked against the parameter `len` -/
  | load (t : GTy) (arr len : String) (idx : GE .u64) : GE t
  /-- how many elements an array has: none if it is gone -/
  | size (arr len : String) : GE .u64

@[match_pattern] abbrev GE.ubin (op : IOp) (a b : GE .u64) : GE .u64 := .bin .u64 op a b
@[match_pattern] abbrev GE.ucmp (c : Cmp) (a b : GE .u64) : GE .bool := .cmp .u64 c a b
@[match_pattern] abbrev GE.icmp (c : Cmp) (a b : GE .i32) : GE .bool := .cmp .i32 c a b

/-- An argument: a value, or one of the caller's own pointers, moved on by `off`. -/
inductive GArg
  | val (t : GTy) (e : GE t)
  | ptr (name : String) (off : GE .u64)

structure CallNode where
  /-- the variable that receives the result -/
  dst : Option (GTy × String)
  fn : String
  /-- the callee's result type and parameter names -/
  ret : Option GTy
  names : List String
  args : List GArg
  /-- `(x, n, m)`: the callee's pointer `x` of length `n` must lie within the
      `m` elements the caller knows of -/
  checks : List (String × String × String)
  /-- the array that receives a returned one, with so many pools open -/
  bind : Option (String × GTy × Nat) := none
  /-- the arrays that the callee could grow and hands back, each to its own name, and the
      variable for how much is in it -/
  takes : List ((String × GTy × Nat) × String) := []
  /-- the variables for the fields of a returned struct after the first, which goes to `dst` -/
  also : List (GTy × String) := []

inductive GS
  | skip
  | seq (a b : GS)
  | set (t : GTy) (x : String) (e : GE t)
  | store (t : GTy) (arr len : String) (idx : GE .u64) (e : GE t)
  | ite (c : GE .bool) (a b : GS)
  | while (c : GE .bool) (b : GS)
  | ret
  | retv (t : GTy) (e : GE t)
  /-- return the part of `arr` that starts at the variable `off` and has the variable
      `n` elements -/
  | retp (arr len off n : String)
  /-- return the variables `v`, if any, and `more`, and hand back these arrays, each with the
      variable that says how much is in it -/
  | hand (v : Option (GTy × String)) (xs : List (String × String)) (more : List (GTy × String))
  | call (c : CallNode)
  /-- `x` is another name for all of `a`, which was passed -/
  | name (level : Nat) (t : GTy) (x a an : String)
  /-- `WYVArray<t> *x = [WYVArray<t> arrayWithLength:len];` with `level` pools open: zeroed memory that lives until
      the innermost of them closes, or if none is open here, the caller's -/
  | alloc (level : Nat) (t : GTy) (x : String) (len : GE .u64)
  /-- `x` names the constant bytes `data`. To the model they are allocated here; the
      machine has them always. -/
  | lit (level : Nat) (x : String) (data : List (BitVec 8))
  /-- `x` is new memory, as with `alloc`, that starts out as all the bytes of `a` and
      then all of `b`. -/
  | join (level : Nat) (x a an b bn : String)
  /-- `x` moves to new memory for as many elements as the variable `n` says, no fewer than it
      has: first those it has, then zeros. Other names for the old memory still mean that. -/
  | grow (level : Nat) (t : GTy) (x n : String)
  /-- What the optimizer found out: the variable `a` is at most `b`. False, it is
      undefined behaviour. -/
  | assume (a b : String)
  /-- `@autoreleasepool {` and `}`, with `level` pools open around it -/
  | open (level : Nat)
  | close (level : Nat)

/-- What an array's length is called; no source name can start with a dot. -/
def sizeName (x : String) : String := ".n." ++ x

/-- How many elements a growing array has in it; there is room for more. -/
def countName (x : String) : String := x ++ ".count"

/-- The variable that has the length of an array bound along the way: `xs.length`. -/
def lengthName (x : String) : String := x ++ ".length"

/-! ## Meaning -/

/-- Why a run ends early. `wild` is an access outside live memory: undefined
    behaviour, which `fn_safe` rules out. -/
inductive Stop | trap | wild
  deriving DecidableEq, Repr

structure GEnv where
  size : String → BitVec 64
  ptr : String → Loc

/-- Where a call stands. Parameters and buffers are there from the start; an array
    bound along the way (`alloc`) belongs to the pool that was open then, and is
    `gone` before that and after. -/
structure Frame where
  vars : Store String
  mem : Mem Cell
  env : GEnv
  gone : String → Bool := fun _ => false
  /-- how many pools were open when the array was bound -/
  level : String → Nat := fun _ => 0
  /-- the open pools, innermost first: the first block that belongs to each -/
  marks : List Nat := []

/-- Signed arithmetic, trapping when the exact result does not fit. The bit
    operations work on two's complement: `<<` drops what it shifts out, `>>` keeps
    the sign, and a shift by the width or more traps. -/
def IOp.signed (op : IOp) {w : Nat} (a b : BitVec w) : Except Stop (BitVec w) :=
  let fit (r : Int) := if -(2 ^ (w - 1)) ≤ r ∧ r < 2 ^ (w - 1) then .ok (BitVec.ofInt w r) else .error .trap
  match op with
  | .add => fit (a.toInt + b.toInt)
  | .sub => fit (a.toInt - b.toInt)
  | .mul => fit (a.toInt * b.toInt)
  | .div => if b.toInt = 0 then .error .trap else fit (a.toInt.tdiv b.toInt)
  | .rem => if b.toInt = 0 then .error .trap else
      if a.toInt = -(2 ^ (w - 1)) ∧ b.toInt = -1 then .error .trap else .ok (BitVec.ofInt w (a.toInt.tmod b.toInt))
  | .wadd => .ok (a + b)
  | .wsub => .ok (a - b)
  | .wmul => .ok (a * b)
  | .and => .ok (a &&& b)
  | .or => .ok (a ||| b)
  | .xor => .ok (a ^^^ b)
  | .shl => if b.toNat < w then .ok (a <<< b.toNat) else .error .trap
  | .shr => if b.toNat < w then .ok (a.sshiftRight b.toNat) else .error .trap

def IOp.u64 (op : IOp) (a b : BitVec 64) : Except Stop (BitVec 64) :=
  let fit (r : Nat) := if r < 2 ^ 64 then .ok (BitVec.ofNat 64 r) else .error .trap
  match op with
  | .add => fit (a.toNat + b.toNat)
  | .sub => if a.toNat < b.toNat then .error .trap else fit (a.toNat - b.toNat)
  | .mul => fit (a.toNat * b.toNat)
  | .div => if b = 0 then .error .trap else fit (a.toNat / b.toNat)
  | .rem => if b = 0 then .error .trap else fit (a.toNat % b.toNat)
  | .wadd => .ok (a + b)
  | .wsub => .ok (a - b)
  | .wmul => .ok (a * b)
  | .and => .ok (a &&& b)
  | .or => .ok (a ||| b)
  | .xor => .ok (a ^^^ b)
  | .shl => if b.toNat < 64 then .ok (a <<< b.toNat) else .error .trap
  | .shr => if b.toNat < 64 then .ok (a >>> b.toNat) else .error .trap

def Cmp.int (c : Cmp) (a b : Int) : Bool :=
  match c with
  | .lt => a < b | .le => a ≤ b | .gt => b < a | .ge => b ≤ a | .eq => a = b | .ne => a ≠ b

def IOp.float : IOp → Option BinOp
  | .add => some .add | .sub => some .sub | .mul => some .mul | .div => some .div | _ => none

/-- `a op b`. There is no arithmetic on `WYVByte` or `BOOL`. -/
def arith (o : FOps) : (t : GTy) → IOp → t.den → t.den → Except Stop t.den
  | .i32, op, a, b => op.signed a b
  | .i64, op, a, b => op.signed a b
  | .u64, op, a, b => op.u64 a b
  | .f32, op, a, b => match op.float with | some op => .ok (o.bin op a b) | none => .error .trap
  | .f64, op, a, b => match op.float with | some op => .ok (o.dbin op a b) | none => .error .trap
  | .u8, _, _, _ | .bool, _, _, _ => .error .trap

/-- The sign of a float changes, and nothing else has one to change. -/
def negate (o : FOps) : (t : GTy) → t.den → t.den
  | .f32, a => o.neg a
  | .f64, a => o.dneg a
  | _, a => a

def compare (o : FOps) : (t : GTy) → Cmp → t.den → t.den → Bool
  | .i32, c, a, b => c.int a.toInt b.toInt
  | .i64, c, a, b => c.int a.toInt b.toInt
  | .u64, c, a, b => c.int a.toNat b.toNat
  | .u8, c, a, b => c.int a.toNat b.toNat
  | .f32, c, a, b => o.cmp c a b
  | .f64, c, a, b => o.dcmp c a b
  -- there is no order between `YES` and `NO`
  | .bool, c, a, b => match c with | .eq => a == b | .ne => a != b | _ => false

/-- The whole number in a value. -/
def whole (o : FOps) : (t : GTy) → t.den → Option Int
  | .i32, v => some v.toInt
  | .i64, v => some v.toInt
  | .u64, v => some v.toNat
  | .u8, v => some v.toNat
  | .f32, v => o.toInt v
  | .f64, v => o.dtoInt v
  | .bool, _ => none

/-- A whole number as a value, if it fits. -/
def fits : (t : GTy) → Int → Except Stop t.den
  | .i32, r => if -(2 ^ 31) ≤ r ∧ r < 2 ^ 31 then .ok (BitVec.ofInt 32 r) else .error .trap
  | .i64, r => if -(2 ^ 63) ≤ r ∧ r < 2 ^ 63 then .ok (BitVec.ofInt 64 r) else .error .trap
  | .u64, r => if 0 ≤ r ∧ r < 2 ^ 64 then .ok (BitVec.ofInt 64 r) else .error .trap
  | .u8, r => if 0 ≤ r ∧ r < 2 ^ 8 then .ok (BitVec.ofInt 8 r) else .error .trap
  | _, _ => .error .trap

/-- A cast. To a whole number, it traps when the value, cut to one, does not fit. -/
def convert (o : FOps) : (a b : GTy) → a.den → Except Stop b.den
  | .f32, .f64, v => .ok (o.widen v)
  | .f64, .f32, v => .ok (o.narrow v)
  | a, .f32, v => match whole o a v with | some r => .ok (o.ofInt r) | none => .error .trap
  | a, .f64, v => match whole o a v with | some r => .ok (o.dofInt r) | none => .error .trap
  | a, b, v => match whole o a v with | some r => fits b r | none => .error .trap

/-- Between a float and its bits. Which bits a `NaN` has differs from machine to machine, so one is
    always given the same. -/
def rebits (o : FOps) : (a b : GTy) → a.den → Except Stop b.den
  | .f64, .u64, v => .ok (if o.dcmp .eq v v then v else 0x7FF8000000000000#64)
  | .f32, .u64, v => .ok (BitVec.setWidth 64 (if o.cmp .eq v v then v else 0x7FC00000#32))
  | .u64, .f64, v => .ok v
  | .u64, .f32, v => if v.toNat < 2 ^ 32 then .ok (BitVec.setWidth 32 v) else .error .trap
  | _, _, _ => .error .trap

/-- The address of `arr[i]`, or why there is none. LLVM takes an index of 2^63 or
    more for a negative one, so that is `wild` too. -/
def access (env : GEnv) (m : Mem Cell) (arr len : String) (i : BitVec 64) : Except Stop Loc :=
  if i.toNat < (env.size len).toNat then
    let l : Loc := ((env.ptr arr).1, (env.ptr arr).2 + i.toNat)
    if i.toNat < 2 ^ 63 ∧ m.valid l then .ok l else .error .wild
  else .error .trap

/-- The address of `arr[i]` as the call stands. An array that is gone has no elements. -/
def Frame.at (f : Frame) (arr len : String) (i : BitVec 64) : Except Stop Loc :=
  if f.gone arr then .error .trap else access f.env f.mem arr len i

/-- How many elements an array has as the call stands. -/
def Frame.size (f : Frame) (arr len : String) : BitVec 64 := if f.gone arr then 0 else f.env.size len

def GE.eval (o : FOps) (f : Frame) : {t : GTy} → GE t → Except Stop t.den
  | _, .var t x => .ok (f.vars.get t x)
  | _, .i32 v => .ok v
  | _, .u64 v => .ok v
  | _, .f32 b => .ok (o.lit b)
  | _, .i64 v => .ok v
  | _, .f64 v => .ok v
  | _, .u8 v => .ok v
  | _, .bin t op a b => do arith o t op (← a.eval o f) (← b.eval o f)
  | _, .neg t a => do return negate o t (← a.eval o f)
  | _, .fma a b c => do return o.fma (← a.eval o f) (← b.eval o f) (← c.eval o f)
  | _, .conv a b e => do convert o a b (← e.eval o f)
  | _, .bits a b e => do rebits o a b (← e.eval o f)
  | _, .cmp t c a b => do return compare o t c (← a.eval o f) (← b.eval o f)
  | _, .load t arr len i => do return t.ofCell (f.mem.get (← f.at arr len (← i.eval o f)))
  | _, .size arr len => .ok (f.size arr len)

/-- What a call returns: a value, or an array and how many elements it has. -/
inductive Val
  | val (t : GTy) (v : t.den)
  | arr (l : Loc) (n : BitVec 64)
  /-- a value, if any, and arrays that may have moved: where each is, how much there is room
      for, and how much is in it -/
  | many (v : Option ((t : GTy) × t.den)) (xs : List (Loc × BitVec 64 × BitVec 64)) (more : List ((t : GTy) × t.den))

/-- How a whole call ends: what it returned, if anything, and the memory. -/
abbrev Outcome := Except Stop (Option Val × Mem Cell)

/-- A passed argument. -/
inductive ArgV
  | val (t : GTy) (v : t.den)
  /-- the address, and how far past the caller's own pointer it is -/
  | ptr (l : Loc) (off : BitVec 64)

/-- What calling a function by name does. `none`: not settled yet. -/
abbrev CallSem := String → List ArgV → Mem Cell → Option Outcome

def argOf {α} (names : List String) (vs : List α) (x : String) : Option α := (names.zip vs).lookup x

def GArg.gone (f : Frame) : GArg → Bool
  | .val _ _ => false
  | .ptr x _ => f.gone x

def evalArgs (o : FOps) (f : Frame) : List GArg → Except Stop (List ArgV)
  | [] => .ok []
  | .val t e :: as => do
    let v ← e.eval o f
    return .val t v :: (← evalArgs o f as)
  | .ptr x e :: as => do
    let k ← e.eval o f
    return .ptr ((f.env.ptr x).1, (f.env.ptr x).2 + k.toNat) k :: (← evalArgs o f as)

/-- `m*k` names the product of two lengths. -/
def factors (x : String) : Option (String × String) :=
  match x.splitOn "*" with
  | [a, b] => some (a, b)
  | _ => none

def argSize (names : List String) (vs : List ArgV) (x : String) : BitVec 64 :=
  match argOf names vs x with | some (.val .u64 v) => v | _ => 0

/-- The callee's view of its arguments. The length `1` is one: `self` is an array of it. A product too large for 64 bits counts
    as the largest number, which no buffer is long enough for. -/
def bindEnv (names : List String) (vs : List ArgV) : GEnv where
  size x := match factors x with
    | none => if x = "1" then 1 else argSize names vs x
    | some (a, b) => BitVec.ofNat 64 (min ((argSize names vs a).toNat * (argSize names vs b).toNat) (2 ^ 64 - 1))
  ptr x := match argOf names vs x with | some (.ptr l _) => l | _ => (0, 0)

/-- Is every buffer passed on as long as the callee will take it to be? -/
def lengthsOk (env : GEnv) (names : List String) (checks : List (String × String × String))
    (vs : List ArgV) : Bool :=
  checks.all fun (x, n, m) => match argOf names vs x with
    | some (.ptr _ off) => off.toNat + ((bindEnv names vs).size n).toNat ≤ (env.size m).toNat
    | _ => false

def Frame.mayPass (f : Frame) (c : CallNode) (vs : List ArgV) : Bool :=
  c.args.all (fun a => !a.gone f) && lengthsOk f.env c.names c.checks vs

def keep (vars : Store String) (dst : Option (GTy × String)) (v : Option Val) : Store String :=
  match dst, v with
  | some (t, x), some (.val t' w) => if h : t' = t then vars.set t x (h ▸ w) else vars
  | some (t, x), some (.many (some ⟨t', w⟩) _ _) => if h : t' = t then vars.set t x (h ▸ w) else vars
  | _, _ => vars

/-- What a call returned besides its first value: the other fields of a struct. -/
def Val.more : Option Val → List ((t : GTy) × t.den)
  | some (.many _ _ vs) => vs
  | _ => []

/-- Each to its variable. -/
def keepAll (vars : Store String) : List (GTy × String) → List ((t : GTy) × t.den) → Store String
  | (t, x) :: xs, ⟨t', w⟩ :: vs => keepAll (if h : t' = t then vars.set t x (h ▸ w) else vars) xs vs
  | _, _ => vars

/-- How a statement ends: control goes on, or the call is over. -/
inductive Res
  | norm (f : Frame)
  | stop (r : Outcome)

def Res.ofExcept (r : Except Stop Frame) : Res :=
  match r with
  | .ok f => .norm f
  | .error s => .stop (.error s)

def GEnv.bind (env : GEnv) (x : String) (l : Loc) (n : BitVec 64) : GEnv where
  size y := if y = sizeName x then n else env.size y
  ptr y := if y = x then l else env.ptr y

/-- Bind `x` to `n` new, zeroed elements. One of 2^62 elements or more traps. -/
def Frame.alloc (f : Frame) (level : Nat) (x : String) (n : BitVec 64) : Except Stop Frame :=
  if f.marks.length = level ∧ n.toNat < 2 ^ 62 then
    .ok { f with
      mem := (f.mem.alloc n.toNat 0).1
      env := f.env.bind x (f.mem.next, 0) n
      gone := fun y => if y = x then false else f.gone y
      level := fun y => if y = x then level else f.level y }
  else .error .trap

def Frame.open (f : Frame) (level : Nat) : Except Stop Frame :=
  if f.marks.length = level then .ok { f with marks := f.mem.next :: f.marks } else .error .trap

/-- Free what was allocated since the pool was opened, and forget what was bound. -/
def Frame.close (f : Frame) (level : Nat) : Except Stop Frame :=
  match f.marks with
  | [] => .error .trap
  | b :: bs => if bs.length = level then
      .ok { f with
        mem := f.mem.release b f.mem.next
        gone := fun y => f.gone y || decide (level < f.level y)
        marks := bs }
    else .error .trap

/-- Give the array `x` this place and size, with `level` pools open. -/
def Frame.rename (f : Frame) (level : Nat) (x : String) (l : Loc) (n : BitVec 64) : Except Stop Frame :=
  if f.marks.length = level then
    .ok { f with
      env := f.env.bind x l n
      gone := fun y => if y = x then false else f.gone y
      level := fun y => if y = x then level else f.level y }
  else .error .trap

/-- Take back the arrays that a callee could grow. -/
def Frame.take (f : Frame) : List ((String × GTy × Nat) × String) → List (Loc × BitVec 64 × BitVec 64) → Except Stop Frame
  | [], _ => .ok f
  | ((x, _, level), count) :: ts, (l, n, k) :: os =>
    match f.rename level x l n with
    | .error e => .error e
    | .ok g => { g with vars := g.vars.set .u64 count k }.take ts os
  | _ :: _, [] => .error .trap

def Val.handed : Option Val → List (Loc × BitVec 64 × BitVec 64)
  | some (.many _ xs _) => xs
  | _ => []

def Frame.name (f : Frame) (level : Nat) (x a an : String) : Except Stop Frame :=
  if f.gone a then .error .trap else f.rename level x (f.env.ptr a) (f.env.size an)

/-- What a function returns that hands back arrays. -/
def Frame.hand (f : Frame) (v : Option (GTy × String)) (xs : List (String × String)) (more : List (GTy × String)) : Outcome :=
  if xs.all fun x => !f.gone x.1 then
    .ok (some (.many (v.map fun (t, x) => ⟨t, f.vars.get t x⟩)
      (xs.map fun (x, n) => (f.env.ptr x, f.env.size (sizeName x), f.vars.get .u64 n))
      (more.map fun (t, x) => ⟨t, f.vars.get t x⟩)), f.mem)
  else .error .trap

/-- Go on after a call that returned `v` and left the memory `m`, but for what it hands back. -/
def Frame.receive₀ (f : Frame) (c : CallNode) (v : Option Val) (m : Mem Cell) : Except Stop Frame :=
  match c.bind with
  | none => .ok { f with vars := keepAll (keep f.vars c.dst v) c.also (Val.more v), mem := m }
  | some (x, _, level) => match v with
    | some (.arr l n) => if f.marks.length = level then
        .ok { f with
          vars := f.vars.set .u64 (lengthName x) n
          mem := m
          env := f.env.bind x l n
          gone := fun y => if y = x then false else f.gone y
          level := fun y => if y = x then level else f.level y }
      else .error .trap
    | _ => .error .trap

/-- Go on after a call that returned `v` and left the memory `m`. -/
def Frame.receive (f : Frame) (c : CallNode) (v : Option Val) (m : Mem Cell) : Except Stop Frame :=
  match f.receive₀ c v m with
  | .error e => .error e
  | .ok g => g.take c.takes (Val.handed v)

def Frame.lit (f : Frame) (level : Nat) (x : String) (data : List (BitVec 8)) : Except Stop Frame :=
  (f.alloc level x (BitVec.ofNat 64 data.length)).map fun g =>
    { g with mem := g.mem.fill f.mem.next (data.map GTy.u8.toCell) }

/-- All the bytes of an array, read one by one. -/
def Frame.bytes (f : Frame) (a n : String) : Except Stop (List (BitVec 8)) :=
  (List.range (f.env.size n).toNat).mapM fun i => do return GTy.u8.ofCell (f.mem.get (← f.at a n (BitVec.ofNat 64 i)))

def Frame.join (f : Frame) (level : Nat) (x a an b bn : String) : Except Stop Frame := do
  f.lit level x ((← f.bytes a an) ++ (← f.bytes b bn))

/-- Bind `x` to `n` new elements that start with these. -/
def Frame.put (f : Frame) (level : Nat) (x : String) (n : BitVec 64) (cells : List Cell) : Except Stop Frame :=
  (f.alloc level x n).map fun g => { g with mem := g.mem.fill f.mem.next cells }

def Frame.grow (f : Frame) (level : Nat) (x n : String) : Except Stop Frame :=
  if (f.env.size (sizeName x)).toNat ≤ (f.vars.get .u64 n).toNat then do
    f.put level x (f.vars.get .u64 n) (← (List.range (f.env.size (sizeName x)).toNat).mapM fun i => do
      return f.mem.get (← f.at x (sizeName x) (BitVec.ofNat 64 i)))
  else .error .trap

/-- The part of an array that a call returns, if it lies within. -/
def Frame.part (f : Frame) (arr len off n : String) : Outcome :=
  let (off, n) := (f.vars.get .u64 off, f.vars.get .u64 n)
  if !f.gone arr && decide (off.toNat + n.toNat ≤ (f.env.size len).toNat) then
    .ok (some (.arr ((f.env.ptr arr).1, (f.env.ptr arr).2 + off.toNat) n), f.mem)
  else .error .trap

/-- `none` means the fuel ran out before `n` iterations settled it. -/
def loop (cond : Frame → Except Stop Bool) (body : Frame → Option Res) : Nat → Frame → Option Res
  | 0, _ => none
  | n + 1, f =>
    match cond f with
    | .error s => some (.stop (.error s))
    | .ok false => some (.norm f)
    | .ok true =>
      match body f with
      | none => none
      | some (.norm f') => loop cond body n f'
      | some (.stop r) => some (.stop r)

def GS.eval (o : FOps) (call : CallSem) (n : Nat) : GS → Frame → Option Res
  | .skip, f => some (.norm f)
  | .seq a b, f =>
    match a.eval o call n f with
    | some (.norm f') => b.eval o call n f'
    | r => r
  | .set t x e, f => some <| .ofExcept do return { f with vars := f.vars.set t x (← e.eval o f) }
  | .store t arr len i e, f => some <| .ofExcept do
      let i ← i.eval o f
      let v ← e.eval o f
      let l ← f.at arr len i
      return { f with mem := f.mem.set l (t.toCell v) }
  | .ite c a b, f =>
    match c.eval o f with
    | .error s => some (.stop (.error s))
    | .ok true => a.eval o call n f
    | .ok false => b.eval o call n f
  | .while c b, f => loop (fun f => c.eval o f) (b.eval o call n) n f
  | .ret, f => some (.stop (.ok (none, f.mem)))
  | .retv t e, f => some <| .stop do return (some (.val t (← e.eval o f)), f.mem)
  | .retp arr len off n, f => some (.stop (f.part arr len off n))
  | .hand v xs more, f => some (.stop (f.hand v xs more))
  | .name k _ x a an, f => some (.ofExcept (f.name k x a an))
  | .call c, f =>
    match evalArgs o f c.args with
    | .error s => some (.stop (.error s))
    | .ok vs =>
      if f.mayPass c vs then
        match call c.fn vs f.mem with
        | none => none
        | some (.error s) => some (.stop (.error s))
        | some (.ok (v, m)) => some (.ofExcept (f.receive c v m))
      else some (.stop (.error .trap))
  | .alloc k _ x len, f => some <| .ofExcept do f.alloc k x (← len.eval o f)
  | .lit k x d, f => some (.ofExcept (f.lit k x d))
  | .join k x a an b bn, f => some (.ofExcept (f.join k x a an b bn))
  | .grow k _ x n, f => some (.ofExcept (f.grow k x n))
  | .assume a b, f => some <| .ofExcept <|
      if (f.vars.get .u64 a).toNat ≤ (f.vars.get .u64 b).toNat then .ok f else .error .wild
  | .open k, f => some (.ofExcept (f.open k))
  | .close k, f => some (.ofExcept (f.close k))

/-- `int name[len];` at the top of a function: zeroed memory for one call. -/
structure Buf where
  name : String
  elem : GTy
  len : GE .u64
  /-- what it starts with, for a constant, which nothing may write to -/
  data : List (BitVec 8) := []

def Buf.size (b : Buf) : String := sizeName b.name

/-- What a function asks of the CPU: its matrix unit with `@outer` or `@transpose`, its
    vectors with `@scan`. -/
inductive Accel | outer | transpose | product | scan
  /-- a scan that mostly ends early: without the loop over 64 bytes at a time -/
  | near
  /-- the same to tell the order of two strings: on x86 with vectors of 64 bytes where there are some, and with
      no jump on what is found among 33 to 64 -/
  | order
  deriving DecidableEq, Repr, Inhabited

/-- A struct's fields, in order. -/
abbrev Fields := List (String × GTy)

/-- An array of structs is one array per field: `balls[i].x` is `balls.x[i]`. As no
    pointer changes its type, nothing can tell that they lie interleaved. -/
structure Record where
  /-- the array of structs, `balls` -/
  base : String
  type : String
  fields : Fields
  /-- `@layout(columns)`: the fields really are arrays of their own -/
  columns : Bool := false
  /-- if there are structs inside: where each field starts, and the size of the whole -/
  layout : Option (List Nat × Nat) := none
  deriving DecidableEq, Repr

def Record.field (r : Record) (f : String) : String := r.base ++ "." ++ f
def Record.names (r : Record) : List String := r.fields.map (r.field ·.1)

structure Fn where
  iface : String
  selector : String
  symbol : String
  params : List Param
  ret : Option GTy
  /-- what a returned array holds; such a function has no `ret` -/
  gives : Option GTy := none
  /-- the arrays it can grow and hands back, with the variables for how much is in them; the
      parameters they start as come in the same order -/
  hands : List (String × String) := []
  /-- of a returned struct, the fields after the first, which is `ret` -/
  also : List GTy := []
  effect : Option (List String × List String)
  bounds : Lengths
  bufs : List Buf
  body : GS
  accel : Option Accel := none
  /-- by how many threads, if the matrix unit does it whole -/
  threads : Nat := 1
  /-- which of the arrays, parameters and buffers, are fields of the same structs -/
  records : List Record := []
  line : Nat
  peak : Option Goal := none
  /-- for `wyvec why`: has it marks, and is every check to be put into words? -/
  marked : Bool := false

def Fn.names (fn : Fn) : List String := fn.params.map (·.name)

/-- Falling off the end returns from a `void` function and traps in any other. -/
def fallOff (fn : Fn) (f : Frame) : Outcome :=
  if fn.ret.isNone && fn.gives.isNone && fn.hands.isEmpty then .ok (none, f.mem) else .error .trap

/-- A call, given `n` iterations' worth of patience per loop. -/
def Fn.run (o : FOps) (fn : Fn) (call : CallSem) (n : Nat) (f : Frame) : Option Outcome :=
  match fn.body.eval o call n f with
  | none => none
  | some (.norm f) => some (fallOff fn f)
  | some (.stop r) => some r

/-! ## Programs -/

/-- The part of the prelude that writes to standard output. -/
def outputName : String := "WYVOutput"

/-- The interfaces that are the language's own. -/
def preludeNames : List String := ["WYVString", "WYVBytes", outputName, "WYVSystem", "WYVTable", "WYVSort", "WYVLists", "WYVRooms", "WYVCopy", "WYVOrder", "WYVFile", "WYVInput", "WYVProcessInfo", "WYVBits", "WYVMath", "WYVFormat"]

/-- The interface that has what a program adds to strings, `@interface WYVString (Words)`. It is one of the program's
    own, so that nothing takes it for a part of the prelude. -/
def addedToStrings : String := "WYVString_added"

/-- Is `self` a string in the methods of it? -/
def onStrings (iface : String) : Bool := iface == "WYVString" || iface == addedToStrings

/-- The interface that `int main(void)` belongs to. -/
def programName : String := "WYVProgram"

inductive Def
  | fn (f : Fn)
  | kernel (k : Verified)
  /-- ask the system for something: the one way out of the program -/
  | sys (op : Sys)

/-- Where it is declared in the prelude. -/
def Sys.home : Sys → String × String
  | .print => (outputName, "print:")
  | .complain => ("WYVSystem", "complain:")
  | .openToRead => ("WYVSystem", "openToRead:")
  | .create => ("WYVSystem", "create:")
  | .openToAppend => ("WYVSystem", "openToAppend:")
  | .left => ("WYVSystem", "leftIn:")
  | .read => ("WYVSystem", "read:into:count:")
  | .write => ("WYVSystem", "write:from:")
  | .close => ("WYVSystem", "close:")
  | .input => ("WYVSystem", "input:count:")
  | .argumentCount => ("WYVSystem", "argumentCount")
  | .argumentLength => ("WYVSystem", "argumentLength:")
  | .argument => ("WYVSystem", "argument:into:count:")

def Sys.all : List Sys :=
  [.print, .complain, .openToRead, .create, .openToAppend, .left, .read, .write, .close, .input, .argumentCount, .argumentLength, .argument]

/-- What the linker, and C, know a method by. As in Objective-C a method is its interface, `+` or
    `-`, and its whole selector: every label, and whether there is a colon. No two methods come to
    the same name here: a colon is `_`, a `-` method has `__` after its interface, and a `_` that is
    part of a name is `_1`, which no label can begin with. -/
def symbolOf (iface : String) (method : Bool) (selector : String) : String :=
  let plain (s : String) := s.replace "_" "_1"
  s!"{plain iface}{if method then "__" else "_"}{(plain selector).replace ":" "_"}"

def Sys.symbol (op : Sys) : String := symbolOf op.home.1 false op.home.2

/-- Does it take the bytes of `text`? -/
def Sys.takes : Sys → Bool
  | .print | .complain | .openToRead | .create | .openToAppend | .write => true
  | _ => false
/-- Does it fill `into`? -/
def Sys.fills : Sys → Bool
  | .read | .input | .argument => true
  | _ => false
def Sys.nums : Sys → List (String × GTy)
  | .left | .read | .write | .close => [("file", .i64)]
  | .argumentLength | .argument => [("index", .u64)]
  | _ => []
def Sys.ret : Sys → Option GTy
  | .print | .complain => none
  | _ => some .i64

abbrev Prog := List (String × Def)

def Def.params : Def → List Param
  | .fn f => f.params
  | .kernel k => k.1.params
  | .sys op => op.nums.map (fun (x, t) => ⟨x, if t = .u64 then .usize else .val t, false⟩) ++
      (if op.takes then [⟨"text.bytes", .arr .u8 true, false⟩, ⟨"text.length", .usize, false⟩] else []) ++
      if op.fills then [⟨"into", .arr .u8 false, false⟩, ⟨"count", .usize, false⟩] else []
def Def.bounds : Def → Lengths
  | .fn f => f.bounds
  | .kernel k => k.1.bounds
  | .sys op => (if op.takes then [("text.bytes", "text.length")] else []) ++ if op.fills then [("into", "count")] else []
def Def.effect : Def → Option (List String × List String)
  | .fn f => f.effect
  | .kernel k => k.1.effect.map fun e => (e.reads, e.writes)
  -- none, so that nothing with an `@effect` can ask for anything
  | .sys _ => none
def Def.ret : Def → Option GTy
  | .fn f => f.ret
  | .kernel _ => none
  | .sys op => op.ret
def Def.gives : Def → Option GTy
  | .fn f => f.gives
  | .kernel _ | .sys _ => none
def Def.hands : Def → List (String × String)
  | .fn f => f.hands
  | .kernel _ | .sys _ => []
/-- Is this parameter one that an array comes in which the function can grow? -/
def isPlace (x : String) : Bool := x.startsWith ".in."
/-- May an array that the function returns, or hands back, lead into what came as `x`? One that is
    handed back leads to new memory, or to what came for one that can grow. -/
def Fn.yields (f : Fn) (x : String) : Bool := f.hands.isEmpty || isPlace x
def Def.yields : Def → String → Bool
  | .fn f, x => f.yields x
  | .kernel _, _ | .sys _, _ => true
def Def.also : Def → List GTy
  | .fn f => f.also
  | .kernel _ | .sys _ => []
def Def.names (d : Def) : List String := d.params.map (·.name)

def bindVars (names : List String) (vs : List ArgV) : Store String where
  base t x := match argOf names vs x with
    | some (.val t' v) => if h : t' = t then h ▸ v else t.zero
    | _ => t.zero

def kernelEnv (env : GEnv) (vars : Store String) : Env Cell where
  scalar x := GTy.f32.toCell (vars.get .f32 x)
  size x := (env.size x).toNat
  ptr := env.ptr

def GEnv.add (env : GEnv) (b : Buf) (l : Loc) (n : BitVec 64) : GEnv := env.bind b.name l n

/-- Allocate a call's buffers. One of 2^62 elements or more traps. -/
def allocBufs (o : FOps) (vars : Store String) :
    List Buf → GEnv → Mem Cell → Except Stop (GEnv × Mem Cell)
  | [], env, m => .ok (env, m)
  | b :: bs, env, m =>
    match b.len.eval o { vars, mem := m, env } with
    | .error e => .error e
    | .ok n =>
      if n.toNat < 2 ^ 62 then
        allocBufs o vars bs (env.add b (m.next, 0) n) ((m.alloc n.toNat 0).1.fill m.next (b.data.map GTy.u8.toCell))
      else .error .trap

def closeBufs (a b : Nat) : Outcome → Outcome
  | .ok (v, m) => .ok (v, m.release a b)
  | .error e => .error e

/-- The arrays the body binds. -/
def GS.binds : GS → List (String × GTy × Nat)
  | .alloc k t x _ | .grow k t x _ => [(x, t, k)]
  | .lit k x _ | .join k x .. => [(x, .u8, k)]
  | .call c => c.bind.toList ++ c.takes.map (·.1)
  | .name k t x _ _ => [(x, t, k)]
  | .seq a b | .ite _ a b => a.binds ++ b.binds
  | .while _ b => b.binds
  | _ => []

/-- Is `x` one of these? The body is searched once per call, and not per access. -/
def boundIn (names : List (String × GTy × Nat)) (x : String) : Bool := names.any (·.1 == x)

def Fn.isBound (fn : Fn) (x : String) : Bool := boundIn fn.body.binds x

/-- One call: bind the arguments, allocate, run, and free what was allocated. -/
def Fn.scoped (o : FOps) (fn : Fn) (run : Frame → Option Outcome) (vs : List ArgV)
    (m : Mem Cell) : Option Outcome :=
  match allocBufs o (bindVars fn.names vs) fn.bufs (bindEnv fn.names vs) m with
  | .error e => some (.error e)
  | .ok (env, m') => (run { vars := bindVars fn.names vs, mem := m', env, gone := boundIn fn.body.binds }).map (closeBufs m.next m'.next)

/-- The places of the first `n` elements of an array. -/
def GEnv.places (env : GEnv) (x n : String) : List Loc :=
  let l := env.ptr x
  (List.range (env.size n).toNat).map fun k : Nat => (l.1, l.2 + (k : Int))

def Mem.puts (m : Mem Cell) : List (Loc × BitVec 8) → Mem Cell
  | [] => m
  | (l, b) :: ps => Mem.puts (m.set l (GTy.u8.toCell b)) ps

/-- The memory the system is shown, and the memory it may fill. -/
def Sys.given (op : Sys) (env : GEnv) : List Loc := if op.takes then env.places "text.bytes" "text.length" else []
def Sys.room (op : Sys) (env : GEnv) : List Loc := if op.fills then env.places "into" "count" else []

/-- Ask the system, if all the memory it is shown may be read, and all it may fill written.
    What was asked is noted down, and so is how much there was room for. It fills no more
    than that, and says how much it was, or something below 0. -/
def Sys.ask (o : FOps) (op : Sys) (env : GEnv) (vars : Store String) (m : Mem Cell) : Option (Option Val × Mem Cell) :=
  if (op.given env).all m.valid && (op.room env).all m.valid then
    let e : Event :=
      { op, bytes := (op.given env).map fun l => GTy.u8.ofCell (m.get l)
        nums := op.nums.map (fun (x, t) => t.toCell (vars.get t x)) ++ if op.fills then [BitVec.ofNat 64 (op.room env).length] else [] }
    let out := e :: m.out
    let a := o.world out
    let data := if a.ret.toInt < 0 then [] else a.data.take (op.room env).length
    let ret := if op.fills && !decide (a.ret.toInt < 0) then BitVec.ofNat 64 data.length else a.ret
    some (op.ret.map fun _ => .val .i64 ret, { m.puts ((op.room env).zip data) with out })
  else none

/-- Enter a definition by name, given what a function's body does. -/
def Prog.enter (o : FOps) (p : Prog) (body : Fn → Frame → Option Outcome) : CallSem :=
  fun f vs m => match p.lookup f with
    | none => some (.error .wild)
    | some (.fn fn) => fn.scoped o (body fn) vs m
    | some (.kernel k) =>
      let names := (Def.kernel k).names
      match runSafe o.cells (kernelEnv (bindEnv names vs) (bindVars names vs)) k.1.bounds true k.1.body m with
      | none => some (.error .wild)
      | some m => some (.ok (none, m))
    | some (.sys op) =>
      let names := (Def.sys op).names
      match op.ask o (bindEnv names vs) (bindVars names vs) m with
      | none => some (.error .wild)
      | some r => some (.ok r)

/-- Calls, at most `n` deep and with `n` iterations' patience per loop. -/
def Prog.call (o : FOps) (p : Prog) : Nat → CallSem
  | 0 => fun _ _ _ => none
  | n + 1 => p.enter o fun fn f => fn.run o (Prog.call o p n) (n + 1) f

/-! ## The check -/

def GE.loads : {t : GTy} → GE t → List (String × String)
  | _, .size _ _ | _, .var _ _ | _, .i32 _ | _, .u64 _ | _, .f32 _ | _, .i64 _ | _, .f64 _ | _, .u8 _ => []
  | _, .bin _ _ a b | _, .cmp _ _ a b => a.loads ++ b.loads
  | _, .neg _ a => a.loads
  | _, .conv _ _ a | _, .bits _ _ a => a.loads
  | _, .fma a b c => a.loads ++ (b.loads ++ c.loads)
  | _, .load _ arr len i => (arr, len) :: i.loads

def GArg.loads : GArg → List (String × String)
  | .val _ e => e.loads
  | .ptr _ e => e.loads

/-- Arrays read and arrays written, each with the length it is checked against. What a
    callee does with an array is the callee's; see `callOk`. -/
def GS.reads : GS → List (String × String)
  | .skip | .ret => []
  | .seq a b => a.reads ++ b.reads
  | .set _ _ e | .retv _ e => e.loads
  | .store _ _ _ i e => i.loads ++ e.loads
  | .ite c a b => c.loads ++ a.reads ++ b.reads
  | .while c b => c.loads ++ b.reads
  | .call c => c.args.flatMap GArg.loads
  | .alloc _ _ _ n => n.loads
  | .retp arr len _ _ => [(arr, len)]
  | .hand _ xs _ => xs.map fun x => (x.1, sizeName x.1)
  | .name _ _ _ a an => [(a, an)]
  | .join _ _ a an b bn => [(a, an), (b, bn)]
  | .grow _ _ x _ => [(x, sizeName x)]
  | .open _ | .close _ | .lit .. | .assume .. => []

def GS.writes : GS → List (String × String)
  | .skip | .ret | .set .. | .retv .. | .retp .. | .hand .. | .name .. | .call _ | .alloc .. | .lit .. | .join .. | .grow .. | .open _ | .close _ | .assume .. => []
  | .seq a b | .ite _ a b => a.writes ++ b.writes
  | .store _ arr len _ _ => [(arr, len)]
  | .while _ b => b.writes

def GS.calls : GS → List CallNode
  | .seq a b | .ite _ a b => a.calls ++ b.calls
  | .while _ b => b.calls
  | .call c => [c]
  | _ => []

def Def.calls : Def → List String
  | .fn f => f.body.calls.map (·.fn) | _ => []

/-- The arrays it returns, or parts of them. -/
def GS.returns : GS → List (String × String)
  | .seq a b | .ite _ a b => a.returns ++ b.returns
  | .while _ b => b.returns
  | .retp arr len _ _ => [(arr, len)]
  | .hand _ xs _ => xs.map fun x => (x.1, sizeName x.1)
  | _ => []

/-- Does it only ever return by handing back these? -/
def GS.hands (xs : List (String × String)) (ret : Option GTy) (also : List GTy) : GS → Bool
  | .seq a b | .ite _ a b => a.hands xs ret also && b.hands xs ret also
  | .while _ b => b.hands xs ret also
  | .hand v ys more => ys == xs && v.map (·.1) == ret && more.map (·.1) == also
  | .ret | .retv .. | .retp .. => false
  | _ => true

/-- Does it hand back nothing? -/
def GS.handless : GS → Bool
  | .seq a b | .ite _ a b => a.handless && b.handless
  | .while _ b => b.handless
  | .hand .. => false
  | _ => true

/-- The second names it gives to arrays: which, and of what. -/
def GS.named : GS → List ((String × GTy × Nat) × String × String)
  | .seq a b | .ite _ a b => a.named ++ b.named
  | .while _ b => b.named
  | .name k t x a an => [((x, t, k), a, an)]
  | _ => []

/-- The names bound to constants, which nothing may write to. -/
def GS.lits : GS → List String
  | .seq a b | .ite _ a b => a.lits ++ b.lits
  | .while _ b => b.lits
  | .lit _ x _ => [x]
  | _ => []

/-- What it joins, each with its length. -/
def GS.joins : GS → List (String × String)
  | .seq a b | .ite _ a b => a.joins ++ b.joins
  | .while _ b => b.joins
  | .join _ _ a an b bn => [(a, an), (b, bn)]
  | _ => []

/-- Does it rely on nothing but itself? What the optimizer adds has its own proof. -/
def GS.frank : GS → Bool
  | .seq a b | .ite _ a b => a.frank && b.frank
  | .while _ b => b.frank
  | .assume .. => false
  | _ => true

/-- The pointer the caller passes for the callee's parameter `x`. -/
def CallNode.passed (c : CallNode) (x : String) : Option String :=
  match argOf c.names c.args x with
  | some (.ptr a _) => some a
  | _ => none

/-- A kernel can be called when all its accesses are to declared lengths, and its
    loops run over nothing else. -/
def Def.callable : Def → Bool
  | .fn _ | .sys _ => true
  | .kernel k => k.1.body.all (Stmt.boundsOk k.1.bounds true) &&
      k.1.params.all fun q => q.ty != .usize || k.1.bounds.any (·.2 == q.name)

def Fn.isBuf (fn : Fn) (x : String) : Bool := fn.bufs.any (·.name == x)

/-- Every array the body may touch: what was passed, and its own buffers. -/
def Fn.arrays (fn : Fn) : Lengths := fn.bounds ++ (fn.bufs.map fun b => (b.name, b.size)) ++ fn.body.binds.map fun b => (b.1, sizeName b.1)

/-- The arrays an expression reads, each with the element type it reads. -/
def GE.touches : {t : GTy} → GE t → List (String × GTy)
  | _, .size _ _ | _, .var _ _ | _, .i32 _ | _, .u64 _ | _, .f32 _ | _, .i64 _ | _, .f64 _ | _, .u8 _ => []
  | _, .bin _ _ a b | _, .cmp _ _ a b => a.touches ++ b.touches
  | _, .neg _ a | _, .conv _ _ a | _, .bits _ _ a => a.touches
  | _, .fma a b c => a.touches ++ b.touches ++ c.touches
  | _, .load t arr _ i => (arr, t) :: i.touches

def GS.touches : GS → List (String × GTy)
  | .skip | .ret => []
  | .seq a b => a.touches ++ b.touches
  | .set _ _ e | .retv _ e => e.touches
  | .store t arr _ i e => (arr, t) :: (i.touches ++ e.touches)
  | .ite c a b => c.touches ++ a.touches ++ b.touches
  | .while c b => c.touches ++ b.touches
  | .alloc _ _ _ n => n.touches
  | .join _ _ a _ b _ => [(a, .u8), (b, .u8)]
  | .grow _ t x _ => [(x, t)]
  | .open _ | .close _ | .lit .. | .retp .. | .hand .. | .assume .. => []
  | .name _ t _ a _ => [(a, t)]
  | .call c => c.args.flatMap fun | .val _ e => e.touches | .ptr _ e => e.touches

/-- What an array of this function holds. -/
def Fn.elem (fn : Fn) (x : String) : Option GTy :=
  match fn.bufs.find? (·.name == x) with
  | some b => some b.elem
  | none => match fn.body.binds.lookup x with
    | some (t, _) => some t
    | none => (fn.params.find? (·.name == x)).bind (·.ty.elem)

/-- One pointer stands for all fields of an array of structs, so a call has to pass
    them together, for fields of the same struct. -/
def Fn.together (p : Prog) (fn : Fn) : Bool :=
  fn.body.calls.all fun c => match p.lookup c.fn with
    | some (.fn d) =>
      (d.records.all fun q => d.params.all (fun a => !q.names.contains a.name) || fn.records.any fun r =>
        r.type == q.type && r.columns == q.columns && r.fields == q.fields && q.fields.all fun (f, _) => c.passed (q.field f) == some (r.field f)) &&
      -- and no field goes anywhere by itself, unless it is an array of its own
      d.params.all fun a => d.records.any (·.names.contains a.name) || match c.passed a.name with
        | some x => !fn.records.any fun r => !r.columns && r.names.contains x
        | none => true
    | _ => c.names.all fun a => match c.passed a with
        | some x => !fn.records.any fun r => !r.columns && r.names.contains x
        | none => true

/-- Every array is used, and passed on, as what it holds. The model has one element
    per cell and could not tell; the machine's addresses depend on it. -/
def Fn.typed (p : Prog) (fn : Fn) : Bool :=
  (fn.body.touches.all fun (x, t) => fn.elem x == some t) &&
  (fn.body.writes.all fun (x, _) => !fn.body.lits.contains x && fn.bufs.all fun b => b.name != x || b.data.isEmpty) &&
  (fn.body.returns.all fun (x, _) => !fn.hands.isEmpty || fn.elem x == fn.gives) &&
  (if fn.hands.isEmpty && fn.also.isEmpty then fn.body.handless else fn.gives.isNone && (fn.ret.isSome || fn.also.isEmpty) && fn.body.hands fn.hands fn.ret fn.also) &&
  -- copied whole, from arrays that were passed, which cannot be gone
  (fn.body.joins.all fun q => fn.bounds.contains q) &&
  fn.body.calls.all fun c => match p.lookup c.fn with
    | none => false
    | some d => (d.params.all fun q => q.ty.elem.isNone || (c.passed q.name).bind fn.elem == q.ty.elem) &&
      -- what is handed back is of the types that are taken
      c.takes.length == d.hands.length && c.also.map (·.1) == d.also &&
      match d with
      | .fn g => (c.takes.zip g.hands).all fun (t, h) => g.elem h.1 == some t.1.2.1
      | _ => true

/-- Buffers are new names, and their lengths read no memory. -/
def freshBufs : Lengths → List Buf → Bool
  | _, [] => true
  | ls, b :: bs => b.len.loads.isEmpty && (ls.all fun p => p.1 != b.name && p.2 != b.size) &&
      freshBufs (ls ++ [(b.name, b.size)]) bs

/-- May `fn` make this call? Every length the callee relies on is checked against
    one the caller relies on, and the callee's effects fall under the caller's. -/
def callOk (p : Prog) (fn : Fn) (c : CallNode) : Bool :=
  match p.lookup c.fn with
  | none => false
  | some d =>
    c.names == d.names && c.args.length == c.names.length && c.ret == d.ret &&
    (match c.dst with | none => true | some (t, _) => d.ret == some t) &&
    (match c.bind with | none => true | some (_, t, _) => d.gives == some t) &&
    (c.takes.isEmpty || !d.hands.isEmpty) &&
    (d.bounds.all fun b => match c.passed b.1 with
      | none => false
      | some a => match fn.arrays.lookup a with
        | none => false
        | some len => c.checks.contains (b.1, b.2, len)) &&
    (match fn.effect with
      | none => true
      | some (rs, ws) => match d.effect with
        | none => false
        | some (rs', ws') =>
          (rs'.all fun x => (c.passed x).any fun a => rs.contains a || fn.isBuf a) && ws'.all fun x => (c.passed x).any fun a => ws.contains a || fn.isBuf a) &&
    d.callable

/-- Arrays bound along the way have names of their own, one pool level each, and are
    of no concern to an `@effect`, which such a function cannot have yet. -/
def Fn.bindsOk (fn : Fn) : Bool :=
  fn.body.binds.all fun (x, t, k) => fn.effect.isNone && ((fn.bounds ++ fn.bufs.map fun b => (b.name, b.size)).all fun q => q.1 != x && q.2 != sizeName x) &&
    fn.body.binds.all fun (y, t', k') => (x != y || (t == t' && k == k')) && (x == y || sizeName x != sizeName y)

/-- An argument for an array that the callee can grow. -/
def CallNode.places (c : CallNode) : List GArg := (c.names.zip c.args).filterMap fun (x, a) => if isPlace x then some a else none

/-- Arrays that may lead into this call's buffers, or into what it may not hand back: these, and what
    a call returned that was passed one, or handed back when it came for one that can grow. -/
def Fn.tied (fn : Fn) : List String :=
  let calls := fn.body.calls
  let names := fn.body.named
  let step (seen : List String) := (seen ++ (names.filterMap fun q => if seen.contains q.2.1 then some q.1.1 else none) ++ calls.flatMap fun c =>
    (if c.args.any fun | .ptr a _ => seen.contains a | _ => false then c.bind.toList.map (·.1) else []) ++
      if c.places.any fun | .ptr a _ => seen.contains a | _ => false then c.takes.map (·.1.1) else []).eraseDups
  -- as many rounds as there are calls and second names are enough, and one that finds nothing new is the last
  let rec go : Nat → List String → List String
    | 0, seen => seen
    | n + 1, seen => let next := step seen; if next.length == seen.length then next else go n next
  go (calls.length + names.length) (fn.bufs.map (·.name) ++ (fn.bounds.map (·.1)).filter (!fn.yields ·))

/-- No returned array leads into a buffer, which is freed on return: `tied` has every buffer, and
    whatever comes of a call that is passed one. -/
def Fn.returnsOkFor (fn : Fn) (tied : List String) : Bool :=
  (fn.bufs.all fun b => tied.contains b.name) &&
  (fn.bounds.all fun b => fn.yields b.1 || tied.contains b.1) &&
  (fn.body.calls.all fun c => c.bind.toList.all fun (x, _) =>
    tied.contains x || c.args.all fun | .ptr a _ => !tied.contains a | _ => true) &&
  (fn.body.calls.all fun c => (c.takes.map (·.1)).all fun (x, _) =>
    tied.contains x || c.places.all fun | .ptr a _ => !tied.contains a | _ => true) &&
  (fn.body.named.all fun q => tied.contains q.1.1 || !tied.contains q.2.1) &&
  fn.body.returns.all fun (x, _) => !tied.contains x

def Fn.returnsOk (fn : Fn) : Bool := fn.returnsOkFor fn.tied

/-- Every access is checked against the length the caller vouches for, `@effect`
    names every array touched, and every call is allowed. -/
def Fn.verify (p : Prog) (fn : Fn) : Bool :=
  (fn.body.reads.all fun p => fn.arrays.lookup p.1 == some p.2) &&
  (fn.body.writes.all fun p => fn.arrays.lookup p.1 == some p.2) &&
  (match fn.effect with
  | none => true
  | some (rs, ws) => (fn.body.reads.all fun p => rs.contains p.1 || fn.isBuf p.1) &&
      fn.body.writes.all fun p => ws.contains p.1 || fn.isBuf p.1) &&
  fn.body.calls.all (callOk p fn) && freshBufs fn.bounds fn.bufs && fn.bindsOk && fn.returnsOk && fn.body.frank

def Prog.verify (p : Prog) : Bool := p.all fun d => match d.2 with
  | .fn f => (f.typed p && f.together p) && f.verify p
  | .kernel _ | .sys _ => true

def Def.relayout (lay : Fn → List Record) : Def → Def
  | .fn f => .fn { f with records := lay f }
  | .kernel k => .kernel k
  | .sys op => .sys op

/-- The same program with its structs laid out otherwise. -/
def Prog.relayout (p : Prog) (lay : Fn → List Record) : Prog := p.map fun d => (d.1, d.2.relayout lay)

def VerifiedProg := { p : Prog // p.verify = true }

end Wyve
