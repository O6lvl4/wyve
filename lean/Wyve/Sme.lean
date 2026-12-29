import Wyve.Fn
/-
  The CPU's matrix unit (Arm SME), as far as it is used here: vectors of `w`
  floats, tiles of `w` by `w`, and eight instructions. And what its users share:
  the shape of plain counting loops, and how to recognize it.
-/
namespace Wyve

/-! ## The matrix unit -/

namespace Sme

/-- An index: `i` counts the enclosing loop, `up` the one around that, `vl` is the
    vector length, `ctr` a counter by its number, and `sub` stops at zero. -/
inductive Ix
  | lit (n : Nat) | arg (x : String) | i | up | vl | ctr (n : Nat)
  | add (a b : Ix) | mul (a b : Ix) | sub (a b : Ix) | min (a b : Ix) | div (a b : Ix)

/-- Lane `k` is active when `lo + k < hi`. -/
structure Pred where
  (lo hi : Ix)

inductive Op
  /-- vector `z` from `arr[off …]`; inactive lanes become zero -/
  | load (z : Nat) (pg : Pred) (arr : String) (off : Ix)
  /-- four vectors, `z` and the next three, from `arr[off …]`; inactive lanes become zero.
      Lane `k` of the vector after `q` others counts as lane `q * vl + k`. -/
  | load4 (z : Nat) (pg : Pred) (arr : String) (off : Ix)
  | store4 (z : Nat) (pg : Pred) (arr : String) (off : Ix)
  | store (z : Nat) (pg : Pred) (arr : String) (off : Ix)
  /-- every tile becomes zero -/
  | zero
  /-- row `s` of tile `t` from `arr[off …]`; inactive lanes become zero -/
  | loadRow (t : Nat) (s : Ix) (pg : Pred) (arr : String) (off : Ix)
  | storeRow (t : Nat) (s : Ix) (pg : Pred) (arr : String) (off : Ix)
  | storeCol (t : Nat) (s : Ix) (pg : Pred) (arr : String) (off : Ix)
  /-- `t[r][k] = fma(zn[r], zm[k], t[r][k])` wherever `pn[r]` and `pm[k]` -/
  | mopa (t : Nat) (pn pm : Pred) (zn zm : Nat)

inductive Code
  | op (x : Op)
  | seq (a b : Code)
  | loop (n : Ix) (b : Code)
  /-- a loop whose counter has a number, and leaves `i` and `up` as they are -/
  | each (c : Nat) (n : Ix) (b : Code)
  /-- the first if `m` is at most `n` -/
  | atMost (m n : Ix) (a b : Code)

structure St where
  z : Nat → Nat → BitVec 32
  za : Nat → Nat → Nat → BitVec 32
  mem : Mem Cell

/-- The vector length, the arguments, and the counter one loop further out. -/
structure Ctx where
  w : Nat
  arg : String → Nat
  ptr : String → Loc
  up : Nat := 0
  ctr : Nat → Nat := fun _ => 0

def Ctx.count (x : Ctx) (c k : Nat) : Ctx := { x with ctr := fun d => if d = c then k else x.ctr d }

def Ix.eval (x : Ctx) (i : Nat) : Ix → Nat
  | .lit n => n
  | .arg a => x.arg a
  | .i => i
  | .up => x.up
  | .vl => x.w
  | .ctr n => x.ctr n
  | .add a b => a.eval x i + b.eval x i
  | .mul a b => a.eval x i * b.eval x i
  | .sub a b => a.eval x i - b.eval x i
  | .min a b => Nat.min (a.eval x i) (b.eval x i)
  | .div a b => a.eval x i / b.eval x i

def Pred.on (x : Ctx) (i : Nat) (p : Pred) (k : Nat) : Bool := p.lo.eval x i + k < p.hi.eval x i

def _root_.Wyve.Loc.up (l : Loc) (k : Nat) : Loc := (l.1, l.2 + k)

/-- May every active lane be accessed? -/
def lanesOk (m : Mem Cell) (w : Nat) (on : Nat → Bool) (l : Loc) : Bool :=
  (List.range w).all fun k => !on k || m.valid (l.up k)

def lanes (m : Mem Cell) (on : Nat → Bool) (l : Loc) (k : Nat) : BitVec 32 :=
  if on k then GTy.f32.ofCell (m.get (l.up k)) else 0

def writeLanes (m : Mem Cell) (w : Nat) (on : Nat → Bool) (l : Loc) (v : Nat → BitVec 32) : Mem Cell :=
  { m with get := fun q =>
      if q.1 = l.1 ∧ l.2 ≤ q.2 ∧ q.2 < l.2 + w ∧ on (q.2 - l.2).toNat = true then GTy.f32.toCell (v (q.2 - l.2).toNat)
      else m.get q }

/-- `none`: an access outside live memory, or a row the tile does not have. -/
def Op.exec (o : FOps) (x : Ctx) (i : Nat) (s : St) : Op → Option St
  | .load z pg arr off =>
    let l := (x.ptr arr).up (off.eval x i)
    if lanesOk s.mem x.w (pg.on x i) l then
      some { s with z := fun y => if y = z then lanes s.mem (pg.on x i) l else s.z y }
    else none
  | .load4 z pg arr off =>
    let l := (x.ptr arr).up (off.eval x i)
    if lanesOk s.mem (4 * x.w) (pg.on x i) l then
      some { s with z := fun y => if z ≤ y ∧ y < z + 4 then (fun k => lanes s.mem (pg.on x i) l ((y - z) * x.w + k)) else s.z y }
    else none
  | .store4 z pg arr off =>
    let l := (x.ptr arr).up (off.eval x i)
    if lanesOk s.mem (4 * x.w) (pg.on x i) l then
      some { s with mem := writeLanes s.mem (4 * x.w) (pg.on x i) l fun k => s.z (z + k / x.w) (k % x.w) }
    else none
  | .store z pg arr off =>
    let l := (x.ptr arr).up (off.eval x i)
    if lanesOk s.mem x.w (pg.on x i) l then some { s with mem := writeLanes s.mem x.w (pg.on x i) l (s.z z) }
    else none
  | .zero => some { s with za := fun _ _ _ => 0 }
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
  | .storeCol t c pg arr off =>
    let l := (x.ptr arr).up (off.eval x i)
    if c.eval x i < x.w ∧ lanesOk s.mem x.w (pg.on x i) l then
      some { s with mem := writeLanes s.mem x.w (pg.on x i) l (fun k => s.za t k (c.eval x i)) }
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

def Code.exec (o : FOps) : Code → Ctx → Nat → St → Option St
  | .op q, x, i, s => q.exec o x i s
  | .seq a b, x, i, s => (a.exec o x i s).bind (b.exec o x i)
  | .loop n b, x, i, s => times (b.exec o { x with up := i }) (n.eval x i) s
  | .each c n b, x, i, s => times (fun k => b.exec o (x.count c k) i) (n.eval x i) s
  | .atMost m n a b, x, i, s => if m.eval x i ≤ n.eval x i then a.exec o x i s else b.exec o x i s

/-- `q` whole vectors -/
def half (q : Nat) : Ix := .mul (.lit q) .vl

/-- What must hold before a program may run: each first number is at most the second. -/
abbrev Guard := List (Ix × Ix)

def Guard.holds (x : Ctx) (g : Guard) : Bool := g.all fun (a, b) => a.eval x 0 ≤ b.eval x 0

end Sme

/-- What a call passes, as the matrix unit's program sees it. -/
def Fn.ctx (fn : Fn) (vs : List ArgV) (w : Nat) : Sme.Ctx :=
  { w, arg := fun x => (argSize fn.names vs x).toNat, ptr := (bindEnv fn.names vs).ptr }

/-! ## Counting loops -/

/-- `for (WYVUInteger iv = 0; iv < hi; iv++) b` -/
def GS.count (iv hi : String) (b : GS) : GS :=
  .seq (.set .u64 iv (.u64 (BitVec.ofNat 64 0)))
    (.while (.ucmp .lt (.var .u64 iv) (.var .u64 hi))
      (.seq b (.set .u64 iv (.ubin .add (.var .u64 iv) (.u64 1)))))

/-- `x * y + z` -/
def GE.at (x y z : String) : GE .u64 := .ubin .add (.ubin .mul (.var .u64 x) (.var .u64 y)) (.var .u64 z)

/-! ## Recognizing them -/

def GE.same : {t : GTy} → (x y : GE t) → Option (PLift (x = y))
  | _, .var _ x, .var _ y => if h : x = y then some ⟨by rw [h]⟩ else none
  | _, .u64 v, .u64 w => if h : v = w then some ⟨by rw [h]⟩ else none
  | _, .f32 v, .f32 w => if h : v = w then some ⟨by rw [h]⟩ else none
  | _, .u8 v, .u8 w => if h : v = w then some ⟨by rw [h]⟩ else none
  | _, .i32 v, .i32 w => if h : v = w then some ⟨by rw [h]⟩ else none
  | _, .i64 v, .i64 w => if h : v = w then some ⟨by rw [h]⟩ else none
  | _, .f64 v, .f64 w => if h : v = w then some ⟨by rw [h]⟩ else none
  | _, .size x n, .size y k => if h : x = y ∧ n = k then some ⟨by rw [h.1, h.2]⟩ else none
  | _, .neg _ a, .neg _ b => match a.same b with | some ⟨e⟩ => some ⟨by rw [e]⟩ | none => none
  | _, .conv t _ a, .conv t' _ b =>
    if h : t = t' then match (h ▸ a).same b with
      | some ⟨e⟩ => some ⟨by subst h; simp only at e; rw [e]⟩
      | none => none
    else none
  | _, .bits t _ a, .bits t' _ b =>
    if h : t = t' then match (h ▸ a).same b with
      | some ⟨e⟩ => some ⟨by subst h; simp only at e; rw [e]⟩
      | none => none
    else none
  | _, .bin _ p a b, .bin _ q c d =>
    if h : p = q then match a.same c, b.same d with
      | some ⟨e⟩, some ⟨f⟩ => some ⟨by rw [h, e, f]⟩
      | _, _ => none
    else none
  | _, .cmp t p a b, .cmp t' q c d =>
    if h : t = t' then if h' : p = q then match (h ▸ a).same c, (h ▸ b).same d with
      | some ⟨e⟩, some ⟨f⟩ => some ⟨by subst h; simp only at e f; rw [h', e, f]⟩
      | _, _ => none
    else none else none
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
  | .ite c a b, .ite c' a' b' => match c.same c', a.same a', b.same b' with
      | some ⟨e⟩, some ⟨f⟩, some ⟨g⟩ => some ⟨by rw [e, f, g]⟩
      | _, _, _ => none
  | .skip, .skip => some ⟨rfl⟩
  | .ret, .ret => some ⟨rfl⟩
  | .assume a b, .assume c d => if h : a = c ∧ b = d then some ⟨by rw [h.1, h.2]⟩ else none
  | .retv t e, .retv t' f =>
    if h : t = t' then match (h ▸ e).same f with
      | some ⟨g⟩ => some ⟨by subst h; simp only at g; rw [g]⟩
      | none => none
    else none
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

end Wyve
