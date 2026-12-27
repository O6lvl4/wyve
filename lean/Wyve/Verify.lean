import Wyve.Core
/-
  The gate. `Verified` is a kernel paired with the fact that `verify`
  returned true, and the emitter accepts nothing else, so there is no path
  from an unchecked kernel to LLVM IR.
-/
namespace Wyve

/-- `ptr` points at floats, `iptr` at 32-bit integers. -/
inductive Ty | float | int | usize | ptr (const : Bool) | iptr (const : Bool)
  deriving DecidableEq, Repr

structure Param where
  name : String
  ty : Ty
  noalias : Bool
  deriving DecidableEq, Repr

structure Effect where
  reads : List String
  writes : List String
  deriving DecidableEq, Repr

/-- `@vectorize(require, …)`; there is no unrequired form in this core. -/
structure Vectorize where
  width : Option Nat
  interleave : Option Nat
  deriving DecidableEq, Repr

structure Kernel where
  iface : String
  selector : String
  symbol : String
  params : List Param
  effect : Option Effect
  vectorize : Option Vectorize
  /-- `@bounds(x: n)` -/
  bounds : Lengths
  /-- `@limit(n: 4096)`: the caller never passes more. -/
  limits : List (String × Nat)
  /-- `@profile(airborne)`: nothing about the source may be left unproven. -/
  airborne : Bool
  body : List Stmt
  line : Nat
  deriving Repr

def Kernel.assigns (k : Kernel) : List Assign := k.body.flatMap Stmt.assigns

/-- Every write and every read is named by the contract. -/
def effectOk (e : Effect) (as : List Assign) : Bool :=
  as.all fun a => e.writes.contains a.arr && a.rhs.loads.all fun l => e.reads.contains l.1

/-- Each iteration writes its own element, and whoever else touches a written
    array touches that same element. -/
def legalBody (body : List Assign) : Bool :=
  body.all fun a => a.idx.iv && body.all fun b =>
    (b.arr != a.arr || b.idx == a.idx) &&
    b.rhs.loads.all fun l => l.1 != a.arr || l.2 == a.idx


def Kernel.isNoalias (k : Kernel) (p : String) : Bool :=
  k.params.any fun q => q.name == p && q.noalias

/-- In a loop that is to be vectorized, a written array and any other touched
    array need one `@noalias` between them. -/
def Kernel.separated (k : Kernel) (body : List Assign) : Bool :=
  body.all fun a => body.all fun b => b.touches.all fun u =>
    u.1 == a.arr || k.isNoalias a.arr || k.isNoalias u.1

def Stmt.vecOk (k : Kernel) : Stmt → Bool
  | .assign _ => true
  | .loop _ _ _ b _ => legalBody b && k.separated b

/-- No division by a literal zero, of either sign. -/
def Expr.divOk : Expr → Bool
  | .bin .div a (.lit b) => a.divOk && b &&& 0x7fffffff != 0
  | .bin _ a b => a.divOk && b.divOk
  | .neg a => a.divOk
  | .fma a b c => a.divOk && b.divOk && c.divOk
  | _ => true

/-- `x[i + off]` for `lo ≤ i < n - s` stays inside a buffer of `n`. -/
def accessOk (ls : Lengths) (strict : Bool) (lo : Nat) (hi : Bound) (t : String × Idx) : Bool :=
  match ls.lookup t.1, hi with
  | none, _ => !strict
  | some n, .param n' s => t.2.iv && n' == n && 0 ≤ lo + t.2.off && t.2.off ≤ s
  | some _, .lit _ => false

def Stmt.boundsOk (ls : Lengths) (strict : Bool) : Stmt → Bool
  | .assign a => a.touches.all fun t => (ls.lookup t.1).isNone && !strict
  | .loop _ lo hi b _ => b.all fun a => a.touches.all (accessOk ls strict lo hi)

/-- A ceiling on the iterations of a loop, when there is one. -/
def Kernel.maxIters (k : Kernel) (lo : Nat) : Bound → Option Nat
  | .lit h => some (h - lo)
  | .param n s => (k.limits.lookup n).map (· - s - lo)

def Stmt.limited (k : Kernel) : Stmt → Bool
  | .assign _ => true
  | .loop _ lo hi _ _ => (k.maxIters lo hi).isSome

def airborneOk (k : Kernel) : Bool := k.effect.isSome && k.body.all (Stmt.limited k)

/-- Constants stay far from the 64-bit edge, so index arithmetic cannot wrap. -/
def Stmt.smallOk : Stmt → Bool
  | .assign a => a.touches.all fun t => t.2.off.natAbs < 2 ^ 61
  | .loop _ lo hi b _ => lo < 2 ^ 61 && (b.all fun a => a.touches.all fun t => t.2.off.natAbs < 2 ^ 61) &&
    match hi with
    | .param _ s => s < 2 ^ 61
    | .lit h => h < 2 ^ 61

def Stmt.isLoop : Stmt → Bool
  | .loop .. => true
  | _ => false

def verify (k : Kernel) : Bool :=
  k.body.all Stmt.smallOk && k.body.all (Stmt.boundsOk k.bounds k.airborne) && (!k.airborne || airborneOk k) &&
  k.assigns.all (·.rhs.divOk) &&
  (match k.effect with | some e => effectOk e k.assigns | none => true) &&
  (match k.vectorize with
    | some _ => k.body.any Stmt.isLoop && k.body.all (Stmt.vecOk k)
    | none => true)

def Verified := { k : Kernel // verify k = true }

end Wyve
