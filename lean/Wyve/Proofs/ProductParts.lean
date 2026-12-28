import Wyve.Proofs.ProductSme
/-
  A product by parts: some rows of `a` at a time, each with memory of its own for its copies.
  However the rows are divided, and in whatever order the parts are done, the result is that
  of the whole. A part writes only its own rows of `c` and its own copies.
-/
namespace Wyve
open Sme

namespace Whole
variable {B : Whole} {o : FOps} {Z : Nat → Prop}

/-- Rows `s` to `e` of the product, with memory as it is by then. -/
def part (B : Whole) (s e : Nat) (m : Mem Cell) : Whole :=
  { M := e - s, K := B.K, N := B.N, a := B.a.up (s * B.K), b := B.b, c := B.c.up (s * B.N), m }

/-- Memory in which the rows in `D` are finished. Outside `c` and the blocks in `Z`, which are
    for copies, nothing has changed. -/
structure Near (B : Whole) (o : FOps) (Z : Nat → Prop) (D : Nat → Prop) (m : Mem Cell) : Prop where
  size : ∀ b, ¬ Z b → m.size b = B.m.size b
  fin : ∀ i j, i < B.M → j < B.N → D i → m.get (B.atC i j) = GTy.f32.toCell (B.acc o i j B.K)
  rest : ∀ q : Loc, ¬ Z q.1 → ¬ B.InC q → m.get q = B.m.get q

/-- The copies are apart from the matrices. -/
structure Clear (B : Whole) (Z : Nat → Prop) : Prop where
  a : ¬ Z B.a.1
  b : ¬ Z B.b.1
  c : ¬ Z B.c.1

theorem part_c (s e : Nat) (m : Mem Cell) (i j : Nat) : (B.part s e m).atC i j = B.atC (s + i) j := by
  simp only [atC, part, Patch.up_up, Nat.add_mul, Nat.add_assoc]

theorem part_a (s i p : Nat) : (B.a.up (s * B.K)).up (i * B.K + p) = B.a.up ((s + i) * B.K + p) := by
  simp only [Patch.up_up, Nat.add_mul, Nat.add_assoc]

theorem part_in {s e : Nat} {m : Mem Cell} (he : e ≤ B.M) {q : Loc} (h : (B.part s e m).InC q) : B.InC q := by
  obtain ⟨i, j, hi, hj, e'⟩ := h
  have hi : i < e - s := hi
  exact ⟨s + i, j, by omega, hj, e'.trans (part_c s e m i j)⟩

theorem part_good (g : B.Good) (cl : B.Clear Z) {D : Nat → Prop} {m : Mem Cell} (n : B.Near o Z D m) {s e : Nat} (he : e ≤ B.M) :
    (B.part s e m).Good := by
  have same {q : Loc} (h : ¬ Z q.1) : m.valid q = B.m.valid q := by simp only [Mem.valid, n.size _ h]
  refine ⟨fun i p hi hp => ?_, fun p j hp hj => ?_, fun i j hi hj => ?_, fun i p hi hp h => ?_, fun p j hp hj h => ?_⟩
  · have hi : i < e - s := hi
    show m.valid ((B.a.up (s * B.K)).up (i * B.K + p)) = true
    rw [part_a, same (q := B.a.up _) cl.a]; exact g.va _ _ (by omega) hp
  · show m.valid (B.b.up (p * B.N + j)) = true
    rw [same (q := B.b.up _) cl.b]; exact g.vb _ _ hp hj
  · have hi : i < e - s := hi
    show m.valid _ = true
    rw [part_c, same (q := B.atC _ _) cl.c]; exact g.vc _ _ (by omega) hj
  · have hi : i < e - s := hi
    have h := part_in he h
    rw [show (B.part s e m).a.up (i * (B.part s e m).K + p) = B.a.up ((s + i) * B.K + p) from part_a s i p] at h
    exact g.na _ _ (by omega) hp h
  · exact g.nb p j hp hj (part_in he h)

/-- A part adds up what the whole does. -/
theorem part_acc (g : B.Good) (cl : B.Clear Z) {D : Nat → Prop} {m : Mem Cell} (n : B.Near o Z D m) {s e i j : Nat} (he : e ≤ B.M)
    (hi : i < e - s) (hj : j < B.N) : ∀ p, p ≤ B.K → (B.part s e m).acc o i j p = B.acc o (s + i) j p
  | 0, _ => rfl
  | p + 1, hp => by
    have ea : (B.part s e m).valA i p = B.valA (s + i) p := by
      show GTy.f32.ofCell (m.get ((B.a.up (s * B.K)).up (i * B.K + p))) = _
      rw [part_a, n.rest (B.a.up _) cl.a (g.na _ _ (by omega) (by omega))]; rfl
    have eb : (B.part s e m).valB p j = B.valB p j := by
      show GTy.f32.ofCell (m.get (B.b.up (p * B.N + j))) = _
      rw [n.rest (B.b.up _) cl.b (g.nb _ _ (by omega) hj)]; rfl
    simp only [acc, ea, eb, part_acc g cl n he hi hj p (by omega)]

/-- One part, on the matrix unit. -/
theorem part_exec (g : B.Good) (cl : B.Clear Z) {D : Nat → Prop} {s : St} (n : B.Near o Z D s.mem) {from' to : Nat} (he : to ≤ B.M)
    {u : Product} {x : Ctx} {w : Nat} {l r : Loc} (hl : Z l.1) (hr : Z r.1) (hw : 0 < w) (lr : l.1 ≠ r.1)
    (vl : ∀ y, y < 16 * w * B.K → s.mem.valid (l.up y) = true) (vr : ∀ y, y < ups B.N (4 * w) * (4 * w) * B.K → s.mem.valid (r.up y) = true)
    (h : (B.part from' to s.mem).Args ⟨w, l, r, s.mem⟩ u x) :
    ∃ s', u.code.exec o x 0 s = some s' ∧ s'.mem.size = s.mem.size ∧ B.Near o Z (fun i => D i ∨ (from' ≤ i ∧ i < to)) s'.mem := by
  have off {b : Nat} (hb : ¬ Z b) : b ≠ l.1 ∧ b ≠ r.1 := ⟨fun e => hb (e ▸ hl), fun e => hb (e ▸ hr)⟩
  have fresh : (B.part from' to s.mem).Fresh ⟨w, l, r, s.mem⟩ :=
    ⟨hw, lr, fun _ _ _ => ⟨rfl, rfl⟩, off cl.a, off cl.b, off cl.c, vl, vr⟩
  obtain ⟨s', e, h1, _, _, h4, h5⟩ := code_exec (o := o) (part_good g cl n he) fresh h 65536 s rfl
  have old {q : Loc} (h1 : ¬ Z q.1) (h2 : ¬ (B.part from' to s.mem).InC q) : s'.mem.get q = s.mem.get q :=
    h5 q ⟨(off h1).1, (off h1).2, h2⟩
  refine ⟨s', e, h1, fun b hb => by rw [h1]; exact n.size b hb, fun i j hi hj hd => ?_, fun q hz hq => ?_⟩
  · by_cases c : from' ≤ i ∧ i < to
    · have hi' : i - from' < to - from' := by omega
      have := h4 (i - from') j hi' hj
      rw [part_c, Nat.add_sub_cancel' c.1] at this
      rw [this]
      show GTy.f32.toCell ((B.part from' to s.mem).acc o (i - from') j B.K) = _
      rw [part_acc g cl n he hi' hj B.K (Nat.le_refl _), Nat.add_sub_cancel' c.1]
    · rw [old (q := B.atC i j) cl.c fun ⟨i', j', hi', hj', e'⟩ => c (by
        rw [part_c] at e'
        have hi' : i' < to - from' := hi'
        have := (atC_inj hj hj' e').1; omega)]
      exact n.fin i j hi hj (hd.resolve_right c)
  · rw [old hz fun h => hq (part_in he h)]; exact n.rest q hz hq

end Whole

/-! ### A call -/

/-- Some rows, and where to put the copies for them. -/
structure Share where
  (first last : Nat)
  (l r : Loc)

/-- What the program is started with for a share: fewer rows, and `a` and `c` from there on. -/
def ProductFn.share (k : ProductFn) (vs : List ArgV) (w : Nat) (q : Share) : Ctx :=
  let x := k.ctx vs w q.l q.r
  { x with
    arg := fun y => if y = k.u.rows then q.last - q.first else x.arg y
    ptr := fun y => if y = k.u.a then (x.ptr k.u.a).up (q.first * x.arg k.u.inner)
      else if y = k.u.c then (x.ptr k.u.c).up (q.first * x.arg k.u.cols) else x.ptr y }

/-- The shares one after the other. -/
def ProductFn.runs (k : ProductFn) (o : FOps) (vs : List ArgV) (w : Nat) : List Share → St → Option St
  | [], s => some s
  | q :: qs, s => (k.u.code.exec o (k.share vs w q) 0 s).bind (k.runs o vs w qs)

/-- Memory `m'` is `m` with room for every share's copies, in blocks that `m` does not use. -/
structure ProductFn.Rooms (k : ProductFn) (vs : List ArgV) (w : Nat) (qs : List Share) (m m' : Mem Cell) : Prop where
  new : ∀ q ∈ qs, m.size q.l.1 = none ∧ m.size q.r.1 = none ∧ q.l.1 ≠ q.r.1
  same : ∀ q : Loc, m.size q.1 ≠ none → m'.size q.1 = m.size q.1 ∧ m'.get q = m.get q
  left : ∀ q ∈ qs, ∀ x, x < k.u.leftSize.eval (k.ctx vs w q.l q.r) 0 → m'.valid (q.l.up x) = true
  right : ∀ q ∈ qs, ∀ x, x < k.u.rightSize.eval (k.ctx vs w q.l q.r) 0 → m'.valid (q.r.up x) = true

/-- **A product may be divided.** For a function whose names allow it and a caller that keeps
    its promises, let shares of the rows be given that leave none out, in any order. Done one
    after the other on the matrix unit, they touch only live memory and leave in every block
    that was in use what the call of the source leaves. -/
theorem product_parts (p : Prog) (o : FOps) (hz : o.lit 0 = 0) (k : ProductFn) (hd : k.u.divides = true) (f : String)
    (hl : p.lookup f = some (.fn k.fn)) (vs : List ArgV) (m : Mem Cell) (hf : (bindEnv k.fn.names vs).Fits k.fn.bounds m)
    (ha : (k.whole vs m).Apart) :
    ∃ m', (∃ N, ∀ n, N ≤ n → p.call o n f vs m = some (.ok (none, m'))) ∧
      ∀ (w : Nat) (qs : List Share) (s : St), 0 < w → k.Rooms vs w qs m s.mem → (∀ q ∈ qs, q.last ≤ (k.whole vs m).M) →
        (∀ i, i < (k.whole vs m).M → ∃ q ∈ qs, q.first ≤ i ∧ i < q.last) →
        ∃ s', k.runs o vs w qs s = some s' ∧ ∀ q : Loc, m.size q.1 ≠ none → s'.mem.get q = m'.get q := by
  obtain ⟨good, live, m', run, fin, rest⟩ := product_done p o hz k f hl vs m hf ha
  refine ⟨m', run, fun w qs s hw rooms small all => ?_⟩
  let Z : Nat → Prop := fun b => m.size b = none
  have clear : (k.whole vs m).Clear Z := ⟨live.1, live.2.1, live.2.2⟩
  simp only [Product.divides, Bool.and_eq_true, bne_iff_ne] at hd
  obtain ⟨⟨⟨⟨d1, d2⟩, d3⟩, d4⟩, d5⟩ := hd
  have key : ∀ (qs : List Share) (D : Nat → Prop) (s : St), (∀ q ∈ qs, q.last ≤ (k.whole vs m).M) →
      (∀ q ∈ qs, m.size q.l.1 = none ∧ m.size q.r.1 = none ∧ q.l.1 ≠ q.r.1) →
      (∀ q ∈ qs, ∀ x, x < k.u.leftSize.eval (k.ctx vs w q.l q.r) 0 → s.mem.valid (q.l.up x) = true) →
      (∀ q ∈ qs, ∀ x, x < k.u.rightSize.eval (k.ctx vs w q.l q.r) 0 → s.mem.valid (q.r.up x) = true) →
      (k.whole vs m).Near o Z D s.mem →
      ∃ s', k.runs o vs w qs s = some s' ∧ (k.whole vs m).Near o Z (fun i => D i ∨ ∃ q ∈ qs, q.first ≤ i ∧ i < q.last) s'.mem := by
    intro qs
    induction qs with
    | nil => exact fun D s _ _ _ _ n => ⟨s, rfl, n.size, fun i j hi hj h => n.fin i j hi hj (h.elim id fun ⟨_, h, _⟩ => absurd h (by simp)), n.rest⟩
    | cons q qs ih =>
      intro D s small new left right n
      have here : q ∈ q :: qs := by simp
      obtain ⟨nl, nr, lr⟩ := new q here
      have side := k.side
      simp only [Product.sideOk, Bool.and_eq_true, List.all_eq_true, bne_iff_ne] at side
      have nm := side.2.2
      have ea := nm k.u.a (by simp); have eb := nm k.u.b (by simp); have ec := nm k.u.c (by simp)
      have pl : (k.share vs w q).ptr Product.left = q.l := by
        simp only [ProductFn.share, if_neg (Ne.symm ea.1), if_neg (Ne.symm ec.1)]; simp [ProductFn.ctx]
      have pr : (k.share vs w q).ptr Product.right = q.r := by
        simp only [ProductFn.share, if_neg (Ne.symm ea.2), if_neg (Ne.symm ec.2)]; simp [ProductFn.ctx, Product.left, Product.right]
      have raw (y : String) (h : y ≠ Product.left ∧ y ≠ Product.right) : (k.ctx vs w q.l q.r).ptr y = (bindEnv k.fn.names vs).ptr y := by
        simp only [ProductFn.ctx, h.1, h.2, if_false]; rfl
      have args : ((k.whole vs m).part q.first q.last s.mem).Args ⟨w, q.l, q.r, s.mem⟩ k.u (k.share vs w q) := by
        refine ⟨rfl, if_pos rfl, if_neg (Ne.symm d1), if_neg (Ne.symm d2), ?_, ?_, ?_, pl, pr⟩
        · exact (if_pos rfl).trans (by rw [raw _ ea]; rfl)
        · exact (if_neg (Ne.symm d3)).trans ((if_neg d5).trans (raw _ eb))
        · exact (if_neg (Ne.symm d4)).trans ((if_pos rfl).trans (by rw [raw _ ec]; rfl))
      obtain ⟨s1, e1, z1, n1⟩ := Whole.part_exec (o := o) good clear n (small q here) (from' := q.first) (u := k.u) nl nr hw lr
        (left q here) (right q here) args
      have valid (y : Loc) : s1.mem.valid y = s.mem.valid y := by simp only [Mem.valid, z1]
      obtain ⟨s2, e2, n2⟩ := ih _ s1 (fun q' h => small q' (by simp [h])) (fun q' h => new q' (by simp [h]))
        (fun q' h y hy => by rw [valid]; exact left q' (by simp [h]) y hy)
        (fun q' h y hy => by rw [valid]; exact right q' (by simp [h]) y hy) n1
      refine ⟨s2, by simp only [ProductFn.runs, e1, Option.bind, e2], n2.size, fun i j hi hj h => n2.fin i j hi hj ?_, n2.rest⟩
      rcases h with h | ⟨q', hq, h⟩
      · exact .inl (.inl h)
      · rcases List.mem_cons.mp hq with rfl | hq
        · exact .inl (.inr h)
        · exact .inr ⟨q', hq, h⟩
  obtain ⟨s', e, n⟩ := key qs (fun _ => False) s small rooms.new rooms.left rooms.right
    ⟨fun b hb => (rooms.same (b, 0) hb).1, fun _ _ _ _ h => h.elim, fun q hq _ => (rooms.same q hq).2⟩
  refine ⟨s', e, fun q hq => ?_⟩
  by_cases c : (k.whole vs m).InC q
  · obtain ⟨i, j, hi, hj, rfl⟩ := c
    rw [n.fin i j hi hj (.inr (all i hi)), fin i j hi hj]
  · exact (n.rest q hq c).trans (rest q c).symm

end Wyve
