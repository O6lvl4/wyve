import Wyve.Flow
/-
  The blocks of a function do exactly what its source does: return the same
  value and memory, trap when it traps, and run forever when it does.
-/
namespace Wyve

/-! ### Storage -/

theorem Store.get_set {K} [DecidableEq K] (s : Store K) (t : GTy) (k : K) (v : t.den) :
    (s.set t k v).get t k = v := by simp [Store.set]

theorem Store.get_set_ne {K} [DecidableEq K] (s : Store K) (t t' : GTy) (k k' : K) (v : t.den)
    (h : k' ≠ k) : (s.set t k v).get t' k' = s.get t' k' := by
  simp only [Store.set, if_neg h]; split <;> rfl

/-! ### Expressions -/

/-- No length reaches 2^63, which no object in memory can. -/
def GEnv.Small (env : GEnv) : Prop := ∀ x, (env.size x).toNat < 2 ^ 63

theorem accessLL_eq {env : GEnv} (h : env.Small) (m : Mem (BitVec 32)) (arr len : String)
    (i : BitVec 64) : accessLL env m arr len i = access env m arr len i := by
  unfold accessLL access
  by_cases hi : i.toNat < (env.size len).toNat
  · have : i.toInt = i.toNat := by
      have := h len
      rw [BitVec.toInt_eq_toNat_of_lt (by omega)]
    simp only [BitVec.ult, hi, decide_true, if_true, this]
  · simp only [BitVec.ult, hi, decide_false, Bool.false_eq_true, if_false]

theorem runGI_append (o : FOps) (env : GEnv) (a b : List GI) (s : GState) :
    runGI o env (a ++ b) s = (runGI o env a s).bind (runGI o env b) := by
  simp only [runGI, List.foldlM_append]; rfl

def Opnd.Below (n : Nat) : {t : GTy} → Opnd t → Prop
  | _, .reg _ k => k < n
  | _, _ => True

theorem Opnd.eval_congr (o : FOps) {r r' : Store Nat} {n : Nat} {t : GTy} {v : Opnd t}
    (hv : v.Below n) (h : ∀ t k, k < n → r'.get t k = r.get t k) : v.eval o r' = v.eval o r := by
  cases v with
  | reg t k => exact h t k hv
  | _ => rfl

theorem lowerE_next {t : GTy} (e : GE t) (n : Nat) :
    n ≤ (lowerE e n).2.2 ∧ (lowerE e n).2.1.Below (lowerE e n).2.2 := by
  induction e generalizing n with
  | var | i32 | u64 | f32 => simp [lowerE, Opnd.Below]
  | fneg a ih | load t arr len a ih =>
    have := ih n
    simp only [lowerE, Opnd.Below]; exact ⟨Nat.le_succ_of_le this.1, Nat.lt_succ_self _⟩
  | ibin op a b iha ihb | ubin op a b iha ihb | fbin op a b iha ihb | icmp op a b iha ihb
  | ucmp op a b iha ihb | fcmp op a b iha ihb =>
    simp only [lowerE, Opnd.Below]
    exact ⟨Nat.le_succ_of_le (Nat.le_trans (iha n).1 (ihb _).1), Nat.lt_succ_self _⟩

/-- `c` computes `v` into `r`, or stops as `v` does; registers below `n`,
    locals and memory are left alone. -/
def Good (o : FOps) (env : GEnv) (s : GState) (n : Nat) (c : List GI) {t : GTy} (r : Opnd t)
    (v : Except Stop t.den) : Prop :=
  match v with
  | .error x => runGI o env c s = .error x
  | .ok v => ∃ g, runGI o env c s = .ok ⟨g, s.frame⟩ ∧
      (∀ t k, k < n → g.get t k = s.regs.get t k) ∧ r.eval o g = v

theorem good_un {o : FOps} {env : GEnv} {s : GState} {n : Nat} {ta t : GTy} {a : GE ta}
    (ha : Good o env s n (lowerE a n).1 (lowerE a n).2.1 (a.eval o env s.frame))
    (i : GI) (f : ta.den → Except Stop t.den)
    (hi : ∀ g, i.exec o env ⟨g, s.frame⟩ = (f ((lowerE a n).2.1.eval o g)).map
      fun v => ⟨g.set t (lowerE a n).2.2 v, s.frame⟩) :
    Good o env s n ((lowerE a n).1 ++ [i]) (.reg t (lowerE a n).2.2)
      ((a.eval o env s.frame).bind f) := by
  have hn := (lowerE_next a n).1
  cases hv : a.eval o env s.frame with
  | error x =>
    rw [hv] at ha
    simp only [Good, Except.bind] at ha ⊢
    rw [runGI_append, ha]; rfl
  | ok v =>
    rw [hv] at ha
    obtain ⟨g, h1, h2, h3⟩ := ha
    have hrun : runGI o env ((lowerE a n).1 ++ [i]) s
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

theorem good_bin {o : FOps} {env : GEnv} {s : GState} {n : Nat} {ta tb t : GTy} {a : GE ta} {b : GE tb}
    (ha : Good o env s n (lowerE a n).1 (lowerE a n).2.1 (a.eval o env s.frame))
    (hb : ∀ s', s'.frame = s.frame → Good o env s' (lowerE a n).2.2 (lowerE b (lowerE a n).2.2).1
      (lowerE b (lowerE a n).2.2).2.1 (b.eval o env s.frame))
    (i : GI) (f : ta.den → tb.den → Except Stop t.den)
    (hi : ∀ g, i.exec o env ⟨g, s.frame⟩ =
      (f ((lowerE a n).2.1.eval o g) ((lowerE b (lowerE a n).2.2).2.1.eval o g)).map
        fun v => ⟨g.set t (lowerE b (lowerE a n).2.2).2.2 v, s.frame⟩) :
    Good o env s n ((lowerE a n).1 ++ ((lowerE b (lowerE a n).2.2).1 ++ [i]))
      (.reg t (lowerE b (lowerE a n).2.2).2.2)
      ((a.eval o env s.frame).bind fun x => (b.eval o env s.frame).bind fun y => f x y) := by
  have hna := lowerE_next a n
  have hnb := (lowerE_next b (lowerE a n).2.2).1
  cases hv : a.eval o env s.frame with
  | error x =>
    rw [hv] at ha
    simp only [Good, Except.bind] at ha ⊢
    rw [runGI_append, ha]; rfl
  | ok v =>
    rw [hv] at ha
    obtain ⟨g, h1, h2, h3⟩ := ha
    have hb := hb ⟨g, s.frame⟩ rfl
    simp only [Except.bind]
    cases hw : b.eval o env s.frame with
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
      have hrun : runGI o env ((lowerE a n).1 ++ ((lowerE b (lowerE a n).2.2).1 ++ [i])) s
          = (f v w).map fun u => ⟨g'.set t (lowerE b (lowerE a n).2.2).2.2 u, s.frame⟩ := by
        rw [runGI_append, h1]
        simp only [Except.bind]
        rw [runGI_append, k1]
        simp only [Except.bind, runGI, List.foldlM_cons, List.foldlM_nil, hi, h3', k3]
        cases f v w <;> rfl
      show Good o env s n _ _ (f v w)
      cases hf : f v w with
      | error x => simp only [Good]; rw [hrun, hf]; rfl
      | ok u =>
        refine ⟨_, by rw [hrun, hf]; rfl, ?_, Store.get_set _ _ _ _⟩
        intro t' k hk
        rw [Store.get_set_ne _ _ _ _ _ _ (by omega), k2 t' k (by omega), h2 t' k hk]

theorem lowerE_correct (o : FOps) {env : GEnv} (hs : env.Small) {t : GTy} (e : GE t) (n : Nat)
    (s : GState) : Good o env s n (lowerE e n).1 (lowerE e n).2.1 (e.eval o env s.frame) := by
  induction e generalizing n s with
  | var t x =>
    refine ⟨s.regs.set t n (s.frame.vars.get t x), rfl, ?_, Store.get_set _ _ _ _⟩
    intro t' k hk
    exact Store.get_set_ne _ _ _ _ _ _ (by omega)
  | i32 v | u64 v | f32 v => exact ⟨s.regs, rfl, fun _ _ _ => rfl, rfl⟩
  | fneg a ih => exact good_un (ta := .f32) (t := .f32) (ih n s) _ (fun x => .ok (o.neg x)) (fun _ => rfl)
  | load t arr len a ih =>
    refine good_un (ta := .u64) (t := t) (ih n s) _
      (fun x => (access env s.frame.mem arr len x).bind fun l => .ok (t.ofCell (s.frame.mem.get l))) ?_
    intro g
    simp only [GI.exec, accessLL_eq hs]
    cases access env s.frame.mem arr len _ <;> rfl
  | ibin op a b iha ihb =>
    refine good_bin (ta := .i32) (tb := .i32) (t := .i32) (iha n s) (fun s' h => h ▸ ihb _ s') _ (fun x y => op.i32 x y) ?_
    intro g; simp only [GI.exec]; cases op.i32 _ _ <;> rfl
  | ubin op a b iha ihb =>
    refine good_bin (ta := .u64) (tb := .u64) (t := .u64) (iha n s) (fun s' h => h ▸ ihb _ s') _ (fun x y => op.u64 x y) ?_
    intro g; simp only [GI.exec]; cases op.u64 _ _ <;> rfl
  | fbin op a b iha ihb =>
    exact good_bin (ta := .f32) (tb := .f32) (t := .f32) (iha n s) (fun s' h => h ▸ ihb _ s') _
      (fun x y => .ok (o.bin op x y)) fun _ => rfl
  | icmp c a b iha ihb =>
    exact good_bin (ta := .i32) (tb := .i32) (t := .bool) (iha n s) (fun s' h => h ▸ ihb _ s') _
      (fun x y => .ok (c.int x.toInt y.toInt)) fun _ => rfl
  | ucmp c a b iha ihb =>
    exact good_bin (ta := .u64) (tb := .u64) (t := .bool) (iha n s) (fun s' h => h ▸ ihb _ s') _
      (fun x y => .ok (c.int x.toNat y.toNat)) fun _ => rfl
  | fcmp c a b iha ihb =>
    exact good_bin (ta := .f32) (tb := .f32) (t := .bool) (iha n s) (fun s' h => h ▸ ihb _ s') _
      (fun x y => .ok (o.cmp c x y)) fun _ => rfl

/-! ### Fuel -/

theorem exec_mono (o : FOps) (env : GEnv) (p : List GBlock) (n : Nat) :
    ∀ (l : Nat) (s : GState) (r : Outcome), execFlow o env p n l s = some r →
      execFlow o env p (n + 1) l s = some r := by
  induction n with
  | zero => intro l s r h; exact absurd h (by simp [execFlow])
  | succ n ih =>
    intro l s r h
    rw [execFlow] at h ⊢
    cases hb : p.find? (·.label = l) with
    | none => rw [hb] at h; exact h
    | some b =>
      rw [hb] at h
      simp only at h ⊢
      cases hc : runGI o env b.code s with
      | error e => rw [hc] at h; exact h
      | ok s' =>
        rw [hc] at h
        simp only at h ⊢
        cases ht : b.term with
        | jmp l' => rw [ht] at h; exact ih _ _ _ h
        | cbr c t e => rw [ht] at h; exact ih _ _ _ h
        | ret | retv | trap => rw [ht] at h; exact h

theorem exec_le (o : FOps) (env : GEnv) (p : List GBlock) {n m : Nat} (h : n ≤ m) {l : Nat}
    {s : GState} {r : Outcome} (hr : execFlow o env p n l s = some r) :
    execFlow o env p m l s = some r := by
  induction h with
  | refl => exact hr
  | step _ ih => exact exec_mono o env p _ _ _ _ ih

theorem exec_none_le (o : FOps) (env : GEnv) (p : List GBlock) {n m : Nat} (h : n ≤ m) {l : Nat}
    {s : GState} (hr : execFlow o env p m l s = none) : execFlow o env p n l s = none := by
  cases hn : execFlow o env p n l s with
  | none => rfl
  | some r => rw [exec_le o env p h hn] at hr; exact absurd hr (by simp)

/-! ### Statements -/

def Has (p bs : List GBlock) : Prop := ∀ b ∈ bs, p.find? (·.label = b.label) = some b

/-- What running from `l` does, against what the source did given `n`. -/
def Matches (o : FOps) (env : GEnv) (p : List GBlock) (n l e : Nat) (s : GState) : Option Res → Prop
  | none => execFlow o env p n l s = none
  | some (.norm f) => ∃ j g, ∀ m, execFlow o env p (j + m) l s = execFlow o env p m e ⟨g, f⟩
  | some (.stop r) => ∃ j, ∀ m, execFlow o env p (j + m) l s = some r

/-- Prefix a run by one that reaches its start. -/
theorem Matches.after {o : FOps} {env : GEnv} {p : List GBlock} {n l l' e j : Nat} {s s' : GState}
    (h : ∀ m, execFlow o env p (j + m) l s = execFlow o env p m l' s') {r : Option Res}
    (hr : Matches o env p n l' e s' r) : Matches o env p n l e s r := by
  match r with
  | none =>
    simp only [Matches] at hr ⊢
    have := h n
    rw [hr] at this
    exact exec_none_le o env p (Nat.le_add_left n j) this
  | some (.norm f) =>
    obtain ⟨j', g, h'⟩ := hr
    exact ⟨j + j', g, fun m => by rw [Nat.add_assoc, h, h']⟩
  | some (.stop r) =>
    obtain ⟨j', h'⟩ := hr
    exact ⟨j + j', fun m => by rw [Nat.add_assoc, h, h']⟩

theorem step_ok {o : FOps} {env : GEnv} {p : List GBlock} {b : GBlock} (hb : Has p [b])
    {s s' : GState} (hc : runGI o env b.code s = .ok s') (m : Nat) :
    execFlow o env p (1 + m) b.label s =
      match b.term with
      | .jmp l => execFlow o env p m l s'
      | .cbr c t e => execFlow o env p m (if c.eval o s'.regs then t else e) s'
      | .ret => some (.ok (none, s'.frame.mem))
      | .retv t v => some (.ok (some ⟨t, v.eval o s'.regs⟩, s'.frame.mem))
      | .trap => some (.error .trap) := by
  rw [Nat.add_comm, execFlow, hb b (by simp)]
  simp only [hc]
  cases b.term <;> rfl

theorem step_err {o : FOps} {env : GEnv} {p : List GBlock} {b : GBlock} (hb : Has p [b])
    {s : GState} {x : Stop} (hc : runGI o env b.code s = .error x) (m : Nat) :
    execFlow o env p (1 + m) b.label s = some (.error x) := by
  rw [Nat.add_comm, execFlow, hb b (by simp)]
  simp only [hc]

/-- A block that tests a condition and branches. -/
theorem branch {o : FOps} {env : GEnv} (hs : env.Small) {p : List GBlock} {l t e : Nat} {c : GE .bool}
    (hb : Has p [⟨l, (lowerE c 0).1, .cbr (lowerE c 0).2.1 t e⟩]) (s : GState) :
    match c.eval o env s.frame with
    | .error x => ∀ m, execFlow o env p (1 + m) l s = some (.error x)
    | .ok v => ∃ g, ∀ m, execFlow o env p (1 + m) l s
        = execFlow o env p m (if v then t else e) ⟨g, s.frame⟩ := by
  have h := lowerE_correct o hs c 0 s
  cases hv : c.eval o env s.frame with
  | error x => rw [hv] at h; exact step_err hb h
  | ok v =>
    rw [hv] at h
    obtain ⟨g, h1, _, h3⟩ := h
    refine ⟨g, fun m => ?_⟩
    rw [step_ok hb h1]
    simp only [h3]

theorem loop_matches {o : FOps} {env : GEnv} (hs : env.Small) {p : List GBlock} {l b e n : Nat}
    {c : GE .bool} {body : Frame → Option Res}
    (hh : Has p [⟨l, (lowerE c 0).1, .cbr (lowerE c 0).2.1 b e⟩])
    (hbody : ∀ s, Matches o env p n b l s (body s.frame)) (k : Nat) (hk : k ≤ n) (s : GState) :
    Matches o env p k l e s (loop (fun f => c.eval o env f) body k s.frame) := by
  induction k generalizing s with
  | zero => rfl
  | succ k ih =>
    have hbr := branch (o := o) hs hh s
    rw [loop]
    cases hv : c.eval o env s.frame with
    | error x => rw [hv] at hbr; exact ⟨1, hbr⟩
    | ok v =>
      rw [hv] at hbr
      obtain ⟨g, hg⟩ := hbr
      cases v with
      | false => exact ⟨1, g, hg⟩
      | true =>
        simp only [if_true] at hg
        have hb := hbody ⟨g, s.frame⟩
        simp only at hb ⊢
        cases hr : body s.frame with
        | none =>
          rw [hr] at hb
          simp only [Matches] at hb ⊢
          rw [Nat.add_comm, hg]
          exact exec_none_le o env p (by omega) hb
        | some r =>
          rw [hr] at hb
          cases r with
          | stop r =>
            obtain ⟨j, hj⟩ := hb
            exact ⟨1 + j, fun m => by rw [Nat.add_assoc, hg, hj]⟩
          | norm f =>
            obtain ⟨j, g', hj⟩ := hb
            have := ih (by omega) ⟨g', f⟩
            simp only at this ⊢
            cases hl : loop (fun f => c.eval o env f) body k f with
            | some r =>
              rw [hl] at this
              refine Matches.after (n := k + 1) (j := 1 + j) (l' := l) (s' := ⟨g', f⟩)
                (fun m => by rw [Nat.add_assoc, hg, hj]) ?_
              cases r <;> exact this
            | none =>
              rw [hl] at this
              simp only [Matches] at this ⊢
              rw [Nat.add_comm, hg]
              have h2 := hj k
              rw [this] at h2
              exact exec_none_le o env p (Nat.le_add_left k j) h2

theorem Has.left {p a b : List GBlock} (h : Has p (a ++ b)) : Has p a :=
  fun x hx => h x (List.mem_append_left _ hx)
theorem Has.right {p a b : List GBlock} (h : Has p (a ++ b)) : Has p b :=
  fun x hx => h x (List.mem_append_right _ hx)
theorem Has.head {p : List GBlock} {a : GBlock} {b : List GBlock} (h : Has p (a :: b)) : Has p [a] :=
  fun x hx => h x (by simp only [List.mem_singleton] at hx; simp [hx])
theorem Has.tail {p : List GBlock} {a : GBlock} {b : List GBlock} (h : Has p (a :: b)) : Has p b :=
  fun x hx => h x (by simp [hx])

theorem lowerS_correct (o : FOps) {env : GEnv} (hs : env.Small) (p : List GBlock) (n : Nat) (st : GS)
    (l e k : Nat) (hp : Has p (lowerS st l e k).1) (s : GState) :
    Matches o env p n l e s (st.eval o env n s.frame) := by
  induction st generalizing l e k s with
  | skip => exact ⟨1, s.regs, fun m => step_ok hp rfl m⟩
  | ret => exact ⟨1, fun m => step_ok hp rfl m⟩
  | set t x v =>
    have h := lowerE_correct o hs v 0 s
    simp only [GS.eval]
    cases hv : v.eval o env s.frame with
    | error x =>
      rw [hv] at h
      refine ⟨1, step_err hp ?_⟩
      simp only [runGI_append]; rw [h]; rfl
    | ok w =>
      rw [hv] at h
      obtain ⟨g, h1, _, h3⟩ := h
      refine ⟨1, g, step_ok hp ?_⟩
      simp only [runGI_append]; rw [h1]
      simp only [Except.bind, runGI, List.foldlM_cons, List.foldlM_nil, GI.exec, h3]; rfl
  | store t arr len i v =>
    have h := lowerE_correct o hs i 0 s
    simp only [GS.eval]
    cases hi : i.eval o env s.frame with
    | error x =>
      rw [hi] at h
      refine ⟨1, step_err hp ?_⟩
      simp only [runGI_append]; rw [h]; rfl
    | ok a =>
      rw [hi] at h
      obtain ⟨g, h1, _, h3⟩ := h
      have h' := lowerE_correct o hs v (lowerE i 0).2.2 ⟨g, s.frame⟩
      simp only at h'
      cases hv : v.eval o env s.frame with
      | error x =>
        rw [hv] at h'
        refine ⟨1, step_err hp ?_⟩
        show runGI o env ((lowerE i 0).1 ++ ((lowerE v (lowerE i 0).2.2).1 ++ _)) s = _
        rw [runGI_append, h1]
        show runGI o env ((lowerE v (lowerE i 0).2.2).1 ++ _) ⟨g, s.frame⟩ = _
        rw [runGI_append, h']; rfl
      | ok w =>
        rw [hv] at h'
        obtain ⟨g', k1, k2, k3⟩ := h'
        have h3' := (Opnd.eval_congr o (lowerE_next i 0).2 k2).trans h3
        have hrun : runGI o env ((lowerE i 0).1 ++ ((lowerE v (lowerE i 0).2.2).1 ++
            [.store t arr len (lowerE i 0).2.1 (lowerE v (lowerE i 0).2.2).2.1])) s
            = (access env s.frame.mem arr len a).map fun q =>
              ⟨g', { s.frame with mem := s.frame.mem.set q (t.toCell w) }⟩ := by
          rw [runGI_append, h1]
          show runGI o env ((lowerE v (lowerE i 0).2.2).1 ++ _) ⟨g, s.frame⟩ = _
          rw [runGI_append, k1]
          simp only [Except.bind, runGI, List.foldlM_cons, List.foldlM_nil, GI.exec, h3', k3, accessLL_eq hs]
          cases access env s.frame.mem arr len a <;> rfl
        cases ha : access env s.frame.mem arr len a with
        | error x =>
          rw [ha] at hrun
          have := step_err hp hrun
          simp only [bind, Except.bind, ha]
          exact ⟨1, this⟩
        | ok q =>
          rw [ha] at hrun
          have := step_ok hp hrun
          simp only [bind, Except.bind, ha]
          exact ⟨1, g', this⟩
  | retv t v =>
    have h := lowerE_correct o hs v 0 s
    simp only [GS.eval]
    cases hv : v.eval o env s.frame with
    | error x => rw [hv] at h; exact ⟨1, step_err hp h⟩
    | ok w =>
      rw [hv] at h
      obtain ⟨g, h1, _, h3⟩ := h
      refine ⟨1, fun m => ?_⟩
      have := step_ok hp h1 m
      simp only [h3] at this
      exact this
  | seq a b iha ihb =>
    have ha := iha l k (k + 1) hp.left s
    simp only [GS.eval]
    cases hr : a.eval o env n s.frame with
    | none => rw [hr] at ha; exact ha
    | some r =>
      rw [hr] at ha
      cases r with
      | stop r => exact ha
      | norm f =>
        obtain ⟨j, g, hj⟩ := ha
        exact Matches.after hj (ihb k e _ hp.right ⟨g, f⟩)
  | ite c a b iha ihb =>
    have hbr := branch (o := o) hs hp.head s
    simp only [GS.eval]
    cases hv : c.eval o env s.frame with
    | error x => rw [hv] at hbr; exact ⟨1, hbr⟩
    | ok v =>
      rw [hv] at hbr
      obtain ⟨g, hg⟩ := hbr
      cases v with
      | true => exact Matches.after hg (iha k e _ hp.tail.left ⟨g, s.frame⟩)
      | false => exact Matches.after hg (ihb (k + 1) e _ hp.tail.right ⟨g, s.frame⟩)
  | «while» c b ih =>
    exact loop_matches hs hp.head (fun s => ih k l _ hp.tail s) n (Nat.le_refl n) s

/-! ### Labels -/

theorem lowerS_labels (st : GS) (l e k : Nat) :
    k ≤ (lowerS st l e k).2 ∧
    ∀ b ∈ (lowerS st l e k).1, b.label = l ∨ (k ≤ b.label ∧ b.label < (lowerS st l e k).2) := by
  induction st generalizing l e k with
  | skip | ret | set | store | retv => simp [lowerS]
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
  | skip | ret | set | store | retv => simp [lowerS]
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

/-! ### Whole functions -/

theorem lowerFn_matches (fn : Fn) (o : FOps) {env : GEnv} (hs : env.Small) (n : Nat) (s : GState) :
    match fn.run o env n s.frame with
    | none => execFlow o env (lowerFn fn) n 0 s = none
    | some r => ∃ m, execFlow o env (lowerFn fn) m 0 s = some r := by
  have h := lowerS_correct o hs (lowerFn fn) n fn.body 0 1 2 (lowerFn_has fn).tail s
  unfold Fn.run
  cases hr : fn.body.eval o env n s.frame with
  | none => rw [hr] at h; exact h
  | some r =>
    rw [hr] at h
    cases r with
    | stop r => obtain ⟨j, hj⟩ := h; exact ⟨j, by simpa using hj 0⟩
    | norm f =>
      obtain ⟨j, g, hj⟩ := h
      refine ⟨j + 1, ?_⟩
      rw [hj 1]
      have := step_ok (o := o) (env := env) (s := ⟨g, f⟩) (lowerFn_has fn).head rfl 0
      simp only [Nat.add_zero] at this
      rw [this]
      unfold fallOff
      cases fn.ret <;> rfl

/-- The blocks end in `r` exactly when the source does: the same value and
    memory, or the same trap. So they also run forever exactly when it does. -/
theorem lowerFn_correct (fn : Fn) (o : FOps) {env : GEnv} (hs : env.Small) (s : GState) (r : Outcome) :
    (∃ m, execFlow o env (lowerFn fn) m 0 s = some r) ↔ ∃ n, fn.run o env n s.frame = some r := by
  constructor
  · rintro ⟨m, hm⟩
    have h := lowerFn_matches fn o hs m s
    cases hr : fn.run o env m s.frame with
    | none => rw [hr] at h; rw [h] at hm; exact absurd hm (by simp)
    | some r' =>
      rw [hr] at h
      obtain ⟨m', hm'⟩ := h
      have h1 := exec_le o env _ (Nat.le_max_left m m') hm
      have h2 := exec_le o env _ (Nat.le_max_right m m') hm'
      rw [h1] at h2
      exact ⟨m, by rw [hr, h2]⟩
  · rintro ⟨n, hn⟩
    have h := lowerFn_matches fn o hs n s
    rw [hn] at h
    exact h

end Wyve
