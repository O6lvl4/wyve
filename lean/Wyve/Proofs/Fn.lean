import Wyve.Fn
import Wyve.Proofs.Memory
/-
  A verified function never leaves live memory, whatever its arguments, and
  writes only where `@effect` lets it.
-/
namespace Wyve

/-- What the caller promises by `@bounds(x: n)`. -/
def GEnv.Fits (env : GEnv) (ls : Lengths) (m : Mem (BitVec 32)) : Prop :=
  ∀ x n, ls.lookup x = some n → ∃ s, m.size (env.ptr x).1 = some s ∧
    0 ≤ (env.ptr x).2 ∧ (env.ptr x).2 + (env.size n).toNat ≤ s

theorem access_not_wild {env : GEnv} {ls : Lengths} {m : Mem (BitVec 32)} (h : env.Fits ls m)
    {arr len : String} (hl : ls.lookup arr = some len) (i : BitVec 64) :
    access env m arr len i ≠ .error .wild := by
  obtain ⟨s, h1, h2, h3⟩ := h arr len hl
  unfold access
  split
  · next hi =>
    have : m.valid ((env.ptr arr).1, (env.ptr arr).2 + i.toNat) = true := by
      simp only [Mem.valid, h1, Bool.and_eq_true, decide_eq_true_eq]; omega
    simp [this]
  · simp

/-- `r` does not fail by touching dead memory. -/
def Tame {α} (r : Except Stop α) : Prop := r ≠ .error .wild

theorem Tame.bind {α β} {r : Except Stop α} {f : α → Except Stop β} (h : Tame r)
    (hf : ∀ a, Tame (f a)) : Tame (r.bind f) := by
  cases r with
  | error e => exact fun he => h (by simpa [Except.bind] using he)
  | ok a => exact hf a

theorem tame_ok {α} (a : α) : Tame (.ok a : Except Stop α) := by simp [Tame]

theorem IOp.i32_tame (op : IOp) (a b : BitVec 32) : Tame (op.i32 a b) := by
  unfold Tame IOp.i32; cases op <;> simp only <;> repeat (first | split | simp)
theorem IOp.u64_tame (op : IOp) (a b : BitVec 64) : Tame (op.u64 a b) := by
  unfold Tame IOp.u64; cases op <;> simp only <;> repeat (first | split | simp)

theorem GE.tame (o : FOps) {env : GEnv} {f : Frame} {t : GTy} (e : GE t)
    (h : ∀ p ∈ e.loads, ∀ i, access env f.mem p.1 p.2 i ≠ .error .wild) : Tame (e.eval o env f) := by
  induction e with
  | var | i32 | u64 | f32 => exact tame_ok _
  | fneg a ih => exact (ih h).bind fun _ => tame_ok _
  | load t arr len i ih =>
    refine (ih fun p hp => h p (by simp [GE.loads, hp])).bind fun i => ?_
    exact Tame.bind (h (arr, len) (by simp [GE.loads]) i) fun _ => tame_ok _
  | ibin op a b iha ihb =>
    exact (iha fun p hp => h p (by simp [GE.loads, hp])).bind fun _ =>
      (ihb fun p hp => h p (by simp [GE.loads, hp])).bind fun _ => op.i32_tame _ _
  | ubin op a b iha ihb =>
    exact (iha fun p hp => h p (by simp [GE.loads, hp])).bind fun _ =>
      (ihb fun p hp => h p (by simp [GE.loads, hp])).bind fun _ => op.u64_tame _ _
  | fbin op a b iha ihb | icmp op a b iha ihb | ucmp op a b iha ihb | fcmp op a b iha ihb =>
    exact (iha fun p hp => h p (by simp [GE.loads, hp])).bind fun _ =>
      (ihb fun p hp => h p (by simp [GE.loads, hp])).bind fun _ => tame_ok _

/-- `I` holds of the memory a statement leaves, and it did not go wild. -/
def Res.Keeps (I : Mem (BitVec 32) → Prop) : Res → Prop
  | .norm f => I f.mem
  | .stop (.ok (_, m)) => I m
  | .stop (.error x) => x ≠ .wild

theorem loop_keeps {I : Mem (BitVec 32) → Prop} {c : Frame → Except Stop Bool} {b : Frame → Option Res}
    (hc : ∀ f, I f.mem → Tame (c f)) (hb : ∀ f, I f.mem → ∀ r, b f = some r → r.Keeps I) (n : Nat)
    (f : Frame) (hf : I f.mem) (r : Res) (h : loop c b n f = some r) : r.Keeps I := by
  induction n generalizing f with
  | zero => exact absurd h (by simp [loop])
  | succ n ih =>
    rw [loop] at h
    have hc := hc f hf
    cases hv : c f with
    | error x =>
      rw [hv] at h hc
      simp only [Option.some.injEq] at h; subst h
      exact fun e => hc (by rw [e])
    | ok v =>
      rw [hv] at h
      cases v with
      | false => simp only [Option.some.injEq] at h; subst h; exact hf
      | true =>
        simp only at h
        cases hr : b f with
        | none => rw [hr] at h; exact absurd h (by simp)
        | some r' =>
          rw [hr] at h
          have := hb f hf r' hr
          cases r' with
          | norm f' => exact ih f' this h
          | stop r' => simp only [Option.some.injEq] at h; subst h; exact this

/-- Whatever every permitted store keeps, the whole statement keeps. -/
theorem GS.keeps (o : FOps) (env : GEnv) (I : Mem (BitVec 32) → Prop) (n : Nat) (st : GS)
    (hr : ∀ p ∈ st.reads, ∀ m, I m → ∀ i, access env m p.1 p.2 i ≠ .error .wild)
    (hw : ∀ p ∈ st.writes, ∀ m, I m → ∀ i, access env m p.1 p.2 i ≠ .error .wild ∧
      ∀ l v, access env m p.1 p.2 i = .ok l → I (m.set l v))
    (f : Frame) (hf : I f.mem) (r : Res) (h : st.eval o env n f = some r) : r.Keeps I := by
  induction st generalizing f r with
  | skip => simp only [GS.eval, Option.some.injEq] at h; subst h; exact hf
  | ret => simp only [GS.eval, Option.some.injEq] at h; subst h; exact hf
  | set t x e =>
    have := e.tame o (f := f) fun p hp => hr p hp f.mem hf
    simp only [GS.eval, Option.some.injEq] at h; subst h
    cases hv : e.eval o env f with
    | error x => rw [hv] at this; exact fun he => this (by rw [he])
    | ok v => exact hf
  | retv t e =>
    have := e.tame o (f := f) fun p hp => hr p hp f.mem hf
    simp only [GS.eval, Option.some.injEq] at h; subst h
    cases hv : e.eval o env f with
    | error x => rw [hv] at this; exact fun he => this (by rw [he])
    | ok v => exact hf
  | store t arr len i e =>
    have h1 := i.tame o (f := f) fun p hp => hr p (by simp [GS.reads, hp]) f.mem hf
    have h2 := e.tame o (f := f) fun p hp => hr p (by simp [GS.reads, hp]) f.mem hf
    simp only [GS.eval, Option.some.injEq] at h; subst h
    cases hi : i.eval o env f with
    | error x => rw [hi] at h1; exact fun he => h1 (by rw [he])
    | ok a =>
      cases hv : e.eval o env f with
      | error x => rw [hv] at h2; exact fun he => h2 (by rw [he])
      | ok v =>
        have h3 := hw (arr, len) (by simp [GS.writes]) f.mem hf a
        cases ha : access env f.mem arr len a with
        | error x =>
          simp only [bind, Except.bind, ha, Res.ofExcept]
          exact fun he => h3.1 (by simp only; rw [ha, he])
        | ok l =>
          simp only [bind, Except.bind, ha, Res.ofExcept]
          exact h3.2 l _ ha
  | seq a b iha ihb =>
    simp only [GS.eval] at h
    cases ha : a.eval o env n f with
    | none => rw [ha] at h; exact absurd h (by simp)
    | some r' =>
      rw [ha] at h
      have := iha (fun p hp => hr p (by simp [GS.reads, hp])) (fun p hp => hw p (by simp [GS.writes, hp]))
        f hf r' ha
      cases r' with
      | norm f' =>
        exact ihb (fun p hp => hr p (by simp [GS.reads, hp])) (fun p hp => hw p (by simp [GS.writes, hp]))
          f' this r h
      | stop r' => simp only [Option.some.injEq] at h; subst h; exact this
  | ite c a b iha ihb =>
    have hc := c.tame o (f := f) fun p hp => hr p (by simp [GS.reads, hp]) f.mem hf
    simp only [GS.eval] at h
    cases hv : c.eval o env f with
    | error x =>
      rw [hv] at h hc
      simp only [Option.some.injEq] at h; subst h
      exact fun he => hc (by rw [he])
    | ok v =>
      rw [hv] at h
      cases v with
      | true =>
        exact iha (fun p hp => hr p (by simp [GS.reads, hp]))
          (fun p hp => hw p (by simp [GS.writes, hp])) f hf r h
      | false =>
        exact ihb (fun p hp => hr p (by simp [GS.reads, hp]))
          (fun p hp => hw p (by simp [GS.writes, hp])) f hf r h
  | «while» c b ih =>
    exact loop_keeps (fun f hf => c.tame o fun p hp => hr p (by simp [GS.reads, hp]) f.mem hf)
      (fun f hf r hb => ih (fun p hp => hr p (by simp [GS.reads, hp]))
        (fun p hp => hw p (by simpa [GS.writes] using hp)) f hf r hb) n f hf r h

theorem run_keeps (fn : VerifiedFn) (o : FOps) (env : GEnv) (I : Mem (BitVec 32) → Prop)
    (hI : ∀ m, I m → env.Fits fn.1.bounds m)
    (hw : ∀ p ∈ fn.1.body.writes, ∀ m, I m → ∀ i l v, access env m p.1 p.2 i = .ok l → I (m.set l v))
    (n : Nat) (f : Frame) (hf : I f.mem) (r : Outcome) (h : fn.1.run o env n f = some r) :
    r ≠ .error .wild ∧ ∀ v m, r = .ok (v, m) → I m := by
  have hv := fn.2
  simp only [Fn.verify, Bool.and_eq_true, List.all_eq_true, beq_iff_eq] at hv
  have hk := GS.keeps o env I n fn.1.body
    (fun p hp m hm i => access_not_wild (hI m hm) (hv.1.1 p hp) i)
    (fun p hp m hm i => ⟨access_not_wild (hI m hm) (hv.1.2 p hp) i, hw p hp m hm i⟩) f hf
  unfold Fn.run at h
  cases hb : fn.1.body.eval o env n f with
  | none => rw [hb] at h; exact absurd h (by simp)
  | some r' =>
    rw [hb] at h
    have := hk r' hb
    cases r' with
    | norm f' =>
      simp only [Option.some.injEq] at h; subst h
      unfold fallOff
      cases fn.1.ret with
      | none =>
        refine ⟨by simp, fun v m he => ?_⟩
        simp only [Except.ok.injEq, Prod.mk.injEq] at he
        exact he.2 ▸ this
      | some _ => exact ⟨by simp, fun v m he => absurd he (by simp)⟩
    | stop r' =>
      simp only [Option.some.injEq] at h; subst h
      match r', this with
      | .error x, this => exact ⟨fun he => this (by simpa using he), fun v m he => absurd he (by simp)⟩
      | .ok (v, m), this =>
        refine ⟨by simp, fun v' m' he => ?_⟩
        simp only [Except.ok.injEq, Prod.mk.injEq] at he
        exact he.2 ▸ this

/-- No run touches memory outside what the caller passed: it returns, traps or
    goes on, but it never has undefined behaviour. -/
theorem fn_safe (fn : VerifiedFn) (o : FOps) (env : GEnv) (n : Nat) (f : Frame)
    (hf : env.Fits fn.1.bounds f.mem) : fn.1.run o env n f ≠ some (.error .wild) := by
  intro h
  exact (run_keeps fn o env (env.Fits fn.1.bounds) (fun _ h => h) (fun _ _ _ hm _ _ _ _ => hm)
    n f hf _ h).1 rfl

/-- What no pointer in `writes(…)` leads to is as it was when the call returns. -/
theorem fn_writes (fn : VerifiedFn) (rs ws : List String) (he : fn.1.effect = some (rs, ws))
    (o : FOps) (env : GEnv) (n : Nat) (f : Frame) (hf : env.Fits fn.1.bounds f.mem)
    (v : Option (Sigma GTy.den)) (m : Mem (BitVec 32)) (h : fn.1.run o env n f = some (.ok (v, m)))
    (l : Loc) (hl : ∀ a ∈ ws, ∀ i : Nat, l ≠ ((env.ptr a).1, (env.ptr a).2 + i)) :
    m.get l = f.mem.get l := by
  have hv := fn.2
  simp only [Fn.verify, he, Bool.and_eq_true, List.all_eq_true, List.contains_iff_mem] at hv
  refine ((run_keeps fn o env (fun m => env.Fits fn.1.bounds m ∧ m.get l = f.mem.get l)
    (fun _ h => h.1) ?_ n f ⟨hf, rfl⟩ _ h).2 v m rfl).2
  intro p hp m hm i q w hq
  refine ⟨hm.1, ?_⟩
  have hne : l ≠ q := by
    unfold access at hq
    dsimp only at hq
    split at hq
    · split at hq
      · simp only [Except.ok.injEq] at hq; exact hq ▸ hl p.1 (hv.2.2 p hp) i.toNat
      · exact absurd hq (by simp)
    · exact absurd hq (by simp)
  simp only [Mem.set, if_neg hne]
  exact hm.2

end Wyve
