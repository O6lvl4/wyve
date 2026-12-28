import Wyve.Sme
/-
  `@scan(require)`: look through bytes many at a time.

  As with `@outer`, a plain loop alone says what the function means: go through
  the bytes and return where the first one is that passes the tests, or the
  length. If it has exactly the shape of `Scan.body`, the function is compiled to
  `scanCode` instead, which compares whole vectors. `scan_correct` proves that it reads
  nothing the loop's `@bounds` does not cover and returns the same place.
-/
namespace Wyve

/-- What an element is compared with. -/
inductive Against
  | arr (b : String)
  | var (x : String)
  | byte (v : BitVec 8)
  deriving Repr, DecidableEq

/-- `arr[i] op …` -/
structure Test where
  arr : String
  op : Cmp
  rhs : Against
  deriving Repr, DecidableEq

/-- `for i < n: if (tests) return i;` and then `return n;` -/
structure Scan where
  (i n : String)
  tests : List Test
  deriving Repr, DecidableEq

def Against.expr (u : Scan) : Against → GE .u8
  | .arr b => .load .u8 b u.n (.var .u64 u.i)
  | .var x => .var .u8 x
  | .byte v => .u8 v

def Test.expr (u : Scan) (t : Test) : GE .bool :=
  .cmp .u8 t.op (.load .u8 t.arr u.n (.var .u64 u.i)) (t.rhs.expr u)

def Scan.hit (u : Scan) : List Test → GS
  | [] => .retv .u64 (.var .u64 u.i)
  | t :: ts => .ite (t.expr u) (u.hit ts) .skip

def Scan.body (u : Scan) : GS := .seq (.count u.i u.n (u.hit u.tests)) (.retv .u64 (.var .u64 u.n))

/-! ## Recognizing it -/

def GE.against? : GE .u8 → Option Against
  | .load _ b _ _ => some (.arr b)
  | .var _ x => some (.var x)
  | .u8 v => some (.byte v)
  | _ => none

def GS.tests? : GS → Option (List Test)
  | .retv _ _ => some []
  | .ite (.cmp .u8 op (.load _ a _ _) r) s .skip => return ⟨a, op, ← r.against?⟩ :: (← s.tests?)
  | _ => none

def GS.scan? (s : GS) : Option Scan := do
  let .seq s (.retv _ _) := s | none
  let (i, n, s) ← s.count?
  return ⟨i, n, ← s.tests?⟩

def Test.arrays (t : Test) : List String := t.arr :: match t.rhs with | .arr b => [b] | _ => []
def Scan.arrays (u : Scan) : List String := u.tests.flatMap Test.arrays

def Scan.sideOk (u : Scan) (fn : Fn) : Bool :=
  fn.hands.isEmpty && fn.gives.isNone && fn.ret == some .u64 && fn.bufs.isEmpty && !u.tests.isEmpty && u.i != u.n && factors u.n = none && u.n != "1" &&
  u.arrays.all fun a => (a, u.n) ∈ fn.bounds

structure ScanFn where
  fn : Fn
  u : Scan
  shape : fn.body = u.body
  side : u.sideOk fn = true

/-- `@scan(require, near)` does without the wide loop. -/
def ScanFn.wide (k : ScanFn) : Bool := k.fn.accel != some .near

def Fn.toScan? (fn : Fn) : Option ScanFn :=
  if fn.accel != some .scan && fn.accel != some .near then none else
  match fn.body.scan? with
  | none => none
  | some u => match fn.body.same u.body with
    | none => none
    | some ⟨h⟩ => if h' : u.sideOk fn = true then some ⟨fn, u, h, h'⟩ else none

/-! ## Many at a time -/

/-- What is fast differs, here and there, with the kind of CPU. What is computed never does. -/
def x86 : Bool := System.Platform.target.startsWith "x86_64" || System.Platform.target.startsWith "i686"

/-- One stage, which goes on from element `at`. -/
inductive Look
  /-- while `w` are left: pass over them, unless a test among them succeeds -/
  | skim (w : Nat)
  /-- while `w` are left: pass over them, or return the first that succeeds -/
  | each (w : Nat)
  /-- if `w` are left: pass over them, or return the first that succeeds, but only once -/
  | once (w : Nat)
  /-- while more than `w` are left: pass over them, or return the first that succeeds. So some
      are always left for `last`, and a length that `w` divides takes the same way as others. -/
  | over (w : Nat)
  /-- all of 8 to 32: four times eight, which overlap if there are fewer. So nothing has to be foretold
      about how many there are. -/
  | fours
  /-- the very last `w`, though some have been seen -/
  | last (w : Nat)
  deriving Repr, DecidableEq

/-- The stages for `n` elements. Up to 32 there is no loop, so nothing to foretell. Most searches in long
    arrays end early, so the first ones are looked at before the wide loop starts. Without `wide`, there is
    none, and not the question whether there are enough for it either. `fours` is for a CPU that loses much
    where it cannot foretell a length. -/
def scanCode (wide fours : Bool) (n : Nat) : List Look :=
  if wide = false ∧ fours = true ∧ 8 ≤ n ∧ n ≤ 32 then [.fours] else if wide = true ∧ 128 ≤ n then [.once 16, .once 16, .skim 64, .over 32, .last 32] else if 32 < n then [.over 32, .last 32]
  else if 16 ≤ n then [.once 16, .last 16] else if 8 ≤ n then [.once 8, .last 8]
  else if 4 ≤ n then [.once 4, .last 4] else [.each 1]

/-- The first of `w` elements from `k` on that passes. -/
def firstIn (p : Nat → Bool) : Nat → Nat → Option Nat
  | _, 0 => none
  | k, w + 1 => if p k then some k else firstIn p (k + 1) w

/-- Compare the `w` elements from `k` on. `none`: not all of them may be read. -/
def vector (ok p : Nat → Bool) (k w : Nat) : Option (Option Nat) :=
  if (List.range w).all fun j => ok (k + j) then some (firstIn p k w) else none

/-- `.error`: returned; `.ok`: goes on from there. The outer `none` is a bad read, or the
    fuel ran out. -/
def Look.run (ok p : Nat → Bool) (n : Nat) : Look → Nat → Nat → Option (Except Nat Nat)
  | _, 0, _ => none
  | .skim w, g + 1, k =>
    if w ≤ n - k then match vector ok p k w with
      | none => none
      | some (some _) => some (.ok k)
      | some none => Look.run ok p n (.skim w) g (k + w)
    else some (.ok k)
  | .each w, g + 1, k =>
    if w ≤ n - k then match vector ok p k w with
      | none => none
      | some (some r) => some (.error r)
      | some none => Look.run ok p n (.each w) g (k + w)
    else some (.ok k)
  | .once w, _ + 1, k =>
    if w ≤ n - k then match vector ok p k w with
      | none => none
      | some (some r) => some (.error r)
      | some none => some (.ok (k + w))
    else some (.ok k)
  | .over w, g + 1, k =>
    if w < n - k then match vector ok p k w with
      | none => none
      | some (some r) => some (.error r)
      | some none => Look.run ok p n (.over w) g (k + w)
    else some (.ok k)
  | .fours, _ + 1, _ =>
    match vector ok p 0 8, vector ok p (min (n - 8) 8) 8, vector ok p (n - 8 - 8) 8, vector ok p (n - 8) 8 with
      | some a, some b, some c, some d => match a.or (b.or (c.or d)) with
        | some r => some (.error r)
        | none => some (.ok n)
      | _, _, _, _ => none
  | .last w, _ + 1, _ =>
    match vector ok p (n - w) w with
      | none => none
      | some (some r) => some (.error r)
      | some none => some (.ok n)

/-- All the stages; nothing found is `n`. -/
def runLooks (ok p : Nat → Bool) (n : Nat) : List Look → Nat → Option Nat
  | [], _ => some n
  | l :: ls, k => match l.run ok p n (n + 1) k with
    | none => none
    | some (.error r) => some r
    | some (.ok k) => runLooks ok p n ls k

/-! ## What the tests say of element `k` -/

def Against.val (env : GEnv) (vars : Store String) (m : Mem Cell) (k : Nat) : Against → BitVec 8
  | .arr b => GTy.u8.ofCell (m.get ((env.ptr b).up k))
  | .var x => vars.get .u8 x
  | .byte v => v

def Test.passes (o : FOps) (env : GEnv) (vars : Store String) (m : Mem Cell) (k : Nat) (t : Test) : Bool :=
  compare o .u8 t.op (GTy.u8.ofCell (m.get ((env.ptr t.arr).up k))) (t.rhs.val env vars m k)

def Scan.passes (u : Scan) (o : FOps) (env : GEnv) (vars : Store String) (m : Mem Cell) (k : Nat) : Bool :=
  u.tests.all (Test.passes o env vars m k)

def Scan.readable (u : Scan) (env : GEnv) (m : Mem Cell) (k : Nat) : Bool :=
  u.arrays.all fun a => m.valid ((env.ptr a).up k)

/-- What the compiled scan returns. -/
def ScanFn.fast (k : ScanFn) (o : FOps) (vs : List ArgV) (m : Mem Cell) : Option Nat :=
  let env := bindEnv k.fn.names vs
  let n := (argSize k.fn.names vs k.u.n).toNat
  runLooks (k.u.readable env m) (k.u.passes o env (bindVars k.fn.names vs) m) n (scanCode k.wide x86 n) 0

end Wyve
