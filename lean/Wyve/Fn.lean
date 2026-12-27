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

inductive IOp | add | sub | mul | div | rem | and | or | xor | shl | shr
  deriving DecidableEq, Repr
inductive Cmp | lt | le | gt | ge | eq | ne
  deriving DecidableEq, Repr

structure FOps extends Ops (BitVec 32) where
  cmp : Cmp → BitVec 32 → BitVec 32 → Bool
  /-- the nearest float -/
  ofInt : Int → BitVec 32
  /-- towards zero; `none` for what is not a number, or has 2^64 or more in it -/
  toInt : BitVec 32 → Option Int

inductive GE : GTy → Type
  | var (t : GTy) (x : String) : GE t
  | i32 (v : BitVec 32) : GE .i32
  | u64 (v : BitVec 64) : GE .u64
  | f32 (bits : UInt32) : GE .f32
  | ibin (op : IOp) (a b : GE .i32) : GE .i32
  | ubin (op : IOp) (a b : GE .u64) : GE .u64
  | fbin (op : BinOp) (a b : GE .f32) : GE .f32
  | fneg (a : GE .f32) : GE .f32
  | fma (a b c : GE .f32) : GE .f32
  | icmp (c : Cmp) (a b : GE .i32) : GE .bool
  | ucmp (c : Cmp) (a b : GE .u64) : GE .bool
  | fcmp (c : Cmp) (a b : GE .f32) : GE .bool
  | conv (a b : GTy) (e : GE a) : GE b
  /-- `arr[idx]`, checked against the parameter `len` -/
  | load (t : GTy) (arr len : String) (idx : GE .u64) : GE t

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

inductive GS
  | skip
  | seq (a b : GS)
  | set (t : GTy) (x : String) (e : GE t)
  | store (t : GTy) (arr len : String) (idx : GE .u64) (e : GE t)
  | ite (c : GE .bool) (a b : GS)
  | while (c : GE .bool) (b : GS)
  | ret
  | retv (t : GTy) (e : GE t)
  | call (c : CallNode)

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

/-- Signed 32-bit arithmetic, trapping when the exact result does not fit. The
    bit operations work on two's complement: `<<` drops what it shifts out, `>>`
    keeps the sign, and a shift by the width or more traps. -/
def IOp.i32 (op : IOp) (a b : BitVec 32) : Except Stop (BitVec 32) :=
  let fit (r : Int) := if -(2 ^ 31) ≤ r ∧ r < 2 ^ 31 then .ok (BitVec.ofInt 32 r) else .error .trap
  match op with
  | .add => fit (a.toInt + b.toInt)
  | .sub => fit (a.toInt - b.toInt)
  | .mul => fit (a.toInt * b.toInt)
  | .div => if b = 0 then .error .trap else fit (a.toInt.tdiv b.toInt)
  | .rem => if b = 0 then .error .trap else
      if a.toInt = -(2 ^ 31) ∧ b.toInt = -1 then .error .trap else .ok (BitVec.ofInt 32 (a.toInt.tmod b.toInt))
  | .and => .ok (a &&& b)
  | .or => .ok (a ||| b)
  | .xor => .ok (a ^^^ b)
  | .shl => if b.toNat < 32 then .ok (a <<< b.toNat) else .error .trap
  | .shr => if b.toNat < 32 then .ok (a.sshiftRight b.toNat) else .error .trap

def IOp.u64 (op : IOp) (a b : BitVec 64) : Except Stop (BitVec 64) :=
  let fit (r : Nat) := if r < 2 ^ 64 then .ok (BitVec.ofNat 64 r) else .error .trap
  match op with
  | .add => fit (a.toNat + b.toNat)
  | .sub => if a.toNat < b.toNat then .error .trap else fit (a.toNat - b.toNat)
  | .mul => fit (a.toNat * b.toNat)
  | .div => if b = 0 then .error .trap else fit (a.toNat / b.toNat)
  | .rem => if b = 0 then .error .trap else fit (a.toNat % b.toNat)
  | .and => .ok (a &&& b)
  | .or => .ok (a ||| b)
  | .xor => .ok (a ^^^ b)
  | .shl => if b.toNat < 64 then .ok (a <<< b.toNat) else .error .trap
  | .shr => if b.toNat < 64 then .ok (a >>> b.toNat) else .error .trap

/-- A cast. It traps when the value, cut to a whole number, does not fit. -/
def convert (o : FOps) : (a b : GTy) → a.den → Except Stop b.den
  | .i32, .u64, v => if 0 ≤ v.toInt then .ok (BitVec.ofInt 64 v.toInt) else .error .trap
  | .u64, .i32, v => if v.toNat < 2 ^ 31 then .ok (BitVec.ofNat 32 v.toNat) else .error .trap
  | .i32, .f32, v => .ok (o.ofInt v.toInt)
  | .u64, .f32, v => .ok (o.ofInt v.toNat)
  | .f32, .i32, v => match o.toInt v with
    | some r => if -(2 ^ 31) ≤ r ∧ r < 2 ^ 31 then .ok (BitVec.ofInt 32 r) else .error .trap
    | none => .error .trap
  | .f32, .u64, v => match o.toInt v with
    | some r => if 0 ≤ r ∧ r < 2 ^ 64 then .ok (BitVec.ofInt 64 r) else .error .trap
    | none => .error .trap
  | _, _, _ => .error .trap

def Cmp.int (c : Cmp) (a b : Int) : Bool :=
  match c with
  | .lt => a < b | .le => a ≤ b | .gt => b < a | .ge => b ≤ a | .eq => a = b | .ne => a ≠ b

/-- The address of `arr[i]`, or why there is none. LLVM takes an index of 2^63 or
    more for a negative one, so that is `wild` too. -/
def access (env : GEnv) (m : Mem (BitVec 32)) (arr len : String) (i : BitVec 64) : Except Stop Loc :=
  if i.toNat < (env.size len).toNat then
    let l : Loc := ((env.ptr arr).1, (env.ptr arr).2 + i.toNat)
    if i.toNat < 2 ^ 63 ∧ m.valid l then .ok l else .error .wild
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
  | _, .fma a b c => do return o.fma (← a.eval o env f) (← b.eval o env f) (← c.eval o env f)
  | _, .conv a b e => do convert o a b (← e.eval o env f)
  | _, .icmp c a b => do return c.int (← a.eval o env f).toInt (← b.eval o env f).toInt
  | _, .ucmp c a b => do return c.int (← a.eval o env f).toNat (← b.eval o env f).toNat
  | _, .fcmp c a b => do return o.cmp c (← a.eval o env f) (← b.eval o env f)
  | _, .load t arr len i => do return t.ofCell (f.mem.get (← access env f.mem arr len (← i.eval o env f)))

/-- How a whole call ends: a returned value, if any, and the memory. -/
abbrev Outcome := Except Stop (Option (Sigma GTy.den) × Mem (BitVec 32))

/-- A passed argument. -/
inductive ArgV
  | val (t : GTy) (v : t.den)
  /-- the address, and how far past the caller's own pointer it is -/
  | ptr (l : Loc) (off : BitVec 64)

/-- What calling a function by name does. `none`: not settled yet. -/
abbrev CallSem := String → List ArgV → Mem (BitVec 32) → Option Outcome

def argOf {α} (names : List String) (vs : List α) (x : String) : Option α := (names.zip vs).lookup x

def evalArgs (o : FOps) (env : GEnv) (f : Frame) : List GArg → Except Stop (List ArgV)
  | [] => .ok []
  | .val t e :: as => do
    let v ← e.eval o env f
    return .val t v :: (← evalArgs o env f as)
  | .ptr x e :: as => do
    let k ← e.eval o env f
    return .ptr ((env.ptr x).1, (env.ptr x).2 + k.toNat) k :: (← evalArgs o env f as)

/-- `m*k` names the product of two lengths. -/
def factors (x : String) : Option (String × String) :=
  match x.splitOn "*" with
  | [a, b] => some (a, b)
  | _ => none

def argSize (names : List String) (vs : List ArgV) (x : String) : BitVec 64 :=
  match argOf names vs x with | some (.val .u64 v) => v | _ => 0

/-- The callee's view of its arguments. A product too large for 64 bits counts
    as the largest number, which no buffer is long enough for. -/
def bindEnv (names : List String) (vs : List ArgV) : GEnv where
  size x := match factors x with
    | none => argSize names vs x
    | some (a, b) => BitVec.ofNat 64 (min ((argSize names vs a).toNat * (argSize names vs b).toNat) (2 ^ 64 - 1))
  ptr x := match argOf names vs x with | some (.ptr l _) => l | _ => (0, 0)

/-- Is every buffer passed on as long as the callee will take it to be? -/
def lengthsOk (env : GEnv) (names : List String) (checks : List (String × String × String))
    (vs : List ArgV) : Bool :=
  checks.all fun (x, n, m) => match argOf names vs x with
    | some (.ptr _ off) => off.toNat + ((bindEnv names vs).size n).toNat ≤ (env.size m).toNat
    | _ => false

def keep (vars : Store String) (dst : Option (GTy × String)) (v : Option (Sigma GTy.den)) : Store String :=
  match dst, v with
  | some (t, x), some ⟨t', w⟩ => if h : t' = t then vars.set t x (h ▸ w) else vars
  | _, _ => vars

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

def GS.eval (o : FOps) (env : GEnv) (call : CallSem) (n : Nat) : GS → Frame → Option Res
  | .skip, f => some (.norm f)
  | .seq a b, f =>
    match a.eval o env call n f with
    | some (.norm f') => b.eval o env call n f'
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
    | .ok true => a.eval o env call n f
    | .ok false => b.eval o env call n f
  | .while c b, f => loop (fun f => c.eval o env f) (b.eval o env call n) n f
  | .ret, f => some (.stop (.ok (none, f.mem)))
  | .retv t e, f => some <| .stop do return (some ⟨t, ← e.eval o env f⟩, f.mem)
  | .call c, f =>
    match evalArgs o env f c.args with
    | .error s => some (.stop (.error s))
    | .ok vs =>
      if lengthsOk env c.names c.checks vs then
        match call c.fn vs f.mem with
        | none => none
        | some (.error s) => some (.stop (.error s))
        | some (.ok (v, m)) => some (.norm ⟨keep f.vars c.dst v, m⟩)
      else some (.stop (.error .trap))

/-- `int name[len];` at the top of a function: zeroed memory for one call. -/
structure Buf where
  name : String
  elem : GTy
  len : GE .u64

/-- What the buffer's length is called; no source name can start with a dot. -/
def Buf.size (b : Buf) : String := ".n." ++ b.name

/-- What a function asks of the CPU's matrix unit: `@outer` or `@transpose`. -/
inductive Accel | outer | transpose
  deriving DecidableEq, Repr, Inhabited

structure Fn where
  iface : String
  selector : String
  symbol : String
  params : List Param
  ret : Option GTy
  effect : Option (List String × List String)
  bounds : Lengths
  bufs : List Buf
  body : GS
  accel : Option Accel := none
  line : Nat

def Fn.names (fn : Fn) : List String := fn.params.map (·.name)

/-- Falling off the end returns from a `void` function and traps in any other. -/
def fallOff (ret : Option GTy) (f : Frame) : Outcome :=
  match ret with
  | none => .ok (none, f.mem)
  | some _ => .error .trap

/-- A call, given `n` iterations' worth of patience per loop. -/
def Fn.run (o : FOps) (env : GEnv) (fn : Fn) (call : CallSem) (n : Nat) (f : Frame) : Option Outcome :=
  match fn.body.eval o env call n f with
  | none => none
  | some (.norm f) => some (fallOff fn.ret f)
  | some (.stop r) => some r

/-! ## Programs -/

inductive Def
  | fn (f : Fn)
  | kernel (k : Verified)

abbrev Prog := List (String × Def)

def Def.params : Def → List Param
  | .fn f => f.params
  | .kernel k => k.1.params
def Def.bounds : Def → Lengths
  | .fn f => f.bounds
  | .kernel k => k.1.bounds
def Def.effect : Def → Option (List String × List String)
  | .fn f => f.effect
  | .kernel k => k.1.effect.map fun e => (e.reads, e.writes)
def Def.ret : Def → Option GTy
  | .fn f => f.ret
  | .kernel _ => none
def Def.names (d : Def) : List String := d.params.map (·.name)

def bindVars (names : List String) (vs : List ArgV) : Store String where
  get t x := match argOf names vs x with
    | some (.val t' v) => if h : t' = t then h ▸ v else t.zero
    | _ => t.zero

def kernelEnv (env : GEnv) (vars : Store String) : Env (BitVec 32) where
  scalar := vars.get .f32
  size x := (env.size x).toNat
  ptr := env.ptr

def GEnv.add (env : GEnv) (b : Buf) (l : Loc) (n : BitVec 64) : GEnv where
  size y := if y = b.size then n else env.size y
  ptr y := if y = b.name then l else env.ptr y

/-- Allocate a call's buffers. One of 2^62 elements or more traps. -/
def allocBufs (o : FOps) (vars : Store String) :
    List Buf → GEnv → Mem (BitVec 32) → Except Stop (GEnv × Mem (BitVec 32))
  | [], env, m => .ok (env, m)
  | b :: bs, env, m =>
    match b.len.eval o env ⟨vars, m⟩ with
    | .error e => .error e
    | .ok n =>
      if n.toNat < 2 ^ 62 then
        allocBufs o vars bs (env.add b (m.next, 0) n) (m.alloc n.toNat 0).1
      else .error .trap

def closeBufs (a b : Nat) : Outcome → Outcome
  | .ok (v, m) => .ok (v, m.release a b)
  | .error e => .error e

/-- One call: bind the arguments, allocate, run, and free what was allocated. -/
def Fn.scoped (o : FOps) (fn : Fn) (run : GEnv → Frame → Option Outcome) (vs : List ArgV)
    (m : Mem (BitVec 32)) : Option Outcome :=
  match allocBufs o (bindVars fn.names vs) fn.bufs (bindEnv fn.names vs) m with
  | .error e => some (.error e)
  | .ok (env, m') => (run env ⟨bindVars fn.names vs, m'⟩).map (closeBufs m.next m'.next)

/-- Enter a definition by name, given what a function's body does. -/
def Prog.enter (o : FOps) (p : Prog) (body : Fn → GEnv → Frame → Option Outcome) : CallSem :=
  fun f vs m => match p.lookup f with
    | none => some (.error .wild)
    | some (.fn fn) => fn.scoped o (body fn) vs m
    | some (.kernel k) =>
      let names := (Def.kernel k).names
      match runSafe o.toOps (kernelEnv (bindEnv names vs) (bindVars names vs)) k.1.bounds true k.1.body m with
      | none => some (.error .wild)
      | some m => some (.ok (none, m))

/-- Calls, at most `n` deep and with `n` iterations' patience per loop. -/
def Prog.call (o : FOps) (p : Prog) : Nat → CallSem
  | 0 => fun _ _ _ => none
  | n + 1 => p.enter o fun fn env f => fn.run o env (Prog.call o p n) (n + 1) f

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
  | _, .conv _ _ a => a.loads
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

def GS.writes : GS → List (String × String)
  | .skip | .ret | .set .. | .retv .. | .call _ => []
  | .seq a b | .ite _ a b => a.writes ++ b.writes
  | .store _ arr len _ _ => [(arr, len)]
  | .while _ b => b.writes

def GS.calls : GS → List CallNode
  | .seq a b | .ite _ a b => a.calls ++ b.calls
  | .while _ b => b.calls
  | .call c => [c]
  | _ => []

/-- The pointer the caller passes for the callee's parameter `x`. -/
def CallNode.passed (c : CallNode) (x : String) : Option String :=
  match argOf c.names c.args x with
  | some (.ptr a _) => some a
  | _ => none

/-- A kernel can be called when all its accesses are to declared lengths, and its
    loops run over nothing else. -/
def Def.callable : Def → Bool
  | .fn _ => true
  | .kernel k => k.1.body.all (Stmt.boundsOk k.1.bounds true) &&
      k.1.params.all fun q => q.ty != .usize || k.1.bounds.any (·.2 == q.name)

def Fn.isBuf (fn : Fn) (x : String) : Bool := fn.bufs.any (·.name == x)

/-- Every array the body may touch: what was passed, and its own buffers. -/
def Fn.arrays (fn : Fn) : Lengths := fn.bounds ++ fn.bufs.map fun b => (b.name, b.size)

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

/-- Every access is checked against the length the caller vouches for, `@effect`
    names every array touched, and every call is allowed. -/
def Fn.verify (p : Prog) (fn : Fn) : Bool :=
  (fn.body.reads.all fun p => fn.arrays.lookup p.1 == some p.2) &&
  (fn.body.writes.all fun p => fn.arrays.lookup p.1 == some p.2) &&
  (match fn.effect with
  | none => true
  | some (rs, ws) => (fn.body.reads.all fun p => rs.contains p.1 || fn.isBuf p.1) &&
      fn.body.writes.all fun p => ws.contains p.1 || fn.isBuf p.1) &&
  fn.body.calls.all (callOk p fn) && freshBufs fn.bounds fn.bufs

def Prog.verify (p : Prog) : Bool := p.all fun d => match d.2 with
  | .fn f => f.verify p
  | .kernel _ => true

def VerifiedProg := { p : Prog // p.verify = true }

end Wyve
