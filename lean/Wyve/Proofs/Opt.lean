import Wyve.Proofs.Fn
import Wyve.Opt
import Wyve.Proofs.Flow
/-
  The optimizer changes nothing: not the result, not a trap, not a run without end.
-/
namespace Wyve

def Frame.u (f : Frame) (x : String) : Int := (f.vars.get .u64 x).toNat

/-- A variable's value, or 0. -/
def Frame.at0 (f : Frame) (x : String) : Int := if x = zero then 0 else f.u x

def Facts.Hold (F : Facts) (f : Frame) : Prop := ∀ p ∈ F, f.at0 p.1 ≤ f.at0 p.2

/-! ### What stays below what -/

theorem step_grows {x : String} {e : GE .u64} {d : Int} (h : e.step x = some d) {o : FOps} {f : Frame} {v : BitVec 64}
    (hv : e.eval o f = .ok v) : (v.toNat : Int) = f.u x + d := by
  unfold GE.step at h
  split at h
  · next z k =>
    split at h
    · next hz =>
      subst hz
      simp only [Option.some.injEq] at h; subst h
      simp only [GE.eval, arith, IOp.u64, bind, Except.bind] at hv
      split at hv
      · next hlt =>
        simp only [Except.ok.injEq] at hv; subst hv
        rw [BitVec.toNat_ofNat, Nat.mod_eq_of_lt hlt]; simp [Frame.u]
      · exact absurd hv (by simp)
    · exact absurd h (by simp)
  · next z k =>
    split at h
    · next hz =>
      subst hz
      simp only [Option.some.injEq] at h; subst h
      simp only [GE.eval, arith, IOp.u64, bind, Except.bind] at hv
      split at hv
      · exact absurd hv (by simp)
      · next hge =>
        split at hv
        · next hlt =>
          simp only [Except.ok.injEq] at hv; subst hv
          rw [BitVec.toNat_ofNat, Nat.mod_eq_of_lt hlt]; simp only [Frame.u]; omega
        · exact absurd hv (by simp)
    · exact absurd h (by simp)
  · exact absurd h (by simp)

/-- What a loop's body keeps, the loop keeps. -/
theorem loop_invariant {c : Frame → Except Stop Bool} {b : Frame → Option Res} {P : Frame → Prop}
    (hb : ∀ f f', P f → b f = some (.norm f') → P f') {n : Nat} {f f' : Frame} (hf : P f)
    (h : loop c b n f = some (.norm f')) : P f' := by
  induction n generalizing f with
  | zero => exact absurd h (by simp [loop])
  | succ n ih =>
    rw [loop] at h
    split at h
    · exact absurd h (by simp)
    · simp only [Option.some.injEq, Res.norm.injEq] at h; exact h ▸ hf
    · split at h
      · exact absurd h (by simp)
      · next f1 h1 => exact ih (hb _ _ hf h1) h
      · exact absurd h (by simp)

theorem get_other {s : Store String} {t : GTy} {y x : String} {v : t.den} (h : ¬(t = .u64 ∧ y = x)) :
    (s.set t y v).get .u64 x = s.get .u64 x := by
  exact Store.get_set_other _ _ _ _ _ _ fun e => h ⟨e.2.symm, e.1.symm⟩

def GS.setless : GS → Prop
  | .set .. | .seq .. | .ite .. | .while .. | .call _ => False
  | _ => True

theorem same_vars {st : GS} (hs : st.setless) {o : FOps} {S : CallSem} {n : Nat} {f f' : Frame}
    (he : st.eval o S n f = some (.norm f')) : f'.vars = f.vars := by
  cases st with
  | set | seq | ite | «while» | call => exact absurd hs (by simp [GS.setless])
  | skip => simp only [GS.eval, Option.some.injEq, Res.norm.injEq] at he; rw [he]
  | ret | retv | retp | hand => simp [GS.eval] at he
  | name k t x a an =>
    simp only [GS.eval, Option.some.injEq, Frame.name, Frame.rename] at he
    split at he
    · exact absurd he (by simp [Res.ofExcept])
    · split at he
      · simp only [Res.ofExcept, Res.norm.injEq] at he; rw [← he]
      · exact absurd he (by simp [Res.ofExcept])
  | store t a l i e =>
    simp only [GS.eval, Option.some.injEq, bind, Except.bind] at he
    split at he
    · exact absurd he (by simp [Res.ofExcept])
    · split at he
      · exact absurd he (by simp [Res.ofExcept])
      · split at he
        · exact absurd he (by simp [Res.ofExcept])
        · simp only [Res.ofExcept, pure, Except.pure, Res.norm.injEq] at he; rw [← he]
  | alloc k t x e =>
    simp only [GS.eval, Option.some.injEq, bind, Except.bind] at he
    split at he
    · exact absurd he (by simp [Res.ofExcept])
    · next v _ =>
      unfold Frame.alloc at he
      split at he
      · simp only [Res.ofExcept, Res.norm.injEq] at he; rw [← he]
      · exact absurd he (by simp [Res.ofExcept])
  | lit k x d =>
    simp only [GS.eval, Option.some.injEq, Frame.lit, Frame.alloc] at he
    split at he
    · simp only [Except.map, Res.ofExcept, Res.norm.injEq] at he; rw [← he]
    · exact absurd he (by simp [Except.map, Res.ofExcept])
  | join k x a an b bn =>
    simp only [GS.eval, Option.some.injEq] at he
    cases hq : f.join k x a an b bn with
    | error e => rw [hq] at he; exact absurd he (by simp [Res.ofExcept])
    | ok g =>
      rw [hq] at he
      simp only [Res.ofExcept, Res.norm.injEq] at he; subst he
      obtain ⟨d, hd⟩ := join_lit hq
      simp only [Frame.lit, Frame.alloc] at hd
      split at hd
      · simp only [Except.map, Except.ok.injEq] at hd; rw [← hd]
      · exact absurd hd (by simp [Except.map])
  | grow k t x n =>
    simp only [GS.eval, Option.some.injEq] at he
    cases hq : f.grow k x n with
    | error e => rw [hq] at he; exact absurd he (by simp [Res.ofExcept])
    | ok g =>
      rw [hq] at he
      simp only [Res.ofExcept, Res.norm.injEq] at he; subst he
      obtain ⟨v, d, hd⟩ := grow_put hq
      simp only [Frame.put, Frame.alloc] at hd
      split at hd
      · simp only [Except.map, Except.ok.injEq] at hd; rw [← hd]
      · exact absurd hd (by simp [Except.map])
  | assume a b =>
    simp only [GS.eval, Option.some.injEq] at he
    split at he
    · simp only [Res.ofExcept, Res.norm.injEq] at he; rw [he]
    · exact absurd he (by simp [Res.ofExcept])
  | «open» k =>
    simp only [GS.eval, Option.some.injEq, Frame.open] at he
    split at he
    · simp only [Res.ofExcept, Res.norm.injEq] at he; rw [← he]
    · exact absurd he (by simp [Res.ofExcept])
  | close k =>
    simp only [GS.eval, Option.some.injEq, Frame.close] at he
    split at he
    · exact absurd he (by simp [Res.ofExcept])
    · split at he
      · simp only [Res.ofExcept, Res.norm.injEq] at he; rw [← he]
      · exact absurd he (by simp [Res.ofExcept])

/-- The fields of a returned struct go to their variables, and to no other. -/
theorem keepAll_other {x : String} : ∀ {xs : List (GTy × String)} {vs : List ((t : GTy) × t.den)} {vars : Store String},
    (.u64, x) ∉ xs → (keepAll vars xs vs).get .u64 x = vars.get .u64 x
  | [], _, _, _ => by simp [keepAll]
  | _ :: _, [], _, _ => by simp [keepAll]
  | (t, y) :: xs, ⟨t', w⟩ :: vs, vars, h => by
    simp only [List.mem_cons, not_or] at h
    rw [keepAll, keepAll_other h.2]
    split
    · exact get_other fun e => h.1 (by rw [e.1, e.2])
    · rfl


/-- Taking arrays back sets only the variables for how much is in them. -/
theorem take_vars {x : String} : ∀ {ts : List ((String × GTy × Nat) × String)} {os : List (Loc × BitVec 64 × BitVec 64)} {f f' : Frame},
    f.take ts os = .ok f' → x ∉ ts.map (·.2) → f'.vars.get .u64 x = f.vars.get .u64 x
  | [], _, f, f', h, _ => by simp only [Frame.take, Except.ok.injEq] at h; subst h; rfl
  | _ :: _, [], f, f', h, _ => absurd h (by simp [Frame.take])
  | ((y, t, k), c) :: ts, (l, n, m) :: os, f, f', h, hx => by
    rw [Frame.take] at h
    simp only [List.map_cons, List.mem_cons, not_or] at hx
    split at h
    · exact absurd h (by simp)
    · next g hg =>
      rw [take_vars h hx.2, get_other fun e => hx.1 e.2.symm]
      unfold Frame.rename at hg
      split at hg
      · simp only [Except.ok.injEq] at hg; subst hg; rfl
      · exact absurd hg (by simp)

theorem moves_ok {x : String} {st : GS} {l h : Int} (hm : st.moves x = some (l, h)) {o : FOps} {S : CallSem}
    {n : Nat} {f f' : Frame} (he : st.eval o S n f = some (.norm f')) : f.u x + l ≤ f'.u x ∧ f'.u x ≤ f.u x + h := by
  induction st generalizing l h f f' with
  | set t y e =>
    simp only [GS.eval, Option.some.injEq, bind, Except.bind] at he
    cases hv : e.eval o f with
    | error s => rw [hv] at he; exact absurd he (by simp [Res.ofExcept])
    | ok v =>
      rw [hv] at he
      simp only [Res.ofExcept, pure, Except.pure, Res.norm.injEq] at he; subst he
      simp only [GS.moves] at hm
      split at hm
      · next ht =>
        obtain ⟨rfl, rfl⟩ := ht
        obtain ⟨d, hd, e2⟩ := Option.map_eq_some_iff.mp hm
        simp only [Prod.mk.injEq] at e2
        obtain ⟨rfl, rfl⟩ := e2
        have := step_grows hd hv
        have e3 : Frame.u { f with vars := f.vars.set .u64 y v } y = v.toNat := by
          simp only [Frame.u, Store.get_set]
        rw [e3]; omega
      · next ht =>
        simp only [Option.some.injEq, Prod.mk.injEq] at hm
        obtain ⟨rfl, rfl⟩ := hm
        simp only [Frame.u, get_other ht]; omega
  | seq a b iha ihb =>
    simp only [GS.moves] at hm
    split at hm
    · next l1 h1 l2 h2 e1 e2 =>
      simp only [Option.some.injEq, Prod.mk.injEq] at hm
      simp only [GS.eval] at he
      split at he
      · next f1 hf1 => have := iha e1 hf1; have := ihb e2 he; omega
      · next hr => exact absurd he (hr f')
    · exact absurd hm (by simp)
  | ite c a b iha ihb =>
    simp only [GS.moves] at hm
    split at hm
    · next l1 h1 l2 h2 e1 e2 =>
      simp only [Option.some.injEq, Prod.mk.injEq] at hm
      simp only [GS.eval] at he
      split at he
      · exact absurd he (by simp)
      · have := iha e1 he; omega
      · have := ihb e2 he; omega
    · exact absurd hm (by simp)
  | «while» c b ih =>
    simp only [GS.moves] at hm
    split at hm
    · next hb =>
      simp only [Option.some.injEq, Prod.mk.injEq] at hm
      have : f'.u x = f.u x := loop_invariant (P := fun g => g.u x = f.u x)
        (fun g g' hg hr => by have := ih hb hr; omega) rfl he
      omega
    · exact absurd hm (by simp)
  | call c =>
    simp only [GS.moves] at hm
    split at hm
    · exact absurd hm (by simp)
    · next hd =>
      simp only [Option.some.injEq, Prod.mk.injEq] at hm
      suffices f'.vars.get .u64 x = f.vars.get .u64 x by simp only [Frame.u, this]; omega
      simp only [GS.eval] at he
      split at he
      · exact absurd he (by simp)
      · split at he
        · split at he
          · exact absurd he (by simp)
          · exact absurd he (by simp)
          · next v m _ =>
            simp only [Option.some.injEq] at he
            cases hr : f.receive c v m with
            | error e => rw [hr] at he; exact absurd he (by simp [Res.ofExcept])
            | ok g =>
              rw [hr] at he
              simp only [Res.ofExcept, Res.norm.injEq] at he; subst he
              unfold Frame.receive at hr
              split at hr
              · exact absurd hr (by simp)
              next g₀ hr₀ =>
              rw [take_vars hr fun e => hd (.inr (.inr (.inl e)))]
              clear hr
              rename_i hr'
              have hr := hr₀
              unfold Frame.receive₀ at hr
              split at hr
              · simp only [Except.ok.injEq] at hr; subst hr
                rw [keepAll_other fun e => hd (.inr (.inr (.inr e)))]
                simp only [keep]
                split
                · next t y t' w hdst _ =>
                  split
                  · exact get_other (fun e => hd (.inl (by rw [hdst, e.1, e.2])))
                  · rfl
                · next t y t' w _ hdst _ =>
                  split
                  · exact get_other (fun e => hd (.inl (by rw [hdst, e.1, e.2])))
                  · rfl
                · rfl
              · next y t k hbd =>
                split at hr
                · split at hr
                  · simp only [Except.ok.injEq] at hr; subst hr
                    exact get_other (fun e => hd (.inr (.inl (by rw [hbd, Option.map_some, e.2]))))
                  · exact absurd hr (by simp)
                · exact absurd hr (by simp)
        · exact absurd he (by simp)
  | skip | store _ _ _ _ _ | alloc _ _ _ _ | lit _ _ _ | join _ _ _ _ _ _ | grow _ _ _ _ | assume _ _ | «open» _ | close _ | ret | retv _ _ | retp _ _ _ _ | hand _ _ | name _ _ _ _ _ =>
    simp only [GS.moves, Option.some.injEq, Prod.mk.injEq] at hm
    suffices f'.vars = f.vars by simp only [Frame.u, this]; omega
    exact same_vars (by simp [GS.setless]) he

theorem shifts_ok {x : String} {st : GS} {l h : Int} (hm : st.shifts x = some (l, h)) {o : FOps} {S : CallSem}
    {n : Nat} {f f' : Frame} (he : st.eval o S n f = some (.norm f')) : f.at0 x + l ≤ f'.at0 x ∧ f'.at0 x ≤ f.at0 x + h := by
  unfold GS.shifts at hm
  unfold Frame.at0
  split at hm
  · next hx => simp only [Option.some.injEq, Prod.mk.injEq] at hm; simp only [hx, if_true]; omega
  · next hx => simp only [hx, if_false]; exact moves_ok hm he

theorem kept_ok {F : Facts} {f f' : Frame} (hF : F.Hold f) {st : GS} {o : FOps} {S : CallSem} {n : Nat}
    (he : st.eval o S n f = some (.norm f')) : (F.kept st).Hold f' := by
  intro p hp
  obtain ⟨hp, hk⟩ := List.mem_filter.mp hp
  split at hk
  · next l1 h1 l2 h2 e1 e2 =>
    have := shifts_ok e1 he; have := shifts_ok e2 he; have := hF p hp
    simp only [decide_eq_true_eq] at hk
    omega
  · exact absurd hk (by simp)

theorem kept_again {F : Facts} {b : GS} : (F.kept b).kept b = F.kept b := by
  simp only [Facts.kept, List.filter_filter, Bool.and_self]

theorem Facts.Hold.sub {F G : Facts} {f : Frame} (h : F.Hold f) (hs : ∀ p ∈ G, p ∈ F) : G.Hold f :=
  fun p hp => h p (hs p hp)

theorem copy_ok {st : GS} {x y : String} (hc : st.copy = some (x, y)) {o : FOps} {S : CallSem} {n : Nat} {f f' : Frame}
    (he : st.eval o S n f = some (.norm f')) : f'.at0 x = f.at0 y ∧ ∀ z, z ≠ x → f'.at0 z = f.at0 z := by
  cases st with
  | set t w e =>
    simp only [GS.copy] at hc
    split at hc
    · exact absurd hc (by simp)
    next hw0 =>
    split at hc
    · next ht =>
      subst ht
      obtain ⟨z, hz, e2⟩ := Option.map_eq_some_iff.mp hc
      simp only [Prod.mk.injEq] at e2
      obtain ⟨rfl, rfl⟩ := e2
      have others : ∀ (v : BitVec 64) z, z ≠ w → Frame.at0 { f with vars := f.vars.set .u64 w v } z = f.at0 z := by
        intro v z hz
        simp only [Frame.at0, Frame.u, Store.get_set_ne _ _ _ _ _ _ hz]
      unfold GE.name at hz
      split at hz
      · next y' q =>
        have q : e = .var .u64 y' := q
        subst q
        split at hz
        · exact absurd hz (by simp)
        next hy =>
        simp only [Option.some.injEq] at hz; subst hz
        simp only [GS.eval, GE.eval, bind, Except.bind, pure, Except.pure, Res.ofExcept, Option.some.injEq, Res.norm.injEq] at he
        subst he
        exact ⟨by simp only [Frame.at0, hw0, hy, if_false, Frame.u, Store.get_set], others _⟩
      · next k q =>
        have q : e = .u64 k := q
        subst q
        split at hz
        · next hk =>
          subst hk
          simp only [Option.some.injEq] at hz; subst hz
          simp only [GS.eval, GE.eval, bind, Except.bind, pure, Except.pure, Res.ofExcept, Option.some.injEq, Res.norm.injEq] at he
          subst he
          exact ⟨by simp [Frame.at0, hw0, Frame.u, Store.get_set], others _⟩
        · exact absurd hz (by simp)
      · exact absurd hz (by simp)
    · exact absurd hc (by simp)
  | _ => simp [GS.copy] at hc

theorem floor_ok {st : GS} {F : Facts} {f f' : Frame} (hF : F.Hold f) {o : FOps} {S : CallSem} {n : Nat}
    (he : st.eval o S n f = some (.norm f')) : (F.floor st).Hold f' := by
  intro p hp
  unfold Facts.floor at hp
  split at hp
  · next x hx =>
    unfold GS.sets at hx
    split at hx
    · next y e =>
      split at hx
      · exact absurd hx (by simp)
      next hy =>
      simp only [Option.some.injEq] at hx; subst hx
      simp only [GS.eval, bind, Except.bind] at he
      cases hv : e.eval o f with
      | error s => rw [hv] at he; exact absurd he (by simp [Res.ofExcept])
      | ok v =>
        rw [hv] at he
        simp only [pure, Except.pure, Res.ofExcept, Option.some.injEq, Res.norm.injEq] at he
        subst he
        simp only [List.mem_cons, List.mem_map, List.mem_filter, decide_eq_true_eq] at hp
        rcases hp with rfl | ⟨q, ⟨hq, h2, h1⟩, rfl⟩
        · simp only [Frame.at0, if_true, hy, if_false, Frame.u]; omega
        · have := hF q hq
          rw [h2] at this
          simp only [Frame.at0, if_true, hy, if_false, Frame.u] at this ⊢
          split at this
          · next h0 => simp only [h0, if_true]; omega
          · next h0 => simp only [h0, if_false, Store.get_set_ne _ _ _ _ _ _ h1]; omega
    · exact absurd hx (by simp)
  · exact absurd hp (by simp)

theorem after_ok {st : GS} : ∀ {F : Facts} {f f' : Frame}, F.Hold f → ∀ {o : FOps} {S : CallSem} {n : Nat},
    st.eval o S n f = some (.norm f') → (F.after st).Hold f' := by
  have one : ∀ (st : GS) {F : Facts} {f f' : Frame}, F.Hold f → ∀ {o : FOps} {S : CallSem} {n : Nat},
      st.eval o S n f = some (.norm f') → Facts.Hold ((F.kept st ++ match st.copy with
        | some (x, y) => if x = y then [] else
            (x, y) :: (y, x) :: ((F.filter fun p => p.1 = y ∧ p.2 ≠ x).map (fun p => (x, p.2)) ++
              (F.filter fun p => p.2 = y ∧ p.1 ≠ x).map fun p => (p.1, x))
        | none => F.floor st).take 64) f' := by
    intro st F f f' hF o S n he p hp
    rcases List.mem_append.mp (List.mem_of_mem_take hp) with hp | hp
    · exact kept_ok hF he p hp
    · split at hp
      · next x y hc =>
        obtain ⟨h1, h2⟩ := copy_ok hc he
        split at hp
        · exact absurd hp (by simp)
        · next hne =>
          have hy := h2 y (fun e => hne e.symm)
          simp only [List.mem_cons, List.mem_append, List.mem_map, List.mem_filter, decide_eq_true_eq] at hp
          rcases hp with rfl | rfl | ⟨q, ⟨hq, rfl, hx⟩, rfl⟩ | ⟨q, ⟨hq, rfl, hx⟩, rfl⟩
          · simp only; omega
          · simp only; omega
          · have := hF q hq; have := h2 _ hx; simp only; omega
          · have := hF q hq; have := h2 _ hx; simp only; omega
      · exact floor_ok hF he p hp
  induction st with
  | seq a b iha ihb =>
    intro F f f' hF o S n he
    simp only [GS.eval] at he
    split at he
    · next f1 h1 => exact ihb (iha hF h1) he
    · next hr => exact absurd he (hr f')
  | _ => exact one _

theorem assumed_ok {o : FOps} {S : CallSem} {n : Nat} {b : GS} {f : Frame} : ∀ {U : Facts},
    (∀ p ∈ U, f.u p.1 ≤ f.u p.2) →
    (U.assumed b).eval o S n f = b.eval o S n f
  | [], _ => rfl
  | p :: U, h => by
    have hp : (f.vars.get .u64 p.1).toNat ≤ (f.vars.get .u64 p.2).toNat := by
      have := h p (by simp); simpa [Frame.u] using this
    show (GS.seq (.assume p.1 p.2) (Facts.assumed U b)).eval o S n f = _
    simp only [GS.eval, hp, if_true, Res.ofExcept]
    exact assumed_ok fun q hq => h q (List.mem_cons_of_mem _ hq)

/-- Wherever in the body it is told, it holds there. -/
theorem told_ok (o : FOps) (S : CallSem) (n : Nat) (P : List String) (st : GS) : ∀ (U : Facts) (f : Frame),
    (∀ p ∈ U, f.u p.1 ≤ f.u p.2) → (st.told P U).eval o S n f = st.eval o S n f := by
  induction st with
  | seq a b iha ihb =>
    intro U f h
    simp only [GS.told]
    rw [assumed_ok fun p hp => h p (List.mem_filter.mp hp).1]
    simp only [GS.eval]
    rw [iha _ f fun p hp => h p (List.mem_filter.mp hp).1]
    split
    · next f1 h1 =>
      refine ihb _ f1 fun p hp => ?_
      obtain ⟨h2, h3⟩ := List.mem_filter.mp hp
      simp only [Bool.and_eq_true, decide_eq_true_eq] at h3
      have := moves_ok h3.2.1 h1
      have := moves_ok h3.2.2 h1
      have := h p h2
      omega
    · rfl
  | ite c a b iha ihb =>
    intro U f h
    simp only [GS.told]
    rw [assumed_ok fun p hp => h p (List.mem_filter.mp hp).1]
    simp only [GS.eval, iha _ f fun p hp => h p (List.mem_filter.mp hp).1, ihb _ f fun p hp => h p (List.mem_filter.mp hp).1]
  | _ => intro U f h; exact assumed_ok fun p hp => h p (List.mem_filter.mp hp).1

/-- Two bodies that do the same wherever `P` holds, and keep it, make the same loop. -/
theorem loop_same {c : Frame → Except Stop Bool} {b b' : Frame → Option Res} {P : Frame → Prop}
    (hs : ∀ f, P f → c f = .ok true → b' f = b f) (hk : ∀ f f', P f → c f = .ok true → b f = some (.norm f') → P f')
    (n : Nat) (f : Frame) (hf : P f) : loop c b' n f = loop c b n f := by
  induction n generalizing f with
  | zero => rfl
  | succ n ih =>
    rw [loop, loop]
    cases hc : c f with
    | error e => rfl
    | ok v =>
      cases v with
      | false => rfl
      | true =>
        simp only [hs f hf hc]
        cases hb : b f with
        | none => rfl
        | some r => cases r with
          | stop r => rfl
          | norm f' => exact ih f' (hk f f' hf hc hb)

/-! ### Sums -/

theorem small_cast {o : FOps} {t : GTy} (ht : t = .i32 ∨ t = .u8) {v : t.den} {w : BitVec 64}
    (h : convert o t .i64 v = .ok w) : -2 ^ 31 ≤ w.toInt ∧ w.toInt ≤ 2 ^ 31 := by
  rcases ht with rfl | rfl
  · simp only [convert, whole, fits] at h
    split at h
    · simp only [Except.ok.injEq] at h; subst h
      have h1 := BitVec.toInt_lt (x := v); have h2 := BitVec.le_toInt (x := v)
      rw [BitVec.toInt_ofInt]
      simp only [Int.bmod]; omega
    · exact absurd h (by simp)
  · simp only [convert, whole, fits] at h
    split at h
    · simp only [Except.ok.injEq] at h; subst h
      have h1 : v.toNat < 2 ^ 8 := v.isLt
      rw [BitVec.toInt_ofInt]
      simp only [Int.bmod]; omega
    · exact absurd h (by simp)

theorem signed_fits {a b : BitVec 64} (h1 : -2 ^ 63 ≤ a.toInt + b.toInt) (h2 : a.toInt + b.toInt < 2 ^ 63) :
    IOp.signed .add a b = .ok (a + b) ∧ (a + b).toInt = a.toInt + b.toInt := by
  have e : BitVec.ofInt 64 (a.toInt + b.toInt) = a + b := by rw [BitVec.ofInt_add, BitVec.ofInt_toInt, BitVec.ofInt_toInt]
  refine ⟨by simp only [IOp.signed]; rw [if_pos ⟨by omega, by omega⟩, e], ?_⟩
  rw [← e, BitVec.toInt_ofInt]; simp only [Int.bmod]; omega

/-- `a * (a + 1)` for the top three bits `a` of `x`: zero if `x` is near zero. -/
theorem near_zero (x : BitVec 64) : ∃ a b p : BitVec 64, IOp.signed .shr x (61 : BitVec 64) = .ok a ∧
    IOp.signed .add a (1 : BitVec 64) = .ok b ∧ IOp.signed .mul a b = .ok p ∧ 0 ≤ p.toInt ∧ p.toInt ≤ 20 ∧
    (p.toInt = 0 → -2 ^ 61 ≤ x.toInt ∧ x.toInt < 2 ^ 61) := by
  have h1 := BitVec.toInt_lt (x := x); have h2 := BitVec.le_toInt (x := x)
  have ha : (x.sshiftRight 61).toInt = x.toInt / 2 ^ 61 := by
    rw [BitVec.toInt_sshiftRight, Int.shiftRight_eq_div_pow]; rfl
  have key : ∀ k : Int, (x.sshiftRight 61).toInt = k → x.sshiftRight 61 = BitVec.ofInt 64 k := fun k hk => by
    rw [← hk, BitVec.ofInt_toInt]
  refine ⟨x.sshiftRight 61, ?_⟩
  have cases8 : (x.sshiftRight 61).toInt = -4 ∨ (x.sshiftRight 61).toInt = -3 ∨ (x.sshiftRight 61).toInt = -2 ∨
      (x.sshiftRight 61).toInt = -1 ∨ (x.sshiftRight 61).toInt = 0 ∨ (x.sshiftRight 61).toInt = 1 ∨
      (x.sshiftRight 61).toInt = 2 ∨ (x.sshiftRight 61).toInt = 3 := by rw [ha]; omega
  have hs : IOp.signed .shr x (61 : BitVec 64) = .ok (x.sshiftRight 61) := by
    have h61 : (61 : BitVec 64).toNat = 61 := by decide
    simp only [IOp.signed, h61]; rw [if_pos (by omega)]
  have add (k : Int) (h1 : -5 < k) (h2 : k < 5) :
      IOp.signed .add (BitVec.ofInt 64 k) (1 : BitVec 64) = .ok (BitVec.ofInt 64 (k + 1)) := by
    have e1 : (BitVec.ofInt 64 k).toInt = k := by rw [BitVec.toInt_ofInt]; simp only [Int.bmod]; omega
    have e2 : (1 : BitVec 64).toInt = 1 := by decide
    simp only [IOp.signed, e1, e2]; rw [if_pos (by omega)]
  have mul (j k p : Int) (hp : j * k = p) (h1 : -5 < j ∧ j < 5) (h2 : -5 < k ∧ k < 5) (h3 : 0 ≤ p ∧ p ≤ 20) :
      IOp.signed .mul (BitVec.ofInt 64 j) (BitVec.ofInt 64 k) = .ok (BitVec.ofInt 64 p) ∧ (BitVec.ofInt 64 p).toInt = p := by
    have e1 : (BitVec.ofInt 64 j).toInt = j := by rw [BitVec.toInt_ofInt]; simp only [Int.bmod]; omega
    have e2 : (BitVec.ofInt 64 k).toInt = k := by rw [BitVec.toInt_ofInt]; simp only [Int.bmod]; omega
    refine ⟨?_, by rw [BitVec.toInt_ofInt]; simp only [Int.bmod]; omega⟩
    simp only [IOp.signed, e1, e2, hp]; rw [if_pos (by omega)]
  rcases cases8 with h | h | h | h | h | h | h | h <;> have hk := key _ h <;> rw [ha] at h <;> rw [hs, hk]
  · obtain ⟨m1, m2⟩ := mul (-4) (-3) 12 (by decide) (by omega) (by omega) (by omega)
    exact ⟨_, _, rfl, add (-4) (by omega) (by omega), m1, by rw [m2]; omega, by rw [m2]; omega, by rw [m2]; exact fun e => absurd e (by decide)⟩
  · obtain ⟨m1, m2⟩ := mul (-3) (-2) 6 (by decide) (by omega) (by omega) (by omega)
    exact ⟨_, _, rfl, add (-3) (by omega) (by omega), m1, by rw [m2]; omega, by rw [m2]; omega, by rw [m2]; exact fun e => absurd e (by decide)⟩
  · obtain ⟨m1, m2⟩ := mul (-2) (-1) 2 (by decide) (by omega) (by omega) (by omega)
    exact ⟨_, _, rfl, add (-2) (by omega) (by omega), m1, by rw [m2]; omega, by rw [m2]; omega, by rw [m2]; exact fun e => absurd e (by decide)⟩
  · obtain ⟨m1, m2⟩ := mul (-1) (0) 0 (by decide) (by omega) (by omega) (by omega)
    exact ⟨_, _, rfl, add (-1) (by omega) (by omega), m1, by rw [m2]; omega, by rw [m2]; omega, by rw [m2]; exact fun _ => by omega⟩
  · obtain ⟨m1, m2⟩ := mul (0) (1) 0 (by decide) (by omega) (by omega) (by omega)
    exact ⟨_, _, rfl, add (0) (by omega) (by omega), m1, by rw [m2]; omega, by rw [m2]; omega, by rw [m2]; exact fun _ => by omega⟩
  · obtain ⟨m1, m2⟩ := mul (1) (2) 2 (by decide) (by omega) (by omega) (by omega)
    exact ⟨_, _, rfl, add (1) (by omega) (by omega), m1, by rw [m2]; omega, by rw [m2]; omega, by rw [m2]; exact fun e => absurd e (by decide)⟩
  · obtain ⟨m1, m2⟩ := mul (2) (3) 6 (by decide) (by omega) (by omega) (by omega)
    exact ⟨_, _, rfl, add (2) (by omega) (by omega), m1, by rw [m2]; omega, by rw [m2]; omega, by rw [m2]; exact fun e => absurd e (by decide)⟩
  · obtain ⟨m1, m2⟩ := mul (3) (4) 12 (by decide) (by omega) (by omega) (by omega)
    exact ⟨_, _, rfl, add (3) (by omega) (by omega), m1, by rw [m2]; omega, by rw [m2]; omega, by rw [m2]; exact fun e => absurd e (by decide)⟩

/-- The bits of `y` from the 31st on, as a `WYVInt64`. -/
theorem high_bits (o : FOps) (y : BitVec 64) : ∃ z q : BitVec 64, IOp.u64 .shr y (31 : BitVec 64) = .ok z ∧
    convert o .u64 .i64 z = .ok q ∧ 0 ≤ q.toInt ∧ q.toInt < 2 ^ 33 ∧ (q.toInt = 0 → y.toNat < 2 ^ 31) := by
  have hy := y.isLt
  have hz : (y >>> 31).toNat = y.toNat / 2 ^ 31 := by rw [BitVec.toNat_ushiftRight, Nat.shiftRight_eq_div_pow]
  have hq : (BitVec.ofInt 64 ((y >>> 31).toNat : Int)).toInt = y.toNat / 2 ^ 31 := by
    rw [BitVec.toInt_ofInt, hz]; simp only [Int.bmod]; omega
  have hs : IOp.u64 .shr y (31 : BitVec 64) = .ok (y >>> 31) := by
    have h31 : (31 : BitVec 64).toNat = 31 := by decide
    simp only [IOp.u64, h31]; rw [if_pos (by omega)]
  refine ⟨y >>> 31, BitVec.ofInt 64 ((y >>> 31).toNat : Int), hs, ?_, by rw [hq]; omega, by rw [hq]; omega, fun h => by rw [hq] at h; omega⟩
  simp only [convert, whole, fits]
  rw [if_pos (by rw [hz]; omega)]

theorem bin_ok {o : FOps} {f : Frame} {t : GTy} {op : IOp} {a b : GE t} {x y z : t.den} (ha : a.eval o f = .ok x)
    (hb : b.eval o f = .ok y) (h : arith o t op x y = .ok z) : (GE.bin t op a b).eval o f = .ok z := by
  simp only [GE.eval, ha, hb, bind, Except.bind, h]
theorem conv_ok {o : FOps} {f : Frame} {a b : GTy} {e : GE a} {x : a.den} {y : b.den} (he : e.eval o f = .ok x)
    (h : convert o a b x = .ok y) : (GE.conv a b e).eval o f = .ok y := by
  simp only [GE.eval, he, bind, Except.bind, h]
theorem cmp_ok {o : FOps} {f : Frame} {t : GTy} {c : Cmp} {a b : GE t} {x y : t.den} (ha : a.eval o f = .ok x)
    (hb : b.eval o f = .ok y) : (GE.cmp t c a b).eval o f = .ok (compare o t c x y) := by
  simp only [GE.eval, ha, hb, bind, Except.bind, pure, Except.pure]

/-- The guard always has a value, and if it holds there is room. -/
theorem guard_ok (o : FOps) (f : Frame) (s' h' : String) : ∃ r, (GE.cmp .i64 .eq (.bin .i64 .add (.bin .i64 .mul (.bin .i64 .shr (.var .i64 s') (.i64 61))
      (.bin .i64 .add (.bin .i64 .shr (.var .i64 s') (.i64 61)) (.i64 1)))
      (.conv .u64 .i64 (.bin .u64 .shr (.var .u64 h') (.u64 31)))) (.i64 0)).eval o f = .ok r ∧
      (r = true → -2 ^ 61 ≤ (f.vars.get .i64 s').toInt ∧ (f.vars.get .i64 s').toInt < 2 ^ 61 ∧
        (f.vars.get .u64 h').toNat < 2 ^ 31) := by
  obtain ⟨a, b, p, e1, e2, e3, p0, p1, hp⟩ := near_zero (f.vars.get .i64 s')
  obtain ⟨z, q, e4, e5, q0, q1, hq⟩ := high_bits o (f.vars.get .u64 h')
  obtain ⟨e6, e7⟩ := signed_fits (a := p) (b := q) (by omega) (by omega)
  have a1 := bin_ok (o := o) (f := f) (t := .i64) (op := .shr) (a := .var .i64 s') (b := .i64 61) rfl rfl e1
  have a2 := bin_ok (t := .i64) (op := .add) (b := .i64 1) a1 rfl e2
  have a3 := bin_ok (t := .i64) (op := .mul) a1 a2 e3
  have a4 := bin_ok (o := o) (f := f) (t := .u64) (op := .shr) (a := .var .u64 h') (b := .u64 31) rfl rfl e4
  have a5 := conv_ok (b := .i64) a4 e5
  refine ⟨_, cmp_ok (c := .eq) (b := .i64 0) (bin_ok (t := .i64) (op := .add) a3 a5 e6) rfl, fun h => ?_⟩
  simp only [compare, Cmp.int, decide_eq_true_eq] at h
  have z0 : (0 : BitVec 64).toInt = 0 := by decide
  rw [e7, z0] at h
  have := hp (by omega); have := hq (by omega)
  omega

/-- While `P` holds, a round of the sum is the same without its check, and `P` holds after it. Whether it does has
    nothing to do with any `int` or `WYVByte`. -/
theorem widenSum_ok {c g : GE .bool} {a a' st : GS} (h : GS.widenSum c a st = some (g, a')) (o : FOps) (S : CallSem) (n : Nat) :
    ∃ P : Frame → Prop, (∀ f, ∃ r, g.eval o f = .ok r ∧ (r = true → P f)) ∧
      (∀ f, P f → c.eval o f = .ok true → (GS.seq a' st).eval o S n f = (GS.seq a st).eval o S n f ∧
        ∀ f', (GS.seq a st).eval o S n f = some (.norm f') → P f') ∧
      (∀ (f : Frame) (t : GTy) (x : String) (v : t.den), t = .i32 ∨ t = .u8 →
        (P f → P { f with vars := f.vars.set t x v }) ∧ c.eval o { f with vars := f.vars.set t x v } = c.eval o f) := by
  unfold GS.widenSum at h
  split at h
  case h_2 => exact absurd h (by simp)
  next i h' s s' t e i' i'' k =>
  split at h
  case isFalse => exact absurd h (by simp)
  next hs =>
  obtain ⟨rfl, rfl, rfl, rfl, hne, ht⟩ := hs
  simp only [Option.some.injEq, Prod.mk.injEq] at h
  obtain ⟨rfl, rfl⟩ := h
  -- one round, checked or not, is the same as long as there is room for the rounds to come
  have round : ∀ f : Frame, (-2 ^ 63 ≤ (f.vars.get .i64 s').toInt - (f.u h' - f.u i'') * 2 ^ 31 ∧
      (f.vars.get .i64 s').toInt + (f.u h' - f.u i'') * 2 ^ 31 < 2 ^ 63) → f.u i'' < f.u h' →
      (GS.seq (.set .i64 s' (.bin .i64 .wadd (.var .i64 s') (.conv t .i64 e))) (.set .u64 i'' (.bin .u64 .add (.var .u64 i'') (.u64 1)))).eval o S n f =
        (GS.seq (.set .i64 s' (.bin .i64 .add (.var .i64 s') (.conv t .i64 e))) (.set .u64 i'' (.bin .u64 .add (.var .u64 i'') (.u64 1)))).eval o S n f ∧
      ∀ f', (GS.seq (.set .i64 s' (.bin .i64 .add (.var .i64 s') (.conv t .i64 e))) (.set .u64 i'' (.bin .u64 .add (.var .u64 i'') (.u64 1)))).eval o S n f = some (.norm f') →
        -2 ^ 63 ≤ (f'.vars.get .i64 s').toInt - (f'.u h' - f'.u i'') * 2 ^ 31 ∧
        (f'.vars.get .i64 s').toInt + (f'.u h' - f'.u i'') * 2 ^ 31 < 2 ^ 63 := by
    intro f hP hlt
    cases hv : e.eval o f with
    | error x => simp [GS.eval, GE.eval, bind, Except.bind, hv, Res.ofExcept]
    | ok v =>
      cases hw : convert o t .i64 v with
      | error x => simp [GS.eval, GE.eval, bind, Except.bind, hv, hw, Res.ofExcept]
      | ok w =>
        have hsm := small_cast ht hw
        obtain ⟨a1, a2⟩ := signed_fits (a := f.vars.get .i64 s') (b := w) (by omega) (by omega)
        have b1 : arith o .i64 .add (f.vars.get .i64 s') w = .ok (f.vars.get .i64 s' + w) := a1
        have b2 : arith o .i64 .wadd (f.vars.get .i64 s') w = .ok (f.vars.get .i64 s' + w) := by simp only [arith, IOp.signed]
        have g1 : ((f.vars.set .i64 s' (f.vars.get .i64 s' + w)).get .u64 i'') = f.vars.get .u64 i'' := get_other (by simp)
        have hh := (f.vars.get .u64 h').isLt
        have c1 : arith o .u64 .add (f.vars.get .u64 i'') 1 = .ok (BitVec.ofNat 64 ((f.vars.get .u64 i'').toNat + 1)) := by
          simp only [arith, IOp.u64]
          have : (1 : BitVec 64).toNat = 1 := by decide
          simp only [Frame.u] at hlt
          rw [this, if_pos (by omega)]
        refine ⟨by simp only [GS.eval, GE.eval, bind, Except.bind, hv, hw, b1, b2], fun f' hf' => ?_⟩
        simp only [GS.eval, GE.eval, bind, Except.bind, hv, hw, b1, pure, Except.pure, Res.ofExcept, g1, c1,
          Option.some.injEq, Res.norm.injEq] at hf'
        subst hf'
        have d1 : (((f.vars.set .i64 s' (f.vars.get .i64 s' + w)).set .u64 i''
            (BitVec.ofNat 64 ((f.vars.get .u64 i'').toNat + 1))).get .i64 s') = f.vars.get .i64 s' + w := by
          by_cases hsi : s' = i''
          · subst hsi; rw [Store.get_set_other _ _ _ _ _ _ (by simp), Store.get_set]
          · rw [Store.get_set_ne _ _ _ _ _ _ hsi, Store.get_set]
        simp only [Frame.u, d1, a2, Store.get_set, Store.get_set_ne _ _ _ _ _ _ hne]
        have g2 : ((f.vars.set .i64 s' (f.vars.get .i64 s' + w)).get .u64 h') = f.vars.get .u64 h' := get_other (by simp)
        rw [g2, BitVec.toNat_ofNat, Nat.mod_eq_of_lt (by simp only [Frame.u] at hlt; omega)]
        simp only [Frame.u] at hP hlt
        omega
  have test : ∀ f : Frame, (GE.cmp .u64 .lt (.var .u64 i'') (.var .u64 h')).eval o f = .ok true → f.u i'' < f.u h' := by
    intro f hf
    simpa [GE.eval, bind, Except.bind, pure, Except.pure, compare, Cmp.int, Frame.u] using hf
  refine ⟨fun f => -2 ^ 63 ≤ (f.vars.get .i64 s').toInt - (f.u h' - f.u i'') * 2 ^ 31 ∧
      (f.vars.get .i64 s').toInt + (f.u h' - f.u i'') * 2 ^ 31 < 2 ^ 63, fun f => ?_, fun f hP hc => round f hP (test f hc), ?_⟩
  · obtain ⟨r, hr, hroom⟩ := guard_ok o f s' h'
    refine ⟨r, hr, fun ht => ?_⟩
    obtain ⟨r1, r2, r3⟩ := hroom ht
    simp only [Frame.u]
    omega
  · intro f t x v ht
    have g1 : (f.vars.set t x v).get .i64 s' = f.vars.get .i64 s' :=
      Store.get_set_other _ _ _ _ _ _ fun e => by rcases ht with rfl | rfl <;> exact absurd e.2 (by simp)
    have g2 (y : String) : (f.vars.set t x v).get .u64 y = f.vars.get .u64 y :=
      get_other fun e => by rcases ht with rfl | rfl <;> exact absurd e.1 (by simp)
    exact ⟨fun hP => by simpa only [Frame.u, g1, g2] using hP, by simp only [GE.eval, g2]⟩

theorem widen_ok {c g : GE .bool} {b b' : GS} (h : GS.widen c b = some (g, b')) (o : FOps) (S : CallSem) (n : Nat)
    (f : Frame) : (GS.ite g (.while c b') (.while c b)).eval o S n f = (GS.while c b).eval o S n f := by
  have both : ∃ P : Frame → Prop, (∀ f, ∃ r, g.eval o f = .ok r ∧ (r = true → P f)) ∧
      (∀ f, P f → c.eval o f = .ok true → b'.eval o S n f = b.eval o S n f ∧ ∀ f', b.eval o S n f = some (.norm f') → P f') := by
    unfold GS.widen at h
    split at h
    · next t x e a st =>
      split at h
      case isFalse => exact absurd h (by simp)
      next ht =>
      simp only [Option.map_eq_some_iff, Prod.mk.injEq, Prod.exists] at h
      obtain ⟨g', a', h, rfl, rfl⟩ := h
      obtain ⟨P, h1, h2, h3⟩ := widenSum_ok h o S n
      refine ⟨P, h1, fun f hP hc => ?_⟩
      have assoc (a : GS) : (GS.seq (.seq (.set t x e) a) st).eval o S n f = match e.eval o f with
          | .ok v => (GS.seq a st).eval o S n { f with vars := f.vars.set t x v }
          | .error s => (GS.set t x e).eval o S n f := by
        cases hv : e.eval o f <;> simp [GS.eval, hv, bind, Except.bind, pure, Except.pure, Res.ofExcept]
      rw [assoc, assoc]
      cases hv : e.eval o f with
      | error s => exact ⟨rfl, fun f' hf' => by simp [GS.eval, hv, bind, Except.bind, Res.ofExcept] at hf'⟩
      | ok v => exact h2 _ ((h3 f t x v ht).1 hP) (by rw [(h3 f t x v ht).2]; exact hc)
    · simp only [Option.map_eq_some_iff, Prod.mk.injEq, Prod.exists] at h
      obtain ⟨g', a', h, rfl, rfl⟩ := h
      obtain ⟨P, h1, h2, _⟩ := widenSum_ok h o S n
      exact ⟨P, h1, h2⟩
    · exact absurd h (by simp)
  obtain ⟨P, h1, h2⟩ := both
  obtain ⟨r, hr, hroom⟩ := h1 f
  simp only [GS.eval, hr]
  cases r with
  | false => rfl
  | true => exact loop_same (P := P) (fun f hP hc => (h2 f hP hc).1) (fun f f' hP hc he => (h2 f hP hc).2 f' he) n f (hroom rfl)

/-! ### Counts -/

theorem below_ok {F : Facts} {c : GE .bool} {o : FOps} {f : Frame} (hF : F.Hold f) (hc : c.eval o f = .ok true) :
    ∀ x ∈ F.below c, f.u x < 2 ^ 64 - 1 := by
  intro x hx
  unfold Facts.below at hx
  split at hx
  · next i e =>
    split at hx
    · exact absurd hx (by simp)
    · next hi =>
      have hlt : f.u i < 2 ^ 64 - 1 := by
        simp only [GE.eval, bind, Except.bind, pure, Except.pure] at hc
        cases he : e.eval o f with
        | error s => rw [he] at hc; exact absurd hc (by simp)
        | ok v =>
          rw [he] at hc
          simp only [Except.ok.injEq, compare, Cmp.int, decide_eq_true_eq] at hc
          have := v.isLt
          simp only [Frame.u]; omega
      rcases List.mem_cons.mp hx with rfl | hx
      · exact hlt
      · obtain ⟨p, hp, rfl⟩ := List.mem_map.mp hx
        obtain ⟨h1, h2⟩ := List.mem_filter.mp hp
        simp only [decide_eq_true_eq] at h2
        have := hF p h1
        simp only [Frame.at0, h2.1, h2.2, hi, if_false] at this
        omega
  · exact absurd hx (by simp)

theorem loose_ok (o : FOps) (S : CallSem) (n : Nat) (st : GS) : ∀ (L : List String) (f : Frame),
    (∀ x ∈ L, f.u x < 2 ^ 64 - 1) → (st.loose L).eval o S n f = st.eval o S n f := by
  induction st with
  | seq a b iha ihb =>
    intro L f hL
    simp only [GS.loose, GS.eval, iha L f hL]
    split
    · next f1 h1 =>
      refine ihb _ f1 fun x hx => ?_
      obtain ⟨h2, h3⟩ := List.mem_filter.mp hx
      have := moves_ok (of_decide_eq_true h3) h1
      have := hL x h2
      omega
    · rfl
  | ite c a b iha ihb => intro L f hL; simp only [GS.loose, GS.eval, iha L f hL, ihb L f hL]
  | set t x e =>
    intro L f hL
    unfold GS.loose
    split
    · exact absurd ‹_› (by simp)
    · exact absurd ‹_› (by simp)
    · next y k h =>
      cases h
      split
      · next hy =>
        obtain ⟨hy, rfl⟩ := hy
        have := hL y hy
        simp only [Frame.u] at this
        have e : arith o .u64 .add (f.vars.get .u64 y) (1 : BitVec 64) = arith o .u64 .wadd (f.vars.get .u64 y) (1 : BitVec 64) := by
          simp only [arith, IOp.u64]
          have h1 : (1 : BitVec 64).toNat = 1 := rfl
          rw [h1, if_pos (by omega)]
          congr 1
        simp only [GS.eval, GE.eval, bind, Except.bind, e]
      · rfl
    · rfl
  | _ => intro L f _; rfl

theorem loose_binds (st : GS) : ∀ L, (st.loose L).binds = st.binds := by
  induction st with
  | seq a b iha ihb => intro L; simp only [GS.loose, GS.binds, iha, ihb]
  | ite c a b iha ihb => intro L; simp only [GS.loose, GS.binds, iha, ihb]
  | set t x e =>
    intro L; unfold GS.loose
    split
    · exact absurd ‹_› (by simp)
    · exact absurd ‹_› (by simp)
    · split <;> rfl
    · rfl
  | _ => intro L; rfl

/-! ### Loops that start at a square -/

theorem rests_ok {st : GS} {x : String} (h : st.rests x = true) {o : FOps} {S : CallSem} {n : Nat} {f f' : Frame}
    (he : st.eval o S n f = some (.norm f')) : f'.u x = f.u x := by
  have := moves_ok (of_decide_eq_true h) he
  omega

theorem square_eval {i : String} {o : FOps} {f : Frame} (hi : f.u i < 2 ^ 32) :
    (squareOf i).eval o f = (GE.bin .u64 .mul (.var .u64 i) (.var .u64 i)).eval o f := by
  have e : f.vars.get .u64 i &&& (0xffffffff : BitVec 64) = f.vars.get .u64 i := by
    simp only [Frame.u] at hi
    apply BitVec.eq_of_toNat_eq
    rw [BitVec.toNat_and]
    have : (0xffffffff : BitVec 64).toNat = 2 ^ 32 - 1 := by decide
    rw [this, Nat.and_two_pow_sub_one_eq_mod, Nat.mod_eq_of_lt (by omega)]
  simp only [squareOf, GE.eval, bind, Except.bind, arith, IOp.u64, e]

theorem square_value {i : String} {o : FOps} {f : Frame} (hi : f.u i < 2 ^ 32) :
    ∃ v : BitVec 64, (GE.bin .u64 .mul (.var .u64 i) (.var .u64 i)).eval o f = .ok v ∧ (v.toNat : Int) = f.u i * f.u i := by
  simp only [Frame.u] at hi ⊢
  have h1 : (f.vars.get .u64 i).toNat ≤ 2 ^ 32 - 1 := by omega
  have h2 := Nat.mul_le_mul h1 h1
  have h3 : (f.vars.get .u64 i).toNat * (f.vars.get .u64 i).toNat < 2 ^ 64 := by omega
  refine ⟨BitVec.ofNat 64 ((f.vars.get .u64 i).toNat * (f.vars.get .u64 i).toNat), ?_, ?_⟩
  · simp only [GE.eval, bind, Except.bind, arith, IOp.u64, if_pos h3]
  · rw [BitVec.toNat_ofNat, Nat.mod_eq_of_lt h3]; push_cast; rfl

theorem square_ok {i h j : String} (o : FOps) (S : CallSem) (n : Nat) (x : GS) : ∀ {x' : GS} {f : Frame},
    x.square i h = some (j, x') → f.u i < 2 ^ 32 →
    x'.eval o S n f = x.eval o S n f ∧ ∀ f', x.eval o S n f = some (.norm f') →
      f'.u i = f.u i ∧ f'.u h = f.u h ∧ f'.u j = f.u i * f.u i := by
  induction x with
  | set t j' e =>
    intro x' f hj hi
    unfold GS.square at hj
    split at hj
    · next j'' a b h0 =>
      cases h0
      split at hj
      · next hc =>
        obtain ⟨h1, h2, h3, h4⟩ := hc
        simp only [Option.some.injEq, Prod.mk.injEq] at hj
        obtain ⟨e1, e2⟩ := hj
        subst e1 e2 h1 h2
        obtain ⟨v, hv, hw⟩ := square_value (o := o) hi
        simp only [GS.eval, square_eval hi, hv, bind, Except.bind, pure, Except.pure, Res.ofExcept, true_and,
          Option.some.injEq, Res.norm.injEq]
        rintro f' rfl
        refine ⟨?_, ?_, ?_⟩
        · simp only [Frame.u, Store.get_set_ne _ _ _ _ _ _ (Ne.symm h3)]
        · simp only [Frame.u, Store.get_set_ne _ _ _ _ _ _ (Ne.symm h4)]
        · rw [← hw]; simp only [Frame.u, Store.get_set]
      · exact absurd hj (by simp)
    · next h0 => exact absurd h0 (by simp)
    · exact absurd hj (by simp)
  | seq a s _ ih =>
    intro x' f hj hi
    unfold GS.square at hj
    split at hj
    · next h0 => exact absurd h0 (by simp)
    · next p q s0 h0 =>
      cases h0
      obtain ⟨⟨j', s'⟩, hs, e⟩ := Option.map_eq_some_iff.mp hj
      simp only [Prod.mk.injEq] at e
      obtain ⟨rfl, rfl⟩ := e
      obtain ⟨h1, h2⟩ := ih hs hi
      by_cases hp : (f.vars.get .u64 p).toNat ≤ (f.vars.get .u64 q).toNat
      · simp only [GS.eval, hp, if_true, Res.ofExcept]; exact ⟨h1, h2⟩
      · simp only [GS.eval, hp, if_false, Res.ofExcept]; exact ⟨trivial, fun _ he => absurd he (by simp)⟩
    · exact absurd hj (by simp)
  | _ => intro x' f hj; exact absurd hj (by simp [GS.square])

theorem short_ok {i h : String} (o : FOps) (S : CallSem) (n : Nat) (st : GS) : ∀ {k : Option String} {st' : GS} {f : Frame},
    st.short i h k = some st' → f.u i < 2 ^ 32 → f.u h ≤ f.u i * f.u i → (∀ j ∈ k, f.u j = f.u i * f.u i) →
    st'.eval o S n f = st.eval o S n f := by
  induction st with
  | seq x r _ ih =>
    intro k st' f hs hi hh hk
    simp only [GS.short] at hs
    split at hs
    · next j x' hj =>
      obtain ⟨r', hr, rfl⟩ := Option.map_eq_some_iff.mp hs
      obtain ⟨e, hx⟩ := square_ok o S n x hj hi
      simp only [GS.eval, e]
      split
      · next f1 h1 =>
        obtain ⟨e1, e2, e3⟩ := hx f1 h1
        refine ih hr (by rw [e1]; exact hi) (by rw [e1, e2]; exact hh) fun j' hj' => ?_
        simp only [Option.mem_def, Option.some.injEq] at hj'; subst hj'
        rw [e3, e1]
      · rfl
    · split at hs
      · next hc =>
        simp only [Bool.and_eq_true] at hc
        obtain ⟨r', hr, rfl⟩ := Option.map_eq_some_iff.mp hs
        simp only [GS.eval]
        split
        · next f1 h1 =>
          have e1 := rests_ok hc.1.1.2 h1
          have e2 := rests_ok hc.1.2 h1
          refine ih hr (by rw [e1]; exact hi) (by rw [e1, e2]; exact hh) fun j hj => ?_
          have : x.rests j = true := by
            have := hc.2; rw [hj] at this; simpa using this
          rw [rests_ok this h1, e1]; exact hk j hj
        · rfl
      · exact absurd hs (by simp)
  | «while» c r _ =>
    intro k st' f hs hi hh hk
    unfold GS.short at hs
    split at hs
    · next h0 => exact absurd h0 (by simp)
    · next j a b r' h0 =>
      cases h0
      split at hs
      · next hc =>
        obtain ⟨rfl, rfl, _⟩ := hc
        simp only [Option.some.injEq] at hs; subst hs
        have := hk a rfl
        cases n with
        | zero => rfl
        | succ n =>
          have hf : ¬ f.u a < f.u b := by omega
          simp only [Frame.u, Int.ofNat_lt] at hf
          simp [GS.eval, loop, GE.eval, bind, Except.bind, pure, Except.pure, compare, Cmp.int, hf]
      · exact absurd hs (by simp)
    · exact absurd hs (by simp)
  | _ => intro k st' f hs; exact absurd hs (by simp [GS.short])

theorem hurry_ok {i h : String} (o : FOps) (S : CallSem) (n : Nat) (st : GS) : ∀ {st' : GS} {f : Frame},
    st.hurry i h = some st' → f.u i < 2 ^ 32 → st'.eval o S n f = st.eval o S n f := by
  induction st with
  | seq x r ihx ihr =>
    intro st' f hs hi
    simp only [GS.hurry] at hs
    split at hs
    · next x' hx =>
      split at hs
      · simp only [Option.some.injEq] at hs; subst hs
        simp only [GS.eval, ihx hx hi]
      · exact absurd hs (by simp)
    · split at hs
      · next hc =>
        simp only [Bool.and_eq_true] at hc
        obtain ⟨r', hr, rfl⟩ := Option.map_eq_some_iff.mp hs
        simp only [GS.eval]
        split
        · next f1 h1 => exact ihr hr (by rw [rests_ok hc.1.2 h1]; exact hi)
        · rfl
      · exact absurd hs (by simp)
  | ite c a r _ _ =>
    intro st' f hs hi
    simp only [GS.hurry] at hs
    split at hs
    · exact absurd hs (by simp)
    obtain ⟨a', ha, rfl⟩ := Option.map_eq_some_iff.mp hs
    obtain ⟨v, hv, hw⟩ := square_value (o := o) hi
    have hg : (GE.cmp .u64 .lt (squareOf i) (.var .u64 h)).eval o f = .ok (decide (f.u i * f.u i < f.u h)) := by
      have sq : (squareOf i).eval o f = .ok v := (square_eval hi).trans hv
      simp only [GE.eval, sq, bind, Except.bind, pure, Except.pure, compare, Cmp.int, hw]
      rfl
    by_cases hlt : f.u i * f.u i < f.u h
    · simp only [GS.eval, hg, hlt, decide_true]
    · have := short_ok o S n a ha hi (by omega) (fun _ hj => absurd hj (by simp))
      simp only [GS.eval, hg, hlt, decide_false, this]
  | _ => intro st' f hs; exact absurd hs (by simp [GS.hurry])

theorem split_ok (o : FOps) (S : CallSem) (n : Nat) (c : GE .bool) (b : GS) (f : Frame) :
    (GS.split c b).eval o S n f = (GS.while c b).eval o S n f := by
  unfold GS.split
  split
  · next i h =>
    split
    · next b' hb =>
      split
      · next hc =>
        simp only [Bool.and_eq_true] at hc
        have hg : (GE.cmp .u64 .le (.var .u64 h) (.u64 0x100000000)).eval o f = .ok (decide (f.u h ≤ 2 ^ 32)) := by
          simp only [GE.eval, bind, Except.bind, pure, Except.pure, compare, Cmp.int, Frame.u]
          rfl
        by_cases hle : f.u h ≤ 2 ^ 32
        · simp only [GS.eval, hg, hle, decide_true]
          refine loop_same (P := fun f => f.u h ≤ 2 ^ 32) (fun f hf ht => hurry_ok o S n b hb ?_)
            (fun f f' hf _ he => by have := rests_ok hc.1.1 he; simp only at hf ⊢; omega) n f hle
          have : f.u i < f.u h := by
            simpa [GE.eval, bind, Except.bind, pure, Except.pure, compare, Cmp.int, Frame.u] using ht
          omega
        · simp only [GS.eval, hg, hle, decide_false]
      · rfl
    · rfl
  · rfl

theorem split_binds (c : GE .bool) (b : GS) : (GS.split c b).binds = b.binds := by
  unfold GS.split
  split
  · split
    · split
      · next hc =>
        simp only [Bool.and_eq_true, List.isEmpty_iff] at hc
        simp only [GS.binds, hc.1.2, hc.2, List.append_nil]
      · rfl
    · rfl
  · rfl

/-! ### Small numbers -/

theorem linear_ok {t : GTy} (e : GE t) : ∀ {x : String} {k d : Nat}, e.linear = some (x, k, d) → ∀ (ht : t = .u64) {o : FOps} {f : Frame},
    1 ≤ k ∧ (k * (f.vars.get .u64 x).toNat + d < 2 ^ 64 →
      (ht ▸ e : GE .u64).eval o f = .ok (BitVec.ofNat 64 (k * (f.vars.get .u64 x).toNat + d))) := by
  induction e with
  | var t y =>
    intro x k d h ht o f
    subst ht
    simp only [GE.linear, Option.some.injEq, Prod.mk.injEq] at h
    obtain ⟨rfl, rfl, rfl⟩ := h
    refine ⟨Nat.le_refl _, fun _ => ?_⟩
    simp [GE.eval]
  | bin t op a b iha ihb =>
    intro x k d h ht o f
    subst ht
    unfold GE.linear at h
    split at h
    · next he => cases he
    · next a' c _ he =>
      cases he
      obtain ⟨⟨x', k', d'⟩, h1, h2⟩ := Option.map_eq_some_iff.mp h
      simp only [Prod.mk.injEq] at h2
      obtain ⟨rfl, rfl, rfl⟩ := h2
      obtain ⟨g1, g2⟩ := iha h1 rfl (o := o) (f := f)
      refine ⟨g1, fun hb => ?_⟩
      have g3 := g2 (by omega)
      simp only at g3 ⊢
      simp only [GE.eval, g3, bind, Except.bind, arith, IOp.u64, BitVec.toNat_ofNat]
      rw [Nat.mod_eq_of_lt (by omega), if_pos (by omega), Nat.add_assoc]
    · next a' c _ he =>
      cases he
      split at h
      · exact absurd h (by simp)
      next hc =>
      obtain ⟨⟨x', k', d'⟩, h1, h2⟩ := Option.map_eq_some_iff.mp h
      simp only [Prod.mk.injEq] at h2
      obtain ⟨rfl, rfl, rfl⟩ := h2
      obtain ⟨g1, g2⟩ := iha h1 rfl (o := o) (f := f)
      refine ⟨Nat.mul_pos g1 (by omega), fun hb => ?_⟩
      have e1 : (k' * (f.vars.get .u64 x').toNat + d') * c.toNat = k' * c.toNat * (f.vars.get .u64 x').toNat + d' * c.toNat := by
        rw [Nat.add_mul, Nat.mul_right_comm]
      have e2 : k' * (f.vars.get .u64 x').toNat + d' ≤ (k' * (f.vars.get .u64 x').toNat + d') * c.toNat :=
        Nat.le_mul_of_pos_right _ (by omega)
      have g3 := g2 (by omega)
      simp only at g3 ⊢
      simp only [GE.eval, g3, bind, Except.bind, arith, IOp.u64, BitVec.toNat_ofNat]
      rw [Nat.mod_eq_of_lt (by omega), e1, if_pos hb]
    · next c _ y _ he =>
      cases he
      split at h
      · exact absurd h (by simp)
      next hc =>
      simp only [Option.some.injEq, Prod.mk.injEq] at h
      obtain ⟨rfl, rfl, rfl⟩ := h
      refine ⟨by omega, fun hb => ?_⟩
      simp only [GE.eval, bind, Except.bind, arith, IOp.u64, Nat.add_zero] at hb ⊢
      rw [if_pos hb]
    · exact absurd h (by simp)
  | _ => intro x k d h; exact absurd h (by simp [GE.linear])

theorem times_ok {x : String} {k : Nat} {m : GE .u64} (h : timesOf x k = some m) {o : FOps} {f : Frame} :
    m.eval o f = .ok (BitVec.ofNat 64 (k * (f.vars.get .u64 x).toNat)) := by
  unfold timesOf at h
  split at h
  · next hk => cases h; subst hk; simp [GE.eval]
  · obtain ⟨s, h1, h2⟩ := Option.map_eq_some_iff.mp h
    have hs : s < 8 := List.mem_range.mp (List.mem_of_find?_eq_some h1)
    have hk := List.find?_some h1
    simp only [decide_eq_true_eq] at hk
    have hs' : (BitVec.ofNat 64 s).toNat = s := by rw [BitVec.toNat_ofNat]; exact Nat.mod_eq_of_lt (by omega)
    have up : (GE.bin .u64 .shl (.var .u64 x) (.u64 (BitVec.ofNat 64 s))).eval o f = .ok (BitVec.ofNat 64 (2 ^ s * (f.vars.get .u64 x).toNat)) := by
      simp only [GE.eval, bind, Except.bind, arith, IOp.u64, hs', if_pos (show s < 64 by omega)]
      congr 1
      apply BitVec.eq_of_toNat_eq
      simp only [BitVec.toNat_shiftLeft, BitVec.toNat_ofNat, Nat.shiftLeft_eq, Nat.mul_comm]
    simp only at h2
    split at h2
    · next e => cases h2; rw [e]; exact up
    · next e =>
      cases h2
      have e' : k = 2 ^ s + 1 := by
        rcases hk with h | h
        · exact absurd h e
        · exact h
      simp only [GE.eval, bind, Except.bind] at up ⊢
      rw [up, e']
      simp only [arith, IOp.u64]
      congr 1
      apply BitVec.eq_of_toNat_eq
      simp only [BitVec.toNat_add, BitVec.toNat_ofNat, Nat.add_mul, Nat.one_mul, Nat.mod_add_mod]

theorem light_expr {L : List String} {e e' : GE .u64} (h : e.light L = some e') {o : FOps} {f : Frame}
    (hL : ∀ x ∈ L, f.u x < 2 ^ 48) : e'.eval o f = e.eval o f := by
  unfold GE.light at h
  split at h
  · next x k d hl =>
    split at h
    · next hc =>
      obtain ⟨m, hm, rfl⟩ := Option.map_eq_some_iff.mp h
      have hx := hL x hc.1
      simp only [Frame.u] at hx
      have hle : k * (f.vars.get .u64 x).toNat ≤ k * 2 ^ 48 := Nat.mul_le_mul_left _ (by omega)
      have hv := (linear_ok e hl rfl (o := o) (f := f)).2 (by omega)
      simp only at hv
      rw [hv]
      simp only [GE.eval, times_ok hm, bind, Except.bind, arith, IOp.u64]
      congr 1
      apply BitVec.eq_of_toNat_eq
      rw [BitVec.toNat_add, BitVec.toNat_ofNat, BitVec.toNat_ofNat, BitVec.toNat_ofNat, ← Nat.add_mod]
    · exact absurd h (by simp)
  · exact absurd h (by simp)

theorem light_ok (o : FOps) (S : CallSem) (n : Nat) (st : GS) : ∀ (L : List String) (f : Frame),
    (∀ x ∈ L, f.u x < 2 ^ 48) → (st.light L).eval o S n f = st.eval o S n f := by
  induction st with
  | seq a b iha ihb =>
    intro L f hL
    simp only [GS.light, GS.eval, iha L f hL]
    split
    · next f1 h1 =>
      refine ihb _ f1 fun x hx => ?_
      obtain ⟨h2, h3⟩ := List.mem_filter.mp hx
      rw [rests_ok h3 h1]; exact hL x h2
    · rfl
  | ite c a b iha ihb => intro L f hL; simp only [GS.light, GS.eval, iha L f hL, ihb L f hL]
  | set t x e =>
    intro L f hL
    cases t with
    | u64 =>
      simp only [GS.light]
      cases h : GE.light L e with
      | none => rfl
      | some e' => simp only [Option.getD, GS.eval, light_expr h hL]
    | _ => rfl
  | _ => intro L f _; rfl

theorem or_ok (o : FOps) (f : Frame) : ∀ L, ∃ v : BitVec 64, (orOf L).eval o f = .ok v ∧ ∀ x ∈ L, f.u x ≤ v.toNat
  | [] => ⟨0, rfl, fun _ h => absurd h (by simp)⟩
  | [x] => ⟨_, rfl, fun y h => by rw [List.mem_singleton.mp h]; exact Int.le_refl _⟩
  | x :: y :: L => by
    obtain ⟨v, h1, h2⟩ := or_ok o f (y :: L)
    refine ⟨f.vars.get .u64 x ||| v, ?_, fun z hz => ?_⟩
    · simp only [orOf, GE.eval, bind, Except.bind, h1, arith, IOp.u64]
    · rw [BitVec.toNat_or]
      rcases List.mem_cons.mp hz with rfl | hz
      · simp only [Frame.u]; exact Int.ofNat_le.mpr Nat.left_le_or
      · exact Int.le_trans (h2 z hz) (Int.ofNat_le.mpr Nat.right_le_or)

theorem easy_ok (o : FOps) (S : CallSem) (n : Nat) (b : GS) (f : Frame) : b.easy.eval o S n f = b.eval o S n f := by
  simp only [GS.easy]
  split
  · obtain ⟨v, h1, h2⟩ := or_ok o f b.sums.eraseDups
    have hg : (GE.cmp .u64 .lt (orOf b.sums.eraseDups) (.u64 0x1000000000000)).eval o f = .ok (decide ((v.toNat : Int) < 2 ^ 48)) := by
      simp only [GE.eval, h1, bind, Except.bind, pure, Except.pure, compare, Cmp.int]
      rfl
    by_cases hv : (v.toNat : Int) < 2 ^ 48
    · simp only [GS.eval, hg, hv, decide_true]
      exact light_ok o S n b _ f fun x hx => Int.lt_of_le_of_lt (h2 x hx) hv
    · simp only [GS.eval, hg, hv, decide_false]
  · rfl

theorem easy_binds (b : GS) : b.easy.binds = b.binds := by
  simp only [GS.easy]
  split
  · next h =>
    simp only [Bool.and_eq_true, List.isEmpty_iff] at h
    simp only [GS.binds, h.1.1.2, h.1.2, List.append_nil]
  · rfl

/-! ### Small numbers with a sign -/

theorem fits_byte (v : BitVec 8) : fits .i64 (v.toNat : Int) = .ok (BitVec.ofInt 64 v.toNat) := by
  have hv := v.isLt
  simp only [fits]
  split
  · rfl
  · next h => exact absurd (by constructor <;> omega) h

theorem convert_byte (o : FOps) (v : BitVec 8) : convert o .u8 .i64 v = .ok (BitVec.ofInt 64 (v.toNat : Int)) := by
  rw [← fits_byte v]
  simp only [convert, whole]

/-- For any two types: with these two filled in, Lean's kernel gets lost in unfolding. -/
theorem conv_eval (o : FOps) (f : Frame) (a b : GTy) (e : GE a) (v : a.den) (h : e.eval o f = .ok v) :
    (GE.conv a b e).eval o f = convert o a b v := by
  simp only [GE.eval, bind, Except.bind, h]

/-- Those in `A` keep to it. -/
def Frame.Within (f : Frame) (A : Bounds) : Prop := ∀ x B, A.lookup x = some B → (f.vars.get .i64 x).toInt.natAbs ≤ B

theorem lookup_over (A : Bounds) (g : String → Nat → Nat) (x : String) : (A.over g).lookup x = (A.lookup x).map (g x) := by
  induction A with
  | nil => rfl
  | cons p A ih =>
    obtain ⟨y, B⟩ := p
    have e : Bounds.over ((y, B) :: A) g = (y, g y B) :: Bounds.over A g := rfl
    rw [e, List.lookup_cons, List.lookup_cons]
    by_cases h : x = y
    · subst h; simp
    · have : (x == y) = false := by simpa using h
      simp only [this]; exact ih

/-- With other numbers, if they are right for each. -/
theorem within_over {f : Frame} {A : Bounds} {g : String → Nat → Nat}
    (h : ∀ x B, A.lookup x = some B → (f.vars.get .i64 x).toInt.natAbs ≤ g x B) : f.Within (A.over g) := by
  intro x B hx
  rw [lookup_over] at hx
  obtain ⟨C, hC, rfl⟩ := Option.map_eq_some_iff.mp hx
  exact h x C hC

theorem span_ok {A : Bounds} {o : FOps} {f : Frame} (hL : f.Within A)
    {t : GTy} (e : GE t) : ∀ {m : Nat}, e.span A = some m → ∀ (ht : t = .i64),
      ∃ v : BitVec 64, (ht ▸ e : GE .i64).eval o f = .ok v ∧ (ht ▸ e : GE .i64).wrap.eval o f = .ok v ∧ v.toInt.natAbs ≤ m ∧ m < 2 ^ 63 := by
  have fit (r : Int) (m : Nat) (h : r.natAbs ≤ m) (hm : m < 2 ^ 63) :
      (if -(2 ^ (64 - 1)) ≤ r ∧ r < 2 ^ (64 - 1) then Except.ok (BitVec.ofInt 64 r) else .error Stop.trap) = .ok (BitVec.ofInt 64 r) ∧
        (BitVec.ofInt 64 r).toInt = r := by
    refine ⟨if_pos (by omega), ?_⟩
    rw [BitVec.toInt_ofInt]; exact Int.bmod_eq_of_le (by omega) (by omega)
  induction e with
  | var t x =>
    intro m h ht; subst ht
    simp only [GE.span] at h
    split at h
    · next B hx =>
      split at h
      · next hB => simp only [Option.some.injEq] at h; subst h; exact ⟨f.vars.get .i64 x, by simp only [GE.eval], by simp only [GE.wrap, GE.eval], hL x B hx, hB⟩
      · exact absurd h (by simp)
    · exact absurd h (by simp)
  | i64 c =>
    intro m h _
    simp only [GE.span] at h
    split at h
    · next hc => simp only [Option.some.injEq] at h; subst h; exact ⟨c, by simp only [GE.eval], by simp only [GE.wrap, GE.eval], Nat.le_refl _, hc⟩
    · exact absurd h (by simp)
  | bin t op a b iha ihb =>
    intro m h ht; subst ht
    cases op with
    | add =>
      simp only [GE.span] at h
      split at h
      · next p q ha hb =>
        split at h
        · next hs =>
          simp only [Option.some.injEq] at h; subst h
          obtain ⟨v, a1, a2, a3, _⟩ := iha ha rfl
          obtain ⟨w, b1, b2, b3, _⟩ := ihb hb rfl
          obtain ⟨r1, r2⟩ := fit (v.toInt + w.toInt) (p + q) (by omega) hs
          refine ⟨BitVec.ofInt 64 (v.toInt + w.toInt), ?_, ?_, by rw [r2]; omega, hs⟩
          · simp only [GE.eval, bind, Except.bind] at a1 b1 ⊢; rw [a1, b1]; simp only [arith, IOp.signed]; exact r1
          · simp only [GE.wrap, GE.eval, bind, Except.bind] at a2 b2 ⊢; rw [a2, b2]
            simp only [arith, IOp.signed, BitVec.ofInt_add, BitVec.ofInt_toInt]
        · exact absurd h (by simp)
      · exact absurd h (by simp)
    | sub =>
      simp only [GE.span] at h
      split at h
      · next p q ha hb =>
        split at h
        · next hs =>
          simp only [Option.some.injEq] at h; subst h
          obtain ⟨v, a1, a2, a3, _⟩ := iha ha rfl
          obtain ⟨w, b1, b2, b3, _⟩ := ihb hb rfl
          obtain ⟨r1, r2⟩ := fit (v.toInt - w.toInt) (p + q) (by omega) hs
          refine ⟨BitVec.ofInt 64 (v.toInt - w.toInt), ?_, ?_, by rw [r2]; omega, hs⟩
          · simp only [GE.eval, bind, Except.bind] at a1 b1 ⊢; rw [a1, b1]; simp only [arith, IOp.signed]; exact r1
          · simp only [GE.wrap, GE.eval, bind, Except.bind] at a2 b2 ⊢; rw [a2, b2]
            exact congrArg Except.ok (BitVec.eq_of_toInt_eq (by rw [BitVec.toInt_sub, BitVec.toInt_ofInt]))
        · exact absurd h (by simp)
      · exact absurd h (by simp)
    | mul =>
      simp only [GE.span] at h
      split at h
      · next p q ha hb =>
        split at h
        · next hs =>
          simp only [Option.some.injEq] at h; subst h
          obtain ⟨v, a1, a2, a3, _⟩ := iha ha rfl
          obtain ⟨w, b1, b2, b3, _⟩ := ihb hb rfl
          have hm : (v.toInt * w.toInt).natAbs ≤ p * q := by rw [Int.natAbs_mul]; exact Nat.mul_le_mul a3 b3
          obtain ⟨r1, r2⟩ := fit (v.toInt * w.toInt) (p * q) hm hs
          refine ⟨BitVec.ofInt 64 (v.toInt * w.toInt), ?_, ?_, by rw [r2]; exact hm, hs⟩
          · simp only [GE.eval, bind, Except.bind] at a1 b1 ⊢; rw [a1, b1]; simp only [arith, IOp.signed]; exact r1
          · simp only [GE.wrap, GE.eval, bind, Except.bind] at a2 b2 ⊢; rw [a2, b2]
            simp only [arith, IOp.signed, BitVec.ofInt_mul, BitVec.ofInt_toInt]
        · exact absurd h (by simp)
      · exact absurd h (by simp)
    | _ => exact absurd h (by simp [GE.span])
  | conv a b e _ =>
    intro m h ht; subst ht
    cases a with
    | u8 =>
      cases e with
      | var _ x =>
        simp only [GE.span, Option.some.injEq] at h; subst h
        have hv := (f.vars.get .u8 x).isLt
        obtain ⟨_, r2⟩ := fit ((f.vars.get .u8 x).toNat : Int) 255 (by omega) (by omega)
        have r1 := (conv_eval o f .u8 .i64 (.var .u8 x) _ (by simp only [GE.eval])).trans (convert_byte o (f.vars.get .u8 x))
        exact ⟨_, r1, r1, by rw [r2]; omega, by omega⟩
      | _ => exact absurd (show (none : Option Nat) = some m from h) (by simp)
    | _ => exact absurd (show (none : Option Nat) = some m from h) (by simp)
  | _ => intro m h ht; first | exact absurd ht (by simp) | (subst ht; exact absurd (show (none : Option Nat) = some m from h) (by simp))

theorem brief_ok (o : FOps) (S : CallSem) (n : Nat) (x : String) (e : GE .i64) (f : Frame) :
    (GS.brief x e).eval o S n f = (GS.set .i64 x e).eval o S n f := by
  simp only [GS.brief]
  split
  · next y _ =>
    split
    · next h =>
      obtain ⟨m, hm⟩ := Option.isSome_iff_exists.mp h.2
      have hg : (GE.cmp .i64 .eq (.bin .i64 .shr (.var .i64 y) (.i64 48)) (.i64 0)).eval o f =
          .ok (decide (((f.vars.get .i64 y).sshiftRight 48).toInt = 0)) := rfl
      by_cases hv : ((f.vars.get .i64 y).sshiftRight 48).toInt = 0
      · simp only [GS.eval, hg, hv, decide_true]
        rw [BitVec.toInt_sshiftRight, Int.shiftRight_eq_div_pow] at hv
        obtain ⟨v, h1, h2, _⟩ := span_ok (o := o) (f := f) (A := [(y, 2 ^ 48)]) (fun x B hx => by
          rw [List.lookup_cons] at hx
          by_cases hxy : x = y
          · subst hxy; simp only [beq_self_eq_true, Option.some.injEq] at hx; subst hx; omega
          · have : (x == y) = false := by simpa using hxy
            rw [this] at hx; exact absurd hx (by simp)) e hm rfl
        simp only at h1 h2
        rw [h1, h2]
      · simp only [GS.eval, hg, hv, decide_false]
    · rfl
  · rfl

theorem brief_binds (x : String) (e : GE .i64) : (GS.brief x e).binds = [] := by
  simp only [GS.brief]; split
  · split <;> rfl
  · rfl

/-! ### The whole pass -/

theorem opt_eval (o : FOps) (S : CallSem) (n : Nat) (st : GS) : ∀ (F : Facts) (f : Frame), F.Hold f →
    (st.opt F).eval o S n f = st.eval o S n f := by
  induction st with
  | seq a b iha ihb =>
    intro F f hF
    simp only [GS.opt, GS.eval, iha F f hF]
    split
    · next f1 h1 => exact ihb _ f1 (after_ok hF h1)
    · rfl
  | ite c a b iha ihb =>
    intro F f hF
    simp only [GS.opt, GS.eval, iha F f hF, ihb F f hF]
  | «while» c b ih =>
    intro F f hF
    simp only [GS.opt]
    split
    · next g b' h => exact widen_ok h o S n f
    · refine (split_ok o S n _ _ f).trans ?_
      refine loop_same (P := (F.kept b).Hold) (fun f hf hc => ?_) (fun f f' hf _ he => ?_) n f
        (hF.sub fun p hp => (List.mem_filter.mp hp).1)
      · exact (told_ok o S n _ _ ((F.kept b).useful b) f
          (fun p hp => by
            obtain ⟨h1, h2⟩ := List.mem_filter.mp (List.mem_of_mem_take hp)
            simp only [Bool.and_eq_true, bne_iff_ne] at h2
            have := hf p h1
            simpa only [Frame.at0, h2.1.1.1.1, h2.1.1.1.2, if_false] using this)).trans ((loose_ok o S n _ _ f (below_ok hf hc)).trans (ih _ f hf))
      · rw [← kept_again]; exact kept_ok hf he
  | _ => intro F f _; rfl

theorem assumed_binds {b : GS} : ∀ {U : Facts}, (U.assumed b).binds = b.binds
  | [] => rfl
  | _ :: U => by
    show [] ++ (Facts.assumed U b).binds = _
    rw [List.nil_append]; exact assumed_binds

theorem told_binds (P : List String) (st : GS) : ∀ U, (st.told P U).binds = st.binds := by
  induction st with
  | seq a b iha ihb => intro U; simp only [GS.told, assumed_binds, GS.binds, iha, ihb]
  | ite c a b iha ihb => intro U; simp only [GS.told, assumed_binds, GS.binds, iha, ihb]
  | _ => intro U; exact assumed_binds

theorem widenSum_binds {c g : GE .bool} {a a' st : GS} (h : GS.widenSum c a st = some (g, a')) :
    a'.binds = [] ∧ a.binds = [] ∧ st.binds = [] := by
  unfold GS.widenSum at h
  split at h
  case h_2 => exact absurd h (by simp)
  split at h
  · simp only [Option.some.injEq, Prod.mk.injEq] at h
    obtain ⟨rfl, rfl⟩ := h
    exact ⟨rfl, rfl, rfl⟩
  · exact absurd h (by simp)

theorem widen_binds {c g : GE .bool} {b b' : GS} (h : GS.widen c b = some (g, b')) : b'.binds = [] ∧ b.binds = [] := by
  unfold GS.widen at h
  split at h
  · split at h
    · simp only [Option.map_eq_some_iff, Prod.mk.injEq, Prod.exists] at h
      obtain ⟨_, _, h, rfl, rfl⟩ := h
      obtain ⟨h1, h2, h3⟩ := widenSum_binds h
      simp [GS.binds, h1, h2, h3]
    · exact absurd h (by simp)
  · simp only [Option.map_eq_some_iff, Prod.mk.injEq, Prod.exists] at h
    obtain ⟨_, _, h, rfl, rfl⟩ := h
    obtain ⟨h1, h2, h3⟩ := widenSum_binds h
    simp [GS.binds, h1, h2, h3]
  · exact absurd h (by simp)

theorem opt_binds (st : GS) : ∀ F, (st.opt F).binds = st.binds := by
  induction st with
  | seq a b iha ihb => intro F; simp only [GS.opt, GS.binds, iha, ihb]
  | ite c a b iha ihb => intro F; simp only [GS.opt, GS.binds, iha, ihb]
  | «while» c b ih =>
    intro F
    simp only [GS.opt]
    split
    · next g b' h =>
      obtain ⟨h1, h2⟩ := widen_binds h
      simp only [GS.binds, h1, h2, List.append_nil]
    · rw [split_binds]; simp only [GS.binds, told_binds, loose_binds]; exact ih _
  | _ => intro F; rfl

theorem lookup_opt (p : Prog) (f : String) : p.opt.lookup f = (p.lookup f).map Def.opt := by
  induction p with
  | nil => rfl
  | cons d p ih =>
    obtain ⟨g, d⟩ := d
    have e : Prog.opt ((g, d) :: p) = (g, d.opt) :: Prog.opt p := rfl
    rw [e, List.lookup_cons, List.lookup_cons]
    cases f == g
    · exact ih
    · rfl

/-- **The optimizer changes nothing**: every call of the optimized program does what it
    did, in as many steps. -/
theorem opt_same (o : FOps) (p : Prog) (n : Nat) : p.opt.call o n = p.call o n := by
  induction n with
  | zero => rfl
  | succ n ih =>
    funext f vs m
    simp only [Prog.call, Prog.enter, lookup_opt, ih]
    cases p.lookup f with
    | none => rfl
    | some d =>
      cases d with
      | kernel | sys => rfl
      | fn fn =>
        by_cases ha : fn.accel.isSome = true
        · simp only [Option.map, Def.opt, ha, if_true]
        · simp only [Option.map, Def.opt, ha, Bool.false_eq_true, if_false]
          have hb : boundIn (fn.body.opt []).binds = boundIn fn.body.binds := by
            rw [opt_binds]
          simp only [Fn.scoped, Fn.run, hb, opt_eval o _ _ fn.body [] _ (fun _ h => absurd h (by simp)), fallOff, Fn.names]

/-- What is compiled, the blocks of the optimized program, does what the source says. -/
theorem compiled_correct (o : FOps) (p : Prog) (f : String) (vs : List ArgV) (m : Mem Cell)
    (r : Outcome) : (∃ k, p.opt.flow o k f vs m = some r) ↔ ∃ n, p.call o n f vs m = some r := by
  rw [program_correct]; simp only [opt_same]

/-! ### Several rounds at once -/

theorem most_ok {t : GTy} (e : GE t) : ∀ {L : List String} {B m : Nat}, e.most L B = some m → ∀ (ht : t = .u64) {o : FOps} {f : Frame}
    {v : BitVec 64}, (∀ x ∈ L, f.u x ≤ B) → (ht ▸ e : GE .u64).eval o f = .ok v → v.toNat ≤ m := by
  induction e with
  | var t y =>
    intro L B m h ht o f v hL he
    subst ht
    simp only [GE.most] at h
    split at h
    · next hy =>
      cases h
      simp only [GE.eval, Except.ok.injEq] at he
      subst he
      have := hL y hy
      simp only [Frame.u] at this
      omega
    · exact absurd h (by simp)
  | u64 c =>
    intro L B m h ht o f v hL he
    simp only [GE.most, Option.some.injEq] at h
    simp only [GE.eval, Except.ok.injEq] at he
    subst he h; exact Nat.le_refl _
  | bin t op a b iha ihb =>
    intro L B m h ht o f v hL he
    subst ht
    have parts : ∃ x y, a.eval o f = .ok x ∧ b.eval o f = .ok y ∧ IOp.u64 op x y = .ok v := by
      simp only [GE.eval, bind, Except.bind] at he
      cases h1 : a.eval o f with
      | error => rw [h1] at he; exact absurd he (by simp)
      | ok x =>
        cases h2 : b.eval o f with
        | error => rw [h1, h2] at he; exact absurd he (by simp)
        | ok y => rw [h1, h2] at he; exact ⟨x, y, rfl, rfl, he⟩
    obtain ⟨x, y, h1, h2, h3⟩ := parts
    have small {r : Nat} {w : BitVec 64} (hw : (if r < 2 ^ 64 then Except.ok (BitVec.ofNat 64 r) else .error Stop.trap) = .ok w) : w.toNat = r := by
      split at hw
      · next hr => cases hw; rw [BitVec.toNat_ofNat]; exact Nat.mod_eq_of_lt hr
      · exact absurd hw (by simp)
    unfold GE.most at h
    split at h
    · next he => cases he
    · next he => cases he
    · next a' b' _ he =>
      cases he
      split at h
      · next p q hp hq =>
        cases h
        have := iha hp rfl hL h1; have := ihb hq rfl hL h2
        have := small h3; omega
      · exact absurd h (by simp)
    · next a' b' _ he =>
      cases he
      split at h
      · next p q hp hq =>
        cases h
        rw [small h3]; exact Nat.mul_le_mul (iha hp rfl hL h1) (ihb hq rfl hL h2)
      · exact absurd h (by simp)
    · next a' b' _ he =>
      cases he
      have := iha h rfl hL h1
      simp only [IOp.u64] at h3
      split at h3
      · exact absurd h3 (by simp)
      · have := small h3; omega
    · next a' b' _ he =>
      cases he
      have := iha h rfl hL h1
      simp only [IOp.u64] at h3
      split at h3
      · exact absurd h3 (by simp)
      · rw [small h3]; exact Nat.le_trans (Nat.div_le_self _ _) this
    · next a' b' _ he =>
      cases he
      have := iha h rfl hL h1
      simp only [IOp.u64] at h3
      split at h3
      · exact absurd h3 (by simp)
      · rw [small h3]; exact Nat.le_trans (Nat.mod_le _ _) this
    · next a' b' _ he =>
      cases he
      have := iha h rfl hL h1
      simp only [IOp.u64] at h3
      split at h3
      · cases h3
        rw [BitVec.toNat_ushiftRight, Nat.shiftRight_eq_div_pow]
        exact Nat.le_trans (Nat.div_le_self _ _) this
      · exact absurd h3 (by simp)
    · exact absurd h (by simp)
  | _ => intro L B m h; exact absurd h (by simp [GE.most])

theorem reach_ok (o : FOps) (S : CallSem) (n : Nat) {L : List String} (st : GS) : ∀ {B B' : Nat} {f f' : Frame},
    st.reach L B = some B' → (∀ x ∈ L, f.u x ≤ B) → st.eval o S n f = some (.norm f') → ∀ x ∈ L, f'.u x ≤ B' := by
  induction st with
  | skip =>
    intro B B' f f' h hL he
    simp only [GS.reach, Option.some.injEq] at h
    simp only [GS.eval, Option.some.injEq, Res.norm.injEq] at he
    subst h he; exact hL
  | assume a b =>
    intro B B' f f' h hL he
    simp only [GS.reach, Option.some.injEq] at h
    simp only [GS.eval, Option.some.injEq] at he
    split at he
    · simp only [Res.ofExcept, Res.norm.injEq] at he; subst h he; exact hL
    · exact absurd he (by simp [Res.ofExcept])
  | seq a b iha ihb =>
    intro B B' f f' h hL he
    simp only [GS.reach] at h
    split at h
    · next B1 h1 =>
      simp only [GS.eval] at he
      split at he
      · next f1 e1 => exact ihb h (iha h1 hL e1) he
      · next hn => exact absurd he (hn f')
    · exact absurd h (by simp)
  | ite c a b iha ihb =>
    intro B B' f f' h hL he
    simp only [GS.reach] at h
    split at h
    · next p q hp hq =>
      cases h
      simp only [GS.eval] at he
      split at he
      · exact absurd he (by simp)
      · intro x hx; have := iha hp hL he x hx; omega
      · intro x hx; have := ihb hq hL he x hx; omega
    · exact absurd h (by simp)
  | set t y e =>
    intro B B' f f' h hL he
    simp only [GS.eval, bind, Except.bind, Option.some.injEq] at he
    cases hv : e.eval o f with
    | error => rw [hv] at he; exact absurd he (by simp [Res.ofExcept])
    | ok v =>
      rw [hv] at he
      simp only [pure, Except.pure, Res.ofExcept, Res.norm.injEq] at he
      subst he
      intro x hx
      by_cases hty : t = .u64
      · subst hty
        simp only [GS.reach] at h
        split at h
        · obtain ⟨m, hm, rfl⟩ := Option.map_eq_some_iff.mp h
          by_cases hxy : x = y
          · subst hxy
            have := most_ok e hm rfl hL hv
            simp only [Frame.u, Store.get_set]; omega
          · have := hL x hx
            simp only [Frame.u, Store.get_set_ne _ _ _ _ _ _ hxy] at this ⊢; omega
        · next hy =>
          cases h
          have hxy : x ≠ y := fun e => hy (e ▸ hx)
          have := hL x hx
          simp only [Frame.u, Store.get_set_ne _ _ _ _ _ _ hxy] at this ⊢; exact this
      · have : B' = B := by
          cases t with
          | u64 => exact absurd rfl hty
          | _ => simp only [GS.reach, Option.some.injEq] at h; exact h.symm
        subst this
        have h0 := hL x hx
        simp only [Frame.u] at h0 ⊢
        rw [get_other (fun h => hty h.1)]; exact h0
  | _ => intro B B' f f' h; exact absurd h (by simp [GS.reach])

theorem fits_now {L : List String} {b : GS} {j B : Nat} (h : b.fits L j B = true) : B < 2 ^ 48 := by
  cases j with
  | zero => exact of_decide_eq_true h
  | succ j => simp only [GS.fits, Bool.and_eq_true] at h; exact of_decide_eq_true h.1

/-- `j + 1` rounds of a body that does what `b` does wherever `P` holds. -/
inductive Turns (o : FOps) (S : CallSem) (n : Nat) (c : GE .bool) (b : GS) : Nat → (Frame → Prop) → GS → Prop
  | last {P q} (e : ∀ f, P f → GS.eval o S n q f = b.eval o S n f) : Turns o S n c b 0 P q
  | more {j P P' q t} (e : ∀ f, P f → GS.eval o S n q f = b.eval o S n f) (k : ∀ f f', P f → b.eval o S n f = some (.norm f') → P' f')
      (r : Turns o S n c b j P' t) : Turns o S n c b (j + 1) P (.seq q (.ite c t .skip))
  /-- a question on the way, and no more rounds if the answer is no -/
  | pause {j : Nat} {P P' P'' : Frame → Prop} {q t m : GS} (e : ∀ f, P f → GS.eval o S n q f = b.eval o S n f) (k : ∀ f f', P f → b.eval o S n f = some (.norm f') → P' f')
      (a : ∀ f, P' f → GS.eval o S n m f = some (.norm f) ∨ P'' f ∧ GS.eval o S n m f = GS.eval o S n t f)
      (r : Turns o S n c b j P'' t) : Turns o S n c b (j + 1) P (.seq q (.ite c m .skip))

/-- What the loop returns, the rounds come to as well: they stop with it, or the loop goes on after them. -/
theorem turn_there {o : FOps} {S : CallSem} {n : Nat} {c : GE .bool} {b : GS} {j : Nat} {P : Frame → Prop} {t : GS} (T : Turns o S n c b j P t) :
    ∀ {f : Frame} {m : Nat} {r : Res}, P f → c.eval o f = .ok true →
      loop (fun f => c.eval o f) (b.eval o S n) (m + 1) f = some r →
      (∃ q, t.eval o S n f = some (.stop q) ∧ r = .stop q) ∨
        ∃ f' m', m' ≤ m ∧ t.eval o S n f = some (.norm f') ∧ loop (fun f => c.eval o f) (b.eval o S n) m' f' = some r := by
  induction T with
  | last e =>
    intro f m r hP hc h
    simp only [loop, hc] at h
    simp only [e f hP]
    cases hb : b.eval o S n f with
    | none => rw [hb] at h; exact absurd h (by simp)
    | some q =>
      rw [hb] at h
      cases q with
      | stop q => simp only [Option.some.injEq] at h; exact .inl ⟨q, rfl, h.symm⟩
      | norm f' => exact .inr ⟨f', m, Nat.le_refl _, rfl, h⟩
  | more e k _ ih =>
    intro f m r hP hc h
    simp only [loop, hc] at h
    simp only [GS.eval, e f hP]
    cases hb : b.eval o S n f with
    | none => rw [hb] at h; exact absurd h (by simp)
    | some q =>
      rw [hb] at h
      cases q with
      | stop q => simp only [Option.some.injEq] at h; exact .inl ⟨q, rfl, h.symm⟩
      | norm f1 =>
        have hP1 := k f f1 hP hb
        simp only at h ⊢
        cases m with
        | zero => exact absurd h (by simp [loop])
        | succ m =>
          cases hc1 : c.eval o f1 with
          | error s => simp only [loop, hc1, Option.some.injEq] at h; exact .inl ⟨_, rfl, h.symm⟩
          | ok v =>
            cases v with
            | false => exact .inr ⟨f1, m + 1, Nat.le_refl _, rfl, h⟩
            | true =>
              rcases ih hP1 hc1 h with ⟨q, h1, h2⟩ | ⟨f', m', h0, h1, h2⟩
              · exact .inl ⟨q, h1, h2⟩
              · exact .inr ⟨f', m', by omega, h1, h2⟩
  | pause e k a _ ih =>
    intro f m r hP hc h
    simp only [loop, hc] at h
    simp only [GS.eval, e f hP]
    cases hb : b.eval o S n f with
    | none => rw [hb] at h; exact absurd h (by simp)
    | some q =>
      rw [hb] at h
      cases q with
      | stop q => simp only [Option.some.injEq] at h; exact .inl ⟨q, rfl, h.symm⟩
      | norm f1 =>
        have hP1 := k f f1 hP hb
        simp only at h ⊢
        cases m with
        | zero => exact absurd h (by simp [loop])
        | succ m =>
          cases hc1 : c.eval o f1 with
          | error s => simp only [loop, hc1, Option.some.injEq] at h; exact .inl ⟨_, rfl, h.symm⟩
          | ok v =>
            cases v with
            | false => exact .inr ⟨f1, m + 1, Nat.le_refl _, rfl, h⟩
            | true =>
              rcases a f1 hP1 with ha | ⟨hw, ha⟩
              · exact .inr ⟨f1, m + 1, Nat.le_refl _, by simp only [ha], h⟩
              · simp only [ha]
                rcases ih hw hc1 h with ⟨q, h1, h2⟩ | ⟨f', m', h0, h1, h2⟩
                · exact .inl ⟨q, h1, h2⟩
                · exact .inr ⟨f', m', by omega, h1, h2⟩

/-- And what the rounds come to, the loop does, with a step for each. -/
theorem turn_back {o : FOps} {S : CallSem} {n : Nat} {c : GE .bool} {b : GS} {j : Nat} {P : Frame → Prop} {t : GS} (T : Turns o S n c b j P t) :
    ∀ {f : Frame}, P f → c.eval o f = .ok true →
      (∀ q, t.eval o S n f = some (.stop q) → loop (fun f => c.eval o f) (b.eval o S n) (j + 1) f = some (.stop q)) ∧
      ∀ f', t.eval o S n f = some (.norm f') → ∀ k r, loop (fun f => c.eval o f) (b.eval o S n) k f' = some r →
        loop (fun f => c.eval o f) (b.eval o S n) (k + j + 1) f = some r := by
  induction T with
  | last e =>
    intro f hP hc
    simp only [e f hP]
    refine ⟨fun q h => by simp only [loop, hc, h], fun f' h k r hk => by simp only [loop, hc, h]; exact hk⟩
  | @more j _ _ _ _ e k _ ih =>
    intro f hP hc
    simp only [GS.eval, e f hP]
    cases hb : b.eval o S n f with
    | none => exact ⟨fun _ h => absurd h (by simp), fun _ h => absurd h (by simp)⟩
    | some q =>
      cases q with
      | stop q =>
        refine ⟨fun q' h => ?_, fun _ h => absurd h (by simp)⟩
        simp only [loop, hc, hb]; exact h
      | norm f1 =>
        have hP1 := k f f1 hP hb
        simp only
        cases hc1 : c.eval o f1 with
        | error s =>
          refine ⟨fun q h => ?_, fun _ h => absurd h (by simp)⟩
          simp only [loop, hc, hb, hc1]; exact h
        | ok v =>
          cases v with
          | false =>
            refine ⟨fun _ h => absurd h (by simp), fun f' h k r hk => ?_⟩
            simp only [Option.some.injEq, Res.norm.injEq] at h
            subst h
            rw [loop, hc]; simp only [hb]
            exact loop_mono (fun _ _ h => h) (by omega) hk
          | true =>
            obtain ⟨i1, i2⟩ := ih hP1 hc1
            refine ⟨fun q h => ?_, fun f' h k r hk => ?_⟩
            · rw [loop, hc]; simp only [hb]; exact i1 q h
            · rw [show k + (j + 1) + 1 = (k + j + 1) + 1 by omega, loop, hc]; simp only [hb]; exact i2 f' h k r hk
  | @pause j _ _ _ _ _ _ e k a _ ih =>
    intro f hP hc
    simp only [GS.eval, e f hP]
    cases hb : b.eval o S n f with
    | none => exact ⟨fun _ h => absurd h (by simp), fun _ h => absurd h (by simp)⟩
    | some q =>
      cases q with
      | stop q =>
        refine ⟨fun q' h => ?_, fun _ h => absurd h (by simp)⟩
        simp only [loop, hc, hb]; exact h
      | norm f1 =>
        have hP1 := k f f1 hP hb
        simp only
        cases hc1 : c.eval o f1 with
        | error s =>
          refine ⟨fun q h => ?_, fun _ h => absurd h (by simp)⟩
          simp only [loop, hc, hb, hc1]; exact h
        | ok v =>
          cases v with
          | false =>
            refine ⟨fun _ h => absurd h (by simp), fun f' h k r hk => ?_⟩
            simp only [Option.some.injEq, Res.norm.injEq] at h
            subst h
            rw [loop, hc]; simp only [hb]
            exact loop_mono (fun _ _ h => h) (by omega) hk
          | true =>
            rcases a f1 hP1 with ha | ⟨hw, ha⟩
            · simp only [ha]
              refine ⟨fun _ h => absurd h (by simp), fun f' h k r hk => ?_⟩
              simp only [Option.some.injEq, Res.norm.injEq] at h
              subst h
              rw [loop, hc]; simp only [hb]
              exact loop_mono (fun _ _ h => h) (by omega) hk
            · simp only [ha]
              obtain ⟨i1, i2⟩ := ih hw hc1
              refine ⟨fun q h => ?_, fun f' h k r hk => ?_⟩
              · rw [loop, hc]; simp only [hb]; exact i1 q h
              · rw [show k + (j + 1) + 1 = (k + j + 1) + 1 by omega, loop, hc]; simp only [hb]; exact i2 f' h k r hk

/-- From here `s` does what `b` does, or up to sixteen rounds of the loop over it. -/
def Goes (o : FOps) (S : CallSem) (n : Nat) (c : GE .bool) (b s : GS) (f : Frame) : Prop :=
  s.eval o S n f = b.eval o S n f ∨ ∃ (j : Nat) (P : Frame → Prop) (t : GS), j ≤ 15 ∧ Turns o S n c b j P t ∧ P f ∧ s.eval o S n f = t.eval o S n f

/-- A loop whose rounds do `t` where that is allowed, or else `b`, for one over `b`. -/
theorem many_there {o : FOps} {S : CallSem} {n : Nat} {c : GE .bool} {b s : GS}
    (hs : ∀ f, Goes o S n c b s f) :
    ∀ N, ∀ k ≤ N, ∀ f r, loop (fun f => c.eval o f) (b.eval o S n) k f = some r →
      loop (fun f => c.eval o f) (s.eval o S n) N f = some r := by
  intro N
  induction N with
  | zero => intro k hk f r h; obtain rfl : k = 0 := by omega
            exact absurd h (by simp [loop])
  | succ N ihN =>
    intro k hk f r h
    cases k with
    | zero => exact absurd h (by simp [loop])
    | succ k =>
      cases hc : c.eval o f with
      | error s => simp only [loop, hc] at h ⊢; exact h
      | ok w =>
        cases w with
        | false => simp only [loop, hc] at h ⊢; exact h
        | true =>
          rcases hs f with e | ⟨j, P, t, hj, T, hP, e⟩
          case inr =>
            rcases turn_there T hP hc h with ⟨q, h1, h2⟩ | ⟨f', m', h0, h1, h2⟩
            · simp only [loop, hc, e, h1, h2]
            · simp only [loop, hc, e, h1]; exact ihN m' (by omega) f' r h2
          case inl =>
            rw [loop, hc] at h ⊢
            simp only [e] at h ⊢
            cases hb : b.eval o S n f with
            | none => rw [hb] at h; exact absurd h (by simp)
            | some q =>
              rw [hb] at h
              cases q with
              | norm f' => exact ihN k (by omega) f' r h
              | stop _ => exact h

theorem many_back {o : FOps} {S : CallSem} {n : Nat} {c : GE .bool} {b s : GS}
    (hs : ∀ f, Goes o S n c b s f) :
    ∀ N f r, loop (fun f => c.eval o f) (s.eval o S n) N f = some r →
      loop (fun f => c.eval o f) (b.eval o S n) (16 * N) f = some r := by
  intro N
  induction N with
  | zero => intro f r h; exact absurd h (by simp [loop])
  | succ N ihN =>
    intro f r h
    rw [show 16 * (N + 1) = 16 * N + 15 + 1 by omega]
    cases hc : c.eval o f with
    | error s => simp only [loop, hc] at h ⊢; exact h
    | ok w =>
      cases w with
      | false => simp only [loop, hc] at h ⊢; exact h
      | true =>
        rcases hs f with e | ⟨j, P, t, hj, T, hP, e⟩
        case inr =>
          obtain ⟨i1, i2⟩ := turn_back T hP hc
          simp only [loop, hc, e] at h
          cases ht : t.eval o S n f with
          | none => rw [ht] at h; exact absurd h (by simp)
          | some q =>
            rw [ht] at h
            cases q with
            | stop q => exact loop_mono (fun _ _ h => h) (by omega) ((i1 q ht).trans h)
            | norm f' => exact loop_mono (fun _ _ h => h) (by omega) (i2 f' ht (16 * N) r (ihN f' r h))
        case inl =>
          rw [loop, hc] at h ⊢
          simp only [e] at h
          cases hb : b.eval o S n f with
          | none => rw [hb] at h; exact absurd h (by simp)
          | some q =>
            rw [hb] at h
            cases q with
            | norm f' => exact loop_mono (fun _ _ h => h) (by omega) (ihN f' r h)
            | stop _ => exact h

theorem light_turns (o : FOps) (S : CallSem) (n : Nat) {L : List String} {c : GE .bool} {b : GS} (j : Nat) : ∀ {B : Nat}, b.fits L j B = true →
    Turns o S n c b j (fun f => ∀ x ∈ L, f.u x ≤ B) (b.turn L c j) := by
  have same {j B : Nat} (hB : b.fits L j B = true) (f : Frame) (hL : ∀ x ∈ L, f.u x ≤ B) : (b.light L).eval o S n f = b.eval o S n f :=
    light_ok o S n b L f fun x hx => by have := hL x hx; have := fits_now hB; omega
  induction j with
  | zero => intro B hB; exact .last (same hB)
  | succ j ih =>
    intro B hB
    have h := hB
    simp only [GS.fits, Bool.and_eq_true] at h
    have h2 := h.2
    split at h2
    · next B' hr => exact .more (same hB) (fun f f' hL hb => reach_ok o S n b hr hL hb) (ih h2)
    · exact absurd h2 (by simp)

/-! The same with a sign -/

theorem calm_ok (o : FOps) (S : CallSem) (n : Nat) (st : GS) : ∀ {A A' : Bounds} {q : GS},
    st.calm A = some (q, A') → ∀ f : Frame, f.Within A →
      q.eval o S n f = st.eval o S n f ∧ ∀ f', st.eval o S n f = some (.norm f') → f'.Within A' := by
  induction st with
  | skip =>
    intro A A' q h f hL
    simp only [GS.calm, Option.some.injEq, Prod.mk.injEq] at h
    obtain ⟨rfl, rfl⟩ := h
    exact ⟨rfl, fun f' he => by simp only [GS.eval, Option.some.injEq, Res.norm.injEq] at he; subst he; exact hL⟩
  | assume a b =>
    intro A A' q h f hL
    simp only [GS.calm, Option.some.injEq, Prod.mk.injEq] at h
    obtain ⟨rfl, rfl⟩ := h
    refine ⟨rfl, fun f' he => ?_⟩
    simp only [GS.eval, Option.some.injEq] at he
    split at he
    · simp only [Res.ofExcept, Res.norm.injEq] at he; subst he; exact hL
    · exact absurd he (by simp [Res.ofExcept])
  | seq a b iha ihb =>
    intro A A' q h f hL
    simp only [GS.calm] at h
    split at h
    · next a' A1 ha =>
      obtain ⟨⟨b', A2⟩, hb, hq⟩ := Option.map_eq_some_iff.mp h
      simp only [Prod.mk.injEq] at hq
      obtain ⟨rfl, rfl⟩ := hq
      obtain ⟨e1, k1⟩ := iha ha f hL
      simp only [GS.eval, e1]
      split
      · next f1 hf => exact ihb hb f1 (k1 f1 hf)
      · next hn => exact ⟨rfl, fun f' he => absurd he (hn f')⟩
    · exact absurd h (by simp)
  | ite c a b iha ihb =>
    intro A A' q h f hL
    simp only [GS.calm] at h
    split at h
    · next a' A1 b' A2 ha hb =>
      simp only [Option.some.injEq, Prod.mk.injEq] at h
      obtain ⟨rfl, rfl⟩ := h
      obtain ⟨e1, k1⟩ := iha ha f hL
      obtain ⟨e2, k2⟩ := ihb hb f hL
      simp only [GS.eval, e1, e2, true_and]
      intro f' he
      split at he
      · exact absurd he (by simp)
      · exact within_over fun z B hz => Nat.le_trans (k1 f' he z B hz) (Nat.le_max_left _ _)
      · refine within_over fun z B hz => Nat.le_trans ?_ (Nat.le_max_right _ _)
        cases h2 : A2.lookup z with
        | some C => exact k2 f' he z C h2
        | none =>
          simp only [Option.getD]
          have := (f'.vars.get .i64 z).toInt_lt; have := (f'.vars.get .i64 z).le_toInt; omega
    · exact absurd h (by simp)
  | set t y e =>
    intro A A' q h f hL
    have other (hy : ¬(t = .i64 ∧ (A.lookup y).isSome)) : ∀ f', (GS.set t y e).eval o S n f = some (.norm f') → f'.Within A := by
      intro f' he x B hx
      simp only [GS.eval, bind, Except.bind, Option.some.injEq] at he
      cases hv : e.eval o f with
      | error => rw [hv] at he; exact absurd he (by simp [Res.ofExcept])
      | ok v =>
        rw [hv] at he
        simp only [pure, Except.pure, Res.ofExcept, Res.norm.injEq] at he
        subst he
        simp only
        rw [Store.get_set_other _ _ _ _ _ _ (fun e => hy ⟨e.2.symm, by rw [← e.1, hx]; rfl⟩)]
        exact hL x B hx
    by_cases ht : t = .i64
    · subst ht
      simp only [GS.calm] at h
      split at h
      · next hy =>
        obtain ⟨m, hm, hq⟩ := Option.map_eq_some_iff.mp h
        simp only [Prod.mk.injEq] at hq
        obtain ⟨rfl, rfl⟩ := hq
        obtain ⟨v, h1, h2, h3, _⟩ := span_ok (o := o) (f := f) hL e hm rfl
        simp only at h1 h2
        refine ⟨by simp only [GS.eval, h1, h2], fun f' he => ?_⟩
        simp only [GS.eval, h1, bind, Except.bind, pure, Except.pure, Res.ofExcept, Option.some.injEq, Res.norm.injEq] at he
        subst he
        refine within_over fun x B hx => ?_
        by_cases hxy : x = y
        · subst hxy; simp only [Store.get_set, if_true]; exact h3
        · simp only [Store.get_set_ne _ _ _ _ _ _ hxy, if_neg hxy]; exact hL x B hx
      · next hy =>
        simp only [Option.some.injEq, Prod.mk.injEq] at h
        obtain ⟨rfl, rfl⟩ := h
        exact ⟨rfl, other (fun h => hy h.2)⟩
    · have h' : some (GS.set t y e, A) = some (q, A') := by
        cases t with
        | i64 => exact absurd rfl ht
        | _ => exact h
      simp only [Option.some.injEq, Prod.mk.injEq] at h'
      obtain ⟨rfl, rfl⟩ := h'
      exact ⟨rfl, other (fun h => ht h.1)⟩
  | _ => intro A A' q h; exact absurd h (by simp [GS.calm])

/-- What the question of `calmTurn` has to tell. -/
def Asks (o : FOps) (g : GE .bool) (L : List String) (T : Nat) : Prop :=
  ∀ f : Frame, ∃ v : Bool, g.eval o f = .ok v ∧ (v = true → ∀ x ∈ L, (f.vars.get .i64 x).toInt.natAbs ≤ T)

/-- And what `w` has to do with it: nothing, or `t` after such an answer. -/
def Onward (o : FOps) (S : CallSem) (n : Nat) (w : GS → GS) (L : List String) (T : Nat) : Prop :=
  ∀ (t : GS) (f : Frame), (w t).eval o S n f = some (.norm f) ∨
    (∀ x ∈ L, (f.vars.get .i64 x).toInt.natAbs ≤ T) ∧ (w t).eval o S n f = t.eval o S n f

theorem calm_turns (o : FOps) (S : CallSem) (n : Nat) {w : GS → GS} {L : List String} {T : Nat} {c : GE .bool} {b : GS} (j : Nat)
    (hw : j ≤ 7 ∨ Onward o S n w L T) :
    ∀ {A : Bounds} {t : GS}, b.calmTurn w L T c j A = some t → Turns o S n c b j (fun f => f.Within A) t := by
  induction j with
  | zero =>
    intro A t h
    obtain ⟨⟨q, A'⟩, hq, rfl⟩ := Option.map_eq_some_iff.mp h
    exact .last fun f hL => (calm_ok o S n b hq f hL).1
  | succ j ih =>
    intro A t h
    simp only [GS.calmTurn] at h
    split at h
    · next q A' hq =>
      have e := calm_ok o S n b hq
      split at h
      · obtain ⟨t', ht, rfl⟩ := Option.map_eq_some_iff.mp h
        refine .pause (P' := fun f => f.Within A') (fun f hL => (e f hL).1) (fun f f' hL hb => (e f hL).2 f' hb) (fun f hf => ?_)
          (ih (.inl (by omega)) ht)
        rcases hw.resolve_left (by omega) t' f with h1 | ⟨h2, h1⟩
        · exact .inl h1
        · refine .inr ⟨within_over fun x B hx => ?_, h1⟩
          split
          · next hxL => exact h2 x hxL
          · exact hf x B hx
      · obtain ⟨t', ht, rfl⟩ := Option.map_eq_some_iff.mp h
        exact .more (fun f hL => (e f hL).1) (fun f f' hL hb => (e f hL).2 f' hb) (ih (hw.imp (by omega) id) ht)
    · exact absurd h (by simp)

theorem lift_ok (o : FOps) (f : Frame) : ∀ L, ∃ v : BitVec 64, (liftOf L).eval o f = .ok v ∧
    ∀ x ∈ L, (f.vars.get .i64 x + 0x1000000000#64).toNat ≤ v.toNat
  | [] => ⟨0, rfl, fun _ h => absurd h (by simp)⟩
  | [x] => ⟨_, rfl, fun y h => by rw [List.mem_singleton.mp h]; exact Nat.le_refl _⟩
  | x :: y :: L => by
    obtain ⟨v, h1, h2⟩ := lift_ok o f (y :: L)
    refine ⟨(f.vars.get .i64 x + 0x1000000000#64) ||| v, ?_, fun z hz => ?_⟩
    · simp only [liftOf, GE.eval, bind, Except.bind, h1, arith, IOp.signed]; rfl
    · rw [BitVec.toNat_or]
      rcases List.mem_cons.mp hz with rfl | hz
      · exact Nat.left_le_or
      · exact Nat.le_trans (h2 z hz) Nat.right_le_or

theorem small_ok (o : FOps) (L : List String) : Asks o (tameOf L) L (2 ^ 36) := by
  intro f
  obtain ⟨w, h1, h2⟩ := lift_ok o f L
  refine ⟨decide ((w.sshiftRight 37).toInt = 0), ?_, fun h x hx => ?_⟩
  · simp only [tameOf, GE.eval, h1, bind, Except.bind, pure, Except.pure, compare, Cmp.int, arith, IOp.signed]
    rfl
  · have hw := of_decide_eq_true h
    rw [BitVec.toInt_sshiftRight, Int.shiftRight_eq_div_pow] at hw
    have hx := h2 x hx
    rw [BitVec.toNat_add] at hx
    rw [BitVec.toInt_eq_toNat_cond] at hw ⊢
    have := w.isLt; have := (f.vars.get .i64 x).isLt
    simp only [BitVec.toNat_ofNat] at hx
    split at hw <;> split <;> omega

theorem join_ok (o : FOps) (f : Frame) : ∀ L, ∃ v : BitVec 64, (joinOf L).eval o f = .ok v ∧ ∀ x ∈ L, (f.vars.get .i64 x).toNat ≤ v.toNat
  | [] => ⟨0, rfl, fun _ h => absurd h (by simp)⟩
  | [x] => ⟨_, rfl, fun y h => by rw [List.mem_singleton.mp h]; exact Nat.le_refl _⟩
  | x :: y :: L => by
    obtain ⟨v, h1, h2⟩ := join_ok o f (y :: L)
    refine ⟨f.vars.get .i64 x ||| v, ?_, fun z hz => ?_⟩
    · simp only [joinOf, GE.eval, bind, Except.bind, h1, arith, IOp.signed]
    · rw [BitVec.toNat_or]
      rcases List.mem_cons.mp hz with rfl | hz
      · exact Nat.left_le_or
      · exact Nat.le_trans (h2 z hz) Nat.right_le_or

theorem under31_ok (o : FOps) (L : List String) : Asks o (underOf L 31) L (2 ^ 31) := by
  intro f
  obtain ⟨w, h1, h2⟩ := join_ok o f L
  refine ⟨decide ((w.sshiftRight 31).toInt = 0), ?_, fun h x hx => ?_⟩
  · simp only [underOf, GE.eval, h1, bind, Except.bind, pure, Except.pure, compare, Cmp.int, arith, IOp.signed]
    rfl
  · have hw := of_decide_eq_true h
    rw [BitVec.toInt_sshiftRight, Int.shiftRight_eq_div_pow] at hw
    have hx := h2 x hx
    rw [BitVec.toInt_eq_toNat_cond] at hw ⊢
    have := w.isLt; have := (f.vars.get .i64 x).isLt
    split at hw <;> split <;> omega

theorem under61_ok (o : FOps) (L : List String) : Asks o (underOf L 61) L (2 ^ 61) := by
  intro f
  obtain ⟨w, h1, h2⟩ := join_ok o f L
  refine ⟨decide ((w.sshiftRight 61).toInt = 0), ?_, fun h x hx => ?_⟩
  · simp only [underOf, GE.eval, h1, bind, Except.bind, pure, Except.pure, compare, Cmp.int, arith, IOp.signed]
    rfl
  · have hw := of_decide_eq_true h
    rw [BitVec.toInt_sshiftRight, Int.shiftRight_eq_div_pow] at hw
    have hx := h2 x hx
    rw [BitVec.toInt_eq_toNat_cond] at hw ⊢
    have := w.isLt; have := (f.vars.get .i64 x).isLt
    split at hw <;> split <;> omega

/-- Each of `L` at most `T`, and what `A` says of the others. -/
theorem within_front {f : Frame} {T : Nat} {A : Bounds} : ∀ {L : List String},
    (∀ x ∈ L, (f.vars.get .i64 x).toInt.natAbs ≤ T) → f.Within A → f.Within (L.map (·, T) ++ A)
  | [], _, h => h
  | y :: L, hL, h => by
    intro x B hx
    rw [List.map_cons, List.cons_append, List.lookup_cons] at hx
    by_cases hxy : x = y
    · subst hxy; simp only [beq_self_eq_true, Option.some.injEq] at hx; subst hx; exact hL x List.mem_cons_self
    · have : (x == y) = false := by simpa using hxy
      rw [this] at hx
      exact within_front (fun z hz => hL z (List.mem_cons_of_mem _ hz)) h x B hx

theorem within_all {f : Frame} {T : Nat} {L : List String} (h : ∀ x ∈ L, (f.vars.get .i64 x).toInt.natAbs ≤ T) : f.Within (L.map (·, T)) := by
  have := within_front h (A := []) (fun _ _ h => absurd h (by simp))
  rwa [List.append_nil] at this

theorem calm_binds (st : GS) : ∀ {A A' : Bounds} {q : GS}, st.calm A = some (q, A') → q.binds = [] ∧ st.binds = [] := by
  induction st with
  | seq a b iha ihb =>
    intro A A' q h
    simp only [GS.calm] at h
    split at h
    · next ha =>
      obtain ⟨⟨b', A2⟩, hb, hq⟩ := Option.map_eq_some_iff.mp h
      simp only [Prod.mk.injEq] at hq
      obtain ⟨rfl, rfl⟩ := hq
      simp only [GS.binds, (iha ha).1, (iha ha).2, (ihb hb).1, (ihb hb).2, List.append_nil, and_self]
    · exact absurd h (by simp)
  | ite c a b iha ihb =>
    intro A A' q h
    simp only [GS.calm] at h
    split at h
    · next ha hb =>
      simp only [Option.some.injEq, Prod.mk.injEq] at h
      obtain ⟨rfl, rfl⟩ := h
      simp only [GS.binds, (iha ha).1, (iha ha).2, (ihb hb).1, (ihb hb).2, List.append_nil, and_self]
    · exact absurd h (by simp)
  | set t y e =>
    intro A A' q h
    cases t with
    | i64 =>
      simp only [GS.calm] at h
      split at h
      · obtain ⟨m, _, hq⟩ := Option.map_eq_some_iff.mp h
        simp only [Prod.mk.injEq] at hq
        obtain ⟨rfl, rfl⟩ := hq; exact ⟨rfl, rfl⟩
      · simp only [Option.some.injEq, Prod.mk.injEq] at h
        obtain ⟨rfl, rfl⟩ := h; exact ⟨rfl, rfl⟩
    | _ =>
      simp only [GS.calm, Option.some.injEq, Prod.mk.injEq] at h
      obtain ⟨rfl, rfl⟩ := h; exact ⟨rfl, rfl⟩
  | skip | assume =>
    intro A A' q h
    simp only [GS.calm, Option.some.injEq, Prod.mk.injEq] at h
    obtain ⟨rfl, rfl⟩ := h; exact ⟨rfl, rfl⟩
  | _ => intro A A' q h; exact absurd h (by simp [GS.calm])

theorem calmTurn_binds {w : GS → GS} (hw : ∀ t, (w t).binds = t.binds) {L : List String} {T : Nat} {c : GE .bool} {b : GS} (j : Nat) : ∀ {A : Bounds} {t : GS},
    b.calmTurn w L T c j A = some t → t.binds = [] ∧ b.binds = [] := by
  induction j with
  | zero =>
    intro A t h
    obtain ⟨⟨q, A'⟩, hq, rfl⟩ := Option.map_eq_some_iff.mp h
    exact calm_binds b hq
  | succ j ih =>
    intro A t h
    simp only [GS.calmTurn] at h
    split at h
    · next q A' hq =>
      split at h <;>
      · obtain ⟨t', ht, rfl⟩ := Option.map_eq_some_iff.mp h
        simp only [GS.binds, hw, (calm_binds b hq).1, (ih ht).1, List.append_nil, true_and]
        exact (calm_binds b hq).2
    · exact absurd h (by simp)

theorem ask_ok (o : FOps) (f : Frame) (L : List String) : ∃ v : Bool, (GE.cmp .u64 .lt (orOf L) (.u64 0x100000000)).eval o f = .ok v ∧
    (v = true → ∀ x ∈ L, f.u x ≤ ((2 ^ 32 : Nat) : Int)) := by
  obtain ⟨v, h1, h2⟩ := or_ok o f L
  refine ⟨decide ((v.toNat : Int) < 2 ^ 32), ?_, fun h x hx => ?_⟩
  · simp only [GE.eval, h1, bind, Except.bind, pure, Except.pure, compare, Cmp.int]
    rfl
  · have := h2 x hx; have := of_decide_eq_true h; omega

/-- One question in front, and what is done if the answer is no is what `b` does. -/
theorem ask_either {o : FOps} {S : CallSem} {n : Nat} {g : GE .bool} {b t s : GS} {P : Frame → Prop}
    (hg : ∀ f, ∃ v : Bool, g.eval o f = .ok v ∧ (v = true → P f)) (hs : ∀ f, s.eval o S n f = b.eval o S n f) (f : Frame) :
    (GS.ite g t s).eval o S n f = b.eval o S n f ∨ P f ∧ (GS.ite g t s).eval o S n f = t.eval o S n f := by
  obtain ⟨v, hv, hP⟩ := hg f
  cases v with
  | false => exact .inl (by rw [GS.eval, hv]; exact hs f)
  | true => exact .inr ⟨hP rfl, by rw [GS.eval, hv]⟩

theorem goes_ite {o : FOps} {S : CallSem} {n : Nat} {c g : GE .bool} {b s d : GS} {f : Frame} {v : Bool} (hg : g.eval o f = .ok v)
    (ht : v = true → Goes o S n c b s f) (hf : v = false → Goes o S n c b d f) : Goes o S n c b (.ite g s d) f := by
  cases v with
  | true => simp only [Goes, GS.eval, hg]; exact ht rfl
  | false => simp only [Goes, GS.eval, hg]; exact hf rfl

theorem goes_self {o : FOps} {S : CallSem} {n : Nat} {c : GE .bool} {b : GS} {f : Frame} : Goes o S n c b b f := .inl rfl

/-- Of a question with `P` for an answer. -/
theorem goes_ask {o : FOps} {S : CallSem} {n : Nat} {c g : GE .bool} {b t s : GS} {P : Frame → Prop} (T : Turns o S n c b 7 P t)
    (hg : ∀ f, ∃ v : Bool, g.eval o f = .ok v ∧ (v = true → P f)) (hs : ∀ f, s.eval o S n f = b.eval o S n f) (f : Frame) :
    Goes o S n c b (.ite g t s) f := by
  rcases ask_either hg hs f with h | ⟨h1, h2⟩
  · exact .inl h
  · exact .inr ⟨7, P, t, by omega, T, h1, h2⟩

theorem left_ok (o : FOps) (i h : String) (k : Nat) (f : Frame) : ∃ v : Bool, (leftOf i h k).eval o f = .ok v :=
  ⟨Cmp.int .ge (f.vars.get .u64 h - f.vars.get .u64 i).toNat (BitVec.ofNat 64 k).toNat, rfl⟩

theorem calmly_some {c : GE .bool} {b s : GS} (h : b.calmly c = some s) :
    ∃ L i h' t, b.calmTurn id L (2 ^ 36) c 7 (L.map (·, 2 ^ 36)) = some t ∧ s = .ite (leftOf i h' 8) (.ite (tameOf L) t b) b := by
  unfold GS.calmly at h
  split at h
  · next i h' =>
    simp only at h
    split at h
    · obtain ⟨t, ht, e⟩ := Option.map_eq_some_iff.mp h
      exact ⟨_, i, h', t, ht, e.symm⟩
    · exact absurd h (by simp)
  · exact absurd h (by simp)

theorem calmly_binds {c : GE .bool} {b s : GS} (h : b.calmly c = some s) : s.binds = [] ∧ b.binds = [] := by
  obtain ⟨L, i, h', t, ht, rfl⟩ := calmly_some h
  obtain ⟨b1, b2⟩ := calmTurn_binds (fun _ => rfl) 7 ht
  exact ⟨by simp only [GS.binds, b1, b2, List.append_nil], b2⟩

theorem calmly_ok (o : FOps) (S : CallSem) (n : Nat) {c : GE .bool} {b s : GS} (h : b.calmly c = some s) (f : Frame) : Goes o S n c b s f := by
  obtain ⟨L, i, h', t, ht, rfl⟩ := calmly_some h
  obtain ⟨v, hv⟩ := left_ok o i h' 8 f
  refine goes_ite hv (fun _ => ?_) fun _ => goes_self
  obtain ⟨w, h1, h2⟩ := small_ok o L f
  exact goes_ite h1 (fun hw => .inr ⟨7, _, t, by omega, calm_turns o S n 7 (.inl (Nat.le_refl _)) ht, within_all (h2 hw), rfl⟩) fun _ => goes_self

theorem onward_ok (o : FOps) (S : CallSem) (n : Nat) (L : List String) : Onward o S n (onward L) L (2 ^ 31) := by
  intro t f
  obtain ⟨w, h1, h2⟩ := under31_ok o L f
  simp only [onward, GS.eval, h1]
  cases w with
  | false => exact .inl rfl
  | true => exact .inr ⟨h2 rfl, rfl⟩

theorem calmer_some {c : GE .bool} {b s q : GS} (h : b.calmer c s = some q) :
    ∃ L M i h' t, b.calmTurn (onward L) L (2 ^ 31) c 15 (L.map (·, 2 ^ 31) ++ M.map (·, 2 ^ 61)) = some t ∧
      q = .ite (leftOf i h' 16) (.ite (underOf L 31) (.ite (underOf M 61) t b) b) s := by
  unfold GS.calmer at h
  split at h
  · next i h' =>
    simp only at h
    split at h
    · obtain ⟨t, ht, e⟩ := Option.map_eq_some_iff.mp h
      exact ⟨_, _, i, h', t, ht, e.symm⟩
    · exact absurd h (by simp)
  · exact absurd h (by simp)

theorem calmer_binds {c : GE .bool} {b s q : GS} (h : b.calmer c s = some q) (hs : s.binds = []) : q.binds = [] ∧ b.binds = [] := by
  obtain ⟨L, M, i, h', t, ht, rfl⟩ := calmer_some h
  obtain ⟨b1, b2⟩ := calmTurn_binds (fun t => by simp only [onward, GS.binds, List.append_nil]) 15 ht
  exact ⟨by simp only [GS.binds, b1, b2, hs, List.append_nil], b2⟩

theorem calmer_ok (o : FOps) (S : CallSem) (n : Nat) {c : GE .bool} {b s q : GS} (h : b.calmer c s = some q) (f : Frame)
    (hs : Goes o S n c b s f) : Goes o S n c b q f := by
  obtain ⟨L, M, i, h', t, ht, rfl⟩ := calmer_some h
  obtain ⟨v, hv⟩ := left_ok o i h' 16 f
  refine goes_ite hv (fun _ => ?_) fun _ => hs
  obtain ⟨w, h1, h2⟩ := under31_ok o L f
  refine goes_ite h1 (fun hw => ?_) fun _ => goes_self
  obtain ⟨z, h3, h4⟩ := under61_ok o M f
  exact goes_ite h3 (fun hz => .inr ⟨15, _, t, Nat.le_refl _, calm_turns o S n 15 (.inr (onward_ok o S n L)) ht,
    within_front (h2 hw) (within_all (h4 hz)), rfl⟩) fun _ => goes_self

/-- Whichever of the two is made for this kind of processor. -/
theorem either_ok (o : FOps) (S : CallSem) (n : Nat) {c : GE .bool} {b s : GS}
    (h : (if x86 then (b.calmly c).bind (b.calmer c) else b.calmly c) = some s) (f : Frame) : Goes o S n c b s f := by
  split at h
  · obtain ⟨q, h1, h2⟩ := Option.bind_eq_some_iff.mp h
    exact calmer_ok o S n h2 f (calmly_ok o S n h1 f)
  · exact calmly_ok o S n h f

theorem either_binds {c : GE .bool} {b s : GS} (h : (if x86 then (b.calmly c).bind (b.calmer c) else b.calmly c) = some s) :
    s.binds = [] ∧ b.binds = [] := by
  split at h
  · obtain ⟨q, h1, h2⟩ := Option.bind_eq_some_iff.mp h
    exact calmer_binds h2 (calmly_binds h1).1
  · exact calmly_binds h

theorem rounds_there (o : FOps) (S : CallSem) (st : GS) : ∀ {n : Nat} {f : Frame} {r : Res},
    st.eval o S n f = some r → st.rounds.eval o S n f = some r := by
  induction st with
  | seq a b iha ihb =>
    intro n f r h
    simp only [GS.rounds, GS.eval] at h ⊢
    cases ha : a.eval o S n f with
    | none => rw [ha] at h; exact absurd h (by simp)
    | some q =>
      rw [ha] at h; rw [iha ha]
      cases q with
      | norm f' => exact ihb h
      | stop _ => exact h
  | ite c a b iha ihb =>
    intro n f r h
    simp only [GS.rounds, GS.eval] at h ⊢
    split at h
    · exact h
    · exact iha h
    · exact ihb h
  | «while» c b ih =>
    intro n f r h
    simp only [GS.rounds]
    split
    · next hq =>
      simp only [Bool.and_eq_true] at hq
      exact many_there (goes_ask (light_turns o S n 7 hq.2) (fun f => ask_ok o f _) (easy_ok o S n b)) n n (Nat.le_refl _) f r h
    · split
      · next ht =>
        exact many_there (either_ok o S n ht) n n (Nat.le_refl _) f r h
      · simp only [GS.eval] at h ⊢
        exact loop_mono (fun f r h => by rw [easy_ok]; exact ih h) (Nat.le_refl _) h
  | _ => intro n f r h; exact h

theorem rounds_back (o : FOps) (S : CallSem) (st : GS) : ∀ {n : Nat} {f : Frame} {r : Res},
    st.rounds.eval o S n f = some r → st.eval o S (16 * n) f = some r := by
  have same : S.le S := fun _ _ _ _ h => h
  induction st with
  | seq a b iha ihb =>
    intro n f r h
    simp only [GS.rounds, GS.eval] at h ⊢
    cases ha : a.rounds.eval o S n f with
    | none => rw [ha] at h; exact absurd h (by simp)
    | some q =>
      rw [ha] at h; rw [iha ha]
      cases q with
      | norm f' => exact ihb h
      | stop _ => exact h
  | ite c a b iha ihb =>
    intro n f r h
    simp only [GS.rounds, GS.eval] at h ⊢
    split at h
    · exact h
    · exact iha h
    · exact ihb h
  | «while» c b ih =>
    intro n f r h
    simp only [GS.rounds] at h
    have up {r : Res} (h : loop (fun f => c.eval o f) (b.eval o S n) (16 * n) f = some r) : (GS.while c b).eval o S (16 * n) f = some r :=
      loop_mono (fun _ _ h => eval_mono o same (by omega) b h) (Nat.le_refl _) h
    split at h
    · next hq =>
      simp only [Bool.and_eq_true] at hq
      exact up (many_back (goes_ask (light_turns o S n 7 hq.2) (fun f => ask_ok o f _) (easy_ok o S n b)) n f r h)
    · split at h
      · next ht =>
        exact up (many_back (either_ok o S n ht) n f r h)
      · simp only [GS.eval] at h ⊢
        exact loop_mono (fun f r h => by rw [easy_ok] at h; exact ih h) (by omega) h
  | _ => intro n f r h; exact h

theorem turn_binds {L : List String} {c : GE .bool} {b : GS} (h : (b.light L).binds = []) : ∀ j, (b.turn L c j).binds = []
  | 0 => h
  | j + 1 => by simp only [GS.turn, GS.binds, h, turn_binds h j, List.append_nil]

theorem rounds_binds (st : GS) : st.rounds.binds = st.binds := by
  induction st with
  | seq a b iha ihb => simp only [GS.rounds, GS.binds, iha, ihb]
  | ite c a b iha ihb => simp only [GS.rounds, GS.binds, iha, ihb]
  | «while» c b ih =>
    simp only [GS.rounds]
    split
    · next hq =>
      simp only [Bool.and_eq_true, List.isEmpty_iff] at hq
      simp only [GS.binds, easy_binds, turn_binds hq.1.1.2, List.nil_append]
    · split
      · next ht =>
        simp only [GS.binds, (either_binds ht).1, (either_binds ht).2]
      · simp only [GS.binds, easy_binds, ih]
  | _ => rfl

theorem briefs_eval (o : FOps) (S : CallSem) (n : Nat) (st : GS) : st.briefs.eval o S n = st.eval o S n := by
  induction st with
  | seq a b iha ihb => funext f; simp only [GS.briefs, GS.eval, iha, ihb]
  | ite c a b iha ihb => funext f; simp only [GS.briefs, GS.eval, iha, ihb]
  | «while» c b ih => funext f; simp only [GS.briefs, GS.eval, ih]
  | set t x e => funext f; cases t <;> first | rfl | exact brief_ok o S n x e f
  | _ => rfl

theorem briefs_binds (st : GS) : st.briefs.binds = st.binds := by
  induction st with
  | seq a b iha ihb => simp only [GS.briefs, GS.binds, iha, ihb]
  | ite c a b iha ihb => simp only [GS.briefs, GS.binds, iha, ihb]
  | «while» c b ih => simp only [GS.briefs, GS.binds, ih]
  | set t x e => cases t <;> first | rfl | exact brief_binds x e
  | _ => rfl

theorem lookup_rounds (p : Prog) (f : String) : p.rounds.lookup f = (p.lookup f).map Def.rounds := by
  induction p with
  | nil => rfl
  | cons d p ih =>
    obtain ⟨g, d⟩ := d
    have e : Prog.rounds ((g, d) :: p) = (g, d.rounds) :: Prog.rounds p := rfl
    rw [e, List.lookup_cons, List.lookup_cons]
    cases f == g
    · exact ih
    · rfl

theorem run_rounds {o : FOps} {S : CallSem} {fn : Fn} {n : Nat} {f : Frame} {r : Outcome} (h : fn.run o S n f = some r) :
    ({ fn with body := fn.body.rounds.briefs } : Fn).run o S n f = some r := by
  unfold Fn.run at h ⊢
  cases hb : fn.body.eval o S n f with
  | none => rw [hb] at h; exact absurd h (by simp)
  | some q => rw [hb] at h; simp only [briefs_eval, rounds_there o S fn.body hb]; exact h

theorem run_fewer {o : FOps} {S : CallSem} {fn : Fn} {n : Nat} {f : Frame} {r : Outcome}
    (h : ({ fn with body := fn.body.rounds.briefs } : Fn).run o S n f = some r) : fn.run o S (16 * n) f = some r := by
  unfold Fn.run at h ⊢
  simp only [briefs_eval] at h
  cases hb : fn.body.rounds.eval o S n f with
  | none => rw [hb] at h; exact absurd h (by simp)
  | some q => rw [hb] at h; rw [rounds_back o S fn.body hb]; exact h

theorem rounds_call (o : FOps) (p : Prog) (n : Nat) :
    (p.call o n).le (p.rounds.call o n) ∧ (p.rounds.call o n).le (p.call o (16 * n)) := by
  induction n with
  | zero => exact ⟨fun _ _ _ _ h => absurd h (by simp [Prog.call]), fun _ _ _ _ h => absurd h (by simp [Prog.call])⟩
  | succ n ih =>
    have more : (p.rounds.call o n).le (p.call o (16 * n + 15)) := fun f vs m r h => call_le o p (by omega) f vs m r (ih.2 f vs m r h)
    refine ⟨fun f vs m r h => ?_, fun f vs m r h => ?_⟩
    · simp only [Prog.call, Prog.enter, lookup_rounds] at h ⊢
      cases hl : p.lookup f with
      | none => rw [hl] at h; exact h
      | some d =>
        rw [hl] at h
        cases d with
        | kernel | sys => exact h
        | fn fn =>
          by_cases ha : fn.accel.isSome = true
          · simp only [Option.map, Def.rounds, ha, if_true, Fn.scoped] at h ⊢
            split at h
            · exact h
            · obtain ⟨r', h1, h2⟩ := Option.map_eq_some_iff.mp h
              exact Option.map_eq_some_iff.mpr ⟨r', run_mono o ih.1 (Nat.le_refl _) fn h1, h2⟩
          · simp only [Option.map, Def.rounds, ha, Bool.false_eq_true, if_false, Fn.scoped, briefs_binds, rounds_binds, Fn.names] at h ⊢
            split at h
            · exact h
            · obtain ⟨r', h1, h2⟩ := Option.map_eq_some_iff.mp h
              exact Option.map_eq_some_iff.mpr ⟨r', run_rounds (run_mono o ih.1 (Nat.le_refl _) fn h1), h2⟩
    · rw [show 16 * (n + 1) = 16 * n + 15 + 1 by omega]
      simp only [Prog.call, Prog.enter, lookup_rounds] at h ⊢
      cases hl : p.lookup f with
      | none => rw [hl] at h; exact h
      | some d =>
        rw [hl] at h
        cases d with
        | kernel | sys => exact h
        | fn fn =>
          by_cases ha : fn.accel.isSome = true
          · simp only [Option.map, Def.rounds, ha, if_true, Fn.scoped] at h ⊢
            split at h
            · exact h
            · obtain ⟨r', h1, h2⟩ := Option.map_eq_some_iff.mp h
              exact Option.map_eq_some_iff.mpr ⟨r', run_mono o more (by omega) fn h1, h2⟩
          · simp only [Option.map, Def.rounds, ha, Bool.false_eq_true, if_false, Fn.scoped, briefs_binds, rounds_binds, Fn.names] at h ⊢
            split at h
            · exact h
            · obtain ⟨r', h1, h2⟩ := Option.map_eq_some_iff.mp h
              exact Option.map_eq_some_iff.mpr ⟨r', run_mono o more (by omega) fn (run_fewer h1), h2⟩

/-- **What is compiled does what the source says**: the blocks of the program after both passes
    return, trap or run on exactly when the source does, with the same result. -/
theorem best_correct (o : FOps) (p : Prog) (f : String) (vs : List ArgV) (m : Mem Cell)
    (r : Outcome) : (∃ k, p.best.flow o k f vs m = some r) ↔ ∃ n, p.call o n f vs m = some r := by
  rw [program_correct]
  constructor
  · rintro ⟨n, h⟩
    refine ⟨16 * n, ?_⟩
    rw [← opt_same]; exact (rounds_call o p.opt n).2 f vs m r h
  · rintro ⟨n, h⟩
    exact ⟨n, (rounds_call o p.opt n).1 f vs m r (by rw [opt_same]; exact h)⟩

end Wyve
