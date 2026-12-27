import Wyve.Fn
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

/-- `for (usize iv = 0; iv < hi; iv++) b` -/
def GS.count (iv hi : String) (b : GS) : GS :=
  .seq (.set .u64 iv (.u64 (BitVec.ofNat 64 0)))
    (.while (.ucmp .lt (.var .u64 iv) (.var .u64 hi))
      (.seq b (.set .u64 iv (.ubin .add (.var .u64 iv) (.u64 1)))))

/-- `x * y + z` -/
def GE.at (x y z : String) : GE .u64 := .ubin .add (.ubin .mul (.var .u64 x) (.var .u64 y)) (.var .u64 z)

def Outer.cell (u : Outer) : GE .u64 := .ubin .add (.at u.i u.stride u.col) (.var .u64 u.j)

def Outer.step (u : Outer) : GS :=
  .store .f32 u.c u.lc u.cell
    (.fma (.load .f32 u.a u.la (.at u.p u.rows u.i)) (.load .f32 u.b u.lb (.at u.p u.cols u.j))
      (.load .f32 u.c u.lc u.cell))

def Outer.body (u : Outer) : GS := .count u.p u.depth (.count u.i u.rows (.count u.j u.cols u.step))

/-! ## Recognizing them -/

def GE.same : {t : GTy} → (x y : GE t) → Option (PLift (x = y))
  | _, .var _ x, .var _ y => if h : x = y then some ⟨by rw [h]⟩ else none
  | _, .u64 v, .u64 w => if h : v = w then some ⟨by rw [h]⟩ else none
  | _, .ubin p a b, .ubin q c d =>
    if h : p = q then match a.same c, b.same d with
      | some ⟨e⟩, some ⟨f⟩ => some ⟨by rw [h, e, f]⟩
      | _, _ => none
    else none
  | _, .ucmp p a b, .ucmp q c d =>
    if h : p = q then match a.same c, b.same d with
      | some ⟨e⟩, some ⟨f⟩ => some ⟨by rw [h, e, f]⟩
      | _, _ => none
    else none
  | _, .fma a b c, .fma a' b' c' => match a.same a', b.same b', c.same c' with
      | some ⟨e⟩, some ⟨f⟩, some ⟨g⟩ => some ⟨by rw [e, f, g]⟩
      | _, _, _ => none
  | _, .load _ x n i, .load _ y k j =>
    if h : x = y ∧ n = k then match i.same j with
      | some ⟨e⟩ => some ⟨by rw [h.1, h.2, e]⟩
      | none => none
    else none
  | _, _, _ => none

def GS.same : (x y : GS) → Option (PLift (x = y))
  | .seq a b, .seq c d => match a.same c, b.same d with
      | some ⟨e⟩, some ⟨f⟩ => some ⟨by rw [e, f]⟩
      | _, _ => none
  | .set t x e, .set t' y f =>
    if h : t = t' then if h' : x = y then match (h ▸ e).same f with
      | some ⟨g⟩ => some ⟨by subst h; subst h'; simp only at g; rw [g]⟩
      | none => none
    else none else none
  | .while c b, .while c' b' => match c.same c', b.same b' with
      | some ⟨e⟩, some ⟨f⟩ => some ⟨by rw [e, f]⟩
      | _, _ => none
  | .store t x n i e, .store t' y k j f =>
    if h : t = t' then if h' : x = y ∧ n = k then match i.same j, (h ▸ e).same f with
      | some ⟨g⟩, some ⟨g'⟩ => some ⟨by subst h; simp only at g'; rw [h'.1, h'.2, g, g']⟩
      | _, _ => none
    else none else none
  | _, _ => none

def GE.name? : {t : GTy} → GE t → Option String
  | _, .var _ x => some x
  | _, _ => none

/-- `x * y + z` -/
def GE.at? : GE .u64 → Option (String × String × String)
  | .ubin _ (.ubin _ a b) c => do return (← a.name?, ← b.name?, ← c.name?)
  | _ => none

def GS.count? : GS → Option (String × String × GS)
  | .seq (.set _ iv _) (.while (.ucmp _ _ hi) (.seq b _)) => do return (iv, ← hi.name?, b)
  | _ => none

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
  fn.bufs.isEmpty && fn.ret.isNone &&
  (u.a, u.la) ∈ fn.bounds && (u.b, u.lb) ∈ fn.bounds && (u.c, u.lc) ∈ fn.bounds &&
  factors u.la = some (u.depth, u.rows) && factors u.lb = some (u.depth, u.cols) &&
  factors u.lc = some (u.rows, u.stride) &&
  (fn.params.any fun q => q.name == u.c && q.noalias) &&
  u.p != u.i && u.p != u.j && u.i != u.j &&
  [u.rows, u.cols, u.depth, u.stride, u.col].all fun x => x != u.p && x != u.i && x != u.j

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

/-! ## The matrix unit -/

namespace Sme

/-- An index: `i` counts the enclosing loop, `vl` is the vector length, and `sub`
    stops at zero. -/
inductive Ix
  | lit (n : Nat) | arg (x : String) | i | vl
  | add (a b : Ix) | mul (a b : Ix) | sub (a b : Ix) | min (a b : Ix)

/-- Lane `k` is active when `lo + k < hi`. -/
structure Pred where
  (lo hi : Ix)

inductive Op
  /-- vector `z` from `arr[off …]`; inactive lanes become zero -/
  | load (z : Nat) (pg : Pred) (arr : String) (off : Ix)
  /-- row `s` of tile `t` from `arr[off …]`; inactive lanes become zero -/
  | loadRow (t : Nat) (s : Ix) (pg : Pred) (arr : String) (off : Ix)
  | storeRow (t : Nat) (s : Ix) (pg : Pred) (arr : String) (off : Ix)
  /-- `t[r][k] = fma(zn[r], zm[k], t[r][k])` wherever `pn[r]` and `pm[k]` -/
  | mopa (t : Nat) (pn pm : Pred) (zn zm : Nat)

inductive Code
  | op (x : Op)
  | seq (a b : Code)
  | loop (n : Ix) (b : Code)

structure St where
  z : Nat → Nat → BitVec 32
  za : Nat → Nat → Nat → BitVec 32
  mem : Mem (BitVec 32)

/-- The vector length, and the arguments. -/
structure Ctx where
  w : Nat
  arg : String → Nat
  ptr : String → Loc

def Ix.eval (x : Ctx) (i : Nat) : Ix → Nat
  | .lit n => n
  | .arg a => x.arg a
  | .i => i
  | .vl => x.w
  | .add a b => a.eval x i + b.eval x i
  | .mul a b => a.eval x i * b.eval x i
  | .sub a b => a.eval x i - b.eval x i
  | .min a b => Nat.min (a.eval x i) (b.eval x i)

def Pred.on (x : Ctx) (i : Nat) (p : Pred) (k : Nat) : Bool := p.lo.eval x i + k < p.hi.eval x i

def _root_.Wyve.Loc.up (l : Loc) (k : Nat) : Loc := (l.1, l.2 + k)

/-- May every active lane be accessed? -/
def lanesOk (m : Mem (BitVec 32)) (w : Nat) (on : Nat → Bool) (l : Loc) : Bool :=
  (List.range w).all fun k => !on k || m.valid (l.up k)

def lanes (m : Mem (BitVec 32)) (on : Nat → Bool) (l : Loc) (k : Nat) : BitVec 32 :=
  if on k then m.get (l.up k) else 0

def writeLanes (m : Mem (BitVec 32)) (w : Nat) (on : Nat → Bool) (l : Loc) (v : Nat → BitVec 32) : Mem (BitVec 32) :=
  { m with get := fun q =>
      if q.1 = l.1 ∧ l.2 ≤ q.2 ∧ q.2 < l.2 + w ∧ on (q.2 - l.2).toNat = true then v (q.2 - l.2).toNat
      else m.get q }

/-- `none`: an access outside live memory, or a row the tile does not have. -/
def Op.exec (o : FOps) (x : Ctx) (i : Nat) (s : St) : Op → Option St
  | .load z pg arr off =>
    let l := (x.ptr arr).up (off.eval x i)
    if lanesOk s.mem x.w (pg.on x i) l then
      some { s with z := fun y => if y = z then lanes s.mem (pg.on x i) l else s.z y }
    else none
  | .loadRow t r pg arr off =>
    let l := (x.ptr arr).up (off.eval x i)
    if r.eval x i < x.w ∧ lanesOk s.mem x.w (pg.on x i) l then
      some { s with za := (fun t' r' => if t' = t ∧ r' = r.eval x i then lanes s.mem (pg.on x i) l else s.za t' r') }
    else none
  | .storeRow t r pg arr off =>
    let l := (x.ptr arr).up (off.eval x i)
    if r.eval x i < x.w ∧ lanesOk s.mem x.w (pg.on x i) l then
      some { s with mem := writeLanes s.mem x.w (pg.on x i) l (s.za t (r.eval x i)) }
    else none
  | .mopa t pn pm zn zm =>
    let za := fun t' r k =>
      if t' = t ∧ pn.on x i r = true ∧ pm.on x i k = true then o.fma (s.z zn r) (s.z zm k) (s.za t' r k)
      else s.za t' r k
    some { s with za }

/-- `f 0`, `f 1`, …, `f (n - 1)` -/
def times {S : Type} (f : Nat → S → Option S) : Nat → S → Option S
  | 0, s => some s
  | n + 1, s => (times f n s).bind (f n)

def Code.exec (o : FOps) (x : Ctx) : Code → Nat → St → Option St
  | .op q, i, s => q.exec o x i s
  | .seq a b, i, s => (a.exec o x i s).bind (b.exec o x i)
  | .loop n b, i, s => times (b.exec o x) (n.eval x i) s

end Sme

/-! ## The block in four tiles

    0 | 1
    --+--
    2 | 3   -/

open Sme

def half (q : Nat) : Ix := .mul (.lit q) .vl

/-- Where column `k * vl` of this row of half `q` of the block is in `c`. -/
def Outer.rowAt (u : Outer) (q k : Nat) : Ix :=
  .add (.add (.mul (.add (half q) .i) (.arg u.stride)) (.arg u.col)) (half k)

def Outer.rowPred (_ : Outer) (hi : String) (q : Nat) : Pred := ⟨half q, .arg hi⟩

def Outer.eachRow (u : Outer) (f : Nat → Ix → Pred → String → Ix → Op) (q : Nat) : Code :=
  .loop (.min (.sub (.arg u.rows) (half q)) .vl)
    (.seq (.op (f (2 * q) .i (u.rowPred u.cols 0) u.c (u.rowAt q 0)))
      (.op (f (2 * q + 1) .i (u.rowPred u.cols 1) u.c (u.rowAt q 1))))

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

/-- When the block fits the tiles and its columns fit the row. -/
def Outer.guard (u : Outer) (w : Nat) (size : String → BitVec 64) : Bool :=
  (size u.rows).toNat ≤ 2 * w && (size u.cols).toNat ≤ 2 * w &&
  (size u.cols).toNat ≤ (size u.stride).toNat && (size u.col).toNat ≤ (size u.stride).toNat - (size u.cols).toNat

end Wyve
