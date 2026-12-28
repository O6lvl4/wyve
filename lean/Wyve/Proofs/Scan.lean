import Wyve.Scan
import Wyve.Proofs.Outer
/-
  Whole vectors or one by one: the same first place.
-/
namespace Wyve
open Patch

/-! ### The stages -/

/-- `r` is the first place where `p` holds, or `n` if there is none. -/
structure First (p : Nat → Bool) (n r : Nat) : Prop where
  le : r ≤ n
  before : ∀ k, k < r → p k = false
  here : r < n → p r = true

theorem First.unique {p : Nat → Bool} {n r r' : Nat} (h : First p n r) (h' : First p n r') : r = r' := by
  rcases Nat.lt_trichotomy r r' with c | c | c
  · have a := h.here (Nat.lt_of_lt_of_le c h'.le); rw [h'.before r c] at a; exact absurd a (by simp)
  · exact c
  · have a := h'.here (Nat.lt_of_lt_of_le c h.le); rw [h.before r' c] at a; exact absurd a (by simp)

theorem firstIn_some {p : Nat → Bool} {w k r : Nat} (h : firstIn p k w = some r) :
    k ≤ r ∧ r < k + w ∧ p r = true ∧ ∀ j, k ≤ j → j < r → p j = false := by
  induction w generalizing k with
  | zero => exact absurd h (by simp [firstIn])
  | succ w ih =>
    simp only [firstIn] at h
    split at h
    · next hp => simp only [Option.some.injEq] at h; subst h; exact ⟨Nat.le_refl _, by omega, hp, fun j _ _ => by omega⟩
    · next hp =>
      obtain ⟨a, b, c, d⟩ := ih h
      refine ⟨by omega, by omega, c, fun j hj hr => ?_⟩
      by_cases e : j = k
      · subst e; simpa using hp
      · exact d j (by omega) hr

theorem firstIn_none {p : Nat → Bool} {w k : Nat} (h : firstIn p k w = none) :
    ∀ j, k ≤ j → j < k + w → p j = false := by
  induction w generalizing k with
  | zero => intro j _ _; omega
  | succ w ih =>
    simp only [firstIn] at h
    split at h
    · exact absurd h (by simp)
    · next hp =>
      intro j hj hw
      by_cases e : j = k
      · subst e; simpa using hp
      · exact ih h j (by omega) (by omega)

theorem vector_ok {ok p : Nat → Bool} {n k w : Nat} (hok : ∀ j, j < n → ok j = true) (h : k + w ≤ n) :
    vector ok p k w = some (firstIn p k w) := by
  refine if_pos ?_
  simp only [List.all_eq_true, List.mem_range]
  exact fun j hj => hok _ (by omega)

/-- What a stage may do from `k`, when nothing before `k` passes: return the answer, or
    go on from a place before which nothing passes. -/
def Sound (p : Nat → Bool) (n : Nat) (left : Nat → Prop) (r : Option (Except Nat Nat)) : Prop :=
  (∃ a, r = some (.error a) ∧ First p n a) ∨
    ∃ k, r = some (.ok k) ∧ k ≤ n ∧ (∀ j, j < k → p j = false) ∧ left k

theorem skim_sound {ok p : Nat → Bool} {n w : Nat} (hok : ∀ j, j < n → ok j = true) (hw : 0 < w) :
    ∀ g k, n - k < g → k ≤ n → (∀ j, j < k → p j = false) →
      Sound p n (fun _ => True) (Look.run ok p n (.skim w) g k) := by
  intro g
  induction g with
  | zero => intro k h; omega
  | succ g ih =>
    intro k hg hk hc
    simp only [Look.run]
    by_cases c : w ≤ n - k
    · rw [if_pos c, vector_ok hok (by omega)]
      cases e : firstIn p k w with
      | some r => exact .inr ⟨k, rfl, hk, hc, trivial⟩
      | none =>
        refine ih (k + w) (by omega) (by omega) fun j hj => ?_
        by_cases c' : j < k
        · exact hc j c'
        · exact firstIn_none e j (by omega) hj
    · rw [if_neg c]; exact .inr ⟨k, rfl, hk, hc, trivial⟩

theorem each_sound {ok p : Nat → Bool} {n w : Nat} (hok : ∀ j, j < n → ok j = true) (hw : 0 < w) :
    ∀ g k, n - k < g → k ≤ n → (∀ j, j < k → p j = false) →
      Sound p n (fun k => n - k < w) (Look.run ok p n (.each w) g k) := by
  intro g
  induction g with
  | zero => intro k h; omega
  | succ g ih =>
    intro k hg hk hc
    simp only [Look.run]
    by_cases c : w ≤ n - k
    · rw [if_pos c, vector_ok hok (by omega)]
      cases e : firstIn p k w with
      | some r =>
        obtain ⟨h1, h2, h3, h4⟩ := firstIn_some e
        refine .inl ⟨r, rfl, by omega, fun j hj => ?_, fun _ => h3⟩
        by_cases c' : j < k
        · exact hc j c'
        · exact h4 j (by omega) hj
      | none =>
        refine ih (k + w) (by omega) (by omega) fun j hj => ?_
        by_cases c' : j < k
        · exact hc j c'
        · exact firstIn_none e j (by omega) hj
    · rw [if_neg c]; exact .inr ⟨k, rfl, hk, hc, by omega⟩

theorem over_sound {ok p : Nat → Bool} {n w : Nat} (hok : ∀ j, j < n → ok j = true) (hw : 0 < w) :
    ∀ g k, n - k < g → k ≤ n → (∀ j, j < k → p j = false) →
      Sound p n (fun k => n - k ≤ w) (Look.run ok p n (.over w) g k) := by
  intro g
  induction g with
  | zero => intro k h; omega
  | succ g ih =>
    intro k hg hk hc
    simp only [Look.run]
    by_cases c : w < n - k
    · rw [if_pos c, vector_ok hok (by omega)]
      cases e : firstIn p k w with
      | some r =>
        obtain ⟨h1, h2, h3, h4⟩ := firstIn_some e
        refine .inl ⟨r, rfl, by omega, fun j hj => ?_, fun _ => h3⟩
        by_cases c' : j < k
        · exact hc j c'
        · exact h4 j (by omega) hj
      | none =>
        refine ih (k + w) (by omega) (by omega) fun j hj => ?_
        by_cases c' : j < k
        · exact hc j c'
        · exact firstIn_none e j (by omega) hj
    · rw [if_neg c]; exact .inr ⟨k, rfl, hk, hc, by omega⟩

theorem once_sound {ok p : Nat → Bool} {n w g k : Nat} (hok : ∀ j, j < n → ok j = true)
    (hk : k ≤ n) (hc : ∀ j, j < k → p j = false) :
    Sound p n (fun k' => w ≤ n - k → k' = k + w) (Look.run ok p n (.once w) (g + 1) k) := by
  simp only [Look.run]
  by_cases c : w ≤ n - k
  · rw [if_pos c, vector_ok hok (by omega)]
    cases e : firstIn p k w with
    | some r =>
      obtain ⟨h1, h2, h3, h4⟩ := firstIn_some e
      refine .inl ⟨r, rfl, by omega, fun j hj => ?_, fun _ => h3⟩
      by_cases c' : j < k
      · exact hc j c'
      · exact h4 j (by omega) hj
    | none =>
      refine .inr ⟨k + w, rfl, by omega, fun j hj => ?_, fun _ => rfl⟩
      by_cases c' : j < k
      · exact hc j c'
      · exact firstIn_none e j (by omega) hj
  · rw [if_neg c]; exact .inr ⟨k, rfl, hk, hc, fun h => absurd h c⟩

/-- The last vector may look at some again; those are known not to pass. -/
theorem last_sound {ok p : Nat → Bool} {n w g k : Nat} (hok : ∀ j, j < n → ok j = true) (hw : w ≤ n)
    (hl : n - k ≤ w) (hk : k ≤ n) (hc : ∀ j, j < k → p j = false) :
    Sound p n (fun k => k = n) (Look.run ok p n (.last w) (g + 1) k) := by
  simp only [Look.run]
  rw [vector_ok hok (by omega)]
  cases e : firstIn p (n - w) w with
  | some r =>
    obtain ⟨h1, h2, h3, h4⟩ := firstIn_some e
    refine .inl ⟨r, rfl, by omega, fun j hj => ?_, fun _ => h3⟩
    by_cases c' : j < k
    · exact hc j c'
    · exact h4 j (by omega) hj
  | none =>
    refine .inr ⟨n, rfl, Nat.le_refl _, fun j hj => ?_, rfl⟩
    by_cases c' : j < k
    · exact hc j c'
    · exact firstIn_none e j (by omega) (by omega)

theorem fours_sound {ok p : Nat → Bool} {n g : Nat} (hok : ∀ j, j < n → ok j = true) (h8 : 8 ≤ n) (h32 : n ≤ 32) :
    Sound p n (fun k => k = n) (Look.run ok p n .fours (g + 1) 0) := by
  simp only [Look.run]
  rw [vector_ok hok (by omega), vector_ok hok (by omega), vector_ok hok (by omega), vector_ok hok (by omega)]
  simp only
  cases e1 : firstIn p 0 8 with
  | some r =>
    obtain ⟨h1, h2, h3, h4⟩ := firstIn_some e1
    exact .inl ⟨r, rfl, by omega, fun j hj => h4 j (by omega) hj, fun _ => h3⟩
  | none =>
    have n1 := firstIn_none e1
    cases e2 : firstIn p (min (n - 8) 8) 8 with
    | some r =>
      obtain ⟨h1, h2, h3, h4⟩ := firstIn_some e2
      refine .inl ⟨r, rfl, by omega, fun j hj => ?_, fun _ => h3⟩
      by_cases c : j < 8
      · exact n1 j (by omega) (by omega)
      · exact h4 j (by omega) hj
    | none =>
      have n2 := firstIn_none e2
      have seen : ∀ j, j < min n 16 → p j = false := fun j hj => by
        by_cases c : j < 8
        · exact n1 j (by omega) (by omega)
        · exact n2 j (by omega) (by omega)
      cases e3 : firstIn p (n - 8 - 8) 8 with
      | some r =>
        obtain ⟨h1, h2, h3, h4⟩ := firstIn_some e3
        refine .inl ⟨r, rfl, by omega, fun j hj => ?_, fun _ => h3⟩
        by_cases c : j < min n 16
        · exact seen j c
        · exact h4 j (by omega) hj
      | none =>
        have n3 := firstIn_none e3
        cases e4 : firstIn p (n - 8) 8 with
        | some r =>
          obtain ⟨h1, h2, h3, h4⟩ := firstIn_some e4
          refine .inl ⟨r, rfl, by omega, fun j hj => ?_, fun _ => h3⟩
          by_cases c : j < min n 16
          · exact seen j c
          · by_cases c' : j < n - 8
            · exact n3 j (by omega) (by omega)
            · exact h4 j (by omega) hj
        | none =>
          refine .inr ⟨n, rfl, Nat.le_refl _, fun j hj => ?_, rfl⟩
          by_cases c : j < min n 16
          · exact seen j c
          · by_cases c' : j < n - 8
            · exact n3 j (by omega) (by omega)
            · exact firstIn_none e4 j (by omega) (by omega)

theorem runLooks_first {ok p : Nat → Bool} {n : Nat} (wide fours : Bool) (hok : ∀ j, j < n → ok j = true) :
    ∃ r, runLooks ok p n (scanCode wide fours n) 0 = some r ∧ First p n r := by
  have start : ∀ j, j < 0 → p j = false := fun j h => by omega
  have done {k : Nat} (e : k = n) (h : ∀ j, j < k → p j = false) : First p n n :=
    ⟨Nat.le_refl _, e ▸ h, fun h => absurd h (Nat.lt_irrefl _)⟩
  simp only [scanCode]
  split
  · next c =>
    simp only [runLooks]
    rcases fours_sound (p := p) (g := n) hok c.2.2.1 c.2.2.2 with ⟨a, e, h⟩ | ⟨k, e, _, h2, h3⟩
    · rw [e]; exact ⟨a, rfl, h⟩
    rw [e]; exact ⟨n, rfl, done h3 h2⟩
  split
  · simp only [runLooks]
    rcases once_sound (p := p) (w := 16) (g := n) hok (Nat.zero_le n) start with ⟨a, e, h⟩ | ⟨k, e, h1, h2, _⟩
    · rw [e]; exact ⟨a, rfl, h⟩
    rw [e]; simp only
    rcases once_sound (p := p) (w := 16) (g := n) hok h1 h2 with ⟨a, e, h⟩ | ⟨k, e, h1, h2, _⟩
    · rw [e]; exact ⟨a, rfl, h⟩
    rw [e]; simp only
    rcases skim_sound (p := p) hok (w := 64) (by omega) (n + 1) k (by omega) h1 h2 with ⟨a, e, h⟩ | ⟨k, e, h1, h2, _⟩
    · rw [e]; exact ⟨a, rfl, h⟩
    rw [e]; simp only
    rcases over_sound (p := p) hok (w := 32) (by omega) (n + 1) k (by omega) h1 h2 with ⟨a, e, h⟩ | ⟨k, e, h1, h2, h3⟩
    · rw [e]; exact ⟨a, rfl, h⟩
    rw [e]; simp only
    rcases last_sound (p := p) (g := n) hok (w := 32) (by omega) h3 h1 h2 with ⟨a, e, h⟩ | ⟨k, e, _, h2, h3⟩
    · rw [e]; exact ⟨a, rfl, h⟩
    rw [e]; exact ⟨n, rfl, done h3 h2⟩
  split
  · simp only [runLooks]
    rcases over_sound (p := p) hok (w := 32) (by omega) (n + 1) 0 (by omega) (by omega) start with ⟨a, e, h⟩ | ⟨k, e, h1, h2, h3⟩
    · rw [e]; exact ⟨a, rfl, h⟩
    rw [e]; simp only
    rcases last_sound (p := p) (g := n) hok (w := 32) (by omega) h3 h1 h2 with ⟨a, e, h⟩ | ⟨k, e, _, h2, h3⟩
    · rw [e]; exact ⟨a, rfl, h⟩
    rw [e]; exact ⟨n, rfl, done h3 h2⟩
  split
  · simp only [runLooks]
    rcases once_sound (p := p) (w := 16) (g := n) hok (Nat.zero_le n) start with ⟨a, e, h⟩ | ⟨k, e, h1, h2, h3⟩
    · rw [e]; exact ⟨a, rfl, h⟩
    rw [e]; simp only
    rcases last_sound (p := p) (g := n) hok (w := 16) (by omega) (by have := h3 (by omega); omega) h1 h2 with ⟨a, e, h⟩ | ⟨k, e, _, h2, h3⟩
    · rw [e]; exact ⟨a, rfl, h⟩
    rw [e]; exact ⟨n, rfl, done h3 h2⟩
  split
  · simp only [runLooks]
    rcases once_sound (p := p) (w := 8) (g := n) hok (Nat.zero_le n) start with ⟨a, e, h⟩ | ⟨k, e, h1, h2, h3⟩
    · rw [e]; exact ⟨a, rfl, h⟩
    rw [e]; simp only
    rcases last_sound (p := p) (g := n) hok (w := 8) (by omega) (by have := h3 (by omega); omega) h1 h2 with ⟨a, e, h⟩ | ⟨k, e, _, h2, h3⟩
    · rw [e]; exact ⟨a, rfl, h⟩
    rw [e]; exact ⟨n, rfl, done h3 h2⟩
  split
  · simp only [runLooks]
    rcases once_sound (p := p) (w := 4) (g := n) hok (Nat.zero_le n) start with ⟨a, e, h⟩ | ⟨k, e, h1, h2, h3⟩
    · rw [e]; exact ⟨a, rfl, h⟩
    rw [e]; simp only
    rcases last_sound (p := p) (g := n) hok (w := 4) (by omega) (by have := h3 (by omega); omega) h1 h2 with ⟨a, e, h⟩ | ⟨k, e, _, h2, h3⟩
    · rw [e]; exact ⟨a, rfl, h⟩
    rw [e]; exact ⟨n, rfl, done h3 h2⟩
  · simp only [runLooks]
    rcases each_sound (p := p) hok (w := 1) (by omega) (n + 1) 0 (by omega) (by omega) start with ⟨a, e, h⟩ | ⟨k, e, h1, h2, h3⟩
    · rw [e]; exact ⟨a, rfl, h⟩
    rw [e]; exact ⟨n, rfl, done (by omega) h2⟩

/-! ### The loop -/

/-- The arrays, the length and what is compared with are as they were passed. -/
structure At (u : Scan) (env : GEnv) (vars : Store String) (m : Mem Cell) (N : Nat) (f : Frame) : Prop where
  still : Still env f
  mem : f.mem = m
  len : (f.vars.get .u64 u.n).toNat = N
  bytes : ∀ x, f.vars.get .u8 x = vars.get .u8 x

variable {o : FOps} {u : Scan} {env : GEnv} {vars : Store String} {m : Mem Cell} {N : Nat}

theorem At.set (h : At u env vars m N f) (hi : u.i ≠ u.n) (v : BitVec 64) :
    At u env vars m N { f with vars := f.vars.set .u64 u.i v } :=
  ⟨h.still, h.mem, (congrArg BitVec.toNat (get_set_ne (t := .u64) v hi.symm)).trans h.len,
   fun x => (Store.get_set_other _ _ _ _ _ _ (by simp)).trans (h.bytes x)⟩

theorem load_eval {f : Frame} (h : At u env vars m N f) (hN : (env.size u.n).toNat = N) (hs : N < 2 ^ 62)
    {a : String} {k : Nat} (hk : k < N) (hi : f.vars.get .u64 u.i = BitVec.ofNat 64 k)
    (hv : m.valid ((env.ptr a).up k) = true) :
    (GE.load .u8 a u.n (.var .u64 u.i)).eval o f = .ok (GTy.u8.ofCell (m.get ((env.ptr a).up k))) := by
  have := access_ok h.still hN hs hk (arr := a) rfl (by rw [h.mem]; exact hv)
  simp only [GE.eval, bind, Except.bind, pure, Except.pure, hi, this, h.mem]

theorem test_eval {f : Frame} (h : At u env vars m N f) (hN : (env.size u.n).toNat = N) (hs : N < 2 ^ 62)
    {k : Nat} (hk : k < N) (hi : f.vars.get .u64 u.i = BitVec.ofNat 64 k) (t : Test)
    (hv : ∀ a ∈ t.arrays, m.valid ((env.ptr a).up k) = true) :
    (t.expr u).eval o f = .ok (t.passes o env vars m k) := by
  have e1 := load_eval (o := o) h hN hs hk hi (hv t.arr (by simp [Test.arrays]))
  have e2 : (t.rhs.expr u).eval o f = .ok (t.rhs.val env vars m k) := by
    cases hr : t.rhs with
    | arr b => exact load_eval h hN hs hk hi (hv b (by simp [Test.arrays, hr]))
    | var x => simp only [Against.expr, Against.val, GE.eval, h.bytes]
    | byte v => rfl
  simp only [Test.expr, GE.eval, bind, Except.bind, pure, Except.pure] at e1 e2 ⊢
  rw [e1, e2]; rfl

theorem hit_eval {f : Frame} (h : At u env vars m N f) (hN : (env.size u.n).toNat = N) (hs : N < 2 ^ 62)
    {k : Nat} (hk : k < N) (hi : f.vars.get .u64 u.i = BitVec.ofNat 64 k) {call : CallSem} {n : Nat} (ts : List Test)
    (hv : ∀ t ∈ ts, ∀ a ∈ t.arrays, m.valid ((env.ptr a).up k) = true) :
    (u.hit ts).eval o call n f = some (if ts.all (Test.passes o env vars m k)
      then .stop (.ok (some (.val .u64 (BitVec.ofNat 64 k)), m)) else .norm f) := by
  induction ts with
  | nil => simp [Scan.hit, GS.eval, GE.eval, hi, h.mem, bind, Except.bind, pure, Except.pure]
  | cons t ts ih =>
    have e := test_eval (o := o) h hN hs hk hi t (hv t (by simp))
    have ih := ih fun t' ht => hv t' (by simp [ht])
    simp only [Scan.hit, GS.eval, e]
    cases c : t.passes o env vars m k with
    | true => simp only [List.all_cons, c, Bool.true_and]; exact ih
    | false => simp [List.all_cons, c]

theorem body_eval_scan (hin : u.i ≠ u.n) (hN : (env.size u.n).toNat = N) (hs : N < 2 ^ 62)
    (hv : ∀ k, k < N → ∀ t ∈ u.tests, ∀ a ∈ t.arrays, m.valid ((env.ptr a).up k) = true)
    {call : CallSem} {n : Nat} (hn : N < n) {f : Frame} (h : At u env vars m N f) :
    ∃ r, First (u.passes o env vars m) N r ∧
      u.body.eval o call n f = some (.stop (.ok (some (.val .u64 (BitVec.ofNat 64 r)), m))) := by
  have key : ∀ d k f g, k + d = N → d < g → At u env vars m N f → f.vars.get .u64 u.i = BitVec.ofNat 64 k →
      (∀ j, j < k → u.passes o env vars m j = false) →
      (∃ r, First (u.passes o env vars m) N r ∧ loop (fun f => (GE.ucmp .lt (.var .u64 u.i) (.var .u64 u.n)).eval o f)
        ((GS.seq (u.hit u.tests) (.set .u64 u.i (.ubin .add (.var .u64 u.i) (.u64 1)))).eval o call n) g f =
          some (.stop (.ok (some (.val .u64 (BitVec.ofNat 64 r)), m)))) ∨
      (∃ f', First (u.passes o env vars m) N N ∧ At u env vars m N f' ∧
        loop (fun f => (GE.ucmp .lt (.var .u64 u.i) (.var .u64 u.n)).eval o f)
          ((GS.seq (u.hit u.tests) (.set .u64 u.i (.ubin .add (.var .u64 u.i) (.u64 1)))).eval o call n) g f = some (.norm f')) := by
    intro d
    induction d with
    | zero =>
      intro k f g hk hg hf hi hc
      obtain ⟨g, rfl⟩ : ∃ g', g = g' + 1 := ⟨g - 1, by omega⟩
      obtain rfl : k = N := by omega
      refine .inr ⟨f, ⟨Nat.le_refl _, hc, fun h => absurd h (Nat.lt_irrefl _)⟩, hf, ?_⟩
      have hv : (f.vars.get .u64 u.i).toNat = k := by rw [hi]; exact Nat.mod_eq_of_lt (by omega)
      simp only [loop, GE.eval, compare, Cmp.int, bind, Except.bind, pure, Except.pure]
      rw [show decide (((f.vars.get .u64 u.i).toNat : Int) < ((f.vars.get .u64 u.n).toNat : Int)) = false from by
        rw [hf.len, hv]; simp]
    | succ d ih =>
      intro k f g hk hg hf hi hc
      obtain ⟨g, rfl⟩ : ∃ g', g = g' + 1 := ⟨g - 1, by omega⟩
      have hv' : (f.vars.get .u64 u.i).toNat = k := by rw [hi]; exact Nat.mod_eq_of_lt (by omega)
      have hcond : (GE.ucmp .lt (.var .u64 u.i) (.var .u64 u.n)).eval o f = .ok true := by
        simp only [GE.eval, compare, Cmp.int, bind, Except.bind, pure, Except.pure]
        rw [hf.len, hv']; simp; omega
      have e := hit_eval (o := o) hf hN hs (by omega) hi (call := call) (n := n) u.tests (hv k (by omega))
      rw [loop, hcond]
      simp only
      cases c : u.tests.all (Test.passes o env vars m k) with
      | true =>
        rw [c, if_pos rfl] at e
        exact .inl ⟨k, ⟨by omega, hc, fun _ => c⟩, by simp only [GS.eval, e]⟩
      | false =>
        rw [c, if_neg (by simp)] at e
        have one : (1 : BitVec 64).toNat = 1 := rfl
        have hq : (GS.seq (u.hit u.tests) (.set .u64 u.i (.ubin .add (.var .u64 u.i) (.u64 1)))).eval o call n f =
            some (.norm { f with vars := f.vars.set .u64 u.i (BitVec.ofNat 64 (k + 1)) }) := by
          simp only [GS.eval, e, GE.eval, arith, IOp.u64, bind, Except.bind, pure, Except.pure, hv', one,
            show k + 1 < 2 ^ 64 by omega, if_true, Res.ofExcept]
        rw [hq]
        refine ih (k + 1) _ g (by omega) (by omega) (hf.set hin _) (get_set_eq _) fun j hj => ?_
        by_cases c' : j = k
        · subst c'; exact c
        · exact hc j (by omega)
  simp only [Scan.body, GS.count, GS.eval, GE.eval, bind, Except.bind, pure, Except.pure, Res.ofExcept]
  rcases key N 0 { f with vars := f.vars.set .u64 u.i (BitVec.ofNat 64 0) } n (by omega) hn (h.set hin _)
    (get_set_eq _) (fun j hj => by omega) with ⟨r, h1, h2⟩ | ⟨f', h1, h2, h3⟩
  · refine ⟨r, h1, ?_⟩
    simp only [GS.eval, GE.eval, bind, Except.bind, pure, Except.pure, Res.ofExcept] at h2
    rw [h2]
  · refine ⟨N, h1, ?_⟩
    simp only [GS.eval, GE.eval, bind, Except.bind, pure, Except.pure, Res.ofExcept] at h3
    rw [h3]
    have : f'.vars.get .u64 u.n = BitVec.ofNat 64 N := by rw [← h2.len]; simp
    simp only [this, h2.mem]

/-! ### A call -/

/-- **Scanning by vectors does what the source says.** For a caller that keeps its
    `@bounds`, the stages read only live memory and find the place that the call of
    the source returns, which leaves memory as it was. -/
theorem scan_correct (p : Prog) (o : FOps) (k : ScanFn) (f : String) (hl : p.lookup f = some (.fn k.fn))
    (vs : List ArgV) (m : Mem Cell) (hf : (bindEnv k.fn.names vs).Fits k.fn.bounds m) :
    ∃ r, k.fast o vs m = some r ∧
      ∃ N, ∀ n, N ≤ n → p.call o n f vs m = some (.ok (some (.val .u64 (BitVec.ofNat 64 r)), m)) := by
  have side := k.side
  simp only [Scan.sideOk, Bool.and_eq_true, List.isEmpty_iff, Option.isNone_iff_eq_none, decide_eq_true_eq,
    bne_iff_ne, List.all_eq_true, beq_iff_eq, Bool.not_eq_true'] at side
  obtain ⟨⟨⟨⟨⟨⟨⟨hgv, hr⟩, hb⟩, hne⟩, hin⟩, hfac⟩, hone⟩, harr⟩ := side
  have hsize : (bindEnv k.fn.names vs).size k.u.n = argSize k.fn.names vs k.u.n := by
    simp [bindEnv, hfac, hone]
  have live : ∀ j, j < (argSize k.fn.names vs k.u.n).toNat → ∀ a ∈ k.u.arrays,
      m.valid (((bindEnv k.fn.names vs).ptr a).up j) = true := by
    intro j hj a ha
    obtain ⟨s, a1, a2, a3, _⟩ := hf _ _ (harr a ha)
    exact inside a1 a2 a3 (by rw [hsize]; exact hj)
  have small : (argSize k.fn.names vs k.u.n).toNat < 2 ^ 62 := by
    cases ht : k.u.tests with
    | nil => simp [ht] at hne
    | cons t ts =>
      obtain ⟨_, _, _, _, a4⟩ := hf _ _ (harr t.arr (by simp [Scan.arrays, ht, Test.arrays]))
      rw [hsize] at a4; exact a4
  obtain ⟨r, e, hfirst⟩ := runLooks_first k.wide x86 (ok := k.u.readable (bindEnv k.fn.names vs) m)
    (p := k.u.passes o (bindEnv k.fn.names vs) (bindVars k.fn.names vs) m)
    (n := (argSize k.fn.names vs k.u.n).toNat) (fun j hj => by
      simp only [Scan.readable, List.all_eq_true]; exact live j hj)
  refine ⟨r, e, (argSize k.fn.names vs k.u.n).toNat + 1, fun n hn => ?_⟩
  obtain ⟨n, rfl⟩ : ∃ n', n = n' + 1 := ⟨n - 1, by omega⟩
  obtain ⟨r', h1, e'⟩ := body_eval_scan (o := o) (u := k.u) (env := bindEnv k.fn.names vs) (vars := bindVars k.fn.names vs)
    (m := m) hin (by rw [hsize]) small
    (fun j hj t ht a ha => live j hj a (List.mem_flatMap.mpr ⟨t, ht, ha⟩)) (call := Prog.call o p n) (n := n + 1) (by omega)
    (f := { vars := bindVars k.fn.names vs, mem := m, env := bindEnv k.fn.names vs, gone := boundIn k.fn.body.binds })
    ⟨still_start (by rw [k.shape]; simp only [Scan.body, GS.count, GS.binds, List.nil_append, List.append_nil]
                     have : ∀ ts, (k.u.hit ts).binds = [] := by
                       intro ts; induction ts with
                       | nil => rfl
                       | cons t ts ih => simp [Scan.hit, GS.binds, ih]
                     exact this _) _ _ _, rfl, congrArg BitVec.toNat (bindVars_u64 _ _ _), fun _ => rfl⟩
  obtain rfl := h1.unique hfirst
  have rel : m.release m.next m.next = m := by
    refine Mem.ext' (fun _ => rfl) (funext fun c => ?_) rfl rfl
    simp only [Mem.release]
    exact if_neg (by omega)
  rw [← k.shape] at e'
  simp only [Prog.call, Prog.enter, hl, Fn.scoped, hb, allocBufs, Fn.run, e', Option.map, closeBufs, rel]

end Wyve
