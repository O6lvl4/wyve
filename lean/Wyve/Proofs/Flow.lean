import Wyve.Flow
import Wyve.Proofs.Store
/-
  The blocks of a function do exactly what its source does: return the same
  value and memory, trap when it traps, and run forever when it does. Calls and
  recursion included: a whole program is compared, not one body at a time.
-/
namespace Wyve

/-! ### Expressions -/

theorem accessLL_eq (env : GEnv) (m : Mem Cell) (arr len : String) (i : BitVec 64) :
    accessLL env m arr len i = access env m arr len i := by
  unfold accessLL access
  by_cases hi : i.toNat < (env.size len).toNat
  · simp only [BitVec.ult, hi, decide_true, if_true]
    by_cases h : i.toNat < 2 ^ 63
    · have : i.toInt = i.toNat := BitVec.toInt_eq_toNat_of_lt (by omega)
      simp only [this]
    · simp only [h, false_and, if_false]
  · simp only [BitVec.ult, hi, decide_false, Bool.false_eq_true, if_false]

theorem runGI_append (o : FOps) (a b : List GI) (s : GState) :
    runGI o (a ++ b) s = (runGI o a s).bind (runGI o b) := by
  simp only [runGI, List.foldlM_append]; rfl

def Opnd.Below (n : Nat) : {t : GTy} → Opnd t → Prop
  | _, .reg _ k => k < n
  | _, _ => True

theorem Opnd.Below.mono {n m : Nat} (h : n ≤ m) {t : GTy} {v : Opnd t} (hv : v.Below n) : v.Below m := by
  cases v with
  | reg t k => exact Nat.lt_of_lt_of_le hv h
  | _ => trivial

theorem Opnd.eval_congr (o : FOps) {r r' : Store Nat} {n : Nat} {t : GTy} {v : Opnd t}
    (hv : v.Below n) (h : ∀ t k, k < n → r'.get t k = r.get t k) : v.eval o r' = v.eval o r := by
  cases v with
  | reg t k => exact h t k hv
  | _ => rfl

theorem lowerE_next {t : GTy} (e : GE t) (n : Nat) :
    n ≤ (lowerE e n).2.2 ∧ (lowerE e n).2.1.Below (lowerE e n).2.2 := by
  induction e generalizing n with
  | var | i32 | u64 | f32 | i64 | f64 | u8 | size => simp [lowerE, Opnd.Below]
  | neg _ a ih | load t arr len a ih | conv _ _ a ih | bits _ _ a ih =>
    have := ih n
    simp only [lowerE, Opnd.Below]; exact ⟨Nat.le_succ_of_le this.1, Nat.lt_succ_self _⟩
  | fma a b c iha ihb ihc =>
    simp only [lowerE, Opnd.Below]
    exact ⟨Nat.le_succ_of_le (Nat.le_trans (iha n).1 (Nat.le_trans (ihb _).1 (ihc _).1)), Nat.lt_succ_self _⟩
  | bin _ op a b iha ihb | cmp _ op a b iha ihb =>
    simp only [lowerE, Opnd.Below]
    exact ⟨Nat.le_succ_of_le (Nat.le_trans (iha n).1 (ihb _).1), Nat.lt_succ_self _⟩

theorem atLL_eq (f : Frame) (arr len : String) (i : BitVec 64) : f.atLL arr len i = f.at arr len i := by
  simp only [Frame.atLL, Frame.at, accessLL_eq]

/-- `c` computes `v` into `r`, or stops as `v` does; registers below `n`,
    locals and memory are left alone. -/
def Good (o : FOps) (s : GState) (n : Nat) (c : List GI) {t : GTy} (r : Opnd t)
    (v : Except Stop t.den) : Prop :=
  match v with
  | .error x => runGI o c s = .error x
  | .ok v => ∃ g, runGI o c s = .ok ⟨g, s.frame⟩ ∧
      (∀ t k, k < n → g.get t k = s.regs.get t k) ∧ r.eval o g = v

theorem good_un {o : FOps} {s : GState} {n : Nat} {ta t : GTy} {a : GE ta}
    (ha : Good o s n (lowerE a n).1 (lowerE a n).2.1 (a.eval o s.frame))
    (i : GI) (f : ta.den → Except Stop t.den)
    (hi : ∀ g, i.exec o ⟨g, s.frame⟩ = (f ((lowerE a n).2.1.eval o g)).map
      fun v => ⟨g.set t (lowerE a n).2.2 v, s.frame⟩) :
    Good o s n ((lowerE a n).1 ++ [i]) (.reg t (lowerE a n).2.2)
      ((a.eval o s.frame).bind f) := by
  have hn := (lowerE_next a n).1
  cases hv : a.eval o s.frame with
  | error x =>
    rw [hv] at ha
    simp only [Good, Except.bind] at ha ⊢
    rw [runGI_append, ha]; rfl
  | ok v =>
    rw [hv] at ha
    obtain ⟨g, h1, h2, h3⟩ := ha
    have hrun : runGI o ((lowerE a n).1 ++ [i]) s
        = (f v).map fun w => ⟨g.set t (lowerE a n).2.2 w, s.frame⟩ := by
      rw [runGI_append, h1]
      simp only [Except.bind, runGI, List.foldlM_cons, List.foldlM_nil, hi, h3]
      cases f v <;> rfl
    simp only [Except.bind]
    cases hf : f v with
    | error x => simp only [Good]; rw [hrun, hf]; rfl
    | ok w =>
      refine ⟨g.set t (lowerE a n).2.2 w, by rw [hrun, hf]; rfl, ?_, Store.get_set _ _ _ _⟩
      intro t' k hk
      rw [Store.get_set_ne _ _ _ _ _ _ (by omega), h2 t' k hk]

theorem good_bin {o : FOps} {s : GState} {n : Nat} {ta tb t : GTy} {a : GE ta} {b : GE tb}
    (ha : Good o s n (lowerE a n).1 (lowerE a n).2.1 (a.eval o s.frame))
    (hb : ∀ s', s'.frame = s.frame → Good o s' (lowerE a n).2.2 (lowerE b (lowerE a n).2.2).1
      (lowerE b (lowerE a n).2.2).2.1 (b.eval o s.frame))
    (i : GI) (f : ta.den → tb.den → Except Stop t.den)
    (hi : ∀ g, i.exec o ⟨g, s.frame⟩ =
      (f ((lowerE a n).2.1.eval o g) ((lowerE b (lowerE a n).2.2).2.1.eval o g)).map
        fun v => ⟨g.set t (lowerE b (lowerE a n).2.2).2.2 v, s.frame⟩) :
    Good o s n ((lowerE a n).1 ++ ((lowerE b (lowerE a n).2.2).1 ++ [i]))
      (.reg t (lowerE b (lowerE a n).2.2).2.2)
      ((a.eval o s.frame).bind fun x => (b.eval o s.frame).bind fun y => f x y) := by
  have hna := lowerE_next a n
  have hnb := (lowerE_next b (lowerE a n).2.2).1
  cases hv : a.eval o s.frame with
  | error x =>
    rw [hv] at ha
    simp only [Good, Except.bind] at ha ⊢
    rw [runGI_append, ha]; rfl
  | ok v =>
    rw [hv] at ha
    obtain ⟨g, h1, h2, h3⟩ := ha
    have hb := hb ⟨g, s.frame⟩ rfl
    simp only [Except.bind]
    cases hw : b.eval o s.frame with
    | error x =>
      rw [hw] at hb
      simp only [Good] at hb ⊢
      rw [runGI_append, h1]
      simp only [Except.bind]
      rw [runGI_append, hb]; rfl
    | ok w =>
      rw [hw] at hb
      obtain ⟨g', k1, k2, k3⟩ := hb
      have h3' : (lowerE a n).2.1.eval o g' = v := (Opnd.eval_congr o hna.2 k2).trans h3
      have hrun : runGI o ((lowerE a n).1 ++ ((lowerE b (lowerE a n).2.2).1 ++ [i])) s
          = (f v w).map fun u => ⟨g'.set t (lowerE b (lowerE a n).2.2).2.2 u, s.frame⟩ := by
        rw [runGI_append, h1]
        simp only [Except.bind]
        rw [runGI_append, k1]
        simp only [Except.bind, runGI, List.foldlM_cons, List.foldlM_nil, hi, h3', k3]
        cases f v w <;> rfl
      show Good o s n _ _ (f v w)
      cases hf : f v w with
      | error x => simp only [Good]; rw [hrun, hf]; rfl
      | ok u =>
        refine ⟨_, by rw [hrun, hf]; rfl, ?_, Store.get_set _ _ _ _⟩
        intro t' k hk
        rw [Store.get_set_ne _ _ _ _ _ _ (by omega), k2 t' k (by omega), h2 t' k hk]

/-- `fma`, the one operation on three values. -/
theorem good_fma {o : FOps} {s : GState} {n : Nat} {a b c : GE .f32}
    (ha : Good o s n (lowerE a n).1 (lowerE a n).2.1 (a.eval o s.frame))
    (hb : ∀ s', s'.frame = s.frame → Good o s' (lowerE a n).2.2 (lowerE b (lowerE a n).2.2).1
      (lowerE b (lowerE a n).2.2).2.1 (b.eval o s.frame))
    (hc : ∀ s', s'.frame = s.frame → Good o s' (lowerE b (lowerE a n).2.2).2.2
      (lowerE c (lowerE b (lowerE a n).2.2).2.2).1 (lowerE c (lowerE b (lowerE a n).2.2).2.2).2.1
      (c.eval o s.frame)) :
    Good o s n (lowerE (.fma a b c) n).1 (lowerE (.fma a b c) n).2.1
      ((GE.fma a b c).eval o s.frame) := by
  have hna := lowerE_next a n
  have hnb := lowerE_next b (lowerE a n).2.2
  have hnc := (lowerE_next c (lowerE b (lowerE a n).2.2).2.2).1
  show Good o s n ((lowerE a n).1 ++ ((lowerE b (lowerE a n).2.2).1 ++
    ((lowerE c (lowerE b (lowerE a n).2.2).2.2).1 ++ [_]))) (.reg .f32 (lowerE c (lowerE b (lowerE a n).2.2).2.2).2.2) _
  simp only [GE.eval]
  cases hv : a.eval o s.frame with
  | error x =>
    rw [hv] at ha
    show runGI o _ s = _
    rw [runGI_append, ha]; rfl
  | ok v =>
    rw [hv] at ha
    obtain ⟨g, h1, h2, h3⟩ := ha
    have hb := hb ⟨g, s.frame⟩ rfl
    cases hw : b.eval o s.frame with
    | error x =>
      rw [hw] at hb
      show runGI o _ s = _
      rw [runGI_append, h1]
      show runGI o (_ ++ _) ⟨g, s.frame⟩ = _
      rw [runGI_append, hb]; rfl
    | ok w =>
      rw [hw] at hb
      obtain ⟨g', k1, k2, k3⟩ := hb
      have hc := hc ⟨g', s.frame⟩ rfl
      cases hu : c.eval o s.frame with
      | error x =>
        rw [hu] at hc
        show runGI o _ s = _
        rw [runGI_append, h1]
        show runGI o (_ ++ _) ⟨g, s.frame⟩ = _
        rw [runGI_append, k1]
        show runGI o (_ ++ _) ⟨g', s.frame⟩ = _
        rw [runGI_append, hc]; rfl
      | ok u =>
        rw [hu] at hc
        obtain ⟨g'', j1, j2, j3⟩ := hc
        have e1 : (lowerE a n).2.1.eval o g'' = v :=
          (Opnd.eval_congr o (hna.2.mono hnb.1) j2).trans ((Opnd.eval_congr o hna.2 k2).trans h3)
        have e2 : (lowerE b (lowerE a n).2.2).2.1.eval o g'' = w := (Opnd.eval_congr o hnb.2 j2).trans k3
        refine ⟨g''.set .f32 (lowerE c (lowerE b (lowerE a n).2.2).2.2).2.2 (o.fma v w u), ?_, ?_,
          Store.get_set _ _ _ _⟩
        · rw [runGI_append, h1]
          show runGI o (_ ++ _) ⟨g, s.frame⟩ = _
          rw [runGI_append, k1]
          show runGI o (_ ++ _) ⟨g', s.frame⟩ = _
          rw [runGI_append, j1]
          show Except.ok (GState.put ⟨g'', s.frame⟩ .f32 _ (o.fma _ _ _)) = _
          rw [e1, e2, j3]; rfl
        · intro t' k hk
          have h1' := hna.1; have h2' := hnb.1
          rw [Store.get_set_ne _ _ _ _ _ _ (by omega), j2 t' k (by omega), k2 t' k (by omega), h2 t' k hk]

theorem lowerE_correct (o : FOps) {t : GTy} (e : GE t) (n : Nat)
    (s : GState) : Good o s n (lowerE e n).1 (lowerE e n).2.1 (e.eval o s.frame) := by
  induction e generalizing n s with
  | var t x =>
    refine ⟨s.regs.set t n (s.frame.vars.get t x), rfl, ?_, Store.get_set _ _ _ _⟩
    intro t' k hk
    exact Store.get_set_ne _ _ _ _ _ _ (by omega)
  | size arr len =>
    refine ⟨s.regs.set .u64 n (s.frame.size arr len), rfl, ?_, Store.get_set _ _ _ _⟩
    intro t' k hk
    exact Store.get_set_ne _ _ _ _ _ _ (by omega)
  | i32 v | u64 v | f32 v | i64 v | f64 v | u8 v => exact ⟨s.regs, rfl, fun _ _ _ => rfl, rfl⟩
  | neg t a ih => exact good_un (ta := t) (t := t) (ih n s) _ (fun x => .ok (negate o t x)) (fun _ => rfl)
  | conv a b e ih =>
    refine good_un (ta := a) (t := b) (ih n s) _ (fun x => convert o a b x) fun g => ?_
    simp only [GI.exec, bind, pure, Except.bind, Except.pure, GState.put]
    cases convert o a b ((lowerE e n).2.1.eval o g) <;> rfl
  | bits a b e ih =>
    refine good_un (ta := a) (t := b) (ih n s) _ (fun x => rebits o a b x) fun g => ?_
    simp only [GI.exec, bind, pure, Except.bind, Except.pure, GState.put]
    cases rebits o a b ((lowerE e n).2.1.eval o g) <;> rfl
  | fma a b c iha ihb ihc =>
    exact good_fma (iha n s) (fun s' h => h ▸ ihb _ s') (fun s' h => h ▸ ihc _ s')
  | load t arr len a ih =>
    refine good_un (ta := .u64) (t := t) (ih n s) _
      (fun x => (s.frame.at arr len x).bind fun l => .ok (t.ofCell (s.frame.mem.get l))) ?_
    intro g
    simp only [GI.exec, atLL_eq]
    cases s.frame.at arr len _ <;> rfl
  | bin t op a b iha ihb =>
    refine good_bin (ta := t) (tb := t) (t := t) (iha n s) (fun s' h => h ▸ ihb _ s') _ (fun x y => arith o t op x y) ?_
    intro g; simp only [GI.exec]; cases arith o t op _ _ <;> rfl
  | cmp t c a b iha ihb =>
    exact good_bin (ta := t) (tb := t) (t := .bool) (iha n s) (fun s' h => h ▸ ihb _ s') _
      (fun x y => .ok (compare o t c x y)) fun _ => rfl

/-! ### Arguments -/

def OArg.Below (n : Nat) : OArg → Prop
  | .val _ v => v.Below n
  | .ptr _ v => v.Below n

theorem lowerArgs_next (as : List GArg) (n : Nat) :
    n ≤ (lowerArgs as n).2.2 ∧ ∀ r ∈ (lowerArgs as n).2.1, r.Below (lowerArgs as n).2.2 := by
  induction as generalizing n with
  | nil => simp [lowerArgs]
  | cons a as ih =>
    cases a with
    | ptr x e =>
      have he := lowerE_next e n
      have := ih (lowerE e n).2.2
      simp only [lowerArgs, List.mem_cons]
      refine ⟨Nat.le_trans he.1 this.1, ?_⟩
      rintro r (rfl | hr)
      · exact he.2.mono this.1
      · exact this.2 r hr
    | val t e =>
      have he := lowerE_next e n
      have := ih (lowerE e n).2.2
      simp only [lowerArgs, List.mem_cons]
      refine ⟨Nat.le_trans he.1 this.1, ?_⟩
      rintro r (rfl | hr)
      · exact he.2.mono this.1
      · exact this.2 r hr

theorem lowerArgs_correct (o : FOps) (as : List GArg) (n : Nat) (s : GState) :
    match evalArgs o s.frame as with
    | .error x => runGI o (lowerArgs as n).1 s = .error x
    | .ok vs => ∃ g, runGI o (lowerArgs as n).1 s = .ok ⟨g, s.frame⟩ ∧
        (∀ t k, k < n → g.get t k = s.regs.get t k) ∧
        (lowerArgs as n).2.1.map (OArg.eval o s.frame.env g) = vs := by
  induction as generalizing n s with
  | nil => exact ⟨s.regs, rfl, fun _ _ _ => rfl, rfl⟩
  | cons a as ih =>
    cases a with
    | ptr x e =>
      have he := lowerE_correct o e n s
      have hn := lowerE_next e n
      simp only [evalArgs]
      cases hv : e.eval o s.frame with
      | error x =>
        rw [hv] at he
        show runGI o ((lowerE e n).1 ++ _) s = _
        rw [runGI_append, he]; rfl
      | ok v =>
        rw [hv] at he
        obtain ⟨g, h1, h2, h3⟩ := he
        have := ih (lowerE e n).2.2 ⟨g, s.frame⟩
        simp only at this
        cases hw : evalArgs o s.frame as with
        | error x =>
          rw [hw] at this
          show runGI o ((lowerE e n).1 ++ _) s = _
          rw [runGI_append, h1]; exact this
        | ok vs =>
          rw [hw] at this
          obtain ⟨g', k1, k2, k3⟩ := this
          refine ⟨g', ?_, ?_, ?_⟩
          · show runGI o ((lowerE e n).1 ++ _) s = _
            rw [runGI_append, h1]; exact k1
          · exact fun t k hk => (k2 t k (Nat.lt_of_lt_of_le hk hn.1)).trans (h2 t k hk)
          · simp only [lowerArgs, List.map_cons, k3, OArg.eval, Opnd.eval_congr o hn.2 k2, h3]
    | val t e =>
      have he := lowerE_correct o e n s
      have hn := lowerE_next e n
      simp only [evalArgs]
      cases hv : e.eval o s.frame with
      | error x =>
        rw [hv] at he
        show runGI o ((lowerE e n).1 ++ _) s = _
        rw [runGI_append, he]; rfl
      | ok v =>
        rw [hv] at he
        obtain ⟨g, h1, h2, h3⟩ := he
        have := ih (lowerE e n).2.2 ⟨g, s.frame⟩
        simp only at this
        cases hw : evalArgs o s.frame as with
        | error x =>
          rw [hw] at this
          show runGI o ((lowerE e n).1 ++ _) s = _
          rw [runGI_append, h1]; exact this
        | ok vs =>
          rw [hw] at this
          obtain ⟨g', k1, k2, k3⟩ := this
          refine ⟨g', ?_, ?_, ?_⟩
          · show runGI o ((lowerE e n).1 ++ _) s = _
            rw [runGI_append, h1]; exact k1
          · exact fun t k hk => (k2 t k (Nat.lt_of_lt_of_le hk hn.1)).trans (h2 t k hk)
          · simp only [lowerArgs, List.map_cons, k3, OArg.eval, Opnd.eval_congr o hn.2 k2, h3]

/-! ### More patience changes no answer -/

theorem enter_mono {o : FOps} {p : Prog} {b b' : Fn → Frame → Option Outcome}
    (h : ∀ fn f r, b fn f = some r → b' fn f = some r) {f : String} {vs : List ArgV}
    {m : Mem Cell} {r : Outcome} (hr : p.enter o b f vs m = some r) :
    p.enter o b' f vs m = some r := by
  unfold Prog.enter at hr ⊢
  cases hl : p.lookup f with
  | none => rw [hl] at hr; exact hr
  | some d =>
    rw [hl] at hr
    cases d with
    | kernel k => exact hr
    | sys => exact hr
    | fn fn =>
      simp only [Fn.scoped] at hr ⊢
      split at hr
      · exact hr
      · next env m' _ =>
        obtain ⟨r', h1, h2⟩ := Option.map_eq_some_iff.mp hr
        exact Option.map_eq_some_iff.mpr ⟨r', h _ _ _ h1, h2⟩

theorem exec_mono (o : FOps) (p : Prog) (n : Nat) :
    ∀ (bs : List GBlock) (l : Nat) (s : GState) (r : Outcome),
      execFlow o p n bs l s = some r → execFlow o p (n + 1) bs l s = some r := by
  induction n with
  | zero => intro bs l s r h; exact absurd h (by simp [execFlow])
  | succ n ih =>
    intro bs l s r h
    rw [execFlow] at h ⊢
    cases hb : bs.find? (·.label = l) with
    | none => rw [hb] at h; exact h
    | some b =>
      rw [hb] at h
      simp only at h ⊢
      cases hc : runGI o b.code s with
      | error e => rw [hc] at h; exact h
      | ok s' =>
        rw [hc] at h
        simp only at h ⊢
        cases ht : b.term with
        | jmp l' => rw [ht] at h; exact ih _ _ _ _ h
        | cbr c t e => rw [ht] at h; exact ih _ _ _ _ h
        | ret | retv | retp | hand | trap => rw [ht] at h; exact h
        | call c args next =>
          rw [ht] at h
          simp only at h ⊢
          split at h
          · next hl =>
            rw [if_pos hl]
            split at h
            · exact absurd h (by simp)
            · next he => rw [enter_mono (fun _ _ _ => ih _ _ _ _) he]; exact h
            · next he =>
              rw [enter_mono (fun _ _ _ => ih _ _ _ _) he]
              simp only at h ⊢
              split at h
              · exact h
              · exact ih _ _ _ _ h
          · next hl => rw [if_neg hl]; exact h

theorem exec_le (o : FOps) (p : Prog) {n m : Nat} (h : n ≤ m) {bs : List GBlock}
    {l : Nat} {s : GState} {r : Outcome} (hr : execFlow o p n bs l s = some r) :
    execFlow o p m bs l s = some r := by
  induction h with
  | refl => exact hr
  | step _ ih => exact exec_mono o p _ _ _ _ _ ih

theorem flow_le (o : FOps) (p : Prog) {n m : Nat} (h : n ≤ m) {f : String} {vs : List ArgV}
    {mem : Mem Cell} {r : Outcome} (hr : p.flow o n f vs mem = some r) :
    p.flow o m f vs mem = some r :=
  enter_mono (fun _ _ _ => exec_le o p h) hr

def CallSem.le (a b : CallSem) : Prop := ∀ f vs m r, a f vs m = some r → b f vs m = some r

theorem loop_mono {c : Frame → Except Stop Bool} {b b' : Frame → Option Res}
    (hb : ∀ f r, b f = some r → b' f = some r) {n n' : Nat} (hn : n ≤ n') {f : Frame} {r : Res}
    (h : loop c b n f = some r) : loop c b' n' f = some r := by
  induction n generalizing n' f with
  | zero => exact absurd h (by simp [loop])
  | succ n ih =>
    obtain ⟨n', rfl⟩ : ∃ k, n' = k + 1 := ⟨n' - 1, by omega⟩
    rw [loop] at h ⊢
    cases hc : c f with
    | error x => rw [hc] at h; exact h
    | ok v =>
      rw [hc] at h
      cases v with
      | false => exact h
      | true =>
        simp only at h ⊢
        cases hr : b f with
        | none => rw [hr] at h; exact absurd h (by simp)
        | some r' =>
          rw [hr] at h
          rw [hb f r' hr]
          cases r' with
          | norm f' => exact ih (by omega) h
          | stop _ => exact h

theorem eval_mono (o : FOps) {S S' : CallSem} (hS : S.le S') {n n' : Nat} (hn : n ≤ n')
    (st : GS) {f : Frame} {r : Res} (h : st.eval o S n f = some r) :
    st.eval o S' n' f = some r := by
  induction st generalizing f r with
  | skip | ret | set | store | retv | retp | hand | name | lit | join | grow | assume | alloc | «open» | close => exact h
  | seq a b iha ihb =>
    simp only [GS.eval] at h ⊢
    cases ha : a.eval o S n f with
    | none => rw [ha] at h; exact absurd h (by simp)
    | some r' =>
      rw [ha] at h
      rw [iha ha]
      cases r' with
      | norm f' => exact ihb h
      | stop _ => exact h
  | ite c a b iha ihb =>
    simp only [GS.eval] at h ⊢
    split at h
    · exact h
    · exact iha h
    · exact ihb h
  | «while» c b ih => exact loop_mono (fun _ _ => ih) hn h
  | call c =>
    simp only [GS.eval] at h ⊢
    split at h
    · exact h
    · split at h
      · next hl =>
        rw [if_pos hl]
        split at h
        · exact absurd h (by simp)
        · next he => rw [hS _ _ _ _ he]; exact h
        · next he => rw [hS _ _ _ _ he]; exact h
      · next hl => rw [if_neg hl]; exact h

theorem run_mono (o : FOps) {S S' : CallSem} (hS : S.le S') {n n' : Nat} (hn : n ≤ n')
    (fn : Fn) {f : Frame} {r : Outcome} (h : fn.run o S n f = some r) :
    fn.run o S' n' f = some r := by
  unfold Fn.run at h ⊢
  cases hb : fn.body.eval o S n f with
  | none => rw [hb] at h; exact absurd h (by simp)
  | some r' => rw [hb] at h; rw [eval_mono o hS hn fn.body hb]; exact h

theorem call_mono (o : FOps) (p : Prog) (n : Nat) : (p.call o n).le (p.call o (n + 1)) := by
  induction n with
  | zero => intro f vs m r h; exact absurd h (by simp [Prog.call])
  | succ n ih =>
    intro f vs m r h
    exact enter_mono (fun fn f r => run_mono o ih (by omega) fn) h

theorem call_le (o : FOps) (p : Prog) {n m : Nat} (h : n ≤ m) : (p.call o n).le (p.call o m) := by
  induction h with
  | refl => exact fun _ _ _ _ h => h
  | step _ ih => exact fun f vs m r h => call_mono o p _ f vs m r (ih f vs m r h)

/-! ### Single blocks -/

def Has (p bs : List GBlock) : Prop := ∀ b ∈ bs, p.find? (·.label = b.label) = some b

theorem Has.left {p a b : List GBlock} (h : Has p (a ++ b)) : Has p a :=
  fun x hx => h x (List.mem_append_left _ hx)
theorem Has.right {p a b : List GBlock} (h : Has p (a ++ b)) : Has p b :=
  fun x hx => h x (List.mem_append_right _ hx)
theorem Has.head {p : List GBlock} {a : GBlock} {b : List GBlock} (h : Has p (a :: b)) : Has p [a] :=
  fun x hx => h x (by simp only [List.mem_singleton] at hx; simp [hx])
theorem Has.tail {p : List GBlock} {a : GBlock} {b : List GBlock} (h : Has p (a :: b)) : Has p b :=
  fun x hx => h x (by simp [hx])

theorem step_ok {o : FOps} {p : Prog} {bs : List GBlock} {b : GBlock} (hb : Has bs [b])
    {s s' : GState} (hc : runGI o b.code s = .ok s') (m : Nat) :
    execFlow o p (m + 1) bs b.label s =
      match b.term with
      | .jmp l => execFlow o p m bs l s'
      | .cbr c t e => execFlow o p m bs (if c.eval o s'.regs then t else e) s'
      | .ret => some (.ok (none, s'.frame.mem))
      | .retv t v => some (.ok (some (.val t (v.eval o s'.regs)), s'.frame.mem))
      | .retp arr len off n => some (s'.frame.part arr len off n)
      | .hand v xs more => some (s'.frame.hand v xs more)
      | .trap => some (.error .trap)
      | .call c args next =>
        if s'.frame.mayPass c (args.map (OArg.eval o s'.frame.env s'.regs)) then
          match p.flow o m c.fn (args.map (OArg.eval o s'.frame.env s'.regs)) s'.frame.mem with
          | none => none
          | some (.error e) => some (.error e)
          | some (.ok (v, mem)) =>
            match s'.frame.receive c v mem with
            | .error e => some (.error e)
            | .ok f => execFlow o p m bs next { s' with frame := f }
        else some (.error .trap) := by
  rw [execFlow, hb b (by simp)]
  simp only [hc]
  cases b.term <;> rfl

theorem step_err {o : FOps} {p : Prog} {bs : List GBlock} {b : GBlock} (hb : Has bs [b])
    {s : GState} {x : Stop} (hc : runGI o b.code s = .error x) (m : Nat) :
    execFlow o p (m + 1) bs b.label s = some (.error x) := by
  rw [execFlow, hb b (by simp)]
  simp only [hc]

/-- A block that tests a condition and branches. -/
theorem branch {o : FOps} {p : Prog} {bs : List GBlock} {l t e : Nat} {c : GE .bool}
    (hb : Has bs [⟨l, (lowerE c 0).1, .cbr (lowerE c 0).2.1 t e⟩]) (s : GState) :
    match c.eval o s.frame with
    | .error x => ∀ m, execFlow o p (m + 1) bs l s = some (.error x)
    | .ok v => ∃ g, ∀ m, execFlow o p (m + 1) bs l s
        = execFlow o p m bs (if v then t else e) ⟨g, s.frame⟩ := by
  have h := lowerE_correct o c 0 s
  cases hv : c.eval o s.frame with
  | error x => rw [hv] at h; exact step_err hb h
  | ok v =>
    rw [hv] at h
    obtain ⟨g, h1, _, h3⟩ := h
    refine ⟨g, fun m => ?_⟩
    have := step_ok (p := p) hb h1 m
    simp only [h3] at this
    exact this

/-- The one-block statements: what their block does, against what they mean. -/
def GS.simple : GS → Prop
  | .skip | .ret | .set .. | .store .. | .retv .. | .retp .. | .hand .. | .name .. | .lit .. | .join .. | .grow .. | .assume .. | .alloc .. | .open _ | .close _ => True
  | _ => False

theorem simple_block {o : FOps} {p : Prog} {bs : List GBlock} {S : CallSem} (st : GS)
    (hst : st.simple) (l e k n : Nat) (hp : Has bs (lowerS st l e k).1) (s : GState) :
    (∃ r, st.eval o S n s.frame = some (.stop r) ∧
      ∀ m, execFlow o p (m + 1) bs l s = some r) ∨
    (∃ f g, st.eval o S n s.frame = some (.norm f) ∧
      ∀ m, execFlow o p (m + 1) bs l s = execFlow o p m bs e ⟨g, f⟩) := by
  cases st with
  | skip => exact .inr ⟨_, s.regs, rfl, fun m => step_ok hp rfl m⟩
  | ret => exact .inl ⟨_, rfl, fun m => step_ok hp rfl m⟩
  | seq | ite | «while» | call => exact absurd hst (by simp [GS.simple])
  | set t x v =>
    have h := lowerE_correct o v 0 s
    simp only [GS.eval]
    cases hv : v.eval o s.frame with
    | error x =>
      rw [hv] at h
      refine .inl ⟨_, rfl, step_err hp ?_⟩
      show runGI o ((lowerE v 0).1 ++ _) s = _
      rw [runGI_append, h]; rfl
    | ok w =>
      rw [hv] at h
      obtain ⟨g, h1, _, h3⟩ := h
      refine .inr ⟨_, g, rfl, step_ok hp ?_⟩
      show runGI o ((lowerE v 0).1 ++ _) s = _
      rw [runGI_append, h1]
      simp only [Except.bind, runGI, List.foldlM_cons, List.foldlM_nil, GI.exec, h3]; rfl
  | retv t v =>
    have h := lowerE_correct o v 0 s
    simp only [GS.eval]
    cases hv : v.eval o s.frame with
    | error x => rw [hv] at h; exact .inl ⟨_, rfl, step_err hp h⟩
    | ok w =>
      rw [hv] at h
      obtain ⟨g, h1, _, h3⟩ := h
      refine .inl ⟨_, rfl, fun m => ?_⟩
      have := step_ok (p := p) hp h1 m
      simp only [h3] at this
      exact this
  | alloc lv t x v =>
    have h := lowerE_correct o v 0 s
    simp only [GS.eval]
    cases hv : v.eval o s.frame with
    | error x =>
      rw [hv] at h
      refine .inl ⟨_, rfl, step_err hp ?_⟩
      show runGI o ((lowerE v 0).1 ++ _) s = _
      rw [runGI_append, h]; rfl
    | ok w =>
      rw [hv] at h
      obtain ⟨g, h1, _, h3⟩ := h
      have hrun : runGI o ((lowerE v 0).1 ++ [.alloc lv t x (lowerE v 0).2.1]) s
          = (s.frame.alloc lv x w).map fun f => ⟨g, f⟩ := by
        rw [runGI_append, h1]
        simp only [Except.bind, runGI, List.foldlM_cons, List.foldlM_nil, GI.exec, h3]
        cases s.frame.alloc lv x w <;> rfl
      cases ha : s.frame.alloc lv x w with
      | error x =>
        rw [ha] at hrun
        exact .inl ⟨.error x, by simp only [bind, Except.bind, ha]; rfl, step_err hp hrun⟩
      | ok q =>
        rw [ha] at hrun
        exact .inr ⟨_, g, by simp only [bind, Except.bind, ha]; rfl, step_ok hp hrun⟩
  | retp arr len off n => exact .inl ⟨_, rfl, fun m => step_ok hp rfl m⟩
  | hand v xs => exact .inl ⟨_, rfl, fun m => step_ok hp rfl m⟩
  | name lv t x a an =>
    have hrun : runGI o [.name lv t x a an] s = (s.frame.name lv x a an).map fun f => ⟨s.regs, f⟩ := by
      simp only [runGI, List.foldlM_cons, List.foldlM_nil, GI.exec]
      cases s.frame.name lv x a an <;> rfl
    simp only [GS.eval]
    cases ha : s.frame.name lv x a an with
    | error x => rw [ha] at hrun; exact .inl ⟨.error x, rfl, step_err hp hrun⟩
    | ok q => rw [ha] at hrun; exact .inr ⟨_, s.regs, rfl, step_ok hp hrun⟩
  | lit lv x d =>
    have hrun : runGI o [.lit lv x d] s = (s.frame.lit lv x d).map fun f => ⟨s.regs, f⟩ := by
      simp only [runGI, List.foldlM_cons, List.foldlM_nil, GI.exec]
      cases s.frame.lit lv x d <;> rfl
    simp only [GS.eval]
    cases ha : s.frame.lit lv x d with
    | error x => rw [ha] at hrun; exact .inl ⟨.error x, rfl, step_err hp hrun⟩
    | ok q => rw [ha] at hrun; exact .inr ⟨_, s.regs, rfl, step_ok hp hrun⟩
  | join lv x a an b bn =>
    have hrun : runGI o [.join lv x a an b bn] s = (s.frame.join lv x a an b bn).map fun f => ⟨s.regs, f⟩ := by
      simp only [runGI, List.foldlM_cons, List.foldlM_nil, GI.exec]
      cases s.frame.join lv x a an b bn <;> rfl
    simp only [GS.eval]
    cases ha : s.frame.join lv x a an b bn with
    | error x => rw [ha] at hrun; exact .inl ⟨.error x, rfl, step_err hp hrun⟩
    | ok q => rw [ha] at hrun; exact .inr ⟨_, s.regs, rfl, step_ok hp hrun⟩
  | grow lv t x n =>
    have hrun : runGI o [.grow lv t x n] s = (s.frame.grow lv x n).map fun f => ⟨s.regs, f⟩ := by
      simp only [runGI, List.foldlM_cons, List.foldlM_nil, GI.exec]
      cases s.frame.grow lv x n <;> rfl
    simp only [GS.eval]
    cases ha : s.frame.grow lv x n with
    | error x => rw [ha] at hrun; exact .inl ⟨.error x, rfl, step_err hp hrun⟩
    | ok q => rw [ha] at hrun; exact .inr ⟨_, s.regs, rfl, step_ok hp hrun⟩
  | assume a b =>
    simp only [GS.eval]
    by_cases h : (s.frame.vars.get .u64 a).toNat ≤ (s.frame.vars.get .u64 b).toNat
    · exact .inr ⟨s.frame, s.regs, by simp only [h, if_true, Res.ofExcept], step_ok hp (by
        simp only [runGI, List.foldlM_cons, List.foldlM_nil, GI.exec, h, if_true]; rfl)⟩
    · exact .inl ⟨.error .wild, by simp only [h, if_false, Res.ofExcept], step_err hp (by
        simp only [runGI, List.foldlM_cons, List.foldlM_nil, GI.exec, h, if_false]; rfl)⟩
  | «open» lv =>
    have hrun : runGI o [.open lv] s = (s.frame.open lv).map fun f => ⟨s.regs, f⟩ := by
      simp only [runGI, List.foldlM_cons, List.foldlM_nil, GI.exec]
      cases s.frame.open lv <;> rfl
    simp only [GS.eval]
    cases ha : s.frame.open lv with
    | error x => rw [ha] at hrun; exact .inl ⟨.error x, rfl, step_err hp hrun⟩
    | ok q => rw [ha] at hrun; exact .inr ⟨_, s.regs, rfl, step_ok hp hrun⟩
  | close lv =>
    have hrun : runGI o [.close lv] s = (s.frame.close lv).map fun f => ⟨s.regs, f⟩ := by
      simp only [runGI, List.foldlM_cons, List.foldlM_nil, GI.exec]
      cases s.frame.close lv <;> rfl
    simp only [GS.eval]
    cases ha : s.frame.close lv with
    | error x => rw [ha] at hrun; exact .inl ⟨.error x, rfl, step_err hp hrun⟩
    | ok q => rw [ha] at hrun; exact .inr ⟨_, s.regs, rfl, step_ok hp hrun⟩
  | store t arr len i v =>
    have h := lowerE_correct o i 0 s
    simp only [GS.eval]
    cases hi : i.eval o s.frame with
    | error x =>
      rw [hi] at h
      refine .inl ⟨_, rfl, step_err hp ?_⟩
      show runGI o ((lowerE i 0).1 ++ _) s = _
      rw [runGI_append, h]; rfl
    | ok a =>
      rw [hi] at h
      obtain ⟨g, h1, _, h3⟩ := h
      have h' := lowerE_correct o v (lowerE i 0).2.2 ⟨g, s.frame⟩
      simp only at h'
      cases hv : v.eval o s.frame with
      | error x =>
        rw [hv] at h'
        refine .inl ⟨_, rfl, step_err hp ?_⟩
        show runGI o ((lowerE i 0).1 ++ ((lowerE v (lowerE i 0).2.2).1 ++ _)) s = _
        rw [runGI_append, h1]
        show runGI o ((lowerE v (lowerE i 0).2.2).1 ++ _) ⟨g, s.frame⟩ = _
        rw [runGI_append, h']; rfl
      | ok w =>
        rw [hv] at h'
        obtain ⟨g', k1, k2, k3⟩ := h'
        have h3' := (Opnd.eval_congr o (lowerE_next i 0).2 k2).trans h3
        have hrun : runGI o ((lowerE i 0).1 ++ ((lowerE v (lowerE i 0).2.2).1 ++
            [.store t arr len (lowerE i 0).2.1 (lowerE v (lowerE i 0).2.2).2.1])) s
            = (s.frame.at arr len a).map fun q =>
              ⟨g', { s.frame with mem := s.frame.mem.set q (t.toCell w) }⟩ := by
          rw [runGI_append, h1]
          show runGI o ((lowerE v (lowerE i 0).2.2).1 ++ _) ⟨g, s.frame⟩ = _
          rw [runGI_append, k1]
          simp only [Except.bind, runGI, List.foldlM_cons, List.foldlM_nil, GI.exec, h3', k3, atLL_eq]
          cases s.frame.at arr len a <;> rfl
        cases ha : s.frame.at arr len a with
        | error x =>
          rw [ha] at hrun
          refine .inl ⟨.error x, ?_, step_err hp hrun⟩
          simp only [bind, Except.bind, ha]; rfl
        | ok q =>
          rw [ha] at hrun
          refine .inr ⟨_, g', ?_, step_ok hp hrun⟩
          simp only [bind, Except.bind, ha]; rfl

/-! ### If the source settles, so do the blocks -/

def Does (o : FOps) (p : Prog) (bs : List GBlock) (l e : Nat) (s : GState) : Res → Prop
  | .norm f => ∃ g, ∀ m r, execFlow o p m bs e ⟨g, f⟩ = some r →
      ∃ m', execFlow o p m' bs l s = some r
  | .stop r => ∃ m, execFlow o p m bs l s = some r

theorem Does.after {o : FOps} {p : Prog} {bs : List GBlock} {l l' e : Nat} {s s' : GState}
    (h : ∀ m r, execFlow o p m bs l' s' = some r → ∃ m', execFlow o p m' bs l s = some r)
    {r : Res} (hr : Does o p bs l' e s' r) : Does o p bs l e s r := by
  cases r with
  | norm f =>
    obtain ⟨g, hg⟩ := hr
    exact ⟨g, fun m r hm => let ⟨m', hm'⟩ := hg m r hm; h m' r hm'⟩
  | stop r => obtain ⟨m, hm⟩ := hr; exact h m r hm

theorem forward_simple {o : FOps} {p : Prog} {bs : List GBlock} {S : CallSem} {st : GS}
    (hst : st.simple) {l e k n : Nat} (hp : Has bs (lowerS st l e k).1) {s : GState} {res : Res}
    (h : st.eval o S n s.frame = some res) : Does o p bs l e s res := by
  rcases simple_block (o := o) (p := p) (S := S) st hst l e k n hp s with
    ⟨r, h1, h2⟩ | ⟨f, g, h1, h2⟩
  · rw [h1] at h; simp only [Option.some.injEq] at h; subst h; exact ⟨1, h2 0⟩
  · rw [h1] at h; simp only [Option.some.injEq] at h; subst h
    exact ⟨g, fun m r hm => ⟨m + 1, by rw [h2]; exact hm⟩⟩

theorem forward_loop {o : FOps} {p : Prog} {bs : List GBlock} {l b e : Nat} {c : GE .bool}
    {body : Frame → Option Res}
    (hh : Has bs [⟨l, (lowerE c 0).1, .cbr (lowerE c 0).2.1 b e⟩])
    (hbody : ∀ s res, body s.frame = some res → Does o p bs b l s res) (n : Nat) (s : GState)
    (res : Res) (h : loop (fun f => c.eval o f) body n s.frame = some res) :
    Does o p bs l e s res := by
  induction n generalizing s with
  | zero => exact absurd h (by simp [loop])
  | succ n ih =>
    have hbr := branch (o := o) (p := p) hh s
    rw [loop] at h
    cases hv : c.eval o s.frame with
    | error x =>
      rw [hv] at h hbr
      simp only [Option.some.injEq] at h; subst h; exact ⟨1, hbr 0⟩
    | ok v =>
      rw [hv] at h hbr
      obtain ⟨g, hg⟩ := hbr
      cases v with
      | false =>
        simp only [Option.some.injEq] at h; subst h
        exact ⟨g, fun m r hm => ⟨m + 1, by rw [hg]; exact hm⟩⟩
      | true =>
        simp only at h
        refine Does.after (l' := b) (s' := ⟨g, s.frame⟩) (fun m r hm => ⟨m + 1, by rw [hg]; exact hm⟩) ?_
        cases hr : body s.frame with
        | none => rw [hr] at h; exact absurd h (by simp)
        | some r' =>
          rw [hr] at h
          have hb := hbody ⟨g, s.frame⟩ r' hr
          cases r' with
          | stop r => simp only [Option.some.injEq] at h; subst h; exact hb
          | norm f =>
            obtain ⟨g', hg'⟩ := hb
            exact Does.after hg' (ih ⟨g', f⟩ h)

theorem forward {o : FOps} {p : Prog} {bs : List GBlock} {S : CallSem}
    (hS : ∀ f vs m r, S f vs m = some r → ∃ k, p.flow o k f vs m = some r) (n : Nat) (st : GS)
    (l e k : Nat) (hp : Has bs (lowerS st l e k).1) (s : GState) (res : Res)
    (h : st.eval o S n s.frame = some res) : Does o p bs l e s res := by
  induction st generalizing l e k s res with
  | skip | ret | set | store | retv | retp | hand | name | lit | join | grow | assume | alloc | «open» | close => exact forward_simple (by trivial) hp h
  | seq a b iha ihb =>
    simp only [GS.eval] at h
    cases ha : a.eval o S n s.frame with
    | none => rw [ha] at h; exact absurd h (by simp)
    | some r' =>
      rw [ha] at h
      have ha := iha l k (k + 1) hp.left s r' ha
      cases r' with
      | stop r => simp only [Option.some.injEq] at h; subst h; exact ha
      | norm f =>
        obtain ⟨g, hg⟩ := ha
        exact Does.after hg (ihb k e _ hp.right ⟨g, f⟩ res h)
  | ite c a b iha ihb =>
    have hbr := branch (o := o) (p := p) hp.head s
    simp only [GS.eval] at h
    cases hv : c.eval o s.frame with
    | error x =>
      rw [hv] at h hbr
      simp only [Option.some.injEq] at h; subst h; exact ⟨1, hbr 0⟩
    | ok v =>
      rw [hv] at h hbr
      obtain ⟨g, hg⟩ := hbr
      cases v with
      | true =>
        exact Does.after (fun m r hm => ⟨m + 1, by rw [hg]; exact hm⟩)
          (iha k e _ hp.tail.left ⟨g, s.frame⟩ res h)
      | false =>
        exact Does.after (fun m r hm => ⟨m + 1, by rw [hg]; exact hm⟩)
          (ihb (k + 1) e _ hp.tail.right ⟨g, s.frame⟩ res h)
  | «while» c b ih =>
    exact forward_loop hp.head (fun s res h => ih k l _ hp.tail s res h) n s res h
  | call c =>
    have ha := lowerArgs_correct o c.args 0 s
    simp only [GS.eval] at h
    cases hv : evalArgs o s.frame c.args with
    | error x =>
      rw [hv] at h ha
      simp only [Option.some.injEq] at h; subst h; exact ⟨1, step_err hp ha 0⟩
    | ok vs =>
      rw [hv] at h ha
      obtain ⟨g, h1, _, h3⟩ := ha
      have hstep := fun m => step_ok (p := p) hp h1 m
      simp only [h3] at hstep
      simp only at h
      split at h
      · next hl =>
        simp only [hl, if_true] at hstep
        split at h
        · exact absurd h (by simp)
        · next x he =>
          simp only [Option.some.injEq] at h; subst h
          obtain ⟨m, hm⟩ := hS _ _ _ _ he
          exact ⟨m + 1, by rw [hstep, hm]⟩
        · next v mem he =>
          simp only [Option.some.injEq] at h; subst h
          obtain ⟨m, hm⟩ := hS _ _ _ _ he
          cases hq : s.frame.receive c v mem with
          | error x => exact ⟨m + 1, by rw [hstep, hm]; simp only [hq]⟩
          | ok f =>
            refine ⟨g, fun m' r hr => ⟨max m m' + 1, ?_⟩⟩
            rw [hstep, flow_le o p (Nat.le_max_left m m') hm]
            simp only [hq]
            exact exec_le o p (Nat.le_max_right m m') hr
      · next hl =>
        simp only [hl, Bool.false_eq_true, if_false] at hstep
        simp only [Option.some.injEq] at h; subst h
        exact ⟨1, hstep 0⟩

/-! ### If the blocks settle, so does the source -/

/-- The source got to `res`, and what was left of the run went on from there. -/
def Went (o : FOps) (p : Prog) (bs : List GBlock) (e m : Nat) (r : Outcome) : Res → Prop
  | .norm f => ∃ m' g, m' < m ∧ execFlow o p m' bs e ⟨g, f⟩ = some r
  | .stop r' => r = r'

def Back (o : FOps) (p : Prog) (m : Nat) : Prop :=
  ∀ (bs : List GBlock) (st : GS) (l e k : Nat) (s : GState) (r : Outcome),
    Has bs (lowerS st l e k).1 → execFlow o p m bs l s = some r →
    ∃ n res, st.eval o (p.call o n) n s.frame = some res ∧ Went o p bs e m r res

theorem Went.weaken {o : FOps} {p : Prog} {bs : List GBlock} {e m m' : Nat} {r : Outcome}
    {res : Res} (h : Went o p bs e m r res) (hm : m ≤ m') : Went o p bs e m' r res := by
  cases res with
  | stop _ => exact h
  | norm f => obtain ⟨k, g, h1, h2⟩ := h; exact ⟨k, g, by omega, h2⟩

/-! ### Labels -/

theorem lowerS_labels (st : GS) (l e k : Nat) :
    k ≤ (lowerS st l e k).2 ∧
    ∀ b ∈ (lowerS st l e k).1, b.label = l ∨ (k ≤ b.label ∧ b.label < (lowerS st l e k).2) := by
  induction st generalizing l e k with
  | skip | ret | set | store | retv | retp | hand | name | lit | join | grow | assume | call | alloc | «open» | close => simp [lowerS]
  | seq a b iha ihb =>
    have ha := iha l k (k + 1)
    have hb := ihb k e (lowerS a l k (k + 1)).2
    simp only [lowerS, List.mem_append]
    refine ⟨by omega, ?_⟩
    rintro x (hx | hx)
    · have := ha.2 x hx; omega
    · have := hb.2 x hx; omega
  | ite c a b iha ihb =>
    have ha := iha k e (k + 2)
    have hb := ihb (k + 1) e (lowerS a k e (k + 2)).2
    simp only [lowerS, List.mem_cons, List.mem_append]
    refine ⟨by omega, ?_⟩
    rintro x (rfl | hx | hx)
    · exact .inl rfl
    · have := ha.2 x hx; omega
    · have := hb.2 x hx; omega
  | «while» c b ih =>
    have hb := ih k l (k + 1)
    simp only [lowerS, List.mem_cons]
    refine ⟨by omega, ?_⟩
    rintro x (rfl | hx)
    · exact .inl rfl
    · have := hb.2 x hx; omega

theorem nodup_append_labels {a b : List GBlock} (ha : (a.map (·.label)).Nodup)
    (hb : (b.map (·.label)).Nodup) (h : ∀ x ∈ a, ∀ y ∈ b, x.label ≠ y.label) :
    ((a ++ b).map (·.label)).Nodup := by
  rw [List.map_append, List.nodup_append]
  refine ⟨ha, hb, ?_⟩
  intro x hx y hy
  obtain ⟨u, hu, rfl⟩ := List.mem_map.mp hx
  obtain ⟨v, hv, rfl⟩ := List.mem_map.mp hy
  exact h u hu v hv

theorem lowerS_nodup (st : GS) (l e k : Nat) (hl : l < k) :
    ((lowerS st l e k).1.map (·.label)).Nodup := by
  induction st generalizing l e k with
  | skip | ret | set | store | retv | retp | hand | name | lit | join | grow | assume | call | alloc | «open» | close => simp [lowerS]
  | seq a b iha ihb =>
    have ha := lowerS_labels a l k (k + 1)
    have hb := lowerS_labels b k e (lowerS a l k (k + 1)).2
    refine nodup_append_labels (iha _ _ _ (by omega)) (ihb _ _ _ (by omega)) ?_
    intro x hx y hy
    have := ha.2 x hx; have := hb.2 y hy; omega
  | ite c a b iha ihb =>
    have ha := lowerS_labels a k e (k + 2)
    have hb := lowerS_labels b (k + 1) e (lowerS a k e (k + 2)).2
    simp only [lowerS, List.map_cons, List.nodup_cons]
    refine ⟨?_, nodup_append_labels (iha _ _ _ (by omega)) (ihb _ _ _ (by omega)) ?_⟩
    · intro hm
      obtain ⟨x, hx, he⟩ := List.mem_map.mp hm
      rcases List.mem_append.mp hx with hx | hx
      · have := ha.2 x hx; omega
      · have := hb.2 x hx; omega
    · intro x hx y hy
      have := ha.2 x hx; have := hb.2 y hy; omega
  | «while» c b ih =>
    have hb := lowerS_labels b k l (k + 1)
    simp only [lowerS, List.map_cons, List.nodup_cons]
    refine ⟨?_, ih _ _ _ (by omega)⟩
    intro hm
    obtain ⟨x, hx, he⟩ := List.mem_map.mp hm
    have := hb.2 x hx; omega

theorem has_self {p : List GBlock} (h : (p.map (·.label)).Nodup) : Has p p := by
  induction p with
  | nil => intro b hb; simp at hb
  | cons x xs ih =>
    rw [List.map_cons, List.nodup_cons] at h
    intro b hb
    rcases List.mem_cons.mp hb with rfl | hb
    · simp
    · have : x.label ≠ b.label := fun e => h.1 (e ▸ List.mem_map_of_mem hb)
      rw [List.find?_cons_of_neg (by simpa using this)]
      exact ih h.2 b hb

theorem lowerFn_has (fn : Fn) : Has (lowerFn fn) (lowerFn fn) := by
  apply has_self
  simp only [lowerFn, List.map_cons, List.nodup_cons]
  refine ⟨?_, lowerS_nodup fn.body 0 1 2 (by omega)⟩
  intro hm
  obtain ⟨x, hx, he⟩ := List.mem_map.mp hm
  have := (lowerS_labels fn.body 0 1 2).2 x hx; omega

theorem fallOff_step (o : FOps) (p : Prog) (fn : Fn) (g : Store Nat) (f : Frame) (m : Nat) :
    execFlow o p (m + 1) (lowerFn fn) 1 ⟨g, f⟩ = some (fallOff fn f) := by
  have := step_ok (o := o) (p := p) (s := ⟨g, f⟩) (lowerFn_has fn).head rfl m
  rw [this]
  unfold fallOff
  cases fn.ret <;> cases fn.gives <;> cases fn.hands <;> rfl

theorem run_back {o : FOps} {p : Prog} {m : Nat} (H : Back o p m) (fn : Fn) (s : GState)
    (r : Outcome) (h : execFlow o p m (lowerFn fn) 0 s = some r) :
    ∃ n, fn.run o (p.call o n) n s.frame = some r := by
  obtain ⟨n, res, h1, h2⟩ := H _ fn.body 0 1 2 s r (lowerFn_has fn).tail h
  refine ⟨n, ?_⟩
  unfold Fn.run
  rw [h1]
  cases res with
  | stop r' => exact congrArg some h2.symm
  | norm f =>
    obtain ⟨m', g, _, hm⟩ := h2
    cases m' with
    | zero => exact absurd hm (by simp [execFlow])
    | succ m' => rw [fallOff_step] at hm; exact hm

theorem flow_back {o : FOps} {p : Prog} {m : Nat} (H : Back o p m) {f : String} {vs : List ArgV}
    {mem : Mem Cell} {r : Outcome} (h : p.flow o m f vs mem = some r) :
    ∃ n, p.call o n f vs mem = some r := by
  unfold Prog.flow Prog.enter at h
  cases hl : p.lookup f with
  | none => rw [hl] at h; exact ⟨1, by simp only [Prog.call, Prog.enter, hl]; exact h⟩
  | some d =>
    rw [hl] at h
    cases d with
    | kernel k => exact ⟨1, by simp only [Prog.call, Prog.enter, hl]; exact h⟩
    | sys => exact ⟨1, by simp only [Prog.call, Prog.enter, hl]; exact h⟩
    | fn fn =>
      simp only [Fn.scoped] at h
      split at h
      · next he => exact ⟨1, by simp only [Prog.call, Prog.enter, hl, Fn.scoped, he]; exact h⟩
      · next env m' he =>
        obtain ⟨r', h1, h2⟩ := Option.map_eq_some_iff.mp h
        obtain ⟨n, hn⟩ := run_back H fn _ r' h1
        refine ⟨n + 1, ?_⟩
        simp only [Prog.call, Prog.enter, hl, Fn.scoped, he]
        exact Option.map_eq_some_iff.mpr
          ⟨r', run_mono o (fun _ _ _ _ h => h) (Nat.le_succ n) fn hn, h2⟩

theorem back (o : FOps) (p : Prog) (m : Nat) : Back o p m := by
  induction m using Nat.strongRecOn with
  | ind m IH =>
    intro bs st l e k s r hp h
    cases m with
    | zero => exact absurd h (by simp [execFlow])
    | succ m =>
      have simple : ∀ (st : GS) (l e k : Nat) (s : GState), st.simple → Has bs (lowerS st l e k).1 →
          execFlow o p (m + 1) bs l s = some r →
          ∃ n res, st.eval o (p.call o n) n s.frame = some res ∧ Went o p bs e (m + 1) r res := by
        intro st l e k s hst hp h
        rcases simple_block (o := o) (p := p) (S := p.call o 0) st hst l e k 0 hp s with
          ⟨r', h1, h2⟩ | ⟨f, g, h1, h2⟩
        · refine ⟨0, _, h1, ?_⟩
          rw [h2] at h; simpa [Went] using h.symm
        · exact ⟨0, _, h1, m, g, by omega, by rw [← h2]; exact h⟩
      induction st generalizing l e k s with
      | skip | ret | set | store | retv | retp | hand | name | lit | join | grow | assume | alloc | «open» | close => exact simple _ l e k s trivial hp h
      | seq a b iha ihb =>
        obtain ⟨n, res, h1, h2⟩ := iha l k (k + 1) s hp.left h
        cases res with
        | stop r' => exact ⟨n, .stop r', by simp only [GS.eval, h1], h2⟩
        | norm f =>
          obtain ⟨m1, g, hm1, h3⟩ := h2
          obtain ⟨n', res', k1, k2⟩ := IH m1 hm1 bs b k e _ ⟨g, f⟩ r hp.right h3
          refine ⟨max n n', res', ?_, k2.weaken (by omega)⟩
          simp only [GS.eval]
          rw [eval_mono o (call_le o p (Nat.le_max_left n n')) (Nat.le_max_left n n') a h1]
          exact eval_mono o (call_le o p (Nat.le_max_right n n')) (Nat.le_max_right n n') b k1
      | ite c a b iha ihb =>
        have hbr := branch (o := o) (p := p) hp.head s
        cases hv : c.eval o s.frame with
        | error x =>
          rw [hv] at hbr
          refine ⟨0, _, by simp only [GS.eval, hv]; rfl, ?_⟩
          rw [hbr] at h; simpa [Went] using h.symm
        | ok v =>
          rw [hv] at hbr
          obtain ⟨g, hg⟩ := hbr
          rw [hg] at h
          cases v with
          | true =>
            obtain ⟨n, res, h1, h2⟩ := IH m (by omega) bs a k e _ ⟨g, s.frame⟩ r hp.tail.left h
            exact ⟨n, res, by simp only [GS.eval, hv]; exact h1, h2.weaken (by omega)⟩
          | false =>
            obtain ⟨n, res, h1, h2⟩ := IH m (by omega) bs b (k + 1) e _ ⟨g, s.frame⟩ r hp.tail.right h
            exact ⟨n, res, by simp only [GS.eval, hv]; exact h1, h2.weaken (by omega)⟩
      | «while» c b ih =>
        have hbr := branch (o := o) (p := p) hp.head s
        cases hv : c.eval o s.frame with
        | error x =>
          rw [hv] at hbr
          refine ⟨1, .stop (.error x), by simp only [GS.eval, loop, hv], ?_⟩
          rw [hbr] at h; simpa [Went] using h.symm
        | ok v =>
          rw [hv] at hbr
          obtain ⟨g, hg⟩ := hbr
          rw [hg] at h
          cases v with
          | false => exact ⟨1, .norm s.frame, by simp only [GS.eval, loop, hv], m, g, by omega, h⟩
          | true =>
            obtain ⟨n, res, h1, h2⟩ := IH m (by omega) bs b k l _ ⟨g, s.frame⟩ r hp.tail h
            cases res with
            | stop r' =>
              refine ⟨n + 1, .stop r', ?_, h2⟩
              simp only [GS.eval, loop, hv]
              rw [eval_mono o (call_mono o p n) (Nat.le_succ n) b h1]
            | norm f =>
              obtain ⟨m2, g', hm2, h3⟩ := h2
              obtain ⟨n', res', k1, k2⟩ := IH m2 (by omega) bs (.while c b) l e k ⟨g', f⟩ r hp h3
              refine ⟨max n n' + 1, res', ?_, k2.weaken (by omega)⟩
              simp only [GS.eval, loop, hv]
              rw [eval_mono o (call_le o p (by omega : n ≤ max n n' + 1)) (by omega) b h1]
              exact loop_mono (fun _ _ => eval_mono o (call_le o p (by omega)) (by omega) b)
                (Nat.le_max_right n n') k1
      | call c =>
        have ha := lowerArgs_correct o c.args 0 s
        cases hv : evalArgs o s.frame c.args with
        | error x =>
          rw [hv] at ha
          refine ⟨0, .stop (.error x), by simp only [GS.eval, hv], ?_⟩
          have := step_err (p := p) hp ha m
          rw [this] at h; simpa [Went] using h.symm
        | ok vs =>
          rw [hv] at ha
          obtain ⟨g, h1, _, h3⟩ := ha
          have hstep := step_ok (p := p) hp h1 m
          simp only [h3] at hstep
          rw [hstep] at h
          by_cases hl : s.frame.mayPass c vs = true
          · simp only [hl, if_true] at h
            cases hc : p.flow o m c.fn vs s.frame.mem with
            | none => rw [hc] at h; exact absurd h (by simp)
            | some r1 =>
              obtain ⟨n, hn⟩ := flow_back (IH m (by omega)) hc
              rw [hc] at h
              cases r1 with
              | error x =>
                refine ⟨n, .stop (.error x), by simp only [GS.eval, hv, hl, if_true, hn], ?_⟩
                simpa [Went] using h.symm
              | ok q =>
                simp only at h
                cases hq : s.frame.receive c q.1 q.2 with
                | error x =>
                  rw [hq] at h
                  exact ⟨n, .stop (.error x), by simp only [GS.eval, hv, hl, if_true, hn, hq, Res.ofExcept],
                    by simpa [Went] using h.symm⟩
                | ok f =>
                  rw [hq] at h
                  exact ⟨n, .norm f, by simp only [GS.eval, hv, hl, if_true, hn, hq, Res.ofExcept], m, g, by omega, h⟩
          · simp only [hl, Bool.false_eq_true, if_false] at h
            refine ⟨0, .stop (.error .trap), by simp only [GS.eval, hv, hl, Bool.false_eq_true, if_false], ?_⟩
            simpa [Went] using h.symm

/-! ### Whole programs -/

theorem call_forward (o : FOps) (p : Prog) (n : Nat) : ∀ f vs m r, p.call o n f vs m = some r →
    ∃ k, p.flow o k f vs m = some r := by
  induction n with
  | zero => intro f vs m r h; exact absurd h (by simp [Prog.call])
  | succ n ih =>
    intro f vs m r h
    simp only [Prog.call, Prog.enter] at h
    unfold Prog.flow Prog.enter
    cases hl : p.lookup f with
    | none => rw [hl] at h; exact ⟨0, h⟩
    | some d =>
      rw [hl] at h
      cases d with
      | kernel k => exact ⟨0, h⟩
      | sys => exact ⟨0, h⟩
      | fn fn =>
        simp only [Fn.scoped] at h ⊢
        split at h
        · exact ⟨0, h⟩
        · next env m' he =>
          obtain ⟨r', h, h2⟩ := Option.map_eq_some_iff.mp h
          suffices H : ∃ k, execFlow o p k (lowerFn fn) 0
              ⟨⟨fun t _ => t.zero, []⟩, { vars := bindVars fn.names vs, mem := m', env, gone := boundIn fn.body.binds }⟩ = some r' by
            obtain ⟨k, hk⟩ := H
            exact ⟨k, Option.map_eq_some_iff.mpr ⟨r', hk, h2⟩⟩
          unfold Fn.run at h
          generalize hs : (⟨⟨fun t _ => t.zero, []⟩, { vars := bindVars fn.names vs, mem := m', env, gone := boundIn fn.body.binds }⟩ : GState) = s
          have hf : ({ vars := bindVars fn.names vs, mem := m', env, gone := boundIn fn.body.binds } : Frame) = s.frame := by rw [← hs]
          rw [hf] at h
          cases hb : fn.body.eval o (p.call o n) (n + 1) s.frame with
          | none => rw [hb] at h; exact absurd h (by simp)
          | some res =>
            rw [hb] at h
            have := forward ih (n + 1) fn.body 0 1 2 (lowerFn_has fn).tail s res hb
            cases res with
            | stop r'' => simp only [Option.some.injEq] at h; subst h; exact this
            | norm f =>
              obtain ⟨g, hg⟩ := this
              simp only at h
              exact hg 1 r' (by rw [fallOff_step]; exact h)

/-- A call of the compiled program ends in `r` exactly when the source's does:
    the same value and memory, or the same trap. So it also runs forever, by
    looping or by recursion, exactly when the source does. -/
theorem program_correct (o : FOps) (p : Prog) (f : String) (vs : List ArgV) (m : Mem Cell)
    (r : Outcome) : (∃ k, p.flow o k f vs m = some r) ↔ ∃ n, p.call o n f vs m = some r :=
  ⟨fun ⟨k, h⟩ => flow_back (back o p k) h, fun ⟨n, h⟩ => call_forward o p n f vs m r h⟩

end Wyve
