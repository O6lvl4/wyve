import Wyve.Proofs.Flow
import Wyve.Range
/-
  That a statement does the same without the checks that `bare` takes away.
-/
namespace Wyve

def Span.has (s : Span) (x : Int) : Prop := s.1 ≤ x ∧ x ≤ s.2

theorem int_span (t : GTy) (v : t.den) : t.span.has (t.int v) := by
  cases t <;> simp only [GTy.span, GTy.int, Span.has]
  case i32 => have := BitVec.toInt_lt (x := v); have := BitVec.le_toInt (x := v); omega
  case i64 => have := BitVec.toInt_lt (x := v); have := BitVec.le_toInt (x := v); omega
  case u64 => have := BitVec.isLt v; omega
  case u8 => have := BitVec.isLt v; omega
  all_goals omega

theorem has_join_left {s r : Span} {x : Int} (h : s.has x) : (s.join r).has x := by
  simp only [Span.has, Span.join] at *; omega

theorem has_join_right {s r : Span} {x : Int} (h : r.has x) : (s.join r).has x := by
  simp only [Span.has, Span.join] at *; omega

theorem mul_between {lo hi x : Int} (h1 : lo ≤ x) (h2 : x ≤ hi) (k : Int) : min (lo * k) (hi * k) ≤ x * k ∧ x * k ≤ max (lo * k) (hi * k) := by
  rcases Int.le_total 0 k with hk | hk
  · have := Int.mul_le_mul_of_nonneg_right h1 hk; have := Int.mul_le_mul_of_nonneg_right h2 hk; omega
  · have := Int.mul_le_mul_of_nonpos_right h1 hk; have := Int.mul_le_mul_of_nonpos_right h2 hk; omega

theorem mul_has {a b : Span} {x y : Int} (hx : a.has x) (hy : b.has y) {s : Span} (h : IOp.span .mul a b = some s) : s.has (x * y) := by
  simp only [IOp.span, Option.some.injEq] at h
  subst h
  have h0 := mul_between hx.1 hx.2 b.1
  have h1 := mul_between hx.1 hx.2 b.2
  have h2 := mul_between hy.1 hy.2 x
  rw [Int.mul_comm y x, Int.mul_comm b.1 x, Int.mul_comm b.2 x] at h2
  simp only [Span.has, Span.join]; omega

theorem fits32 {r : Int} (h1 : -0x80000000 ≤ r) (h2 : r ≤ 0x7fffffff) :
    (if -(2 ^ (32 - 1)) ≤ r ∧ r < 2 ^ (32 - 1) then Except.ok (BitVec.ofInt 32 r) else .error Stop.trap) = .ok (BitVec.ofInt 32 r) ∧ (BitVec.ofInt 32 r).toInt = r :=
  ⟨if_pos (by omega), by rw [BitVec.toInt_ofInt]; exact Int.bmod_eq_of_le (by omega) (by omega)⟩

theorem fits64 {r : Int} (h1 : -0x8000000000000000 ≤ r) (h2 : r ≤ 0x7fffffffffffffff) :
    (if -(2 ^ (64 - 1)) ≤ r ∧ r < 2 ^ (64 - 1) then Except.ok (BitVec.ofInt 64 r) else .error Stop.trap) = .ok (BitVec.ofInt 64 r) ∧ (BitVec.ofInt 64 r).toInt = r :=
  ⟨if_pos (by omega), by rw [BitVec.toInt_ofInt]; exact Int.bmod_eq_of_le (by omega) (by omega)⟩

/-- With a result that fits, the check changes nothing, and that is the result. -/
theorem arith_bare (o : FOps) {t : GTy} {op : IOp} {a b s : Span} (h : fitting t op a b = some s) {x y : t.den}
    (hx : a.has (t.int x)) (hy : b.has (t.int y)) :
    arith o t op.bare x y = arith o t op x y ∧ ∀ v, arith o t op x y = .ok v → s.has (t.int v) := by
  unfold fitting at h
  split at h
  · next ht =>
    obtain ⟨hs, hw⟩ := Option.filter_eq_some_iff.mp h
    simp only [Span.within, Bool.and_eq_true, decide_eq_true_eq] at hw
    have add (e : op = .add ∨ op = .wadd) : s.has (t.int x + t.int y) := by
      rcases e with rfl | rfl <;> (simp only [IOp.span, Option.some.injEq] at hs; subst hs; simp only [Span.has] at *; omega)
    have sub (e : op = .sub ∨ op = .wsub) : s.has (t.int x - t.int y) := by
      rcases e with rfl | rfl <;> (simp only [IOp.span, Option.some.injEq] at hs; subst hs; simp only [Span.has] at *; omega)
    have mul (e : op = .mul ∨ op = .wmul) : s.has (t.int x * t.int y) := by
      rcases e with rfl | rfl <;> exact mul_has hx hy hs
    cases t with
    | i32 =>
      simp only [GTy.span] at hw
      cases op with
      | add | wadd =>
        have r := add (by simp); simp only [GTy.int, Span.has] at r ⊢
        obtain ⟨e1, e2⟩ := fits32 (r := x.toInt + y.toInt) (by omega) (by omega)
        have e3 : BitVec.ofInt 32 (x.toInt + y.toInt) = x + y := by rw [BitVec.ofInt_add, BitVec.ofInt_toInt, BitVec.ofInt_toInt]
        rw [e3] at e1 e2
        simp only [IOp.bare, arith, IOp.signed, e3, e1, true_and]
        intro v hv; cases hv; omega
      | sub | wsub =>
        have r := sub (by simp); simp only [GTy.int, Span.has] at r ⊢
        obtain ⟨e1, e2⟩ := fits32 (r := x.toInt - y.toInt) (by omega) (by omega)
        have e3 : BitVec.ofInt 32 (x.toInt - y.toInt) = x - y := BitVec.eq_of_toInt_eq (by rw [BitVec.toInt_sub, BitVec.toInt_ofInt])
        rw [e3] at e1 e2
        simp only [IOp.bare, arith, IOp.signed, e3, e1, true_and]
        intro v hv; cases hv; omega
      | mul | wmul =>
        have r := mul (by simp); simp only [GTy.int, Span.has] at r ⊢
        obtain ⟨e1, e2⟩ := fits32 (r := x.toInt * y.toInt) (by omega) (by omega)
        have e3 : BitVec.ofInt 32 (x.toInt * y.toInt) = x * y := by rw [BitVec.ofInt_mul, BitVec.ofInt_toInt, BitVec.ofInt_toInt]
        rw [e3] at e1 e2
        simp only [IOp.bare, arith, IOp.signed, e3, e1, true_and]
        intro v hv; cases hv; omega
      | _ => exact absurd hs (by simp [IOp.span])
    | i64 =>
      simp only [GTy.span] at hw
      cases op with
      | add | wadd =>
        have r := add (by simp); simp only [GTy.int, Span.has] at r ⊢
        obtain ⟨e1, e2⟩ := fits64 (r := x.toInt + y.toInt) (by omega) (by omega)
        have e3 : BitVec.ofInt 64 (x.toInt + y.toInt) = x + y := by rw [BitVec.ofInt_add, BitVec.ofInt_toInt, BitVec.ofInt_toInt]
        rw [e3] at e1 e2
        simp only [IOp.bare, arith, IOp.signed, e3, e1, true_and]
        intro v hv; cases hv; omega
      | sub | wsub =>
        have r := sub (by simp); simp only [GTy.int, Span.has] at r ⊢
        obtain ⟨e1, e2⟩ := fits64 (r := x.toInt - y.toInt) (by omega) (by omega)
        have e3 : BitVec.ofInt 64 (x.toInt - y.toInt) = x - y := BitVec.eq_of_toInt_eq (by rw [BitVec.toInt_sub, BitVec.toInt_ofInt])
        rw [e3] at e1 e2
        simp only [IOp.bare, arith, IOp.signed, e3, e1, true_and]
        intro v hv; cases hv; omega
      | mul | wmul =>
        have r := mul (by simp); simp only [GTy.int, Span.has] at r ⊢
        obtain ⟨e1, e2⟩ := fits64 (r := x.toInt * y.toInt) (by omega) (by omega)
        have e3 : BitVec.ofInt 64 (x.toInt * y.toInt) = x * y := by rw [BitVec.ofInt_mul, BitVec.ofInt_toInt, BitVec.ofInt_toInt]
        rw [e3] at e1 e2
        simp only [IOp.bare, arith, IOp.signed, e3, e1, true_and]
        intro v hv; cases hv; omega
      | _ => exact absurd hs (by simp [IOp.span])
    | u64 =>
      simp only [GTy.span] at hw
      have hx' := BitVec.isLt x; have hy' := BitVec.isLt y
      cases op with
      | add | wadd =>
        have r := add (by simp); simp only [GTy.int, Span.has] at r ⊢
        have e0 : x.toNat + y.toNat < 2 ^ 64 := by omega
        have e2 : (x + y).toNat = x.toNat + y.toNat := by rw [BitVec.toNat_add]; exact Nat.mod_eq_of_lt e0
        have e3 : BitVec.ofNat 64 (x.toNat + y.toNat) = x + y := BitVec.eq_of_toNat_eq (by rw [e2, BitVec.toNat_ofNat]; exact Nat.mod_eq_of_lt e0)
        simp only [IOp.bare, arith, IOp.u64, if_pos e0, e3, true_and]
        intro v hv; cases hv; omega
      | sub | wsub =>
        have r := sub (by simp); simp only [GTy.int, Span.has] at r ⊢
        have e0 : ¬ x.toNat < y.toNat := by omega
        have e2 : (x - y).toNat = x.toNat - y.toNat := BitVec.toNat_sub_of_le (by rw [BitVec.le_def]; omega)
        have e1 : x.toNat - y.toNat < 2 ^ 64 := by omega
        have e3 : BitVec.ofNat 64 (x.toNat - y.toNat) = x - y := BitVec.eq_of_toNat_eq (by rw [e2, BitVec.toNat_ofNat]; exact Nat.mod_eq_of_lt e1)
        simp only [IOp.bare, arith, IOp.u64, if_neg e0, if_pos e1, e3, true_and]
        intro v hv; cases hv; omega
      | mul | wmul =>
        have r := mul (by simp); simp only [GTy.int, Span.has] at r ⊢
        rw [← Int.natCast_mul] at r
        have e0 : x.toNat * y.toNat < 2 ^ 64 := by omega
        have e2 : (x * y).toNat = x.toNat * y.toNat := by rw [BitVec.toNat_mul]; exact Nat.mod_eq_of_lt e0
        have e3 : BitVec.ofNat 64 (x.toNat * y.toNat) = x * y := BitVec.eq_of_toNat_eq (by rw [e2, BitVec.toNat_ofNat]; exact Nat.mod_eq_of_lt e0)
        simp only [IOp.bare, arith, IOp.u64, if_pos e0, e3, true_and]
        intro v hv; cases hv; omega
      | _ => exact absurd hs (by simp [IOp.span])
    | _ => exact absurd ht (by simp [GTy.counts])
  · exact absurd h (by simp)

/-- The variables keep to the table. -/
def Frame.In (f : Frame) (A : Ranges) : Prop := ∀ t x s, A.lookup (t, x) = some s → s.has (t.int (f.vars.get t x))

theorem in_nil (f : Frame) : f.In [] := fun _ _ _ h => absurd h (by simp)

theorem at_ok {f : Frame} {A : Ranges} (h : f.In A) (t : GTy) (x : String) : (A.at t x).has (t.int (f.vars.get t x)) := by
  unfold Ranges.at
  cases e : A.lookup (t, x) with
  | none => exact int_span t _
  | some s => exact h t x s e

/-- A cast between whole numbers keeps the number. -/
theorem convert_int (o : FOps) {a b : GTy} (ha : a.isWhole = true) (hb : b.isWhole = true) {v : a.den} {w : b.den} (h : convert o a b v = .ok w) : b.int w = a.int v := by
  have r32 {r : Int} (h : -(2 ^ 31) ≤ r ∧ r < 2 ^ 31) : (BitVec.ofInt 32 r).toInt = r := by
    rw [BitVec.toInt_ofInt]; exact Int.bmod_eq_of_le (by omega) (by omega)
  have r64 {r : Int} (h : -(2 ^ 63) ≤ r ∧ r < 2 ^ 63) : (BitVec.ofInt 64 r).toInt = r := by
    rw [BitVec.toInt_ofInt]; exact Int.bmod_eq_of_le (by omega) (by omega)
  have n64 {r : Int} (h : 0 ≤ r ∧ r < 2 ^ 64) : ((BitVec.ofInt 64 r).toNat : Int) = r := by
    rw [BitVec.toNat_ofInt]; omega
  have n8 {r : Int} (h : 0 ≤ r ∧ r < 2 ^ 8) : ((BitVec.ofInt 8 r).toNat : Int) = r := by
    rw [BitVec.toNat_ofInt]; omega
  cases b with
  | i32 =>
    cases a <;> first | (simp [GTy.isWhole] at ha; done) | (
      simp only [convert, whole, fits] at h
      split at h
      · next hr => cases h; exact r32 hr
      · exact absurd h (by simp))
  | i64 =>
    cases a <;> first | (simp [GTy.isWhole] at ha; done) | (
      simp only [convert, whole, fits] at h
      split at h
      · next hr => cases h; exact r64 hr
      · exact absurd h (by simp))
  | u64 =>
    cases a <;> first | (simp [GTy.isWhole] at ha; done) | (
      simp only [convert, whole, fits] at h
      split at h
      · next hr => cases h; exact n64 hr
      · exact absurd h (by simp))
  | u8 =>
    cases a <;> first | (simp [GTy.isWhole] at ha; done) | (
      simp only [convert, whole, fits] at h
      split at h
      · next hr => cases h; exact n8 hr
      · exact absurd h (by simp))
  | _ => simp [GTy.isWhole] at hb

theorem shrinks_ok (o : FOps) {op : IOp} (hs : op.shrinks = true) {x y v : BitVec 64} (h : arith o .u64 op x y = .ok v) : v.toNat ≤ x.toNat := by
  have fit {r : Nat} (hr : r ≤ x.toNat) (h : (if r < 2 ^ 64 then Except.ok (BitVec.ofNat 64 r) else .error Stop.trap) = .ok v) : v.toNat ≤ x.toNat := by
    split at h
    · next hr' => cases h; rw [BitVec.toNat_ofNat, Nat.mod_eq_of_lt hr']; exact hr
    · exact absurd h (by simp)
  cases op with
  | sub => simp only [arith, IOp.u64] at h; split at h
           · exact absurd h (by simp)
           · exact fit (Nat.sub_le _ _) h
  | div => simp only [arith, IOp.u64] at h; split at h
           · exact absurd h (by simp)
           · exact fit (Nat.div_le_self _ _) h
  | rem => simp only [arith, IOp.u64] at h; split at h
           · exact absurd h (by simp)
           · exact fit (Nat.mod_le _ _) h
  | shr => simp only [arith, IOp.u64] at h; split at h
           · cases h; rw [BitVec.toNat_ushiftRight, Nat.shiftRight_eq_div_pow]; exact Nat.div_le_self _ _
           · exact absurd h (by simp)
  | _ => exact absurd hs (by simp [IOp.shrinks])

/-- What `e` comes to is in its range. -/
theorem range_ok {o : FOps} {f : Frame} {A : Ranges} (hA : f.In A) {t : GTy} (e : GE t) : ∀ {v : t.den}, e.eval o f = .ok v → (e.range A).has (t.int v) := by
  induction e with
  | var t x => intro v h; simp only [GE.eval, Except.ok.injEq] at h; subst h; exact at_ok hA t x
  | i32 c | i64 c | u64 c | u8 c => intro v h; simp only [GE.eval, Except.ok.injEq] at h; subst h; exact ⟨Int.le_refl _, Int.le_refl _⟩
  | bin t op a b iha ihb =>
    intro v h
    simp only [GE.eval, bind, Except.bind] at h
    simp only [GE.range]
    cases hf : fitting t op (a.range A) (b.range A) with
    | none =>
      simp only
      split
      · next hs =>
        simp only [Bool.and_eq_true, beq_iff_eq] at hs
        obtain ⟨rfl, hs⟩ := hs
        cases h1 : a.eval o f with
        | error => rw [h1] at h; exact absurd h (by simp)
        | ok x =>
          cases h2 : b.eval o f with
          | error => rw [h1, h2] at h; exact absurd h (by simp)
          | ok y =>
            rw [h1, h2] at h
            have := shrinks_ok o hs h; have := (iha h1).2
            simp only [Span.has, GTy.int] at *; omega
      · exact int_span t v
    | some s =>
      cases h1 : a.eval o f with
      | error => rw [h1] at h; exact absurd h (by simp)
      | ok x =>
        cases h2 : b.eval o f with
        | error => rw [h1, h2] at h; exact absurd h (by simp)
        | ok y => rw [h1, h2] at h; exact (arith_bare o hf (iha h1) (ihb h2)).2 v h
  | conv a b e ih =>
    intro v h
    simp only [GE.eval, bind, Except.bind] at h
    simp only [GE.range]
    split
    · next hc =>
      simp only [Bool.and_eq_true] at hc
      cases h1 : e.eval o f with
      | error => rw [h1] at h; exact absurd h (by simp)
      | ok x => rw [h1] at h; rw [convert_int o hc.1.1 hc.1.2 h]; exact ih h1
    · exact int_span b v
  | _ => intro v _; exact int_span _ v

/-- **An expression comes to the same without its idle checks.** -/
theorem GE.bare_ok {o : FOps} {f : Frame} {A : Ranges} (hA : f.In A) {t : GTy} (e : GE t) : (e.bare A).eval o f = e.eval o f := by
  induction e with
  | bin t op a b iha ihb =>
    simp only [GE.bare, GE.eval, iha, ihb]
    cases hf : fitting t op (a.range A) (b.range A) with
    | none => rfl
    | some s =>
      cases h1 : a.eval o f with
      | error => rfl
      | ok x =>
        cases h2 : b.eval o f with
        | error => rfl
        | ok y => exact (arith_bare o hf (range_ok hA a h1) (range_ok hA b h2)).1
  | neg t a ih => simp only [GE.bare, GE.eval, ih]
  | fma a b c iha ihb ihc => simp only [GE.bare, GE.eval, iha, ihb, ihc]
  | cmp t c a b iha ihb => simp only [GE.bare, GE.eval, iha, ihb]
  | conv a b e ih => simp only [GE.bare, GE.eval, ih]
  | bits a b e ih => simp only [GE.bare, GE.eval, ih]
  | load t arr len i ih => simp only [GE.bare, GE.eval, ih]
  | _ => rfl

theorem in_put {f : Frame} {A : Ranges} (hA : f.In A) {t : GTy} {x : String} {v : t.den} {s : Span} (hv : s.has (t.int v)) :
    ({ f with vars := f.vars.set t x v } : Frame).In (A.put t x s) := by
  intro t' y r h
  simp only [Ranges.put, List.lookup_cons] at h
  by_cases hk : (t', y) = (t, x)
  · cases hk
    simp only [beq_self_eq_true, Option.some.injEq] at h
    subst h; simp only [Store.get_set]; exact hv
  · have : ((t', y) == (t, x)) = false := by simpa using hk
    rw [this] at h
    simp only
    rw [Store.get_set_other _ _ _ _ _ _ (fun e => hk (by rw [Prod.mk.injEq] at *; exact ⟨e.2, e.1⟩))]
    exact hA t' y r h

/-- A table of one. -/
theorem in_put_only {f : Frame} {t : GTy} {x : String} {s : Span} (h : s.has (t.int (f.vars.get t x))) : f.In [((t, x), s)] := by
  intro t' y r hy
  rw [List.lookup_cons] at hy
  by_cases hk : (t', y) = (t, x)
  · cases hk; simp only [beq_self_eq_true, Option.some.injEq] at hy; subst hy; exact h
  · have : ((t', y) == (t, x)) = false := by simpa using hk
    rw [this] at hy; exact absurd hy (by simp)

/-- A table with the same for each in `L`. -/
theorem in_each {f : Frame} {t : GTy} {s : Span} : ∀ {L : List String}, (∀ x ∈ L, s.has (t.int (f.vars.get t x))) → f.In (L.map fun x => ((t, x), s))
  | [], _ => in_nil f
  | x :: L, h => by
    intro t' y r hy
    rw [List.map_cons, List.lookup_cons] at hy
    by_cases hk : (t', y) = (t, x)
    · cases hk; simp only [beq_self_eq_true, Option.some.injEq] at hy; subst hy; exact h _ List.mem_cons_self
    · have : ((t', y) == (t, x)) = false := by simpa using hk
      rw [this] at hy
      exact in_each (fun z hz => h z (List.mem_cons_of_mem _ hz)) t' y r hy

theorem in_join {f : Frame} {A C : Ranges} (h : f.In A ∨ f.In C) : f.In (A.join C) := by
  have look : ∀ (D : Ranges) t x s, (D.map fun p => (p.1, Span.join (A.at p.1.1 p.1.2) (C.at p.1.1 p.1.2))).lookup (t, x) = some s →
      s = Span.join (A.at t x) (C.at t x) := by
    intro D t x s
    induction D with
    | nil => intro h; exact absurd h (by simp)
    | cons p D ih =>
      intro h
      rw [List.map_cons, List.lookup_cons] at h
      by_cases hk : (t, x) = p.1
      · rw [← hk] at h; simp only [beq_self_eq_true, Option.some.injEq] at h; exact h.symm
      · have : ((t, x) == p.1) = false := by simpa using hk
        rw [this] at h; exact ih h
  intro t x s hs
  rw [look A t x s hs]
  rcases h with h | h
  · exact has_join_left (at_ok h t x)
  · exact has_join_right (at_ok h t x)

/-- **A statement does the same without its idle checks**, and the table after it is right. -/
theorem GS.bare_ok (o : FOps) (S : CallSem) (n : Nat) (st : GS) : ∀ {A : Ranges} {f : Frame}, f.In A →
    (st.bare A).1.eval o S n f = st.eval o S n f ∧ ∀ f', st.eval o S n f = some (.norm f') → f'.In (st.bare A).2 := by
  induction st with
  | skip => intro A f hA; exact ⟨rfl, fun f' h => by simp only [GS.eval, Option.some.injEq, Res.norm.injEq] at h; subst h; exact hA⟩
  | assume a b =>
    intro A f hA
    refine ⟨rfl, fun f' h => ?_⟩
    simp only [GS.eval, Option.some.injEq] at h
    split at h
    · simp only [Res.ofExcept, Res.norm.injEq] at h; subst h; exact hA
    · exact absurd h (by simp [Res.ofExcept])
  | set t x e =>
    intro A f hA
    refine ⟨by simp only [GS.bare, GS.eval, GE.bare_ok hA], fun f' h => ?_⟩
    simp only [GS.eval, bind, Except.bind, Option.some.injEq] at h
    cases hv : e.eval o f with
    | error => rw [hv] at h; exact absurd h (by simp [Res.ofExcept])
    | ok v =>
      rw [hv] at h
      simp only [pure, Except.pure, Res.ofExcept, Res.norm.injEq] at h
      subst h; exact in_put hA (range_ok hA e hv)
  | store t arr len i e =>
    intro A f hA
    refine ⟨by simp only [GS.bare, GS.eval, GE.bare_ok hA], fun f' h => ?_⟩
    simp only [GS.eval, bind, Except.bind, Option.some.injEq] at h
    split at h
    · exact absurd h (by simp [Res.ofExcept])
    · split at h
      · exact absurd h (by simp [Res.ofExcept])
      · split at h
        · exact absurd h (by simp [Res.ofExcept])
        · simp only [pure, Except.pure, Res.ofExcept, Res.norm.injEq] at h
          subst h; exact hA
  | seq a b iha ihb =>
    intro A f hA
    obtain ⟨e1, k1⟩ := iha hA
    simp only [GS.bare, GS.eval, e1]
    split
    · next f1 hf => exact ihb (k1 f1 hf)
    · next hn => exact ⟨rfl, fun f' h => absurd h (hn f')⟩
  | ite c a b iha ihb =>
    intro A f hA
    obtain ⟨e1, k1⟩ := iha hA
    obtain ⟨e2, k2⟩ := ihb hA
    simp only [GS.bare, GS.eval, GE.bare_ok hA, e1, e2, true_and]
    intro f' h
    split at h
    · exact absurd h (by simp)
    · exact in_join (.inl (k1 f' h))
    · exact in_join (.inr (k2 f' h))
  | «while» c b ih =>
    intro A f _
    have hc : (fun f => (c.bare []).eval o f) = fun f => c.eval o f := funext fun f => GE.bare_ok (in_nil f) c
    have hb : (b.bare []).1.eval o S n = b.eval o S n := funext fun f => (ih (in_nil f)).1
    exact ⟨by simp only [GS.bare, GS.eval, hc, hb], fun f' _ => in_nil f'⟩
  | _ => intro A f _; exact ⟨rfl, fun f' _ => in_nil f'⟩

theorem bare_binds (st : GS) (h : st.flat = true) : ∀ A, (st.bare A).1.binds = [] ∧ st.binds = [] := by
  induction st with
  | seq a b iha ihb | ite _ a b iha ihb =>
    simp only [GS.flat, Bool.and_eq_true] at h
    intro A; simp only [GS.bare, GS.binds, (iha h.1 _).1, (ihb h.2 _).1, (iha h.1 A).2, (ihb h.2 A).2, List.append_nil, and_self]
  | skip | assume | set => intro A; exact ⟨rfl, rfl⟩
  | _ => exact absurd h (by simp [GS.flat])

end Wyve
