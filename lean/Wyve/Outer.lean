import Wyve.Transpose
import Wyve.Product
/-
  `@outer(require)`: a block of a matrix product on the CPU's matrix unit (SME).

  The source is three ordinary loops, and they alone say what the function
  means. If they have exactly the shape of `Outer.body`, there is a second way to
  run them: keep the block of `c` in four tiles of the matrix unit and add one
  whole column-times-row per step. `outer_correct` proves that both leave the
  same memory, bit for bit.

  The model of the matrix unit is the part of it used here: vectors of `w`
  floats, tiles of `w` by `w`, and four instructions.
-/
namespace Wyve

/-! ## The loops -/

/-- The names in the source. -/
structure Outer where
  (a b c rows cols depth stride col p i j : String)
  deriving Repr, DecidableEq

def Outer.la (u : Outer) : String := u.depth ++ "*" ++ u.rows
def Outer.lb (u : Outer) : String := u.depth ++ "*" ++ u.cols
def Outer.lc (u : Outer) : String := u.rows ++ "*" ++ u.stride

def Outer.cell (u : Outer) : GE .u64 := .ubin .add (.at u.i u.stride u.col) (.var .u64 u.j)

def Outer.step (u : Outer) : GS :=
  .store .f32 u.c u.lc u.cell
    (.fma (.load .f32 u.a u.la (.at u.p u.rows u.i)) (.load .f32 u.b u.lb (.at u.p u.cols u.j))
      (.load .f32 u.c u.lc u.cell))

def Outer.body (u : Outer) : GS := .count u.p u.depth (.count u.i u.rows (.count u.j u.cols u.step))

/-! ## Recognizing them -/

/-- The names, if these could be the loops. `Outer.matches` decides. -/
def GS.outer? (s : GS) : Option Outer := do
  let (p, depth, s) ← s.count?
  let (i, rows, s) ← s.count?
  let (j, cols, s) ← s.count?
  match s with
  | .store .f32 c _ (.ubin _ x _) (.fma (.load _ a _ _) (.load _ b _ _) _) =>
    let (_, stride, col) ← x.at?
    return { a, b, c, rows, cols, depth, stride, col, p, i, j }
  | _ => none

def Outer.sideOk (u : Outer) (fn : Fn) : Bool :=
  fn.hands.isEmpty && fn.gives.isNone && (fn.bufs.isEmpty && fn.ret.isNone &&
  (u.a, u.la) ∈ fn.bounds && (u.b, u.lb) ∈ fn.bounds && (u.c, u.lc) ∈ fn.bounds &&
  factors u.la = some (u.depth, u.rows) && factors u.lb = some (u.depth, u.cols) &&
  factors u.lc = some (u.rows, u.stride) &&
  (fn.params.any fun q => q.name == u.c && q.noalias) &&
  u.p != u.i && u.p != u.j && u.i != u.j &&
  [u.rows, u.cols, u.depth, u.stride, u.col].all fun x => x != u.p && x != u.i && x != u.j)

/-- A function that may be given to the matrix unit. -/
structure OuterFn where
  fn : Fn
  u : Outer
  shape : fn.body = u.body
  side : u.sideOk fn = true

def Fn.toOuter? (fn : Fn) : Option OuterFn :=
  match fn.body.outer? with
  | none => none
  | some u => match fn.body.same u.body with
    | none => none
    | some ⟨h⟩ => if h' : u.sideOk fn = true then some ⟨fn, u, h, h'⟩ else none

/-! ## The block in four tiles

    0 | 1
    --+--
    2 | 3   -/

open Sme

/-- Where column `k * vl` of this row of half `q` of the block is in `c`. -/
def Outer.rowAt (u : Outer) (q k : Nat) : Ix :=
  .add (.add (.mul (.add (half q) .i) (.arg u.stride)) (.arg u.col)) (half k)

def Outer.rowPred (_ : Outer) (hi : String) (q : Nat) : Pred := ⟨half q, .arg hi⟩

def Outer.bothTiles (u : Outer) (f : Nat → Ix → Pred → String → Ix → Op) (q : Nat) : Code :=
  .seq (.op (f (2 * q) .i (u.rowPred u.cols 0) u.c (u.rowAt q 0)))
    (.op (f (2 * q + 1) .i (u.rowPred u.cols 1) u.c (u.rowAt q 1)))

def Outer.eachRow (u : Outer) (f : Nat → Ix → Pred → String → Ix → Op) (q : Nat) : Code :=
  .loop (.min (.sub (.arg u.rows) (half q)) .vl) (u.bothTiles f q)

def Outer.addStep (u : Outer) : Code :=
  let r := u.rowPred u.rows
  let c := u.rowPred u.cols
  let load (z : Nat) (pg : Pred) (arr n : String) (q : Nat) : Code :=
    .op (.load z pg arr (.add (.mul .i (.arg n)) (half q)))
  .seq (load 0 (r 0) u.a u.rows 0) <| .seq (load 1 (r 1) u.a u.rows 1) <|
  .seq (load 2 (c 0) u.b u.cols 0) <| .seq (load 3 (c 1) u.b u.cols 1) <|
  .seq (.op (.mopa 0 (r 0) (c 0) 0 2)) <| .seq (.op (.mopa 1 (r 0) (c 1) 0 3)) <|
  .seq (.op (.mopa 2 (r 1) (c 0) 1 2)) (.op (.mopa 3 (r 1) (c 1) 1 3))

def Outer.code (u : Outer) : Code :=
  .seq (.seq (u.eachRow .loadRow 0) (u.eachRow .loadRow 1)) <|
  .seq (.loop (.arg u.depth) u.addStep) <|
  .seq (u.eachRow .storeRow 0) (u.eachRow .storeRow 1)

/-- When there is something to add, the block fits the tiles, and its columns fit the row. -/
def Outer.guard (u : Outer) : Guard :=
  [(.lit 1, .arg u.depth), (.arg u.rows, .mul (.lit 2) .vl), (.arg u.cols, .mul (.lit 2) .vl), (.arg u.cols, .arg u.stride),
   (.arg u.col, .sub (.arg u.stride) (.arg u.cols))]

/-- A function the matrix unit has a program for. -/
inductive SmeFn
  | outer (k : OuterFn)
  | transpose (k : TransFn)
  | product (k : ProductFn)

def SmeFn.fn : SmeFn → Fn | .outer k => k.fn | .transpose k => k.fn | .product k => k.fn
def SmeFn.code : SmeFn → Code | .outer k => k.u.code | .transpose k => k.u.code | .product k => k.u.code
def SmeFn.guard : SmeFn → Guard | .outer k => k.u.guard | .transpose k => k.u.guard | .product k => k.u.guard

/-- How many threads share the work. -/
def SmeFn.threads : SmeFn → Nat | .product k => k.fn.threads | _ => 1

/-- Memory it needs besides, by name and number of elements. What is in it does not matter. -/
def SmeFn.scratch : SmeFn → List (String × Ix)
  | .product k => [(Product.left, k.u.leftSize), (Product.right, k.u.rightSize)]
  | _ => []

/-- The matrix unit's program for `fn`, if it asks for one and has the right shape. -/
def Fn.toSme? (fn : Fn) : Option SmeFn :=
  match fn.accel with
  | none => none
  | some .outer => fn.toOuter?.map .outer
  | some .transpose => fn.toTrans?.map .transpose
  | some .product => fn.toProduct?.map .product
  | some .scan | some .near | some .order => none

end Wyve
