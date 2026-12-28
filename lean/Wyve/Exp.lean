import Wyve.Own
/-! `exp` of a `float`. The one of the system differs between systems in the last bit, and takes one number
    at a time. This one is made of sums, products and `fma`, so it is the same everywhere, and a loop
    with it goes on vectors. It is at most 1.5 units in the last place off, and nearly always the nearest.

    It is there three times: as text for LLVM, in kernels (`expText` in `EmitFn.lean`); in Wyve, which functions
    call (`WYVMath` in the prelude); and for the oracle (`exp32` in `Main.lean`), which holds the first to it. -/
namespace Wyve

/-- With `f` for every expression in it, the inner ones first. -/
partial def SExpr.mapped (f : SExpr → SExpr) (e : SExpr) : SExpr :=
  let go := SExpr.mapped f
  f <| match e with
  | .index a i => .index a (go i)
  | .bin op a b => .bin op (go a) (go b)
  | .bit op a b => .bit op (go a) (go b)
  | .logic k a b => .logic k (go a) (go b)
  | .cmp k a b => .cmp k (go a) (go b)
  | .rem a b => .rem (go a) (go b)
  | .neg a => .neg (go a)
  | .not a => .not (go a)
  | .cast t a => .cast t (go a)
  | .fma a b c => .fma (go a) (go b) (go c)
  | .cond a b c => .cond (go a) (go b) (go c)
  | .call i s as => .call i s (as.map go)
  | .send x s as => .send (go x) s (as.map go)
  | e => e

partial def SStmt.mapped (f : SExpr → SExpr) (s : SStmt) : SStmt :=
  let e := SExpr.mapped f
  let b (ss : List SStmt) := ss.map (SStmt.mapped f)
  match s with
  | .log ps l => .log (ps.map fun (p, x) => (p, e x)) l
  | .assign a i add x l => .assign a (e i) add (e x) l
  | .setVar x add v l => .setVar x add (e v) l
  | .decl t x v l => .decl t x (e v) l
  | .ite c x y l => .ite (e c) (b x) (b y) l
  | .while c x y l => .while (e c) (b x) (b y) l
  | .ret v l => .ret (v.map e) l
  | .expr v l => .expr (e v) l
  | .leave s l => .leave s l
  | .record t x es k l => .record t x (es.map e) k l
  | .records t x n l => .records t x (e n) l
  | .pointer t x v l => .pointer t x (e v) l
  | .growing t x v l => .growing t x (e v) l
  | .pool x l => .pool (b x) l
  | .buffer t x n l => .buffer t x (e n) l
  | .loop i lo k hi x l => .loop i lo k (e hi) (b x) l

/-- The same for the expressions of the statement itself, and not those of the statements in it. -/
def SStmt.mappedHere (f : SExpr → SExpr) : SStmt → SStmt
  | .ite c a b l => .ite (c.mapped f) a b l
  | .while c b u l => .while (c.mapped f) b u l
  | .pool b l => .pool b l
  | .loop i lo k hi b l => .loop i lo k (hi.mapped f) b l
  | s => s.mapped f

/-- In a function `exp(x)` is a call. -/
def SStmt.mathCalled (s : SStmt) : SStmt :=
  s.mapped fun | .send a "^exp" [] => .call "WYVMath" "exp:" [a] | e => e

/-- In the loop of a kernel, `float e = …;` is another name for what it is given, which goes where `e` is used.
    Not if something is stored between, as that could be what it was made of. Then the loop stays as it
    is, and is told to need more than a kernel has. -/
def inPlace : List (String × SExpr) → List SStmt → Option (List SStmt)
  | _, [] => some []
  | known, .decl .f32 x e _ :: ss =>
    if ss.any (·.sets.contains x) || (known.lookup x).isSome then none else
    inPlace ((x, e.subst known) :: known) ss
  | known, .assign a i add e l :: ss => do
    let s := SStmt.assign a (i.subst known) add (e.subst known) l
    -- what was read before this must not be read after it
    let late := known.filter fun (x, v) => !v.arrays.isEmpty && ss.any (·.uses.contains x)
    if !late.isEmpty then none
    return s :: (← inPlace known ss)
  | _, _ => none

def SStmt.withoutLocals : SStmt → SStmt
  | s@(.loop i lo k hi b l) => if b.any (· matches .decl ..) then ((inPlace [] b).map fun b => .loop i lo k hi b l).getD s else s
  | s => s

end Wyve
