/-
  The core language and its meaning.

  Everything the compiler checks, transforms or emits is stated against `run`
  below. Arithmetic is abstract (`Ops F`): no law such as associativity is
  ever assumed, so what is proven here holds for IEEE floats bit for bit.
-/
namespace Wyve

/-- A subscript: `i + off` when `iv`, otherwise the constant `off`. -/
structure Idx where
  iv : Bool
  off : Int
  deriving DecidableEq, Repr

def Idx.at (x : Idx) (i : Int) : Int := if x.iv then i + x.off else x.off

inductive BinOp | add | sub | mul | div
  deriving DecidableEq, Repr

/-- Float expressions. A literal is its binary32 bit pattern. -/
inductive Expr
  | lit (bits : UInt32)
  | var (name : String)
  | load (arr : String) (idx : Idx)
  | bin (op : BinOp) (a b : Expr)
  | neg (a : Expr)
  /-- `a * b + c`, rounded once -/
  | fma (a b c : Expr)
  /-- e to the power of `a`, as `Exp.lean` works it out -/
  | exp (a : Expr)
  deriving Repr

/-- Every array element an expression reads. -/
def Expr.loads : Expr → List (String × Idx)
  | .lit _ | .var _ => []
  | .load a x => [(a, x)]
  | .bin _ a b => a.loads ++ b.loads
  | .neg a => a.loads
  | .exp a => a.loads
  | .fma a b c => a.loads ++ (b.loads ++ c.loads)

/-- `arr[idx] = rhs` -/
structure Assign where
  arr : String
  idx : Idx
  rhs : Expr
  line : Nat
  deriving Repr

inductive Bound
  /-- `name - sub`, written `i + sub < name`; no iterations when `name < sub`. -/
  | param (name : String) (sub : Nat)
  | lit (n : Nat)
  deriving DecidableEq, Repr

inductive Stmt
  | assign (a : Assign)
  /-- `for (WYVUInteger iv = lo; iv < hi; iv++) body` -/
  | loop (iv : String) (lo : Nat) (hi : Bound) (body : List Assign) (line : Nat)
  deriving Repr

def Stmt.assigns : Stmt → List Assign
  | .assign a => [a]
  | .loop _ _ _ b _ => b

/-! ## Memory

Memory is a set of allocated blocks, and an address is a block with a position
in it. Block numbers are never reused, so two allocations cannot overlap and a
freed block stays invalid. Two pointer names may well lead to the same place;
nothing below assumes otherwise. -/

/-- A block and an element position within it. -/
abbrev Loc := Nat × Int

/-- What a program can ask of the system. There is no other way out of it. -/
inductive Sys
  | print | complain
  | openToRead | create | openToAppend | left | read | write | close
  | input
  | argumentCount | argumentLength | argument
  deriving DecidableEq, Repr

/-- One thing that was asked, with all that the system gets to see of it. -/
structure Event where
  op : Sys
  nums : List (BitVec 64)
  bytes : List (BitVec 8)
  deriving DecidableEq, Repr

structure Mem (F : Type) where
  get : Loc → F
  /-- The length of each live block; `none` if never allocated, or freed. -/
  size : Nat → Option Nat
  /-- Every block from here on is unused. -/
  next : Nat
  /-- What has been asked of the system so far, printing included, the last first. -/
  out : List Event := []

variable {F : Type}

def Mem.set (m : Mem F) (l : Loc) (v : F) : Mem F :=
  { m with get := fun k => if k = l then v else m.get k }

def Mem.alloc (m : Mem F) (n : Nat) (fill : F) : Mem F × Nat :=
  ({ m with
     get := fun k => if k.1 = m.next then fill else m.get k
     size := fun b => if b = m.next then some n else m.size b
     next := m.next + 1 }, m.next)

/-- Put `data` at the start of block `b`. -/
def Mem.fill (m : Mem F) (b : Nat) (data : List F) : Mem F :=
  { m with get := fun l => if l.1 = b ∧ 0 ≤ l.2 then data.getD l.2.toNat (m.get l) else m.get l }

def Mem.free (m : Mem F) (b : Nat) : Mem F :=
  { m with size := fun c => if c = b then none else m.size c }

/-- Free every block from `a` up to `b`. -/
def Mem.release (m : Mem F) (a b : Nat) : Mem F :=
  { m with size := fun c => if a ≤ c ∧ c < b then none else m.size c }

/-- May `l` be read or written? -/
def Mem.valid (m : Mem F) (l : Loc) : Bool :=
  match m.size l.1 with
  | some n => 0 ≤ l.2 && l.2 < n
  | none => false

/-! ## Meaning -/

structure Ops (F : Type) where
  lit : UInt32 → F
  bin : BinOp → F → F → F
  neg : F → F
  fma : F → F → F → F
  exp : F → F

/-- The arguments of a call. A pointer is the address of its element 0. -/
structure Env (F : Type) where
  scalar : String → F
  size : String → Nat
  ptr : String → Loc

/-- The address of `a[k]`. -/
def Env.loc (env : Env F) (a : String) (k : Int) : Loc := ((env.ptr a).1, (env.ptr a).2 + k)

def Expr.eval (o : Ops F) (env : Env F) (m : Mem F) (i : Int) : Expr → F
  | .lit b => o.lit b
  | .var x => env.scalar x
  | .load a x => m.get (env.loc a (x.at i))
  | .bin op a b => o.bin op (a.eval o env m i) (b.eval o env m i)
  | .neg a => o.neg (a.eval o env m i)
  | .exp a => o.exp (a.eval o env m i)
  | .fma a b c => o.fma (a.eval o env m i) (b.eval o env m i) (c.eval o env m i)

def Assign.run (o : Ops F) (env : Env F) (i : Int) (m : Mem F) (a : Assign) : Mem F :=
  m.set (env.loc a.arr (a.idx.at i)) (a.rhs.eval o env m i)

/-- One iteration. -/
def runBody (o : Ops F) (env : Env F) (body : List Assign) (m : Mem F) (i : Int) : Mem F :=
  body.foldl (Assign.run o env i) m

/-- The given iterations, in order. -/
def runIters (o : Ops F) (env : Env F) (body : List Assign) (m : Mem F) (is : List Int) : Mem F :=
  is.foldl (runBody o env body) m

def Bound.eval (env : Env F) : Bound → Nat
  | .param n s => env.size n - s
  | .lit n => n

/-- `lo, lo+1, …, hi-1` -/
def iters (lo hi : Nat) : List Int := (List.range' lo (hi - lo)).map Int.ofNat

def Stmt.run (o : Ops F) (env : Env F) (m : Mem F) : Stmt → Mem F
  | .assign a => a.run o env 0 m
  | .loop _ lo hi b _ => runIters o env b m (iters lo (hi.eval env))

/-- Every assignment a statement executes, with its iteration, in order. -/
def Stmt.steps (env : Env F) : Stmt → List (Assign × Int)
  | .assign a => [(a, 0)]
  | .loop _ lo hi b _ => (iters lo (hi.eval env)).flatMap fun i => b.map (·, i)

def run (o : Ops F) (env : Env F) (body : List Stmt) (m : Mem F) : Mem F :=
  body.foldl (Stmt.run o env) m

/-! ## Meaning, with every access checked

`runSafe` is `run`, except that it stops with `none` at the first access to an
array with a declared length that is not inside a live block. When `strict`,
an array without a declared length may not be touched at all. -/

/-- `(x, n)`: `x` points at `n` elements or more. -/
abbrev Lengths := List (String × String)

def mayAccess (env : Env F) (ls : Lengths) (strict : Bool) (m : Mem F) (a : String) (k : Int) : Bool :=
  match ls.lookup a with
  | none => !strict
  | some _ => m.valid (env.loc a k)

/-- Everything a statement touches, reads first. -/
def Assign.touches (a : Assign) : List (String × Idx) := a.rhs.loads ++ [(a.arr, a.idx)]

def Assign.runSafe (o : Ops F) (env : Env F) (ls : Lengths) (strict : Bool) (i : Int)
    (m : Mem F) (a : Assign) : Option (Mem F) :=
  if a.touches.all fun t => mayAccess env ls strict m t.1 (t.2.at i) then some (a.run o env i m) else none

def Stmt.runSafe (o : Ops F) (env : Env F) (ls : Lengths) (strict : Bool) (m : Mem F) :
    Stmt → Option (Mem F)
  | .assign a => a.runSafe o env ls strict 0 m
  | .loop _ lo hi b _ =>
    (iters lo (hi.eval env)).foldlM (fun m i => b.foldlM (Assign.runSafe o env ls strict i) m) m

def runSafe (o : Ops F) (env : Env F) (ls : Lengths) (strict : Bool) (body : List Stmt)
    (m : Mem F) : Option (Mem F) :=
  body.foldlM (Stmt.runSafe o env ls strict) m

end Wyve
