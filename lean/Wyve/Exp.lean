import Wyve.Own
/-! `exp` of a `float`. The one of the system differs between systems in the last bit, and takes one number
    at a time. This one is made of sums, products and `fma`, so it is the same everywhere, and a loop
    with it goes on vectors. It is at most 1.5 units in the last place off, and nearly always the nearest.

    It is there three times: as text for LLVM, in kernels (`expText` in `EmitFn.lean`); in Wyve, which functions
    call (`WYVMath` in the prelude); and for the oracle (`exp32` in `Main.lean`), which holds the first to it. -/
namespace Wyve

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
