import Wyve.Proofs.Product
/-
  The matrix unit's side of `product_correct`. All that is ever written, to `c` and to the
  copies alike, is what is wanted there in the end (`want`), so that the set of places that
  hold what is wanted only grows. A piece of the program is described by what it adds to it.
-/
namespace Wyve
open Sme

/-- Where the copies are, the vector length, and memory when the program starts. -/
structure Desk where
  w : Nat
  (l r : Loc)
  start : Mem Cell

namespace Whole
variable (B : Whole) (o : FOps) (d : Desk)

/-- How many times `n` fits, counting what is left over. -/
def ups (a n : Nat) : Nat := (a + (n - 1)) / n

theorem ups_lt {a n J : Nat} (hn : 0 < n) (h : J < ups a n) : J * n < a := by
  have := (Nat.le_div_iff_mul_le hn).mp (show J + 1 ≤ (a + (n - 1)) / n from h)
  rw [Nat.succ_mul] at this; omega

theorem lt_ups {a n i : Nat} (hn : 0 < n) (h : i < a) : i / n < ups a n := by
  refine (Nat.le_div_iff_mul_le hn).mpr ?_
  rw [Nat.succ_mul]
  have := Nat.div_mul_le_self i n; omega

theorem split (i n : Nat) : i / n * n + i % n = i := by rw [Nat.mul_comm]; exact Nat.div_add_mod i n

/-- What the copies hold in round `h`, what `c` holds in the end, and what stays. -/
noncomputable def want (h : Nat) (q : Loc) : Cell :=
  open Classical in
  if q.1 = d.l.1 then
    let x := (q.2 - d.l.2).toNat
    GTy.f32.toCell (B.valA (h * (16 * d.w) + x / d.w / B.K * d.w + x % d.w) (x / d.w % B.K))
  else if q.1 = d.r.1 then
    let x := (q.2 - d.r.2).toNat
    GTy.f32.toCell (B.valB (x / (4 * d.w) % B.K) (x / (4 * d.w) / B.K * (4 * d.w) + x % (4 * d.w)))
  else if B.InC q then
    let x := (q.2 - B.c.2).toNat
    GTy.f32.toCell (B.acc o (x / B.N) (x % B.N) B.K)
  else B.m.get q

structure Fresh : Prop where
  hw : 0 < d.w
  lr : d.l.1 ≠ d.r.1
  same : ∀ q : Loc, q.1 ≠ d.l.1 → q.1 ≠ d.r.1 → d.start.get q = B.m.get q ∧ d.start.size q.1 = B.m.size q.1
  a : B.a.1 ≠ d.l.1 ∧ B.a.1 ≠ d.r.1
  b : B.b.1 ≠ d.l.1 ∧ B.b.1 ≠ d.r.1
  c : B.c.1 ≠ d.l.1 ∧ B.c.1 ≠ d.r.1
  vl : ∀ x, x < 16 * d.w * B.K → d.start.valid (d.l.up x) = true
  vr : ∀ x, x < ups B.N (4 * d.w) * (4 * d.w) * B.K → d.start.valid (d.r.up x) = true

/-- The places in `S` hold what is wanted in round `h`. -/
structure Ok (h : Nat) (m : Mem Cell) (S : Loc → Prop) : Prop where
  size : m.size = d.start.size
  next : m.next = d.start.next
  out : m.out = d.start.out
  holds : ∀ q, S q → m.get q = B.want o d h q

/-- What is neither a copy nor in `c`. -/
def Rest (q : Loc) : Prop := q.1 ≠ d.l.1 ∧ q.1 ≠ d.r.1 ∧ ¬ B.InC q

def slotL (I p r : Nat) : Loc := d.l.up ((I * B.K + p) * d.w + r)
def slotR (J p k : Nat) : Loc := d.r.up ((J * B.K + p) * (4 * d.w) + k)

variable {B o d}

theorem decode {W K J p k x : Nat} (hk : k < W) (hp : p < K) (h : x = (J * K + p) * W + k) :
    x / W / K = J ∧ x / W % K = p ∧ x % W = k := by
  have hW : 0 < W := by omega
  have hK : 0 < K := by omega
  have e : x / W = J * K + p := by
    rw [h, Nat.mul_comm (J * K + p) W, Nat.mul_add_div hW, Nat.div_eq_of_lt hk, Nat.add_zero]
  refine ⟨?_, ?_, ?_⟩
  · rw [e, Nat.mul_comm J K, Nat.mul_add_div hK, Nat.div_eq_of_lt hp, Nat.add_zero]
  · rw [e, Nat.mul_comm J K, Nat.mul_add_mod, Nat.mod_eq_of_lt hp]
  · rw [h, Nat.mul_comm (J * K + p) W, Nat.mul_add_mod, Nat.mod_eq_of_lt hk]

theorem up_off (l : Loc) (x : Nat) : ((l.up x).2 - l.2).toNat = x := by simp only [Loc.up]; omega

theorem want_left {h I p r : Nat} (hr : r < d.w) (hp : p < B.K) :
    B.want o d h (B.slotL d I p r) = GTy.f32.toCell (B.valA (h * (16 * d.w) + I * d.w + r) p) := by
  obtain ⟨e1, e2, e3⟩ := decode (J := I) hr hp rfl
  simp only [want, slotL, up_off, e1, e2, e3]
  exact if_pos rfl

theorem want_right (f : B.Fresh d) {h J p k : Nat} (hk : k < 4 * d.w) (hp : p < B.K) :
    B.want o d h (B.slotR d J p k) = GTy.f32.toCell (B.valB p (J * (4 * d.w) + k)) := by
  obtain ⟨e1, e2, e3⟩ := decode (J := J) hk hp rfl
  simp only [want, slotR, up_off, e1, e2, e3]
  exact (if_neg (show ¬ (d.r.up _).1 = d.l.1 from Ne.symm f.lr)).trans (if_pos rfl)

theorem want_c (f : B.Fresh d) {h i j : Nat} (hi : i < B.M) (hj : j < B.N) :
    B.want o d h (B.atC i j) = GTy.f32.toCell (B.acc o i j B.K) := by
  have hN : 0 < B.N := by omega
  have e1 : (i * B.N + j) / B.N = i := by rw [Nat.mul_comm, Nat.mul_add_div hN, Nat.div_eq_of_lt hj, Nat.add_zero]
  have e2 : (i * B.N + j) % B.N = j := by rw [Nat.mul_comm, Nat.mul_add_mod, Nat.mod_eq_of_lt hj]
  have hc : B.InC (B.atC i j) := ⟨i, j, hi, hj, rfl⟩
  simp only [want, if_pos hc]
  simp only [atC, up_off, e1, e2]
  exact (if_neg (show ¬ (B.c.up _).1 = d.l.1 from f.c.1)).trans (if_neg (show ¬ (B.c.up _).1 = d.r.1 from f.c.2))

theorem want_rest {h : Nat} {q : Loc} (hq : B.Rest d q) : B.want o d h q = B.m.get q := by
  simp only [want]
  rw [if_neg hq.1, if_neg hq.2.1, if_neg hq.2.2]

theorem want_round {h h' : Nat} {q : Loc} (hq : q.1 ≠ d.l.1) : B.want o d h q = B.want o d h' q := by
  simp only [want, if_neg hq]

theorem Ok.mono {h : Nat} {m : Mem Cell} {S T : Loc → Prop} (k : B.Ok o d h m S) (hs : ∀ q, T q → S q) : B.Ok o d h m T :=
  ⟨k.size, k.next, k.out, fun q hq => k.holds q (hs q hq)⟩

/-- Writing what is wanted spoils nothing, and adds the places written. -/
theorem Ok.write {h : Nat} {m : Mem Cell} {S : Loc → Prop} (k : B.Ok o d h m S) {W : Nat} {on : Nat → Bool} {l : Loc}
    {v : Nat → BitVec 32} (hv : ∀ c, c < W → on c = true → B.want o d h (l.up c) = GTy.f32.toCell (v c)) :
    B.Ok o d h (writeLanes m W on l v) (fun q => S q ∨ ∃ c, c < W ∧ on c = true ∧ q = l.up c) := by
  refine ⟨k.size, k.next, k.out, fun q hq => ?_⟩
  by_cases e : ∃ c, c < W ∧ on c = true ∧ q = l.up c
  · obtain ⟨c, h1, h2, rfl⟩ := e
    rw [Patch.write_hit h1 h2, hv c h1 h2]
  · rw [Patch.write_miss fun c h1 h2 h3 => e ⟨c, h1, h2, h3⟩]
    exact k.holds q (hq.resolve_right e)

/-! What a piece of the program adds to the places that are right, if those in `R` are. -/

def Adds (B : Whole) (o : FOps) (d : Desk) (h : Nat) (x : Ctx) (i : Nat) (c : Code) (R T : Loc → Prop) : Prop :=
  ∀ (s : St) (S : Loc → Prop), (∀ q, R q → S q) → B.Ok o d h s.mem S →
    ∃ s', c.exec o x i s = some s' ∧ B.Ok o d h s'.mem (fun q => S q ∨ T q)

theorem Adds.seq {h : Nat} {x : Ctx} {i : Nat} {a b : Code} {R R' T T' : Loc → Prop} (ha : B.Adds o d h x i a R T)
    (hb : B.Adds o d h x i b R' T') (hr : ∀ q, R' q → R q ∨ T q) : B.Adds o d h x i (.seq a b) R (fun q => T q ∨ T' q) := by
  intro s S hS k
  obtain ⟨s1, e1, k1⟩ := ha s S hS k
  obtain ⟨s2, e2, k2⟩ := hb s1 _ (fun q hq => (hr q hq).imp (hS q) id) k1
  exact ⟨s2, by simp only [Code.exec, e1, Option.bind, e2], k2.mono fun q hq => by
    rcases hq with h | h | h
    · exact .inl (.inl h)
    · exact .inl (.inr h)
    · exact .inr h⟩

theorem times_adds {h n : Nat} {f : Nat → St → Option St} {R : Loc → Prop} {T : Nat → Loc → Prop}
    (hf : ∀ k, k < n → ∀ (s : St) (S : Loc → Prop), (∀ q, R q → S q) → B.Ok o d h s.mem S →
      ∃ s', f k s = some s' ∧ B.Ok o d h s'.mem (fun q => S q ∨ T k q))
    (s : St) (S : Loc → Prop) (hS : ∀ q, R q → S q) (k : B.Ok o d h s.mem S) :
    ∃ s', times f n s = some s' ∧ B.Ok o d h s'.mem (fun q => S q ∨ ∃ k, k < n ∧ T k q) :=
  Patch.times_inv (f := f) (fun j s => B.Ok o d h s.mem (fun q => S q ∨ ∃ k, k < j ∧ T k q))
    (k.mono fun q hq => hq.elim id fun ⟨_, h, _⟩ => absurd h (Nat.not_lt_zero _))
    fun j s hj ks => by
      obtain ⟨s', e, k'⟩ := hf j hj s _ (fun q hq => .inl (hS q hq)) ks
      refine ⟨s', e, k'.mono fun q hq => ?_⟩
      rcases hq with h | ⟨k, hk, h⟩
      · exact .inl (.inl h)
      · by_cases e : k = j
        · subst e; exact .inr h
        · exact .inl (.inr ⟨k, by omega, h⟩)

theorem Adds.loop {h : Nat} {x : Ctx} {i n : Nat} {c : Ix} {b : Code} {R : Loc → Prop} {T : Nat → Loc → Prop} (hn : c.eval x i = n)
    (hb : ∀ k, k < n → B.Adds o d h { x with up := i } k b R (T k)) :
    B.Adds o d h x i (.loop c b) R (fun q => ∃ k, k < n ∧ T k q) := by
  intro s S hS k
  simp only [Code.exec, hn]
  exact times_adds hb s S hS k

theorem Adds.each {h : Nat} {x : Ctx} {i n m : Nat} {c : Ix} {b : Code} {R : Loc → Prop} {T : Nat → Loc → Prop} (hn : c.eval x i = n)
    (hb : ∀ k, k < n → B.Adds o d h (x.count m k) i b R (T k)) :
    B.Adds o d h x i (.each m c b) R (fun q => ∃ k, k < n ∧ T k q) := by
  intro s S hS k
  simp only [Code.exec, hn]
  exact times_adds hb s S hS k

theorem Adds.weaken {h : Nat} {x : Ctx} {i : Nat} {c : Code} {R R' T T' : Loc → Prop} (hc : B.Adds o d h x i c R T)
    (hr : ∀ q, R q → R' q) (ht : ∀ q, T' q → T q) : B.Adds o d h x i c R' T' := by
  intro s S hS k
  obtain ⟨s', e, k'⟩ := hc s S (fun q hq => hS q (hr q hq)) k
  exact ⟨s', e, k'.mono fun q hq => hq.imp id (ht q)⟩

/-- The program's arguments describe the product. -/
structure Args (B : Whole) (d : Desk) (u : Product) (x : Ctx) : Prop where
  w : x.w = d.w
  rows : x.arg u.rows = B.M
  inner : x.arg u.inner = B.K
  cols : x.arg u.cols = B.N
  a : x.ptr u.a = B.a
  b : x.ptr u.b = B.b
  c : x.ptr u.c = B.c
  l : x.ptr Product.left = d.l
  r : x.ptr Product.right = d.r

theorem Args.at {u : Product} {x : Ctx} (h : B.Args d u x) (i : Nat) : B.Args d u { x with up := i } :=
  ⟨h.w, h.rows, h.inner, h.cols, h.a, h.b, h.c, h.l, h.r⟩
theorem Args.count {u : Product} {x : Ctx} (h : B.Args d u x) (c k : Nat) : B.Args d u (x.count c k) :=
  ⟨h.w, h.rows, h.inner, h.cols, h.a, h.b, h.c, h.l, h.r⟩

theorem ok_valid {h : Nat} {m : Mem Cell} {S : Loc → Prop} (k : B.Ok o d h m S) (q : Loc) : m.valid q = d.start.valid q := by
  simp only [Mem.valid, k.size]

theorem old_valid (f : B.Fresh d) {q : Loc} (h1 : q.1 ≠ d.l.1) (h2 : q.1 ≠ d.r.1) : d.start.valid q = B.m.valid q := by
  simp only [Mem.valid, (f.same q h1 h2).2]

/-! #### `b` into panels -/

def copyRow (u : Product) : Code :=
  .seq (.op (.load4 0 (u.colPred 0 0) u.b (.add (.mul .i (.arg u.cols)) (Product.colAt 0 0))))
    (.op (.store4 0 (u.colPred 0 0) Product.right (u.rightAt 0)))

theorem col_eval {u : Product} {x : Ctx} (h : B.Args d u x) (c t i : Nat) :
    (Product.colAt c t).eval x i = x.ctr c * (4 * d.w) + t * d.w := by
  simp only [Product.colAt, Product.four, Ix.eval, h.w]

theorem col_on {u : Product} {x : Ctx} (h : B.Args d u x) (c t i k : Nat) :
    (u.colPred c t).on x i k = decide (x.ctr c * (4 * d.w) + t * d.w + k < B.N) := by
  simp only [Product.colPred, Pred.on, col_eval h, Ix.eval, h.cols]

theorem lane_split {w k : Nat} (hk : k < 4 * w) : k / w < 4 ∧ k % w < w ∧ k / w * w + k % w = k := by
  have hw : 0 < w := by omega
  exact ⟨Nat.div_lt_of_lt_mul (by rw [Nat.mul_comm]; exact hk), Nat.mod_lt _ hw, split k w⟩

/-- Four vectors of row `p` of `b`, from where it is. -/
theorem read_b (g : B.Good) (f : B.Fresh d) {u : Product} {x : Ctx} (h : B.Args d u x) {n c p : Nat} (hp : p < B.K) {m : Mem Cell}
    {S : Loc → Prop} (hS : ∀ q, B.Rest d q → S q) (k : B.Ok o d n m S) :
    let l := (x.ptr u.b).up ((Ix.add (.mul .i (.arg u.cols)) (Product.colAt c 0)).eval x p)
    lanesOk m (4 * x.w) ((u.colPred c 0).on x p) l = true ∧
      ∀ j, x.ctr c * (4 * d.w) + j < B.N → lanes m ((u.colPred c 0).on x p) l j = B.valB p (x.ctr c * (4 * d.w) + j) := by
  intro l
  have at' (j : Nat) : l.up j = B.b.up (p * B.N + (x.ctr c * (4 * d.w) + j)) := by
    simp only [l, Ix.eval, col_eval h, h.cols, h.b, Patch.up_up]; congr 1; omega
  have hq (j : Nat) (hj : x.ctr c * (4 * d.w) + j < B.N) : B.Rest d (l.up j) := by
    rw [at']; exact ⟨f.b.1, f.b.2, g.nb p _ hp hj⟩
  refine ⟨Patch.lanesOk_iff fun j _ hj => ?_, fun j hj => ?_⟩
  · rw [col_on h, decide_eq_true_eq] at hj
    have hj : x.ctr c * (4 * d.w) + j < B.N := by omega
    rw [ok_valid k, old_valid f (hq j hj).1 (hq j hj).2.1, at']; exact g.vb p _ hp hj
  · have on : (u.colPred c 0).on x p j = true := by rw [col_on h, decide_eq_true_eq]; omega
    simp only [lanes, on, if_true]
    rw [k.holds _ (hS _ (hq j hj)), want_rest (hq j hj), at']; rfl

theorem copy_row (g : B.Good) (f : B.Fresh d) {u : Product} {x : Ctx} (h : B.Args d u x) {n p : Nat} (hp : p < B.K)
    (hJ : x.ctr 0 < ups B.N (4 * d.w)) :
    B.Adds o d n x p (copyRow u) (B.Rest d) (fun q => ∃ k, k < 4 * d.w ∧ x.ctr 0 * (4 * d.w) + k < B.N ∧ q = B.slotR d (x.ctr 0) p k) := by
  intro s S hS k
  obtain ⟨ok1, val⟩ := read_b (o := o) g f h (c := 0) hp hS k
  let l := (x.ptr u.b).up ((Ix.add (.mul .i (.arg u.cols)) (Product.colAt 0 0)).eval x p)
  let s1 : St := { s with z := fun y => if 0 ≤ y ∧ y < 0 + 4 then (fun k => lanes s.mem ((u.colPred 0 0).on x p) l ((y - 0) * x.w + k)) else s.z y }
  have e1 : (Op.load4 0 (u.colPred 0 0) u.b (.add (.mul .i (.arg u.cols)) (Product.colAt 0 0))).exec o x p s = some s1 := if_pos ok1
  have at' (j : Nat) : ((x.ptr Product.right).up ((u.rightAt 0).eval x p)).up j = B.slotR d (x.ctr 0) p j := by
    simp only [Product.rightAt, Product.four, Ix.eval, h.inner, h.w, h.r, Patch.up_up, slotR]
  have ok2 : lanesOk s1.mem (4 * x.w) ((u.colPred 0 0).on x p) ((x.ptr Product.right).up ((u.rightAt 0).eval x p)) = true := by
    refine Patch.lanesOk_iff fun j hj _ => ?_
    rw [at', ok_valid (show B.Ok o d n s1.mem S from k)]
    refine f.vr _ ?_
    have h1 := Patch.row_lt hJ hp
    have h2 := Patch.row_lt h1 (show j < 4 * d.w by rw [← h.w]; exact hj)
    rwa [Nat.mul_right_comm] at h2
  refine ⟨_, by simp only [copyRow, Code.exec, e1, Option.bind]; exact if_pos ok2, ?_⟩
  have wr := Ok.write (show B.Ok o d n s1.mem S from k) (W := 4 * x.w) (on := (u.colPred 0 0).on x p)
    (l := (x.ptr Product.right).up ((u.rightAt 0).eval x p)) (v := fun k => s1.z (0 + k / x.w) (k % x.w)) (fun j hj on => by
      rw [col_on h, decide_eq_true_eq] at on
      rw [at', want_right f (by rw [← h.w]; exact hj) hp]
      obtain ⟨l1, l2, l3⟩ := lane_split hj
      have : s1.z (0 + j / x.w) (j % x.w) = lanes s.mem ((u.colPred 0 0).on x p) l j := by
        simp only [s1, Nat.zero_add, Nat.zero_le, true_and, l1, if_true, Nat.sub_zero, l3]
      show _ = GTy.f32.toCell (s1.z (0 + j / x.w) (j % x.w))
      rw [this, val j (by omega)])
  exact wr.mono fun q hq => hq.imp id fun ⟨j, h1, h2, e⟩ =>
    ⟨j, by rw [h.w]; exact h1, by rw [col_on h, decide_eq_true_eq]; omega, by rw [at']; exact e⟩

/-! #### `a` into columns -/

theorem row_eval {u : Product} {x : Ctx} (h : B.Args d u x) (c i : Nat) :
    (Product.rowAt c).eval x i = x.ctr 1 * (16 * d.w) + x.ctr c * d.w := by
  simp only [Product.rowAt, Product.many, Ix.eval, h.w]

theorem row_on {u : Product} {x : Ctx} (h : B.Args d u x) (c i k : Nat) :
    (u.rowPred c).on x i k = decide (x.ctr 1 * (16 * d.w) + x.ctr c * d.w + k < B.M) := by
  simp only [Product.rowPred, Pred.on, row_eval h, Ix.eval, h.rows]

theorem rowsIn_eval {u : Product} {x : Ctx} (h : B.Args d u x) (c i : Nat) :
    (u.rowsIn c).eval x i = Nat.min (B.M - (x.ctr 1 * (16 * d.w) + x.ctr c * d.w)) d.w := by
  simp only [Product.rowsIn, Ix.eval, row_eval h, h.rows, h.w]

theorem left_at {u : Product} {x : Ctx} (h : B.Args d u x) (c : Nat) (p : Ix) (i r : Nat) :
    ((x.ptr Product.left).up ((u.leftAt c p).eval x i)).up r = B.slotL d (x.ctr c) (p.eval x i) r := by
  simp only [Product.leftAt, Ix.eval, h.inner, h.w, h.l, Patch.up_up, slotL]

theorem left_valid (f : B.Fresh d) {I p r : Nat} (hI : I < 16) (hp : p < B.K) (hr : r < d.w) :
    d.start.valid (B.slotL d I p r) = true := by
  refine f.vl _ ?_
  have h2 := Patch.row_lt (Patch.row_lt hI hp) hr
  rwa [Nat.mul_right_comm] at h2

def turnOne (u : Product) : Code :=
  .seq (.loop (u.rowsIn 2) (.op (.loadRow 0 .i ⟨.mul (.ctr 3) .vl, .arg u.inner⟩ u.a
      (.add (.mul (.add (Product.rowAt 2) .i) (.arg u.inner)) (.mul (.ctr 3) .vl)))))
    (.loop (.min (.sub (.arg u.inner) (.mul (.ctr 3) .vl)) .vl) (.op (.storeCol 0 .i (u.rowPred 2) Product.left (u.leftAt 2 (.add (.mul (.ctr 3) .vl) .i)))))

theorem turn_one (g : B.Good) (f : B.Fresh d) {u : Product} {x : Ctx} (h : B.Args d u x) (i : Nat) (hI : x.ctr 2 < 16) :
    B.Adds o d (x.ctr 1) x i (turnOne u) (B.Rest d) (fun q => ∃ c r, c < d.w ∧ r < d.w ∧ x.ctr 3 * d.w + c < B.K ∧
      x.ctr 1 * (16 * d.w) + x.ctr 2 * d.w + r < B.M ∧ q = B.slotL d (x.ctr 2) (x.ctr 3 * d.w + c) r) := by
  intro s S hS k
  let R := x.ctr 1 * (16 * d.w) + x.ctr 2 * d.w
  let Q := x.ctr 3 * d.w
  let y : Ctx := { x with up := i }
  have hy : B.Args d u y := h.at i
  obtain ⟨s1, e1, m1, z1⟩ := Patch.times_inv (n := Nat.min (B.M - R) d.w) (s := s)
    (f := (Code.op (.loadRow 0 .i ⟨.mul (.ctr 3) .vl, .arg u.inner⟩ u.a
      (.add (.mul (.add (Product.rowAt 2) .i) (.arg u.inner)) (.mul (.ctr 3) .vl)))).exec o y)
    (fun n s' => s'.mem = s.mem ∧ ∀ r c, r < n → c < d.w → Q + c < B.K → s'.za 0 r c = B.valA (R + r) (Q + c))
    ⟨rfl, fun _ _ h => absurd h (Nat.not_lt_zero _)⟩ (fun n s' hn hs => by
      have hn' : n < B.M - R ∧ n < d.w := Nat.lt_min.mp hn
      let l := (y.ptr u.a).up ((Ix.add (.mul (.add (Product.rowAt 2) .i) (.arg u.inner)) (.mul (.ctr 3) .vl)).eval y n)
      have at' (c : Nat) : l.up c = B.a.up ((R + n) * B.K + (Q + c)) := by
        simp only [l, Ix.eval, row_eval hy, hy.inner, hy.a, hy.w, Patch.up_up]
        show B.a.up ((R + n) * B.K + Q + c) = _
        congr 1; omega
      have on (c : Nat) : (Pred.mk (.mul (.ctr 3) .vl) (.arg u.inner)).on y n c = decide (Q + c < B.K) := by
        simp only [Pred.on, Ix.eval, hy.inner, hy.w]; rfl
      have hq (c : Nat) (hc : Q + c < B.K) : B.Rest d (l.up c) := by
        rw [at']; exact ⟨f.a.1, f.a.2, g.na _ _ (by omega) hc⟩
      have ok : lanesOk s'.mem y.w ((Pred.mk (.mul (.ctr 3) .vl) (.arg u.inner)).on y n) l = true := by
        refine Patch.lanesOk_iff fun c _ hc => ?_
        rw [on, decide_eq_true_eq] at hc
        rw [hs.1, ok_valid k, old_valid f (hq c hc).1 (hq c hc).2.1, at']; exact g.va _ _ (by omega) hc
      refine ⟨_, if_pos ⟨show n < y.w by rw [hy.w]; exact hn'.2, ok⟩, hs.1, fun r c hr hc hK => ?_⟩
      show (if 0 = 0 ∧ r = n then lanes s'.mem _ l else s'.za 0 r) c = _
      by_cases e : r = n
      · subst e
        rw [if_pos ⟨rfl, rfl⟩]
        have hc' : (Pred.mk (.mul (.ctr 3) .vl) (.arg u.inner)).on y r c = true := by rw [on, decide_eq_true_eq]; exact hK
        simp only [lanes, hc', if_true]
        rw [hs.1, k.holds _ (hS _ (hq c hK)), want_rest (hq c hK), at']; rfl
      · rw [if_neg (by omega)]; exact hs.2 r c (by omega) hc hK)
  obtain ⟨s2, e2, _, k2⟩ := Patch.times_inv (n := Nat.min (B.K - Q) d.w) (s := s1)
    (f := (Code.op (.storeCol 0 .i (u.rowPred 2) Product.left (u.leftAt 2 (.add (.mul (.ctr 3) .vl) .i)))).exec o y)
    (fun n s' => s'.za = s1.za ∧ B.Ok o d (x.ctr 1) s'.mem (fun q => S q ∨ ∃ c r, c < n ∧ r < d.w ∧ Q + c < B.K ∧ R + r < B.M ∧
      q = B.slotL d (x.ctr 2) (Q + c) r))
    ⟨rfl, by rw [m1]; exact k.mono fun q hq => hq.elim id fun ⟨_, _, h, _⟩ => absurd h (Nat.not_lt_zero _)⟩ (fun n s' hn hs => by
      have hn' : n < B.K - Q ∧ n < d.w := Nat.lt_min.mp hn
      have at' (r : Nat) : ((y.ptr Product.left).up ((u.leftAt 2 (.add (.mul (.ctr 3) .vl) .i)).eval y n)).up r = B.slotL d (x.ctr 2) (Q + n) r := by
        rw [left_at hy]; simp only [Ix.eval, hy.w]; rfl
      have ok : lanesOk s'.mem y.w ((u.rowPred 2).on y n) ((y.ptr Product.left).up ((u.leftAt 2 (.add (.mul (.ctr 3) .vl) .i)).eval y n)) = true := by
        refine Patch.lanesOk_iff fun r hr _ => ?_
        rw [ok_valid hs.2, at']; exact left_valid f hI (by omega) (by rw [← hy.w]; exact hr)
      refine ⟨_, if_pos ⟨show n < y.w by rw [hy.w]; exact hn'.2, ok⟩, hs.1, ?_⟩
      have wr := hs.2.write (W := y.w) (on := (u.rowPred 2).on y n)
        (l := (y.ptr Product.left).up ((u.leftAt 2 (.add (.mul (.ctr 3) .vl) .i)).eval y n)) (v := fun r => s'.za 0 r n) (fun r hr on => by
          rw [row_on hy, decide_eq_true_eq] at on
          have on : R + r < B.M := on
          have hr : r < d.w := by rw [← hy.w]; exact hr
          rw [at', want_left hr (by omega)]
          show _ = GTy.f32.toCell (s'.za 0 r n)
          rw [hs.1, z1 r n (Nat.lt_min.mpr ⟨by omega, hr⟩) hn'.2 (by omega)])
      refine wr.mono fun q hq => ?_
      rcases hq with h | ⟨c, r, h1, h2, h3, h4, e⟩
      · exact .inl (.inl h)
      · by_cases e' : c = n
        · subst e'
          exact .inr ⟨r, by rw [hy.w]; exact h2, by rw [row_on hy, decide_eq_true_eq]; exact h4, by rw [at']; exact e⟩
        · exact .inl (.inr ⟨c, r, by omega, h2, h3, h4, e⟩))
  refine ⟨s2, ?_, k2.mono fun q hq => hq.imp id fun ⟨c, r, h1, h2, h3, h4, e⟩ => ⟨c, r, Nat.lt_min.mpr ⟨by omega, h1⟩, h2, h3, h4, e⟩⟩
  have f1 : (Code.loop (u.rowsIn 2) (.op (.loadRow 0 .i ⟨.mul (.ctr 3) .vl, .arg u.inner⟩ u.a
      (.add (.mul (.add (Product.rowAt 2) .i) (.arg u.inner)) (.mul (.ctr 3) .vl))))).exec o x i s = some s1 := by
    rw [Code.exec, rowsIn_eval h]; exact e1
  have f2 : (Code.loop (.min (.sub (.arg u.inner) (.mul (.ctr 3) .vl)) .vl) (.op (.storeCol 0 .i (u.rowPred 2) Product.left
      (u.leftAt 2 (.add (.mul (.ctr 3) .vl) .i))))).exec o x i s1 = some s2 := by
    have n2 : (Ix.min (.sub (.arg u.inner) (.mul (.ctr 3) .vl)) .vl).eval x i = Nat.min (B.K - x.ctr 3 * d.w) d.w := by
      simp only [Ix.eval, h.inner, h.w]
    rw [Code.exec, n2]; exact e2
  rw [turnOne, Code.exec, f1]
  exact f2

/-! #### One block of `c` -/

/-- The tiles hold the block's sums after `p` steps. -/
def Sums (B : Whole) (o : FOps) (d : Desk) (x : Ctx) (p : Nat) (za : Nat → Nat → Nat → BitVec 32) : Prop :=
  ∀ t r c, t < 4 → r < d.w → c < d.w → x.ctr 1 * (16 * d.w) + x.ctr 5 * d.w + r < B.M → x.ctr 4 * (4 * d.w) + t * d.w + c < B.N →
    za t r c = B.acc o (x.ctr 1 * (16 * d.w) + x.ctr 5 * d.w + r) (x.ctr 4 * (4 * d.w) + t * d.w + c) p

/-- What a block of `c` needs to be right already. -/
def Needs (B : Whole) (d : Desk) (x : Ctx) (copied : Bool) (q : Loc) : Prop :=
  B.Rest d q ∨ (∃ p r, p < B.K ∧ r < d.w ∧ x.ctr 1 * (16 * d.w) + x.ctr 5 * d.w + r < B.M ∧ q = B.slotL d (x.ctr 5) p r) ∨
    (copied = true ∧ ∃ p k, p < B.K ∧ k < 4 * d.w ∧ x.ctr 4 * (4 * d.w) + k < B.N ∧ q = B.slotR d (x.ctr 4) p k)

theorem read_row (g : B.Good) (f : B.Fresh d) {u : Product} {x : Ctx} (h : B.Args d u x) {p : Nat} (hp : p < B.K)
    (hJ : x.ctr 4 < ups B.N (4 * d.w)) (copied : Bool) {s : St} {S : Loc → Prop}
    (hS : ∀ q, B.Needs d x copied q → S q) (k : B.Ok o d (x.ctr 1) s.mem S) :
    ∃ v : Nat → BitVec 32, (∀ j, j < 4 * d.w → x.ctr 4 * (4 * d.w) + j < B.N → v j = B.valB p (x.ctr 4 * (4 * d.w) + j)) ∧
      (if copied then Op.load4 0 (u.colPred 4 0) Product.right (u.rightAt 4)
        else Op.load4 0 (u.colPred 4 0) u.b (.add (.mul .i (.arg u.cols)) (Product.colAt 4 0))).exec o x p s =
        some { s with z := fun y => if 0 ≤ y ∧ y < 0 + 4 then (fun c => v ((y - 0) * x.w + c)) else s.z y } := by
  cases copied with
  | false =>
    obtain ⟨ok, val⟩ := read_b (o := o) g f h (c := 4) hp (fun q hq => hS q (.inl hq)) k
    exact ⟨_, fun j _ hj => val j hj, if_pos ok⟩
  | true =>
    have at' (j : Nat) : ((x.ptr Product.right).up ((u.rightAt 4).eval x p)).up j = B.slotR d (x.ctr 4) p j := by
      simp only [Product.rightAt, Product.four, Ix.eval, h.inner, h.w, h.r, Patch.up_up, slotR]
    have ok : lanesOk s.mem (4 * x.w) ((u.colPred 4 0).on x p) ((x.ptr Product.right).up ((u.rightAt 4).eval x p)) = true := by
      refine Patch.lanesOk_iff fun j hj _ => ?_
      rw [at', ok_valid k]
      refine f.vr _ ?_
      have h2 := Patch.row_lt (Patch.row_lt hJ hp) (show j < 4 * d.w by rw [← h.w]; exact hj)
      rwa [Nat.mul_right_comm] at h2
    refine ⟨lanes s.mem ((u.colPred 4 0).on x p) ((x.ptr Product.right).up ((u.rightAt 4).eval x p)), fun j hj hN => ?_, if_pos ok⟩
    have on : (u.colPred 4 0).on x p j = true := by rw [col_on h, decide_eq_true_eq]; omega
    simp only [lanes, on, if_true]
    rw [at', k.holds _ (hS _ (.inr (.inr ⟨rfl, p, j, hp, hj, hN, rfl⟩))), want_right f hj hp]
    exact Patch.cell_float _

theorem add_step (g : B.Good) (f : B.Fresh d) {u : Product} {x : Ctx} (h : B.Args d u x) {p : Nat} (hp : p < B.K) (hI : x.ctr 5 < 16)
    (hJ : x.ctr 4 < ups B.N (4 * d.w)) (copied : Bool) {s : St} {S : Loc → Prop}
    (hS : ∀ q, B.Needs d x copied q → S q) (k : B.Ok o d (x.ctr 1) s.mem S) (hz : B.Sums o d x p s.za) :
    ∃ s', (u.addStep copied).exec o x p s = some s' ∧ s'.mem = s.mem ∧ B.Sums o d x (p + 1) s'.za := by
  have at' (r : Nat) : ((x.ptr Product.left).up ((u.leftAt 5 .i).eval x p)).up r = B.slotL d (x.ctr 5) p r := left_at h 5 .i p r
  have ok1 : lanesOk s.mem x.w ((u.rowPred 5).on x p) ((x.ptr Product.left).up ((u.leftAt 5 .i).eval x p)) = true := by
    refine Patch.lanesOk_iff fun r hr _ => ?_
    rw [at', ok_valid k]; exact left_valid f hI hp (by rw [← h.w]; exact hr)
  let va := lanes s.mem ((u.rowPred 5).on x p) ((x.ptr Product.left).up ((u.leftAt 5 .i).eval x p))
  let s1 : St := { s with z := fun y => if y = 4 then va else s.z y }
  have e1 : (Op.load 4 (u.rowPred 5) Product.left (u.leftAt 5 .i)).exec o x p s = some s1 := if_pos ok1
  obtain ⟨vb, hb, e2⟩ := read_row (o := o) g f h hp hJ copied (s := s1) hS k
  let z : Nat → Nat → BitVec 32 := fun y => if 0 ≤ y ∧ y < 0 + 4 then (fun c => vb ((y - 0) * x.w + c)) else s1.z y
  let add (t : Nat) (za : Nat → Nat → Nat → BitVec 32) : Nat → Nat → Nat → BitVec 32 := fun t' r c =>
    if t' = t ∧ (u.rowPred 5).on x p r = true ∧ (u.colPred 4 t).on x p c = true then o.fma (z 4 r) (z t c) (za t' r c) else za t' r c
  have e : (u.addStep copied).exec o x p s = some ⟨z, add 3 (add 2 (add 1 (add 0 s.za))), s.mem⟩ := by
    simp only [Product.addStep, Product.each4, Code.exec, e1, Option.bind, e2]
    rfl
  refine ⟨_, e, rfl, fun t r c ht hr hc hM hN => ?_⟩
  have pr : (u.rowPred 5).on x p r = true := by rw [row_on h, decide_eq_true_eq]; exact hM
  have pc : (u.colPred 4 t).on x p c = true := by rw [col_on h, decide_eq_true_eq]; exact hN
  have ea : z 4 r = B.valA (x.ctr 1 * (16 * d.w) + x.ctr 5 * d.w + r) p := by
    show va r = _
    simp only [va, lanes, pr, if_true]
    rw [at', k.holds _ (hS _ (.inr (.inl ⟨p, r, hp, hr, hM, rfl⟩))), want_left hr hp]
    exact Patch.cell_float _
  have hw := h.w
  have eb : z t c = B.valB p (x.ctr 4 * (4 * d.w) + t * d.w + c) := by
    simp only [z, Nat.zero_le, true_and, Nat.zero_add, ht, if_true, Nat.sub_zero, hw]
    rw [hb _ (by have := Nat.mul_le_mul_right d.w (show t ≤ 3 by omega); omega) (by omega), Nat.add_assoc]
  have old := hz t r c ht hr hc hM hN
  simp only [acc, ← ea, ← eb, ← old]
  have : t = 0 ∨ t = 1 ∨ t = 2 ∨ t = 3 := by omega
  rcases this with rfl | rfl | rfl | rfl <;> simp [add, pr, pc]

/-- One of the four parts of a finished row goes to `c`. -/
theorem store_part (g : B.Good) (f : B.Fresh d) {u : Product} {x : Ctx} (h : B.Args d u x) {r t : Nat} (ht : t < 4) (hr : r < d.w)
    (hM : x.ctr 1 * (16 * d.w) + x.ctr 5 * d.w + r < B.M) {s : St} {S : Loc → Prop}
    (k : B.Ok o d (x.ctr 1) s.mem S) (hz : B.Sums o d x B.K s.za) :
    ∃ m, (Op.storeRow t .i (u.colPred 4 t) u.c (.add (.mul (.add (Product.rowAt 5) .i) (.arg u.cols)) (Product.colAt 4 t))).exec o x r s =
        some { s with mem := m } ∧
      B.Ok o d (x.ctr 1) m (fun q => S q ∨ ∃ c, c < d.w ∧ x.ctr 4 * (4 * d.w) + t * d.w + c < B.N ∧
        q = B.atC (x.ctr 1 * (16 * d.w) + x.ctr 5 * d.w + r) (x.ctr 4 * (4 * d.w) + t * d.w + c)) := by
  let l := (x.ptr u.c).up ((Ix.add (.mul (.add (Product.rowAt 5) .i) (.arg u.cols)) (Product.colAt 4 t)).eval x r)
  have at' (c : Nat) : l.up c = B.atC (x.ctr 1 * (16 * d.w) + x.ctr 5 * d.w + r) (x.ctr 4 * (4 * d.w) + t * d.w + c) := by
    simp only [l, Ix.eval, row_eval h, col_eval h, h.cols, h.c, Patch.up_up, atC]; congr 1; omega
  have ok : lanesOk s.mem x.w ((u.colPred 4 t).on x r) l = true := by
    refine Patch.lanesOk_iff fun c _ hc => ?_
    rw [col_on h, decide_eq_true_eq] at hc
    rw [ok_valid k, at', old_valid f (by exact f.c.1) (by exact f.c.2)]; exact g.vc _ _ hM hc
  refine ⟨_, if_pos ⟨show r < x.w by rw [h.w]; exact hr, ok⟩, ?_⟩
  have wr := k.write (W := x.w) (on := (u.colPred 4 t).on x r) (l := l) (v := s.za t r) (fun c hc on => by
    rw [col_on h, decide_eq_true_eq] at on
    rw [at', want_c f hM on, hz t r c ht hr (by rw [← h.w]; exact hc) hM on])
  exact wr.mono fun q hq => hq.imp id fun ⟨c, h1, h2, e⟩ =>
    ⟨c, by rw [h.w]; exact h1, by rw [col_on h, decide_eq_true_eq]; exact h2, by rw [at']; exact e⟩

theorem block_adds (g : B.Good) (f : B.Fresh d) {u : Product} {x : Ctx} (h : B.Args d u x) (i : Nat) (hI : x.ctr 5 < 16)
    (hJ : x.ctr 4 < ups B.N (4 * d.w)) (copied : Bool) :
    B.Adds o d (x.ctr 1) x i (u.block copied) (B.Needs d x copied) (fun q => ∃ r j, r < d.w ∧ j < 4 * d.w ∧
      x.ctr 1 * (16 * d.w) + x.ctr 5 * d.w + r < B.M ∧ x.ctr 4 * (4 * d.w) + j < B.N ∧
      q = B.atC (x.ctr 1 * (16 * d.w) + x.ctr 5 * d.w + r) (x.ctr 4 * (4 * d.w) + j)) := by
  intro s S hS k
  let y : Ctx := { x with up := i }
  have hy : B.Args d u y := h.at i
  obtain ⟨s1, e1, m1, z1⟩ := Patch.times_inv (n := B.K) (s := { s with za := fun _ _ _ => 0 }) (f := (u.addStep copied).exec o y)
    (fun p s' => s'.mem = s.mem ∧ B.Sums o d x p s'.za) ⟨rfl, fun _ _ _ _ _ _ _ _ => rfl⟩ (fun p s' hp hs => by
      obtain ⟨s2, e, m, z⟩ := add_step (o := o) g f hy hp hI hJ copied (s := s') (S := S) hS (by rw [hs.1]; exact k) hs.2
      exact ⟨s2, e, m.trans hs.1, z⟩)
  obtain ⟨s2, e2, _, k2⟩ := Patch.times_inv (n := Nat.min (B.M - (x.ctr 1 * (16 * d.w) + x.ctr 5 * d.w)) d.w) (s := s1)
    (f := (Product.each4 fun t => .op (.storeRow t .i (u.colPred 4 t) u.c (.add (.mul (.add (Product.rowAt 5) .i) (.arg u.cols)) (Product.colAt 4 t)))).exec o y)
    (fun n s' => s'.za = s1.za ∧ B.Ok o d (x.ctr 1) s'.mem (fun q => S q ∨ ∃ r j, r < n ∧ j < 4 * d.w ∧
      x.ctr 1 * (16 * d.w) + x.ctr 5 * d.w + r < B.M ∧ x.ctr 4 * (4 * d.w) + j < B.N ∧
      q = B.atC (x.ctr 1 * (16 * d.w) + x.ctr 5 * d.w + r) (x.ctr 4 * (4 * d.w) + j)))
    ⟨rfl, by rw [m1]; exact k.mono fun q hq => hq.elim id fun ⟨_, _, h, _⟩ => absurd h (Nat.not_lt_zero _)⟩ (fun n s' hn hs => by
      have hn' : n < B.M - (x.ctr 1 * (16 * d.w) + x.ctr 5 * d.w) ∧ n < d.w := Nat.lt_min.mp hn
      have hM : x.ctr 1 * (16 * d.w) + x.ctr 5 * d.w + n < B.M := by omega
      have zz : B.Sums o d x B.K s'.za := by rw [hs.1]; exact z1
      obtain ⟨a0, e0, k0⟩ := store_part (o := o) g f hy (t := 0) (by omega) hn'.2 hM (s := s') hs.2 zz
      obtain ⟨a1, e1, k1⟩ := store_part (o := o) g f hy (t := 1) (by omega) hn'.2 hM (s := { s' with mem := a0 }) k0 zz
      obtain ⟨a2, e2, k2⟩ := store_part (o := o) g f hy (t := 2) (by omega) hn'.2 hM (s := { s' with mem := a1 }) k1 zz
      obtain ⟨a3, e3, k3⟩ := store_part (o := o) g f hy (t := 3) (by omega) hn'.2 hM (s := { s' with mem := a2 }) k2 zz
      refine ⟨{ s' with mem := a3 }, ?_, hs.1, k3.mono fun q hq => ?_⟩
      · simp only [Product.each4, Code.exec]
        rw [e0]; simp only [Option.bind]; rw [e1]; simp only; rw [e2]; simp only; exact e3
      · rcases hq with h | ⟨r, j, h1, h2, h3, h4, e⟩
        · exact .inl (.inl (.inl (.inl (.inl h))))
        · by_cases e' : r = n
          · subst e'
            obtain ⟨l1, l2, l3⟩ := lane_split h2
            have key : ∃ c, c < d.w ∧ y.ctr 4 * (4 * d.w) + j / d.w * d.w + c < B.N ∧
                q = B.atC (y.ctr 1 * (16 * d.w) + y.ctr 5 * d.w + r) (y.ctr 4 * (4 * d.w) + j / d.w * d.w + c) :=
              ⟨j % d.w, l2, by rw [Nat.add_assoc, l3]; exact h4, by rw [Nat.add_assoc _ (j / d.w * d.w), l3]; exact e⟩
            have four : ∀ t, t < 4 → t = 0 ∨ t = 1 ∨ t = 2 ∨ t = 3 := fun t _ => by omega
            rcases four _ l1 with e | e | e | e <;> rw [e] at key
            · exact .inl (.inl (.inl (.inr key)))
            · exact .inl (.inl (.inr key))
            · exact .inl (.inr key)
            · exact .inr key
          · exact .inl (.inl (.inl (.inl (.inr ⟨r, j, by omega, h2, h3, h4, e⟩)))))
  refine ⟨s2, ?_, k2.mono fun q hq => hq.imp id fun ⟨r, j, h1, h2, h3, h4, e⟩ => ⟨r, j, Nat.lt_min.mpr ⟨by omega, h1⟩, h2, h3, h4, e⟩⟩
  simp only [Product.block, Product.finish, Code.exec, Op.exec, Option.bind, Ix.eval, h.inner, rowsIn_eval h]
  rw [show times _ B.K _ = some s1 from e1]
  exact e2

/-! #### All of it -/

theorem ups_of {a n J k : Nat} (hk : k < n) (h : J * n + k < a) : J < ups a n := by
  have hn : 0 < n := by omega
  have := lt_ups hn h
  rwa [Nat.mul_comm, Nat.mul_add_div hn, Nat.div_eq_of_lt hk, Nat.add_zero] at this

/-- The copy of `b` is made. -/
def Right (B : Whole) (d : Desk) (q : Loc) : Prop :=
  ∃ J p k, p < B.K ∧ k < 4 * d.w ∧ J * (4 * d.w) + k < B.N ∧ q = B.slotR d J p k

/-- The rows of `a` for round `h` are turned. -/
def Left (B : Whole) (d : Desk) (h : Nat) (q : Loc) : Prop :=
  ∃ I p r, I < 16 ∧ p < B.K ∧ r < d.w ∧ h * (16 * d.w) + I * d.w + r < B.M ∧ q = B.slotL d I p r

theorem panels_eval {u : Product} {x : Ctx} (h : B.Args d u x) (i : Nat) :
    (Product.upTo (.arg u.cols) Product.four).eval x i = ups B.N (4 * d.w) := by
  simp only [Product.upTo, Product.four, Ix.eval, h.cols, h.w, ups]

theorem blocks_eval {u : Product} {x : Ctx} (h : B.Args d u x) (i : Nat) :
    u.blocks.eval x i = Nat.min 16 (ups (B.M - x.ctr 1 * (16 * d.w)) d.w) := by
  simp only [Product.blocks, Product.upTo, Product.many, Ix.eval, h.rows, h.w, ups]

theorem copy_adds (g : B.Good) (f : B.Fresh d) {u : Product} {x : Ctx} (h : B.Args d u x) (n i : Nat) :
    B.Adds o d n x i u.copyRight (B.Rest d) (B.Right d) := by
  have := Adds.each (o := o) (h := n) (x := x) (i := i) (m := 0) (c := Product.upTo (.arg u.cols) Product.four)
    (b := .loop (.arg u.inner) (copyRow u)) (R := B.Rest d) (panels_eval h i) (fun J hJ =>
      Adds.loop (x := x.count 0 J) (n := B.K) (c := .arg u.inner) h.inner (fun p hp => copy_row g f ((h.count 0 J).at i) hp hJ))
  refine this.weaken (fun _ hq => hq) fun q ⟨J, p, k, hp, hk, hN, e⟩ => ?_
  exact ⟨J, ups_of hk hN, p, hp, k, hk, hN, e⟩

theorem turn_adds (g : B.Good) (f : B.Fresh d) {u : Product} {x : Ctx} (h : B.Args d u x) (i : Nat) :
    B.Adds o d (x.ctr 1) x i u.turnLeft (B.Rest d) (B.Left d (x.ctr 1)) := by
  have := Adds.each (o := o) (h := x.ctr 1) (x := x) (i := i) (m := 2) (c := u.blocks)
    (b := .each 3 (Product.upTo (.arg u.inner) .vl) (turnOne u)) (R := B.Rest d) (blocks_eval h i) (fun I hI =>
      Adds.each (x := x.count 2 I) (m := 3) (n := ups B.K d.w) (by simp only [Product.upTo, Ix.eval, (h.count 2 I).inner, (h.count 2 I).w, ups])
        (fun Q _ => turn_one g f ((h.count 2 I).count 3 Q) i (Nat.lt_min.mp hI).1))
  refine this.weaken (fun _ hq => hq) fun q ⟨I, p, r, hI, hp, hr, hM, e⟩ => ?_
  have hw := f.hw
  refine ⟨I, Nat.lt_min.mpr ⟨hI, ups_of (k := r) hr (by omega)⟩, p / d.w, lt_ups hw hp, p % d.w, r, Nat.mod_lt _ hw, hr, ?_, hM, ?_⟩
  · show p / d.w * d.w + p % d.w < B.K; rw [split]; exact hp
  · show q = B.slotL d I (p / d.w * d.w + p % d.w) r; rw [split]; exact e

/-- Which rows of `c` are finished after `n` rounds. -/
def Rows (B : Whole) (d : Desk) (n : Nat) (q : Loc) : Prop := ∃ i j, i < B.M ∧ j < B.N ∧ i < n * (16 * d.w) ∧ q = B.atC i j

theorem round_adds (g : B.Good) (f : B.Fresh d) {u : Product} {x : Ctx} (h : B.Args d u x) (i : Nat) (copied : Bool) :
    B.Adds o d (x.ctr 1) x i (.each 4 (Product.upTo (.arg u.cols) Product.four) (.each 5 u.blocks (u.block copied)))
      (fun q => B.Rest d q ∨ B.Left d (x.ctr 1) q ∨ (copied = true ∧ B.Right d q))
      (fun q => ∃ i j, i < B.M ∧ j < B.N ∧ x.ctr 1 * (16 * d.w) ≤ i ∧ i < (x.ctr 1 + 1) * (16 * d.w) ∧ q = B.atC i j) := by
  have := Adds.each (o := o) (h := x.ctr 1) (x := x) (i := i) (m := 4) (c := Product.upTo (.arg u.cols) Product.four)
    (b := .each 5 u.blocks (u.block copied))
    (R := fun q => B.Rest d q ∨ B.Left d (x.ctr 1) q ∨ (copied = true ∧ B.Right d q)) (panels_eval h i) (fun J hJ =>
      Adds.each (x := x.count 4 J) (m := 5) (blocks_eval (h.count 4 J) i) (fun I hI =>
        (block_adds g f ((h.count 4 J).count 5 I) i (Nat.lt_min.mp hI).1 hJ copied).weaken (fun q hq => by
          rcases hq with h | ⟨p, r, hp, hr, hM, e⟩ | ⟨hc, p, k, hp, hk, hN, e⟩
          · exact .inl h
          · exact .inr (.inl ⟨I, p, r, (Nat.lt_min.mp hI).1, hp, hr, hM, e⟩)
          · exact .inr (.inr ⟨hc, J, p, k, hp, hk, hN, e⟩)) (fun _ hq => hq)))
  refine this.weaken (fun _ hq => hq) fun q ⟨a, j, ha, hj, h1, h2, e⟩ => ?_
  have hw := f.hw
  have h4 : 0 < 4 * d.w := by omega
  rw [Nat.succ_mul] at h2
  have sa := split (a - x.ctr 1 * (16 * d.w)) d.w
  have sj := split j (4 * d.w)
  have la := Nat.mod_lt (a - x.ctr 1 * (16 * d.w)) hw
  have big : (a - x.ctr 1 * (16 * d.w)) / d.w < 16 := (Nat.div_lt_iff_lt_mul hw).mpr (by omega)
  have more : (a - x.ctr 1 * (16 * d.w)) / d.w < ups (B.M - x.ctr 1 * (16 * d.w)) d.w := lt_ups hw (by omega)
  have ea : x.ctr 1 * (16 * d.w) + (a - x.ctr 1 * (16 * d.w)) / d.w * d.w + (a - x.ctr 1 * (16 * d.w)) % d.w = a := by
    rw [Nat.add_assoc, sa, Nat.add_sub_cancel' h1]
  refine ⟨j / (4 * d.w), lt_ups h4 hj, (a - x.ctr 1 * (16 * d.w)) / d.w, Nat.lt_min.mpr ⟨big, more⟩,
    (a - x.ctr 1 * (16 * d.w)) % d.w, j % (4 * d.w), la, Nat.mod_lt _ h4, ?_, ?_, ?_⟩
  · exact Nat.lt_of_le_of_lt (Nat.le_of_eq ea) ha
  · exact Nat.lt_of_le_of_lt (Nat.le_of_eq sj) hj
  · exact e.trans (congr (congrArg B.atC ea.symm) sj.symm)

theorem Ok.round {h h' : Nat} {m : Mem Cell} {S : Loc → Prop} (k : B.Ok o d h m S) (hS : ∀ q, S q → q.1 ≠ d.l.1) : B.Ok o d h' m S :=
  ⟨k.size, k.next, k.out, fun q hq => (k.holds q hq).trans (want_round (hS q hq))⟩

theorem main_exec (g : B.Good) (f : B.Fresh d) {u : Product} {x : Ctx} (h : B.Args d u x) (i : Nat) (copied : Bool) (s : St)
    (k : B.Ok o d 0 s.mem (fun q => B.Rest d q ∨ (copied = true ∧ B.Right d q))) :
    ∃ s' n, (u.main copied).exec o x i s = some s' ∧ B.Ok o d n s'.mem (fun q => B.Rest d q ∨ B.InC q) := by
  have hw := f.hw
  have far (q : Loc) (n : Nat) (hq : (B.Rest d q ∨ (copied = true ∧ B.Right d q)) ∨ B.Rows d n q) : q.1 ≠ d.l.1 := by
    rcases hq with (h | ⟨_, _, _, _, _, _, _, rfl⟩) | ⟨_, _, _, _, _, rfl⟩
    · exact h.1
    · exact Ne.symm f.lr
    · exact f.c.1
  obtain ⟨s', e, k'⟩ := Patch.times_inv (n := ups B.M (16 * d.w)) (s := s)
    (f := fun n => (Code.seq u.turnLeft (.each 4 (Product.upTo (.arg u.cols) Product.four) (.each 5 u.blocks (u.block copied)))).exec o (x.count 1 n) i)
    (fun n s => B.Ok o d n s.mem (fun q => (B.Rest d q ∨ (copied = true ∧ B.Right d q)) ∨ B.Rows d n q))
    (k.mono fun q hq => hq.elim id fun ⟨_, _, _, _, h, _⟩ => absurd h (by omega)) (fun n s hn ks => by
      have hx := h.count 1 n
      obtain ⟨s1, e1, k1⟩ := turn_adds (o := o) g f hx i s _ (fun q hq => .inl (.inl hq)) ks
      obtain ⟨s2, e2, k2⟩ := round_adds (o := o) g f hx i copied s1 _ (fun q hq => by
        rcases hq with h | h | h
        · exact .inl (.inl (.inl h))
        · exact .inr h
        · exact .inl (.inl (.inr h))) k1
      refine ⟨s2, by simp only [Code.exec] at e1 e2 ⊢; rw [e1]; exact e2, ?_⟩
      refine Ok.round (h := n) (k2.mono fun q hq => ?_) (fun q hq => far q (n + 1) hq)
      rcases hq with h | ⟨a, j, ha, hj, hn, e⟩
      · exact .inl (.inl (.inl h))
      · by_cases c : a < n * (16 * d.w)
        · exact .inl (.inl (.inr ⟨a, j, ha, hj, c, e⟩))
        · exact .inr ⟨a, j, ha, hj, by show n * (16 * d.w) ≤ a; omega, hn, e⟩)
  refine ⟨s', _, ?_, k'.mono fun q hq => ?_⟩
  · rw [Product.main, Code.exec, show (Product.upTo (.arg u.rows) Product.many).eval x i = ups B.M (16 * d.w) by
      simp only [Product.upTo, Product.many, Ix.eval, h.rows, h.w, ups]]
    exact e
  · refine hq.elim (fun h => .inl (.inl h)) fun ⟨a, j, ha, hj, e⟩ => .inr ⟨a, j, ha, hj, ?_, e⟩
    have h16 : 0 < 16 * d.w := by omega
    have := lt_ups h16 ha
    exact (Nat.div_lt_iff_lt_mul h16).mp this

/-- The program never leaves live memory, and finishes the product. -/
theorem code_exec (g : B.Good) (f : B.Fresh d) {u : Product} {x : Ctx} (h : B.Args d u x) (small : Nat) (s : St) (hs : s.mem = d.start) :
    ∃ s', (u.codeWith small).exec o x 0 s = some s' ∧ s'.mem.size = d.start.size ∧ s'.mem.next = d.start.next ∧ s'.mem.out = d.start.out ∧
      (∀ i j, i < B.M → j < B.N → s'.mem.get (B.atC i j) = GTy.f32.toCell (B.acc o i j B.K)) ∧
      ∀ q, B.Rest d q → s'.mem.get q = B.m.get q := by
  have k0 : B.Ok o d 0 s.mem (B.Rest d) := by
    rw [hs]
    exact ⟨rfl, rfl, rfl, fun q hq => by rw [want_rest hq]; exact (f.same q hq.1 hq.2.1).1⟩
  have fin (s' : St) (n : Nat) (k : B.Ok o d n s'.mem (fun q => B.Rest d q ∨ B.InC q)) :
      s'.mem.size = d.start.size ∧ s'.mem.next = d.start.next ∧ s'.mem.out = d.start.out ∧
      (∀ i j, i < B.M → j < B.N → s'.mem.get (B.atC i j) = GTy.f32.toCell (B.acc o i j B.K)) ∧
      ∀ q, B.Rest d q → s'.mem.get q = B.m.get q :=
    ⟨k.size, k.next, k.out, fun i j hi hj => (k.holds _ (.inr ⟨i, j, hi, hj, rfl⟩)).trans (want_c f hi hj),
      fun q hq => (k.holds q (.inl hq)).trans (want_rest hq)⟩
  rw [Product.codeWith, Code.exec]
  split
  · obtain ⟨s', n, e, k⟩ := main_exec (o := o) g f h 0 false s (k0.mono fun q hq => hq.elim id fun h => absurd h.1 (by simp))
    exact ⟨s', e, fin s' n k⟩
  · obtain ⟨s1, e1, k1⟩ := copy_adds (o := o) g f h 0 0 s _ (fun _ hq => hq) k0
    obtain ⟨s', n, e, k⟩ := main_exec (o := o) g f h 0 true s1 (k1.mono fun q hq => hq.imp id fun h => h.2)
    exact ⟨s', by rw [Code.exec, e1]; exact e, fin s' n k⟩

end Whole

/-! ### A call -/

/-- What a call passes. -/
def ProductFn.whole (k : ProductFn) (vs : List ArgV) (m : Mem Cell) : Whole :=
  let n (x : String) := (argSize k.fn.names vs x).toNat
  let env := bindEnv k.fn.names vs
  { M := n k.u.rows, K := n k.u.inner, N := n k.u.cols, a := env.ptr k.u.a, b := env.ptr k.u.b, c := env.ptr k.u.c, m }

/-- What `@noalias` on `c` promises: no element of `a` or `b` is one of `c`. -/
structure Whole.Apart (B : Whole) : Prop where
  a : ∀ i p, i < B.M → p < B.K → ¬ B.InC (B.a.up (i * B.K + p))
  b : ∀ p j, p < B.K → j < B.N → ¬ B.InC (B.b.up (p * B.N + j))

/-- What the program is started with: the call's arguments and two places for the copies. -/
def ProductFn.ctx (k : ProductFn) (vs : List ArgV) (w : Nat) (l r : Loc) : Ctx :=
  let x := k.fn.ctx vs w
  { x with ptr := fun y => if y = Product.left then l else if y = Product.right then r else x.ptr y }

/-- Memory `m'` is `m` with room for the copies at `l` and `r`, in blocks that are not in use
    in `m`. What is in them does not matter. -/
structure ProductFn.Room (k : ProductFn) (vs : List ArgV) (w : Nat) (l r : Loc) (m m' : Mem Cell) : Prop where
  newL : m.size l.1 = none
  newR : m.size r.1 = none
  lr : l.1 ≠ r.1
  same : ∀ q : Loc, q.1 ≠ l.1 → q.1 ≠ r.1 → m'.get q = m.get q ∧ m'.size q.1 = m.size q.1
  left : ∀ x, x < k.u.leftSize.eval (k.ctx vs w l r) 0 → m'.valid (l.up x) = true
  right : ∀ x, x < k.u.rightSize.eval (k.ctx vs w l r) 0 → m'.valid (r.up x) = true

/-- What the call of the source leaves: every element of `c` finished, the rest as it was. -/
theorem product_done (p : Prog) (o : FOps) (hz : o.lit 0 = 0) (k : ProductFn) (f : String) (hl : p.lookup f = some (.fn k.fn))
    (vs : List ArgV) (m : Mem Cell) (hf : (bindEnv k.fn.names vs).Fits k.fn.bounds m) (ha : (k.whole vs m).Apart) :
    (k.whole vs m).Good ∧
      (m.size (k.whole vs m).a.1 ≠ none ∧ m.size (k.whole vs m).b.1 ≠ none ∧ m.size (k.whole vs m).c.1 ≠ none) ∧
      ∃ m', (∃ N, ∀ n, N ≤ n → p.call o n f vs m = some (.ok (none, m'))) ∧
        (∀ i j, i < (k.whole vs m).M → j < (k.whole vs m).N →
          m'.get ((k.whole vs m).atC i j) = GTy.f32.toCell ((k.whole vs m).acc o i j (k.whole vs m).K)) ∧
        ∀ q, ¬ (k.whole vs m).InC q → m'.get q = m.get q := by
  have side := k.side
  simp only [Product.sideOk, Bool.and_eq_true, List.isEmpty_iff, Option.isNone_iff_eq_none, decide_eq_true_eq,
    bne_iff_ne, List.all_eq_true] at side
  obtain ⟨⟨hh, hgv⟩, ⟨⟨⟨⟨⟨⟨⟨⟨⟨⟨⟨⟨⟨⟨hb, hr⟩, ma⟩, mb⟩, mc⟩, fa⟩, fb⟩, fc⟩, _⟩, nij⟩, nip⟩, njp⟩, nx⟩, ns⟩, nl⟩⟩ := side
  obtain ⟨sa, a1, a2, a3, a4⟩ := hf _ _ ma
  obtain ⟨sb, b1, b2, b3, b4⟩ := hf _ _ mb
  obtain ⟨sc, c1, c2, c3, c4⟩ := hf _ _ mc
  have ea := product_size fa a4
  have eb := product_size fb b4
  have ec := product_size fc c4
  have env : (k.whole vs m).Env k.u (bindEnv k.fn.names vs) := ⟨rfl, rfl, rfl, ea, eb, ec, ea ▸ a4, eb ▸ b4, ec ▸ c4⟩
  have good : (k.whole vs m).Good :=
    { va := fun i p hi hp => inside a1 a2 a3 (by rw [ea]; exact Patch.row_lt hi hp)
      vb := fun p j hp hj => inside b1 b2 b3 (by rw [eb]; exact Patch.row_lt hp hj)
      vc := fun i j hi hj => inside c1 c2 c3 (by rw [ec]; exact Patch.row_lt hi hj)
      na := ha.a, nb := ha.b }
  have names : Whole.Names k.u := ⟨nij, nip, njp, fun y hy => ⟨(nx y hy).1.1, (nx y hy).1.2, (nx y hy).2⟩, ns⟩
  have vars : (k.whole vs m).Vars k.u (bindEnv k.fn.names vs)
      { vars := bindVars k.fn.names vs, mem := m, env := bindEnv k.fn.names vs, gone := boundIn k.fn.body.binds } := by
    refine ⟨still_start (by rw [k.shape]; rfl) _ _ _, ?_, ?_, ?_⟩ <;> exact congrArg BitVec.toNat (bindVars_u64 _ _ _)
  have run (call : CallSem) (n : Nat) (h1 : (k.whole vs m).M < n) (h2 : (k.whole vs m).K < n) (h3 : (k.whole vs m).N < n) :=
    Whole.body_eval (o := o) good hz names env (call := call) h1 h2 h3 vars rfl
  let big := (k.whole vs m).M + (k.whole vs m).K + (k.whole vs m).N + 2
  obtain ⟨f0, _, d0⟩ := run (Prog.call o p big) (big + 1) (by omega) (by omega) (by omega)
  -- the loops' memory does not depend on how long they may run
  have one {m1 m2 : Mem Cell} (h1 : (k.whole vs m).Done o (fun _ _ => True) m1) (h2 : (k.whole vs m).Done o (fun _ _ => True) m2) : m1 = m2 := by
    refine Mem.ext' (fun q => ?_) (h1.size.trans h2.size.symm) (h1.next.trans h2.next.symm) (h1.out.trans h2.out.symm)
    by_cases e : (k.whole vs m).InC q
    · obtain ⟨i, j, hi, hj, rfl⟩ := e
      rw [h1.fin i j hi hj trivial, h2.fin i j hi hj trivial]
    · rw [h1.rest q e, h2.rest q e]
  refine ⟨good, ⟨fun e => absurd ((Eq.symm a1).trans e) (by simp),
    fun e => absurd ((Eq.symm b1).trans e) (by simp),
    fun e => absurd ((Eq.symm c1).trans e) (by simp)⟩,
    f0.mem, ⟨big, fun n hn => ?_⟩, fun i j hi hj => d0.fin i j hi hj trivial, d0.rest⟩
  obtain ⟨n, rfl⟩ : ∃ n', n = n' + 1 := ⟨n - 1, by omega⟩
  obtain ⟨f', e, d'⟩ := run (Prog.call o p n) (n + 1) (by omega) (by omega) (by omega)
  exact call_plain hl hb hr hgv hh k.shape e (one d' d0)

/-- **The matrix unit multiplies as the textbook does.** For a caller that keeps its `@bounds`
    and `@noalias` promises, and matrices of any size, the call of the source returns, and the
    program for the matrix unit, on vectors of any length `w` and with any limit `small`, whatever its registers and the
    room for its copies held before, touches only live memory and leaves everywhere but in the
    copies exactly what the source leaves. All that is asked of `float` arithmetic is that the
    bits of `0.0f` are zeros. -/
theorem product_correct (p : Prog) (o : FOps) (hz : o.lit 0 = 0) (k : ProductFn) (f : String) (hl : p.lookup f = some (.fn k.fn))
    (vs : List ArgV) (m : Mem Cell) (hf : (bindEnv k.fn.names vs).Fits k.fn.bounds m) (ha : (k.whole vs m).Apart) :
    ∃ m', (∃ N, ∀ n, N ≤ n → p.call o n f vs m = some (.ok (none, m'))) ∧
      ∀ (small w : Nat) (l r : Loc) (s : St), 0 < w → k.Room vs w l r m s.mem →
        ∃ s', (k.u.codeWith small).exec o (k.ctx vs w l r) 0 s = some s' ∧ s'.mem.size = s.mem.size ∧ s'.mem.next = s.mem.next ∧
          s'.mem.out = s.mem.out ∧ ∀ q : Loc, q.1 ≠ l.1 → q.1 ≠ r.1 → s'.mem.get q = m'.get q := by
  obtain ⟨good, live, m', run, fin, rest⟩ := product_done p o hz k f hl vs m hf ha
  have side := k.side
  simp only [Product.sideOk, Bool.and_eq_true, List.all_eq_true, bne_iff_ne] at side
  have nl := side.2.2
  refine ⟨m', run, fun small w l r s hw room => ?_⟩
  let d : Desk := ⟨w, l, r, s.mem⟩
  have apart {b : Nat} (h : m.size b ≠ none) : b ≠ l.1 ∧ b ≠ r.1 := ⟨fun e => h (e ▸ room.newL), fun e => h (e ▸ room.newR)⟩
  have fresh : (k.whole vs m).Fresh d := ⟨hw, room.lr, room.same, apart live.1, apart live.2.1, apart live.2.2, room.left, room.right⟩
  have named (y : String) (hy : y ∈ [k.u.a, k.u.b, k.u.c]) : (k.ctx vs w l r).ptr y = (bindEnv k.fn.names vs).ptr y := by
    have := nl y hy
    simp only [ProductFn.ctx, this.1, this.2, if_false]; rfl
  have pl : (k.ctx vs w l r).ptr Product.left = l := by simp [ProductFn.ctx]
  have pr : (k.ctx vs w l r).ptr Product.right = r := by simp [ProductFn.ctx, Product.left, Product.right]
  have args : (k.whole vs m).Args d k.u (k.ctx vs w l r) :=
    ⟨rfl, rfl, rfl, rfl, named k.u.a (by simp), named k.u.b (by simp), named k.u.c (by simp), pl, pr⟩
  obtain ⟨s', e, h1, h2, h3, h4, h5⟩ := Whole.code_exec (o := o) good fresh args small s rfl
  refine ⟨s', e, h1, h2, h3, fun q hq1 hq2 => ?_⟩
  by_cases c : (k.whole vs m).InC q
  · obtain ⟨i, j, hi, hj, rfl⟩ := c
    rw [h4 i j hi hj, fin i j hi hj]
  · exact (h5 q ⟨hq1, hq2, c⟩).trans (rest q c).symm

end Wyve
