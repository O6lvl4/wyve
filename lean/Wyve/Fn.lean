import Wyve.Verify
/-
  Ordinary functions: integers, locals, `if`, `while`, `return`.

  Kernels must be proven before they compile. Functions need not be: whatever
  could go wrong is checked as it runs, and a failed check traps. Overflow,
  division by zero and an index past the declared length all trap.

  Expressions are typed by construction, so evaluation has no type errors.
-/
namespace Wyve

inductive GTy | i32 | u64 | f32 | bool
  deriving DecidableEq, Repr

/-- A float is its bit pattern; `Ops` says what arithmetic does to it. -/
abbrev GTy.den : GTy → Type
  | .i32 | .f32 => BitVec 32
  | .u64 => BitVec 64
  | .bool => Bool

def GTy.zero : (t : GTy) → t.den
  | .i32 | .f32 => (0 : BitVec 32)
  | .u64 => (0 : BitVec 64)
  | .bool => false

/-- Memory cells are 32 bits wide, and arrays hold `i32` or `f32`. -/
def GTy.ofCell : (t : GTy) → BitVec 32 → t.den
  | .i32, b | .f32, b => b
  | .u64, _ => (0 : BitVec 64)
  | .bool, _ => false

def GTy.toCell : (t : GTy) → t.den → BitVec 32
  | .i32, b | .f32, b => b
  | .u64, _ | .bool, _ => 0

/-- Typed storage: one value per type and key. -/
structure Store (K : Type) where
  get : (t : GTy) → K → t.den

def Store.set {K} [DecidableEq K] (s : Store K) (t : GTy) (k : K) (v : t.den) : Store K :=
  ⟨fun t' k' => if h : t' = t then if k' = k then h ▸ v else s.get t' k' else s.get t' k'⟩

inductive IOp | add | sub | mul | div | rem
  deriving DecidableEq, Repr
inductive Cmp | lt | le | gt | ge | eq | ne
  deriving DecidableEq, Repr

structure FOps extends Ops (BitVec 32) where
  cmp : Cmp → BitVec 32 → BitVec 32 → Bool

inductive GE : GTy → Type
  | var (t : GTy) (x : String) : GE t
  | i32 (v : BitVec 32) : GE .i32
  | u64 (v : BitVec 64) : GE .u64
  | f32 (bits : UInt32) : GE .f32
  | ibin (op : IOp) (a b : GE .i32) : GE .i32
  | ubin (op : IOp) (a b : GE .u64) : GE .u64
  | fbin (op : BinOp) (a b : GE .f32) : GE .f32
  | fneg (a : GE .f32) : GE .f32
  | icmp (c : Cmp) (a b : GE .i32) : GE .bool
  | ucmp (c : Cmp) (a b : GE .u64) : GE .bool
  | fcmp (c : Cmp) (a b : GE .f32) : GE .bool
  /-- `arr[idx]`, checked against the parameter `len` -/
  | load (t : GTy) (arr len : String) (idx : GE .u64) : GE t

inductive GS
  | skip
  | seq (a b : GS)
  | set (t : GTy) (x : String) (e : GE t)
  | store (t : GTy) (arr len : String) (idx : GE .u64) (e : GE t)
  | ite (c : GE .bool) (a b : GS)
  | while (c : GE .bool) (b : GS)
  | ret
  | retv (t : GTy) (e : GE t)

/-! ## Meaning -/

/-- Why a run ends early. `wild` is an access outside live memory: undefined
    behaviour, which `fn_safe` rules out. -/
inductive Stop | trap | wild
  deriving DecidableEq, Repr

structure GEnv where
  size : String → BitVec 64
  ptr : String → Loc

structure Frame where
  vars : Store String
  mem : Mem (BitVec 32)

/-- Signed 32-bit arithmetic, trapping when the exact result does not fit. -/
def IOp.i32 (op : IOp) (a b : BitVec 32) : Except Stop (BitVec 32) :=
  let fit (r : Int) := if -(2 ^ 31) ≤ r ∧ r < 2 ^ 31 then .ok (BitVec.ofInt 32 r) else .error .trap
  match op with
  | .add => fit (a.toInt + b.toInt)
  | .sub => fit (a.toInt - b.toInt)
  | .mul => fit (a.toInt * b.toInt)
  | .div => if b = 0 then .error .trap else fit (a.toInt.tdiv b.toInt)
  | .rem => if b = 0 then .error .trap else
      if a.toInt = -(2 ^ 31) ∧ b.toInt = -1 then .error .trap else .ok (BitVec.ofInt 32 (a.toInt.tmod b.toInt))

def IOp.u64 (op : IOp) (a b : BitVec 64) : Except Stop (BitVec 64) :=
  let fit (r : Nat) := if r < 2 ^ 64 then .ok (BitVec.ofNat 64 r) else .error .trap
  match op with
  | .add => fit (a.toNat + b.toNat)
  | .sub => if a.toNat < b.toNat then .error .trap else fit (a.toNat - b.toNat)
  | .mul => fit (a.toNat * b.toNat)
  | .div => if b = 0 then .error .trap else fit (a.toNat / b.toNat)
  | .rem => if b = 0 then .error .trap else fit (a.toNat % b.toNat)

def Cmp.int (c : Cmp) (a b : Int) : Bool :=
  match c with
  | .lt => a < b | .le => a ≤ b | .gt => b < a | .ge => b ≤ a | .eq => a = b | .ne => a ≠ b

/-- The address of `arr[i]`, or why there is none. -/
def access (env : GEnv) (m : Mem (BitVec 32)) (arr len : String) (i : BitVec 64) : Except Stop Loc :=
  if i.toNat < (env.size len).toNat then
    let l : Loc := ((env.ptr arr).1, (env.ptr arr).2 + i.toNat)
    if m.valid l then .ok l else .error .wild
  else .error .trap

def GE.eval (o : FOps) (env : GEnv) (f : Frame) : {t : GTy} → GE t → Except Stop t.den
  | _, .var t x => .ok (f.vars.get t x)
  | _, .i32 v => .ok v
  | _, .u64 v => .ok v
  | _, .f32 b => .ok (o.lit b)
  | _, .ibin op a b => do op.i32 (← a.eval o env f) (← b.eval o env f)
  | _, .ubin op a b => do op.u64 (← a.eval o env f) (← b.eval o env f)
  | _, .fbin op a b => do return o.bin op (← a.eval o env f) (← b.eval o env f)
  | _, .fneg a => do return o.neg (← a.eval o env f)
  | _, .icmp c a b => do return c.int (← a.eval o env f).toInt (← b.eval o env f).toInt
  | _, .ucmp c a b => do return c.int (← a.eval o env f).toNat (← b.eval o env f).toNat
  | _, .fcmp c a b => do return o.cmp c (← a.eval o env f) (← b.eval o env f)
  | _, .load t arr len i => do return t.ofCell (f.mem.get (← access env f.mem arr len (← i.eval o env f)))

/-- How a whole call ends: a returned value, if any, and the memory. -/
abbrev Outcome := Except Stop (Option (Sigma GTy.den) × Mem (BitVec 32))

/-- How a statement ends: control goes on, or the call is over. -/
inductive Res
  | norm (f : Frame)
  | stop (r : Outcome)

def Res.ofExcept (r : Except Stop Frame) : Res :=
  match r with
  | .ok f => .norm f
  | .error s => .stop (.error s)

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

def GS.eval (o : FOps) (env : GEnv) (n : Nat) : GS → Frame → Option Res
  | .skip, f => some (.norm f)
  | .seq a b, f =>
    match a.eval o env n f with
    | some (.norm f') => b.eval o env n f'
    | r => r
  | .set t x e, f => some <| .ofExcept do return { f with vars := f.vars.set t x (← e.eval o env f) }
  | .store t arr len i e, f => some <| .ofExcept do
      let i ← i.eval o env f
      let v ← e.eval o env f
      let l ← access env f.mem arr len i
      return { f with mem := f.mem.set l (t.toCell v) }
  | .ite c a b, f =>
    match c.eval o env f with
    | .error s => some (.stop (.error s))
    | .ok true => a.eval o env n f
    | .ok false => b.eval o env n f
  | .while c b, f => loop (fun f => c.eval o env f) (b.eval o env n) n f
  | .ret, f => some (.stop (.ok (none, f.mem)))
  | .retv t e, f => some <| .stop do return (some ⟨t, ← e.eval o env f⟩, f.mem)

structure Fn where
  iface : String
  selector : String
  symbol : String
  params : List Param
  ret : Option GTy
  effect : Option (List String × List String)
  bounds : Lengths
  body : GS
  line : Nat

/-- Falling off the end returns from a `void` function and traps in any other. -/
def fallOff (ret : Option GTy) (f : Frame) : Outcome :=
  match ret with
  | none => .ok (none, f.mem)
  | some _ => .error .trap

/-- A call, given `n` iterations' worth of patience per loop. -/
def Fn.run (o : FOps) (env : GEnv) (fn : Fn) (n : Nat) (f : Frame) : Option Outcome :=
  match fn.body.eval o env n f with
  | none => none
  | some (.norm f) => some (fallOff fn.ret f)
  | some (.stop r) => some r

/-! ## The check -/

/-- The value types of scalar parameters, and the element types of pointers. -/
def Ty.scalar : Ty → Option GTy
  | .float => some .f32 | .int => some .i32 | .usize => some .u64 | _ => none
def Ty.elem : Ty → Option GTy
  | .ptr _ => some .f32 | .iptr _ => some .i32 | _ => none

def GE.loads : {t : GTy} → GE t → List (String × String)
  | _, .var _ _ | _, .i32 _ | _, .u64 _ | _, .f32 _ => []
  | _, .ibin _ a b | _, .ubin _ a b | _, .fbin _ a b
  | _, .icmp _ a b | _, .ucmp _ a b | _, .fcmp _ a b => a.loads ++ b.loads
  | _, .fneg a => a.loads
  | _, .load _ arr len i => (arr, len) :: i.loads

/-- Arrays read and arrays written, each with the length it is checked against. -/
def GS.reads : GS → List (String × String)
  | .skip | .ret => []
  | .seq a b => a.reads ++ b.reads
  | .set _ _ e | .retv _ e => e.loads
  | .store _ _ _ i e => i.loads ++ e.loads
  | .ite c a b => c.loads ++ a.reads ++ b.reads
  | .while c b => c.loads ++ b.reads

def GS.writes : GS → List (String × String)
  | .skip | .ret | .set .. | .retv .. => []
  | .seq a b | .ite _ a b => a.writes ++ b.writes
  | .store _ arr len _ _ => [(arr, len)]
  | .while _ b => b.writes

/-- Every access is checked against the length the caller vouches for, and
    `@effect` names every array touched. -/
def Fn.verify (fn : Fn) : Bool :=
  (fn.body.reads.all fun p => fn.bounds.lookup p.1 == some p.2) &&
  (fn.body.writes.all fun p => fn.bounds.lookup p.1 == some p.2) &&
  match fn.effect with
  | none => true
  | some (rs, ws) => (fn.body.reads.all fun p => rs.contains p.1) &&
      fn.body.writes.all fun p => ws.contains p.1

def VerifiedFn := { fn : Fn // fn.verify = true }

end Wyve
