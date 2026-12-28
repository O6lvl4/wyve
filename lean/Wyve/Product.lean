import Wyve.Sme
/-
  `@product(require)`: a whole matrix product on the CPU's matrix unit.

  The source is the three loops of a textbook, and they alone say what the
  function means. The other way to run them: copy `b` into panels four vectors
  wide and, 16 vectors' worth of rows at a time, turn `a` into columns, so that
  what is read next always lies next; then keep a block of `c`, one vector by
  four, in the unit's tiles until it is finished. Every element of `c` is summed
  in the order of the source. `product_correct` proves that both leave the same
  memory, bit for bit.
-/
namespace Wyve
open Sme

/-! ## The loops -/

/-- The names in the source: `c[i][j] = sum of a[i][p] * b[p][j]`. -/
structure Product where
  (a b c rows inner cols sum i j p : String)
  deriving Repr, DecidableEq

def Product.la (u : Product) : String := u.rows ++ "*" ++ u.inner
def Product.lb (u : Product) : String := u.inner ++ "*" ++ u.cols
def Product.lc (u : Product) : String := u.rows ++ "*" ++ u.cols

def Product.add (u : Product) : GS :=
  .set .f32 u.sum (.fma (.load .f32 u.a u.la (.at u.i u.inner u.p)) (.load .f32 u.b u.lb (.at u.p u.cols u.j)) (.var .f32 u.sum))

def Product.cell (u : Product) : GS :=
  .seq (.set .f32 u.sum (.f32 0)) (.seq (.count u.p u.inner u.add) (.store .f32 u.c u.lc (.at u.i u.cols u.j) (.var .f32 u.sum)))

def Product.body (u : Product) : GS := .count u.i u.rows (.count u.j u.cols u.cell)

/-! ## Recognizing them -/

def GS.product? (s : GS) : Option Product := do
  let (i, rows, s) ← s.count?
  let (j, cols, s) ← s.count?
  match s with
  | .seq _ (.seq s (.store .f32 c _ _ _)) =>
    let (p, inner, s) ← s.count?
    match s with
    | .set .f32 sum (.fma (.load _ a _ _) (.load _ b _ _) _) => return { a, b, c, rows, inner, cols, sum, i, j, p }
    | _ => none
  | _ => none

/-- The copies of `a` and `b`. -/
def Product.left : String := ".left"
def Product.right : String := ".right"

def Product.sideOk (u : Product) (fn : Fn) : Bool :=
  fn.hands.isEmpty && fn.gives.isNone && (fn.bufs.isEmpty && fn.ret.isNone &&
  (u.a, u.la) ∈ fn.bounds && (u.b, u.lb) ∈ fn.bounds && (u.c, u.lc) ∈ fn.bounds &&
  factors u.la = some (u.rows, u.inner) && factors u.lb = some (u.inner, u.cols) &&
  factors u.lc = some (u.rows, u.cols) &&
  (fn.params.any fun q => q.name == u.c && q.noalias) &&
  u.i != u.j && u.i != u.p && u.j != u.p &&
  ([u.rows, u.inner, u.cols].all fun x => x != u.i && x != u.j && x != u.p) &&
  ([u.rows, u.inner, u.cols, u.i, u.j, u.p].all fun x => x != u.sum) &&
  [u.a, u.b, u.c].all fun x => x != Product.left && x != Product.right)

/-- May the rows be shared out? A share has other rows, `a` and `c`, so nothing else may go by
    those names. -/
def Product.divides (u : Product) : Bool :=
  u.rows != u.inner && u.rows != u.cols && u.a != u.b && u.a != u.c && u.b != u.c

/-- A function that may be given to the matrix unit whole. -/
structure ProductFn where
  fn : Fn
  u : Product
  shape : fn.body = u.body
  side : u.sideOk fn = true

def Fn.toProduct? (fn : Fn) : Option ProductFn :=
  match fn.body.product? with
  | none => none
  | some u => match fn.body.same u.body with
    | none => none
    | some ⟨h⟩ => if h' : u.sideOk fn = true then some ⟨fn, u, h, h'⟩ else none

/-! ## The matrix unit's program

    The counters: 0 and 4 panels of `b`, 1 the 16 blocks that are worked on at a
    time, 2 and 5 a block of rows among them, 3 a vector's worth of columns of `a`. -/

namespace Product

def four : Ix := .mul (.lit 4) .vl
def many : Ix := .mul (.lit 16) .vl
/-- how many times `b` fits into `a`, counting what is left over -/
def upTo (a b : Ix) : Ix := .div (.add a (.sub b (.lit 1))) b

def each4 (f : Nat → Code) : Code := .seq (f 0) (.seq (f 1) (.seq (f 2) (f 3)))

variable (u : Product)

/-- The first column of quarter `t` of panel `d`. -/
def colAt (d t : Nat) : Ix := .add (.mul (.ctr d) four) (.mul (.lit t) .vl)
def colPred (d t : Nat) : Pred := ⟨colAt d t, .arg u.cols⟩
/-- Where row `i` of panel `d` is in the copy of `b`. -/
def rightAt (d : Nat) : Ix := .mul (.add (.mul (.ctr d) (.arg u.inner)) .i) four

def copyRight : Code :=
  .each 0 (upTo (.arg u.cols) four) <| .loop (.arg u.inner) <|
    .seq (.op (.load4 0 (u.colPred 0 0) u.b (.add (.mul .i (.arg u.cols)) (colAt 0 0))))
      (.op (.store4 0 (u.colPred 0 0) right (u.rightAt 0)))

/-- The first row of block `d`. -/
def rowAt (d : Nat) : Ix := .add (.mul (.ctr 1) many) (.mul (.ctr d) .vl)
def rowPred (d : Nat) : Pred := ⟨rowAt d, .arg u.rows⟩
/-- How many blocks there are now, and how many rows in block `d`. -/
def blocks : Ix := .min (.lit 16) (upTo (.sub (.arg u.rows) (.mul (.ctr 1) many)) .vl)
def rowsIn (d : Nat) : Ix := .min (.sub (.arg u.rows) (rowAt d)) .vl
/-- Where column `p` of block `d` is in the copy of `a`. -/
def leftAt (d : Nat) (p : Ix) : Ix := .mul (.add (.mul (.ctr d) (.arg u.inner)) p) .vl

def turnLeft : Code :=
  let first : Ix := .mul (.ctr 3) .vl
  .each 2 u.blocks <| .each 3 (upTo (.arg u.inner) .vl) <|
    .seq (.loop (u.rowsIn 2) (.op (.loadRow 0 .i ⟨first, .arg u.inner⟩ u.a (.add (.mul (.add (rowAt 2) .i) (.arg u.inner)) first))))
      (.loop (.min (.sub (.arg u.inner) first) .vl) (.op (.storeCol 0 .i (u.rowPred 2) left (u.leftAt 2 (.add first .i)))))

/-- Add what column `p` of `a` and row `p` of `b` give. The row is read from the copy of `b`
    or, if there is none, where it is. -/
def addStep (copied : Bool) : Code :=
  .seq (.op (.load 4 (u.rowPred 5) left (u.leftAt 5 .i))) <|
  .seq (.op (if copied then .load4 0 (u.colPred 4 0) right (u.rightAt 4)
    else .load4 0 (u.colPred 4 0) u.b (.add (.mul .i (.arg u.cols)) (colAt 4 0)))) <|
  each4 fun t => .op (.mopa t (u.rowPred 5) (u.colPred 4 t) 4 t)

def finish : Code :=
  .loop (u.rowsIn 5) <| each4 fun t =>
    .op (.storeRow t .i (u.colPred 4 t) u.c (.add (.mul (.add (rowAt 5) .i) (.arg u.cols)) (colAt 4 t)))

def block (copied : Bool) : Code := .seq (.op .zero) (.seq (.loop (.arg u.inner) (u.addStep copied)) u.finish)

def main (copied : Bool) : Code :=
  .each 1 (upTo (.arg u.rows) many) <|
    .seq u.turnLeft <| .each 4 (upTo (.arg u.cols) four) <| .each 5 u.blocks (u.block copied)

/-- A `b` of up to `small` elements is quick to read as it lies. -/
def codeWith (small : Nat) : Code :=
  .atMost (.mul (.arg u.inner) (.arg u.cols)) (.lit small) (u.main false) (.seq u.copyRight (u.main true))

/-- For the matrix unit. -/
def code : Code := u.codeWith 65536

/-- How many elements the copies take. -/
def leftSize : Ix := .mul many (.arg u.inner)
def rightSize : Ix := .mul (.mul (upTo (.arg u.cols) four) four) (.arg u.inner)

def guard : Guard := [(.lit 1, .arg u.rows), (.lit 1, .arg u.inner), (.lit 1, .arg u.cols)]

end Product
end Wyve
