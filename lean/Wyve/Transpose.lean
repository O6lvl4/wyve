import Wyve.Sme
/-
  `@transpose(require)`: turn the rows of a block into columns through the tiles
  of the matrix unit, which can be filled by rows and emptied by columns. As
  with `@outer`, two plain loops say what the function means, and
  `transpose_correct` proves that the other way leaves the same memory.
-/
namespace Wyve
open Sme

/-- `out[p * rows + i] = a[i * cols + p]` for `p < cols`, `i < rows` -/
structure Trans where
  (a out rows cols p i : String)
  deriving Repr, DecidableEq

def Trans.la (u : Trans) : String := u.rows ++ "*" ++ u.cols
def Trans.lo (u : Trans) : String := u.cols ++ "*" ++ u.rows

def Trans.step (u : Trans) : GS :=
  .store .f32 u.out u.lo (.at u.p u.rows u.i) (.load .f32 u.a u.la (.at u.i u.cols u.p))

def Trans.body (u : Trans) : GS := .count u.p u.cols (.count u.i u.rows u.step)

def GS.trans? (s : GS) : Option Trans := do
  let (p, cols, s) ← s.count?
  let (i, rows, s) ← s.count?
  match s with
  | .store .f32 out _ _ (.load _ a _ _) => return { a, out, rows, cols, p, i }
  | _ => none

def Trans.sideOk (u : Trans) (fn : Fn) : Bool :=
  fn.hands.isEmpty && fn.gives.isNone && (fn.bufs.isEmpty && fn.ret.isNone && (u.a, u.la) ∈ fn.bounds && (u.out, u.lo) ∈ fn.bounds &&
  factors u.la = some (u.rows, u.cols) && factors u.lo = some (u.cols, u.rows) &&
  (fn.params.any fun q => q.name == u.out && q.noalias) && u.p != u.i &&
  [u.rows, u.cols].all fun x => x != u.p && x != u.i)

structure TransFn where
  fn : Fn
  u : Trans
  shape : fn.body = u.body
  side : u.sideOk fn = true

def Fn.toTrans? (fn : Fn) : Option TransFn :=
  match fn.body.trans? with
  | none => none
  | some u => match fn.body.same u.body with
    | none => none
    | some ⟨h⟩ => if h' : u.sideOk fn = true then some ⟨fn, u, h, h'⟩ else none

/-- Rows of half `q`, a vector's worth of columns, into tile `q`. -/
def Trans.fill (u : Trans) (q : Nat) : Code :=
  .loop (.min (.sub (.arg u.rows) (half q)) .vl)
    (.op (.loadRow q .i ⟨.mul .up .vl, .arg u.cols⟩ u.a
      (.add (.mul (.add (half q) .i) (.arg u.cols)) (.mul .up .vl))))

def Trans.drainOp (u : Trans) (q : Nat) : Op :=
  .storeCol q .i ⟨half q, .arg u.rows⟩ u.out
    (.add (.mul (.add (.mul .up .vl) .i) (.arg u.rows)) (half q))

/-- And out again by columns. -/
def Trans.drain (u : Trans) : Code :=
  .loop (.min (.sub (.arg u.cols) (.mul .i .vl)) .vl) (.seq (.op (u.drainOp 0)) (.op (u.drainOp 1)))

/-- One vector's worth of columns at a time. -/
def Trans.code (u : Trans) : Code :=
  .loop (.div (.add (.arg u.cols) (.sub .vl (.lit 1))) .vl) (.seq (u.fill 0) (.seq (u.fill 1) u.drain))

def Trans.guard (u : Trans) : Guard := [(.arg u.rows, .mul (.lit 2) .vl)]

end Wyve
