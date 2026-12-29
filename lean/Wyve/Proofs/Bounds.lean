import Wyve.Verify
import Wyve.Proofs.Effect
/-
  A verified kernel touches only live memory, for any lengths and contents,
  provided the caller passes buffers as long as `@bounds` says.
-/
namespace Wyve
variable {F : Type}

/-- What the caller promises by `@bounds(x: n)`. -/
def Fits (env : Env F) (ls : Lengths) (m : Mem F) : Prop :=
  ∀ x n, ls.lookup x = some n → ∃ s, m.size (env.ptr x).1 = some s ∧
    0 ≤ (env.ptr x).2 ∧ (env.ptr x).2 + env.size n ≤ s

theorem foldlM_some {α β} (P : β → Prop) (f : β → α → Option β) (g : β → α → β) (xs : List α)
    (h : ∀ x ∈ xs, ∀ b, P b → f b x = some (g b x) ∧ P (g b x)) (b : β) (hb : P b) :
    xs.foldlM f b = some (xs.foldl g b) ∧ P (xs.foldl g b) := by
  induction xs generalizing b with
  | nil => exact ⟨rfl, hb⟩
  | cons x xs ih =>
    have hx := h x (by simp) b hb
    rw [List.foldlM_cons, hx.1]
    exact ih (fun y hy => h y (by simp [hy])) _ hx.2

theorem mem_iters {lo hi : Nat} {i : Int} (h : i ∈ iters lo hi) : (lo : Int) ≤ i ∧ i < hi := by
  simp only [iters, List.mem_map, List.mem_range'_1] at h
  obtain ⟨n, hn, rfl⟩ := h
  simp only [Int.ofNat_eq_natCast]
  omega

/-- An accepted subscript lies in `[0, n)` for the declared length `n`. -/
theorem accessOk_range (env : Env F) (ls : Lengths) (strict : Bool) (lo : Nat) (hi : Bound)
    (t : String × Idx) (h : accessOk ls strict lo hi t = true) (n : String)
    (hl : ls.lookup t.1 = some n) (i : Int) (hi' : i ∈ iters lo (hi.eval env)) :
    0 ≤ t.2.at i ∧ t.2.at i < env.size n := by
  have hm := mem_iters hi'
  unfold accessOk at h
  rw [hl] at h
  cases hi with
  | lit _ => exact absurd h (by simp)
  | param n' s =>
    simp only [Bool.and_eq_true, beq_iff_eq, decide_eq_true_eq] at h
    obtain ⟨⟨⟨hiv, rfl⟩, h0⟩, hs⟩ := h
    simp only [Idx.at, hiv, if_true]
    simp only [Bound.eval] at hm
    omega

theorem accessOk_valid (env : Env F) (ls : Lengths) (strict : Bool) (m : Mem F)
    (hf : Fits env ls m) (lo : Nat) (hi : Bound) (t : String × Idx)
    (h : accessOk ls strict lo hi t = true) (i : Int) (hi' : i ∈ iters lo (hi.eval env)) :
    mayAccess env ls strict m t.1 (t.2.at i) = true := by
  cases hl : ls.lookup t.1 with
  | none => simpa only [mayAccess, accessOk, hl] using h
  | some n =>
    obtain ⟨s, h1, h2, h3⟩ := hf _ _ hl
    have := accessOk_range env ls strict lo hi t h n hl i hi'
    simp only [mayAccess, hl, Mem.valid, Env.loc, h1, Bool.and_eq_true, decide_eq_true_eq]
    omega

theorem runSafe_eq (ls : Lengths) (strict : Bool) (body : List Stmt)
    (hb : ∀ s ∈ body, s.boundsOk ls strict = true) (o : Ops F) (env : Env F) (m : Mem F)
    (hf : Fits env ls m) :
    runSafe o env ls strict body m = some (run o env body m) := by
  refine (foldlM_some (Fits env ls) _ _ _ ?_ m hf).1
  intro s hs m hm
  have hs := hb s hs
  cases s with
  | assign a =>
    simp only [Stmt.boundsOk, List.all_eq_true, Bool.and_eq_true] at hs
    refine ⟨?_, hm⟩
    simp only [Stmt.runSafe, Assign.runSafe, Stmt.run]
    rw [if_pos]
    rw [List.all_eq_true]
    intro t ht
    have := hs t ht
    simp only [mayAccess, Option.isNone_iff_eq_none.mp this.1, this.2]
  | loop iv lo hi b ln =>
    simp only [Stmt.boundsOk, List.all_eq_true] at hs
    refine foldlM_some (Fits env ls) _ _ _ ?_ m hm
    intro i hi' m hm
    refine foldlM_some (Fits env ls) _ _ _ ?_ m hm
    intro a ha m hm
    refine ⟨?_, hm⟩
    simp only [Assign.runSafe]
    rw [if_pos]
    rw [List.all_eq_true]
    exact fun t ht => accessOk_valid env _ _ m hm lo hi t (hs a ha t ht) i hi'

/-- The run that would stop at the first access outside live memory never stops. -/
theorem bounds_safe (k : Verified) (o : Ops F) (env : Env F) (m : Mem F)
    (hf : Fits env k.1.bounds m) :
    runSafe o env k.1.bounds k.1.airborne k.1.body m = some (run o env k.1.body m) := by
  have hk := k.2
  simp only [verify, Bool.and_eq_true, List.all_eq_true] at hk
  exact runSafe_eq _ _ _ hk.1.1.1.1.2 o env m hf

/-- `@profile(airborne)` leaves no array without a length. -/
theorem airborne_lengths (k : Verified) (h : k.1.airborne = true) :
    ∀ a ∈ k.1.assigns, ∀ t ∈ a.touches, (k.1.bounds.lookup t.1).isSome = true := by
  have hk := k.2
  simp only [verify, Bool.and_eq_true, List.all_eq_true, h] at hk
  have hb := hk.1.1.1.1.2
  intro a ha t ht
  simp only [Kernel.assigns, List.mem_flatMap] at ha
  obtain ⟨s, hs, ha⟩ := ha
  have hs := hb s hs
  cases s with
  | assign b =>
    simp only [Stmt.assigns, List.mem_singleton] at ha
    subst ha
    simp only [Stmt.boundsOk, List.all_eq_true, Bool.and_eq_true] at hs
    exact absurd (hs t ht).2 (by simp)
  | loop iv lo hi b ln =>
    simp only [Stmt.boundsOk, List.all_eq_true] at hs
    have := hs a ha t ht
    cases hl : k.1.bounds.lookup t.1 with
    | some _ => rfl
    | none => simp [accessOk, hl] at this

/-- If the caller keeps to `@limit`, a loop runs at most `maxIters` times. -/
theorem loop_limited (k : Kernel) (env : Env F) (lo : Nat) (hi : Bound) (c : Nat)
    (hl : ∀ n l, k.limits.lookup n = some l → env.size n ≤ l)
    (h : k.maxIters lo hi = some c) : (iters lo (hi.eval env)).length ≤ c := by
  simp only [iters, List.length_map, List.length_range']
  cases hi with
  | lit n => simp only [Kernel.maxIters, Option.some.injEq] at h; simp only [Bound.eval]; omega
  | param n s =>
    simp only [Kernel.maxIters, Option.map_eq_some_iff] at h
    obtain ⟨l, hl', rfl⟩ := h
    have := hl n l hl'
    simp only [Bound.eval]
    omega

/-- Under `@profile(airborne)` every loop has such a ceiling. -/
theorem airborne_limited (k : Verified) (h : k.1.airborne = true) :
    ∀ s ∈ k.1.body, s.limited k.1 = true := by
  have hk := k.2
  simp only [verify, Bool.and_eq_true, h, airborneOk, Bool.not_true, Bool.false_or,
    List.all_eq_true] at hk
  exact hk.1.1.1.2.2

/-- `n₁` elements at `p` and `n₂` at `q` do not meet. -/
def SliceApart (p : Loc) (n₁ : Nat) (q : Loc) (n₂ : Nat) : Prop :=
  p.1 ≠ q.1 ∨ p.2 + n₁ ≤ q.2 ∨ q.2 + n₂ ≤ p.2

/-- With every length declared, `restrict` asks no more of the caller than
    slices that do not meet: different allocations, or different parts of one. -/
theorem airborne_apart (k : Verified) (h : k.1.airborne = true) (env : Env F)
    (hs : ∀ a b n₁ n₂, a ≠ b → (k.1.isNoalias a || k.1.isNoalias b) = true →
      k.1.bounds.lookup a = some n₁ → k.1.bounds.lookup b = some n₂ →
      SliceApart (env.ptr a) (env.size n₁) (env.ptr b) (env.size n₂)) :
    k.1.Apart env (k.1.body.flatMap (Stmt.steps env)) := by
  have range : ∀ s ∈ k.1.body.flatMap (Stmt.steps env), ∀ u ∈ s.1.touches,
      ∃ n, k.1.bounds.lookup u.1 = some n ∧ 0 ≤ u.2.at s.2 ∧ u.2.at s.2 < env.size n := by
    intro s hs u hu
    obtain ⟨n, hn⟩ := Option.isSome_iff_exists.mp
      (airborne_lengths k h s.1 (steps_mem env k.1.body s hs) u hu)
    refine ⟨n, hn, ?_⟩
    obtain ⟨st, hst, hs⟩ := List.mem_flatMap.mp hs
    have hk := k.2
    simp only [verify, Bool.and_eq_true, List.all_eq_true] at hk
    have hb := hk.1.1.1.1.2 st hst
    cases st with
    | assign a =>
      simp only [Stmt.steps, List.mem_singleton] at hs
      subst hs
      simp only [Stmt.boundsOk, List.all_eq_true, Bool.and_eq_true, h] at hb
      exact absurd (hb u hu).2 (by simp)
    | loop iv lo hi b ln =>
      simp only [Stmt.steps, List.mem_flatMap, List.mem_map] at hs
      obtain ⟨i, hi', a, ha, rfl⟩ := hs
      simp only [Stmt.boundsOk, List.all_eq_true] at hb
      exact accessOk_range env _ _ lo hi u (hb a ha u hu) n hn i hi'
  intro s hs' t ht u hu hne hna e
  obtain ⟨n₁, h1, h2, h3⟩ := range s hs' (s.1.arr, s.1.idx) (by simp [Assign.touches])
  obtain ⟨n₂, g1, g2, g3⟩ := range t ht u hu
  have e1 := congrArg Prod.fst e
  have e2 := congrArg Prod.snd e
  simp only [Env.loc] at e1 e2
  rcases hs _ _ n₁ n₂ (Ne.symm hne) hna h1 g1 with h | h | h
  · exact h e1
  · simp only at h2 h3; omega
  · simp only at h2 h3; omega

end Wyve
