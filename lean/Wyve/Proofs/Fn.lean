import Wyve.Fn
import Wyve.Proofs.Bounds
import Wyve.Proofs.Memory
/-
  No call into a verified program leaves live memory, however deep it goes, and
  each writes only where its `@effect` lets it.
-/
namespace Wyve

/-- What the caller promises by `@bounds(x: n)`. (No buffer has 2^62 elements.) -/
def GEnv.Fits (env : GEnv) (ls : Lengths) (m : Mem Cell) : Prop :=
  ∀ x n, (x, n) ∈ ls → ∃ s, m.size (env.ptr x).1 = some s ∧
    0 ≤ (env.ptr x).2 ∧ (env.ptr x).2 + (env.size n).toNat ≤ s ∧ (env.size n).toNat < 2 ^ 62

theorem mem_of_lookup {β} {l : List (String × β)} {a : String} {b : β} (h : l.lookup a = some b) :
    (a, b) ∈ l := by
  induction l with
  | nil => simp at h
  | cons x xs ih =>
    obtain ⟨k, v⟩ := x
    rw [List.lookup_cons] at h
    split at h
    · next he => simp only [Option.some.injEq] at h; simp only [beq_iff_eq] at he; simp [he, h]
    · exact List.mem_cons_of_mem _ (ih h)

theorem access_not_wild {env : GEnv} {ls : Lengths} {m : Mem Cell} (h : env.Fits ls m)
    {arr len : String} (hl : ls.lookup arr = some len) (i : BitVec 64) :
    access env m arr len i ≠ .error .wild := by
  obtain ⟨s, h1, h2, h3, h4⟩ := h arr len (mem_of_lookup hl)
  unfold access
  split
  · next hi =>
    have : m.valid ((env.ptr arr).1, (env.ptr arr).2 + i.toNat) = true := by
      simp only [Mem.valid, h1, Bool.and_eq_true, decide_eq_true_eq]; omega
    simp [this, show i.toNat < 2 ^ 63 by omega]
  · simp

/-- `r` does not fail by touching dead memory. -/
def Tame {α} (r : Except Stop α) : Prop := r ≠ .error .wild

theorem Tame.bind {α β} {r : Except Stop α} {f : α → Except Stop β} (h : Tame r)
    (hf : ∀ a, Tame (f a)) : Tame (r.bind f) := by
  cases r with
  | error e => exact fun he => h (by simpa [Except.bind] using he)
  | ok a => exact hf a

theorem tame_ok {α} (a : α) : Tame (.ok a : Except Stop α) := by simp [Tame]

theorem IOp.signed_tame (op : IOp) {w : Nat} (a b : BitVec w) : Tame (op.signed a b) := by
  unfold Tame IOp.signed; cases op <;> simp only <;> repeat (first | split | simp)
theorem IOp.u64_tame (op : IOp) (a b : BitVec 64) : Tame (op.u64 a b) := by
  unfold Tame IOp.u64; cases op <;> simp only <;> repeat (first | split | simp)

theorem arith_tame (o : FOps) (t : GTy) (op : IOp) (a b : t.den) : Tame (arith o t op a b) := by
  cases t
  case i32 | i64 => exact op.signed_tame _ _
  case u64 => exact op.u64_tame _ _
  all_goals unfold Tame; simp only [arith]; repeat (first | split | simp)

theorem convert_tame (o : FOps) (a b : GTy) (v : a.den) : Tame (convert o a b v) := by
  unfold Tame; cases a <;> cases b <;> simp only [convert, whole, fits] <;> repeat (first | split | simp)

theorem GE.tame (o : FOps) {env : GEnv} {f : Frame} {t : GTy} (e : GE t)
    (h : ∀ p ∈ e.loads, ∀ i, access env f.mem p.1 p.2 i ≠ .error .wild) : Tame (e.eval o env f) := by
  induction e with
  | var | i32 | u64 | f32 | i64 | f64 | u8 => exact tame_ok _
  | neg t a ih => exact (ih h).bind fun _ => tame_ok _
  | conv a b e ih => exact (ih h).bind fun _ => convert_tame o a b _
  | fma a b c iha ihb ihc =>
    exact (iha fun p hp => h p (by simp [GE.loads, hp])).bind fun _ =>
      (ihb fun p hp => h p (by simp [GE.loads, hp])).bind fun _ =>
        (ihc fun p hp => h p (by simp [GE.loads, hp])).bind fun _ => tame_ok _
  | load t arr len i ih =>
    refine (ih fun p hp => h p (by simp [GE.loads, hp])).bind fun i => ?_
    exact Tame.bind (h (arr, len) (by simp [GE.loads]) i) fun _ => tame_ok _
  | bin t op a b iha ihb =>
    exact (iha fun p hp => h p (by simp [GE.loads, hp])).bind fun _ =>
      (ihb fun p hp => h p (by simp [GE.loads, hp])).bind fun _ => arith_tame _ _ _ _ _
  | cmp t op a b iha ihb =>
    exact (iha fun p hp => h p (by simp [GE.loads, hp])).bind fun _ =>
      (ihb fun p hp => h p (by simp [GE.loads, hp])).bind fun _ => tame_ok _

theorem evalArgs_tame (o : FOps) {env : GEnv} {f : Frame} (as : List GArg)
    (h : ∀ p ∈ as.flatMap GArg.loads, ∀ i, access env f.mem p.1 p.2 i ≠ .error .wild) :
    Tame (evalArgs o env f as) := by
  induction as with
  | nil => exact tame_ok _
  | cons a as ih =>
    have ih := ih fun p hp => h p (by simp only [List.flatMap_cons, List.mem_append]; exact .inr hp)
    cases a with
    | ptr x e =>
      exact (e.tame o fun p hp => h p (by
        simp only [List.flatMap_cons, List.mem_append]; exact .inl hp)).bind fun _ => ih.bind fun _ => tame_ok _
    | val t e =>
      exact (e.tame o fun p hp => h p (by
        simp only [List.flatMap_cons, List.mem_append]; exact .inl hp)).bind fun _ => ih.bind fun _ => tame_ok _

/-- `I` holds of the memory a statement leaves, and it did not go wild. -/
def Res.Keeps (I : Mem Cell → Prop) : Res → Prop
  | .norm f => I f.mem
  | .stop (.ok (_, m)) => I m
  | .stop (.error x) => x ≠ .wild

theorem loop_keeps {I : Mem Cell → Prop} {c : Frame → Except Stop Bool} {b : Frame → Option Res}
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
theorem GS.keeps (o : FOps) (env : GEnv) (I : Mem Cell → Prop) (S : CallSem) (n : Nat) (st : GS)
    (hr : ∀ p ∈ st.reads, ∀ m, I m → ∀ i, access env m p.1 p.2 i ≠ .error .wild)
    (hw : ∀ p ∈ st.writes, ∀ m, I m → ∀ i, access env m p.1 p.2 i ≠ .error .wild ∧
      ∀ l v, access env m p.1 p.2 i = .ok l → I (m.set l v))
    (hc : ∀ c ∈ st.calls, ∀ f vs m r, I m → evalArgs o env f c.args = .ok vs →
      lengthsOk env c.names c.checks vs = true → S c.fn vs m = some r →
      r ≠ .error .wild ∧ ∀ v m', r = .ok (v, m') → I m')
    (f : Frame) (hf : I f.mem) (r : Res) (h : st.eval o env S n f = some r) : r.Keeps I := by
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
    cases ha : a.eval o env S n f with
    | none => rw [ha] at h; exact absurd h (by simp)
    | some r' =>
      rw [ha] at h
      have := iha (fun p hp => hr p (by simp [GS.reads, hp])) (fun p hp => hw p (by simp [GS.writes, hp]))
        (fun c h => hc c (by simp [GS.calls, h])) f hf r' ha
      cases r' with
      | norm f' =>
        exact ihb (fun p hp => hr p (by simp [GS.reads, hp])) (fun p hp => hw p (by simp [GS.writes, hp]))
          (fun c h => hc c (by simp [GS.calls, h])) f' this r h
      | stop r' => simp only [Option.some.injEq] at h; subst h; exact this
  | ite c a b iha ihb =>
    have hq := c.tame o (f := f) fun p hp => hr p (by simp [GS.reads, hp]) f.mem hf
    simp only [GS.eval] at h
    cases hv : c.eval o env f with
    | error x =>
      rw [hv] at h hq
      simp only [Option.some.injEq] at h; subst h
      exact fun he => hq (by rw [he])
    | ok v =>
      rw [hv] at h
      cases v with
      | true =>
        exact iha (fun p hp => hr p (by simp [GS.reads, hp]))
          (fun p hp => hw p (by simp [GS.writes, hp]))
          (fun c h => hc c (by simp [GS.calls, h])) f hf r h
      | false =>
        exact ihb (fun p hp => hr p (by simp [GS.reads, hp]))
          (fun p hp => hw p (by simp [GS.writes, hp]))
          (fun c h => hc c (by simp [GS.calls, h])) f hf r h
  | «while» c b ih =>
    exact loop_keeps (fun f hf => c.tame o fun p hp => hr p (by simp [GS.reads, hp]) f.mem hf)
      (fun f hf r hb => ih (fun p hp => hr p (by simp [GS.reads, hp]))
        (fun p hp => hw p (by simpa [GS.writes] using hp))
        (fun c h => hc c (by simpa [GS.calls] using h)) f hf r hb) n f hf r h
  | call c =>
    have ha := evalArgs_tame o c.args (f := f) fun p hp => hr p hp f.mem hf
    simp only [GS.eval] at h
    cases hv : evalArgs o env f c.args with
    | error x =>
      rw [hv] at h ha
      simp only [Option.some.injEq] at h; subst h
      exact fun he => ha (by rw [he])
    | ok vs =>
      rw [hv] at h
      simp only at h
      split at h
      · next hl =>
        have hcall := hc c (by simp [GS.calls]) f vs f.mem
        split at h
        · exact absurd h (by simp)
        · next x he =>
          simp only [Option.some.injEq] at h; subst h
          exact fun hx => (hcall _ hf hv hl he).1 (by rw [hx])
        · next v m he =>
          simp only [Option.some.injEq] at h; subst h
          exact (hcall _ hf hv hl he).2 v m rfl
      · simp only [Option.some.injEq] at h; subst h; exact fun he => absurd he (by simp)

/-! ### Whole programs -/

/-- The caller's side of a call to `d`. -/
def Def.Fits (d : Def) (vs : List ArgV) (m : Mem Cell) : Prop :=
  (bindEnv d.names vs).Fits d.bounds m

/-- What a call may do: anything but go wild. Every block that was live stays so,
    with its length; everything it allocated is gone; and live blocks its
    `writes(…)` do not point into are as they were. -/
def Behaves (d : Def) (vs : List ArgV) (m : Mem Cell) (r : Outcome) : Prop :=
  r ≠ .error .wild ∧ ∀ v m', r = .ok (v, m') → m'.size = m.size ∧ m.next ≤ m'.next ∧
    ∀ rs ws, d.effect = some (rs, ws) → ∀ l : Loc, m.size l.1 ≠ none →
      (∀ a ∈ ws, l.1 ≠ ((bindEnv d.names vs).ptr a).1) → m'.get l = m.get l

theorem argOf_ptr {o : FOps} {env : GEnv} {f : Frame} {as : List GArg} {vs : List ArgV}
    (h : evalArgs o env f as = .ok vs) {names : List String} {x a : String} {e : GE .u64}
    (hx : argOf names as x = some (.ptr a e)) :
    ∃ k, argOf names vs x = some (.ptr ((env.ptr a).1, (env.ptr a).2 + k.toNat) k) := by
  induction as generalizing names vs with
  | nil => simp [argOf] at hx
  | cons b as ih =>
    cases names with
    | nil => simp [argOf] at hx
    | cons n names =>
      cases b with
      | ptr y e' =>
        simp only [evalArgs] at h
        cases hw : e'.eval o env f with
        | error e => rw [hw] at h; exact absurd h (by simp [bind, Except.bind])
        | ok w =>
          cases hv : evalArgs o env f as with
          | error e => rw [hw, hv] at h; exact absurd h (by simp [bind, Except.bind])
          | ok ws =>
            rw [hw, hv] at h
            simp only [bind, Except.bind, pure, Except.pure, Except.ok.injEq] at h; subst h
            have := ih hv (names := names)
            simp only [argOf, List.zip_cons_cons, List.lookup_cons] at hx this ⊢
            split at hx
            · simp only [Option.some.injEq, GArg.ptr.injEq] at hx; exact ⟨w, by rw [hx.1]⟩
            · exact this hx
      | val t e' =>
        simp only [evalArgs] at h
        cases hw : e'.eval o env f with
        | error e => rw [hw] at h; exact absurd h (by simp [bind, Except.bind])
        | ok w =>
          cases hv : evalArgs o env f as with
          | error e => rw [hw, hv] at h; exact absurd h (by simp [bind, Except.bind])
          | ok ws =>
            rw [hw, hv] at h
            simp only [bind, Except.bind, pure, Except.pure, Except.ok.injEq] at h; subst h
            have := ih hv (names := names)
            simp only [argOf, List.zip_cons_cons, List.lookup_cons] at hx this ⊢
            split at hx
            · exact absurd hx (by simp)
            · exact this hx

/-- What the callee gets for `x` is the caller's `a`, moved on by some `k`. -/
theorem passed_ptr {o : FOps} {env : GEnv} {f : Frame} {c : CallNode} {vs : List ArgV}
    (h : evalArgs o env f c.args = .ok vs) {x a : String} (hx : c.passed x = some a) :
    ∃ k, argOf c.names vs x = some (.ptr ((env.ptr a).1, (env.ptr a).2 + k.toNat) k) ∧
      (bindEnv c.names vs).ptr x = ((env.ptr a).1, (env.ptr a).2 + k.toNat) := by
  unfold CallNode.passed at hx
  split at hx
  · next b e hb =>
    simp only [Option.some.injEq] at hx; subst hx
    obtain ⟨k, hk⟩ := argOf_ptr h hb
    exact ⟨k, hk, by simp only [bindEnv, hk]⟩
  · exact absurd hx (by simp)

/-- An allowed call hands its callee buffers as long as the callee expects. -/
theorem callOk_fits {p : Prog} {fn : Fn} {c : CallNode} (hc : callOk p fn c = true) {d : Def}
    (hd : p.lookup c.fn = some d) {o : FOps} {env : GEnv} {f : Frame} {vs : List ArgV}
    {m : Mem Cell} (hf : env.Fits fn.arrays m) (hv : evalArgs o env f c.args = .ok vs)
    (hl : lengthsOk env c.names c.checks vs = true) : d.Fits vs m := by
  unfold callOk at hc
  rw [hd] at hc
  simp only [Bool.and_eq_true, beq_iff_eq, List.all_eq_true] at hc
  have hnames := hc.1.1.1.1.1.1
  have hb := hc.1.1.2
  intro x n hx
  have := hb _ hx
  simp only at this
  split at this
  · exact absurd this (by simp)
  · next a ha =>
    split at this
    · exact absurd this (by simp)
    · next len hlen =>
      obtain ⟨s, h1, h2, h3, h4⟩ := hf a len (mem_of_lookup hlen)
      simp only [lengthsOk, List.all_eq_true] at hl
      have hchk := hl (x, n, len) (List.contains_iff_mem.mp this)
      obtain ⟨k, hk, hp⟩ := passed_ptr hv ha
      simp only [hk, decide_eq_true_eq] at hchk
      rw [← hnames, hp]
      exact ⟨s, h1, by simp only; omega, by simp only; omega, by omega⟩

theorem kernel_size (o : Ops Cell) (env : Env Cell) (body : List Stmt)
    (m : Mem Cell) : (run o env body m).size = m.size := by
  rw [run_steps]
  generalize body.flatMap (Stmt.steps env) = ps
  induction ps generalizing m with
  | nil => rfl
  | cons q ps ih => rw [List.foldl_cons, ih]; rfl

theorem kernel_next (o : Ops Cell) (env : Env Cell) (body : List Stmt)
    (m : Mem Cell) : (run o env body m).next = m.next := by
  rw [run_steps]
  generalize body.flatMap (Stmt.steps env) = ps
  induction ps generalizing m with
  | nil => rfl
  | cons q ps ih => rw [List.foldl_cons, ih]; rfl

theorem kernel_behaves (o : FOps) (k : Verified) (hk : (Def.kernel k).callable = true) (vs : List ArgV)
    (m : Mem Cell) (hf : (Def.kernel k).Fits vs m) (n : Nat) (p : Prog) (f : String)
    (hd : p.lookup f = some (.kernel k)) (r : Outcome) (h : p.call o (n + 1) f vs m = some r) :
    Behaves (.kernel k) vs m r := by
  simp only [Def.callable, Bool.and_eq_true, List.all_eq_true] at hk
  simp only [Prog.call, Prog.enter, hd] at h
  rw [runSafe_eq k.1.bounds true k.1.body hk.1 o.cells _ m (by
    intro x n hx
    obtain ⟨s, h1, h2, h3, _⟩ := hf x n (mem_of_lookup hx)
    exact ⟨s, h1, h2, h3⟩)] at h
  simp only [Option.some.injEq] at h; subst h
  refine ⟨by simp, fun v m' he => ?_⟩
  simp only [Except.ok.injEq, Prod.mk.injEq] at he
  obtain ⟨_, rfl⟩ := he
  refine ⟨kernel_size _ _ _ _, Nat.le_of_eq (kernel_next _ _ _ _).symm, fun rs ws hw l _ hl => ?_⟩
  simp only [Def.effect, Option.map_eq_some_iff] at hw
  obtain ⟨e, he, hw⟩ := hw
  simp only [Prod.mk.injEq] at hw
  refine effect_writes k e he o.cells _ m l ?_
  intro a ha j hj
  have hb : l.1 = ((bindEnv (Def.kernel k).names vs).ptr a).1 := by rw [hj]; rfl
  exact hl a (hw.2 ▸ ha) hb

/-! ### Buffers -/

theorem GEnv.Fits.add {env : GEnv} {ls : Lengths} {m : Mem Cell} (hf : env.Fits ls m)
    (hok : m.Ok) (b : Buf) (n : BitVec 64) (hn : n.toNat < 2 ^ 62)
    (hfresh : ∀ q ∈ ls, q.1 ≠ b.name ∧ q.2 ≠ b.size) :
    (env.add b (m.next, 0) n).Fits (ls ++ [(b.name, b.size)]) (m.alloc n.toNat 0).1 := by
  intro x k hx
  rcases List.mem_append.mp hx with hx | hx
  · obtain ⟨s, h1, h2, h3, h4⟩ := hf x k hx
    have hq := hfresh _ hx
    have hlt := hok _ _ h1
    refine ⟨s, ?_, ?_⟩
    · simp only [GEnv.add, if_neg hq.1, Mem.alloc]
      rw [if_neg (by omega)]; exact h1
    · simp only [GEnv.add, if_neg hq.1, if_neg hq.2]; exact ⟨h2, h3, h4⟩
  · simp only [List.mem_singleton, Prod.mk.injEq] at hx
    obtain ⟨rfl, rfl⟩ := hx
    refine ⟨n.toNat, by simp [GEnv.add, Mem.alloc], ?_⟩
    simp only [GEnv.add, if_true]
    omega

theorem GEnv.Fits.fill {env : GEnv} {ls : Lengths} {m : Mem Cell} (h : env.Fits ls m) (b : Nat) (d : List Cell) :
    env.Fits ls (m.fill b d) := h

/-- What allocating a call's buffers gives: new blocks, and nothing else changed. -/
theorem allocBufs_spec (o : FOps) (vars : Store String) (bs : List Buf) :
    ∀ (ls : Lengths) (env : GEnv) (m : Mem Cell), freshBufs ls bs = true → env.Fits ls m → m.Ok →
      match allocBufs o vars bs env m with
      | .error e => e ≠ .wild
      | .ok (env', m') => env'.Fits (ls ++ bs.map fun b => (b.name, b.size)) m' ∧ m'.Ok ∧
          m.next ≤ m'.next ∧ (∀ c, c < m.next → m'.size c = m.size c) ∧
          (∀ l : Loc, l.1 < m.next → m'.get l = m.get l) ∧
          (∀ x, (bs.any (·.name == x)) = false → env'.ptr x = env.ptr x) ∧
          (∀ x, (bs.any (·.name == x)) = true → m.next ≤ (env'.ptr x).1) := by
  induction bs with
  | nil =>
    intro ls env m _ hf hok
    simp only [allocBufs, List.map_nil, List.append_nil]
    exact ⟨hf, hok, Nat.le_refl _, fun _ _ => trivial, fun _ _ => trivial, fun _ _ => trivial, fun x h => absurd h (by simp)⟩
  | cons b bs ih =>
    intro ls env m hfr hf hok
    simp only [freshBufs, Bool.and_eq_true, List.isEmpty_iff, List.all_eq_true, bne_iff_ne] at hfr
    obtain ⟨⟨hl, hq⟩, hfr⟩ := hfr
    have ht := b.len.tame o (env := env) (f := ⟨vars, m⟩) (by rw [hl]; simp)
    simp only [allocBufs]
    cases hv : b.len.eval o env ⟨vars, m⟩ with
    | error e => rw [hv] at ht; exact fun he => ht (by rw [he])
    | ok n =>
      simp only
      by_cases hn : n.toNat < 2 ^ 62
      · rw [if_pos hn]
        have := ih (ls ++ [(b.name, b.size)]) (env.add b (m.next, 0) n)
          ((m.alloc n.toNat 0).1.fill m.next (b.data.map GTy.u8.toCell)) hfr
          ((hf.add hok b n hn hq).fill _ _) (hok.alloc n.toNat (0 : Cell))
        cases hr : allocBufs o vars bs (env.add b (m.next, 0) n)
            ((m.alloc n.toNat 0).1.fill m.next (b.data.map GTy.u8.toCell)) with
        | error e => rw [hr] at this; exact this
        | ok q =>
          obtain ⟨env', m'⟩ := q
          rw [hr] at this
          obtain ⟨h1, h2, h3, h4, h5, h6, h7⟩ := this
          have hnext : ((m.alloc n.toNat (0 : Cell)).1.fill m.next (b.data.map GTy.u8.toCell)).next = m.next + 1 := rfl
          rw [hnext] at h3 h4 h5 h7
          refine ⟨by simpa using h1, h2, by omega, ?_, ?_, ?_, ?_⟩
          · intro c hc
            rw [h4 c (by omega)]
            simp only [Mem.fill, Mem.alloc, if_neg (Nat.ne_of_lt hc)]
          · intro l hl
            rw [h5 l (by omega)]
            simp only [Mem.fill, Mem.alloc, Nat.ne_of_lt hl, false_and, if_false]
          · intro x hx
            simp only [List.any_cons, Bool.or_eq_false_iff, beq_eq_false_iff_ne] at hx
            rw [h6 x hx.2]
            simp only [GEnv.add, if_neg (Ne.symm hx.1)]
          · intro x hx
            by_cases hb : (bs.any (·.name == x)) = true
            · have := h7 x hb; omega
            · have hx' : b.name = x := by
                simp only [List.any_cons, Bool.or_eq_true, beq_iff_eq] at hx
                exact hx.resolve_right hb
              rw [h6 x (by simpa using hb)]
              simp only [GEnv.add, hx', if_true]
              exact Nat.le_refl _
      · rw [if_neg hn]; simp

/-- Printing changes the output and nothing else, and only adds to it. -/
theorem printed_keeps {env : GEnv} {m m' : Mem Cell} (h : printed env m = some m') :
    m'.size = m.size ∧ m'.next = m.next ∧ m'.get = m.get ∧ ∃ new, m'.out = m.out ++ new := by
  simp only [printed] at h
  split at h
  · simp only [Option.some.injEq] at h; subst h
    exact ⟨rfl, rfl, rfl, _, rfl⟩
  · exact absurd h (by simp)

/-- Given the bytes that its bound promises, printing reads no other memory. -/
theorem printed_some {vs : List ArgV} {m : Mem Cell} (hf : Def.print.Fits vs m) :
    printed (bindEnv Def.print.names vs) m ≠ none := by
  obtain ⟨s, h1, h2⟩ := hf "text.bytes" "text.length" (by simp [Def.bounds])
  simp only [printed]
  rw [if_pos]
  · simp
  · simp only [List.all_eq_true, List.mem_map, List.mem_range]
    rintro l ⟨k, hk, rfl⟩
    simp only [Mem.valid, h1, Bool.and_eq_true, decide_eq_true_eq]
    omega

theorem call_behaves (p : VerifiedProg) (o : FOps) (n : Nat) : ∀ (f : String) (d : Def) (vs : List ArgV)
    (m : Mem Cell) (r : Outcome), p.1.lookup f = some d → d.callable = true → d.Fits vs m → m.Ok →
    p.1.call o n f vs m = some r → Behaves d vs m r := by
  induction n with
  | zero => intro f d vs m r _ _ _ _ h; exact absurd h (by simp [Prog.call])
  | succ n ih =>
    intro f d vs m r hd hcl hf hok h
    cases d with
    | kernel k => exact kernel_behaves o k hcl vs m hf n p.1 f hd r h
    | print =>
      simp only [Prog.call, Prog.enter, hd] at h
      cases hp : printed (bindEnv Def.print.names vs) m with
      | none => exact absurd hp (printed_some hf)
      | some m' =>
        rw [hp] at h
        simp only [Option.some.injEq] at h; subst h
        obtain ⟨h1, h2, _⟩ := printed_keeps hp
        refine ⟨by simp, fun v m'' he => ?_⟩
        simp only [Except.ok.injEq, Prod.mk.injEq] at he
        obtain ⟨_, rfl⟩ := he
        exact ⟨h1, by rw [h2]; exact Nat.le_refl _, fun rs ws he => absurd he (by simp [Def.effect])⟩
    | fn fn =>
      have hv : fn.verify p.1 = true := by
        have := p.2
        simp only [Prog.verify, List.all_eq_true] at this
        have := this _ (mem_of_lookup hd)
        simp only [Bool.and_eq_true] at this
        exact this.2
      simp only [Fn.verify, Bool.and_eq_true, List.all_eq_true, beq_iff_eq] at hv
      obtain ⟨⟨⟨⟨hrd, hwr⟩, heff⟩, hcalls⟩, hfresh⟩ := hv
      simp only [Prog.call, Prog.enter, hd, Fn.scoped] at h
      have hnames : (Def.fn fn).names = fn.names := rfl
      have hfit : (bindEnv fn.names vs).Fits fn.bounds m := hf
      unfold Behaves
      rw [hnames]
      generalize bindEnv fn.names vs = env₀ at h hfit ⊢
      have hspec := allocBufs_spec o (bindVars fn.names vs) fn.bufs fn.bounds env₀ m hfresh hfit hok
      cases halloc : allocBufs o (bindVars fn.names vs) fn.bufs env₀ m with
      | error e =>
        rw [halloc] at h hspec
        simp only [Option.some.injEq] at h; subst h
        exact ⟨fun he => hspec (by simpa using he), fun v m' he => absurd he (by simp)⟩
      | ok q =>
      obtain ⟨env, m₁⟩ := q
      rw [halloc] at h hspec
      obtain ⟨hfit₁, hok₁, hnext, hsize, hget, hptr, hbuf⟩ := hspec
      obtain ⟨r₀, h, hclose⟩ := Option.map_eq_some_iff.mp h
      have live : ∀ c, m.size c ≠ none → c < m.next := by
        intro c hc
        cases hs : m.size c with
        | none => exact absurd hs hc
        | some k => exact hok c k hs
      -- a pointer of `writes(…)`, or a buffer, never leads to an undeclared live block
      have clear : ∀ ws : List String, ∀ a, (ws.contains a || fn.isBuf a) = true → ∀ l : Loc,
          m.size l.1 ≠ none → (∀ a ∈ ws, l.1 ≠ (env₀.ptr a).1) → l.1 ≠ (env.ptr a).1 := by
        intro ws a ha l hlive hl
        cases hb : fn.isBuf a with
        | true => have := hbuf a hb; have := live _ hlive; omega
        | false =>
          rw [hb, Bool.or_false, List.contains_iff_mem] at ha
          rw [hptr a hb]; exact hl a ha
      let I : Mem Cell → Prop := fun m' => m'.size = m₁.size ∧ m₁.next ≤ m'.next ∧
        ∀ rs ws, fn.effect = some (rs, ws) → ∀ l : Loc, m.size l.1 ≠ none →
          (∀ a ∈ ws, l.1 ≠ (env₀.ptr a).1) → m'.get l = m.get l
      have fits : ∀ m', I m' → env.Fits fn.arrays m' := by
        intro m' hm x n hx
        obtain ⟨s, h1, h2⟩ := hfit₁ x n hx
        exact ⟨s, by rw [hm.1]; exact h1, h2⟩
      have hk := GS.keeps o env I (p.1.call o n) (n + 1) fn.body
        (fun q hq m' hm i => access_not_wild (fits m' hm) (hrd q hq) i)
        (fun q hq m' hm i => ⟨access_not_wild (fits m' hm) (hwr q hq) i, fun l v hl => by
          refine ⟨hm.1, hm.2.1, fun rs ws he l' hlive hl' => ?_⟩
          rw [he] at heff
          simp only [Bool.and_eq_true, List.all_eq_true] at heff
          have hne : l' ≠ l := by
            intro e
            apply clear ws q.1 (heff.2 q hq) l' hlive hl'
            unfold access at hl
            dsimp only at hl
            split at hl
            · split at hl
              · simp only [Except.ok.injEq] at hl; rw [e, ← hl]
              · exact absurd hl (by simp)
            · exact absurd hl (by simp)
          simp only [Mem.set, if_neg hne]
          exact hm.2.2 rs ws he l' hlive hl'⟩)
        (fun c hc f' vs' m' r' hm hargs hlen hcall => by
          have hok' := hcalls c hc
          have hokm : m'.Ok := by
            intro b k hb
            rw [hm.1] at hb
            exact Nat.lt_of_lt_of_le (hok₁ b k hb) hm.2.1
          cases hd' : p.1.lookup c.fn with
          | none => unfold callOk at hok'; rw [hd'] at hok'; exact absurd hok' (by simp)
          | some d' =>
            have hfit' := callOk_fits hok' hd' (fits m' hm) hargs hlen
            unfold callOk at hok'
            rw [hd'] at hok'
            simp only [Bool.and_eq_true, beq_iff_eq, List.all_eq_true] at hok'
            have hb := ih c.fn d' vs' m' r' hd' hok'.2 hfit' hokm hcall
            refine ⟨hb.1, fun v m'' he => ?_⟩
            obtain ⟨b1, b2, b3⟩ := hb.2 v m'' he
            refine ⟨b1.trans hm.1, Nat.le_trans hm.2.1 b2, fun rs ws hef l hlive hl => ?_⟩
            have heffs := hok'.1.2
            rw [hef] at heffs
            simp only at heffs
            split at heffs
            · exact absurd heffs (by simp)
            · next rs' ws' hef' =>
              simp only [Bool.and_eq_true, List.all_eq_true] at heffs
              refine (b3 rs' ws' hef' l ?_ ?_).trans (hm.2.2 rs ws hef l hlive hl)
              · rw [hm.1, hsize _ (live _ hlive)]; exact hlive
              · intro x hx
                have hx := heffs.2 x hx
                simp only [Option.any_eq_true] at hx
                obtain ⟨a, ha, haw⟩ := hx
                obtain ⟨k, _, hp⟩ := passed_ptr hargs ha
                rw [← hok'.1.1.1.1.1.1, hp]
                exact clear ws a haw l hlive hl)
        ⟨bindVars fn.names vs, m₁⟩
        ⟨rfl, Nat.le_refl _, fun _ _ _ l hlive _ => hget l (live _ hlive)⟩
      -- the body keeps `I`; freeing the buffers restores the lengths
      have hr₀ : r₀ ≠ .error .wild ∧ ∀ v m', r₀ = .ok (v, m') → I m' := by
        unfold Fn.run at h
        cases hb : fn.body.eval o env (p.1.call o n) (n + 1) ⟨bindVars fn.names vs, m₁⟩ with
        | none => rw [hb] at h; exact absurd h (by simp)
        | some r' =>
          rw [hb] at h
          have := hk r' hb
          cases r' with
          | norm f' =>
            simp only [Option.some.injEq] at h; subst h
            unfold fallOff
            cases fn.ret with
            | none =>
              refine ⟨by simp, fun v m' he => ?_⟩
              simp only [Except.ok.injEq, Prod.mk.injEq] at he
              exact he.2 ▸ this
            | some _ => exact ⟨by simp, fun v m' he => absurd he (by simp)⟩
          | stop r' =>
            simp only [Option.some.injEq] at h; subst h
            match r', this with
            | .error x, this =>
              exact ⟨fun he => this (by simpa using he), fun v m' he => absurd he (by simp)⟩
            | .ok (v, m1), this =>
              refine ⟨by simp, fun v' m' he => ?_⟩
              simp only [Except.ok.injEq, Prod.mk.injEq] at he
              exact he.2 ▸ this
      match r₀, hr₀, hclose with
      | .error e, hr₀, hclose =>
        subst hclose
        exact ⟨fun he => hr₀.1 (by simpa [closeBufs] using he), fun v m' he => absurd he (by simp [closeBufs])⟩
      | .ok (v₀, m₂), hr₀, hclose =>
        subst hclose
        refine ⟨by simp [closeBufs], fun v m' he => ?_⟩
        simp only [closeBufs, Except.ok.injEq, Prod.mk.injEq] at he
        obtain ⟨_, rfl⟩ := he
        obtain ⟨i1, i2, i3⟩ := hr₀.2 v₀ m₂ rfl
        refine ⟨?_, Nat.le_trans hnext i2, i3⟩
        funext c
        simp only [Mem.release, i1]
        have dead : ∀ m : Mem Cell, m.Ok → m.next ≤ c → m.size c = none := by
          intro m hm hc
          cases hs : m.size c with
          | none => rfl
          | some k => have := hm c k hs; omega
        by_cases hc : c < m.next
        · rw [if_neg (by omega), hsize c hc]
        · by_cases hc' : c < m₁.next
          · rw [if_pos ⟨by omega, hc'⟩, dead m hok (by omega)]
          · rw [if_neg (by omega), dead m₁ hok₁ (by omega), dead m hok (by omega)]

/-- No call, however deep, touches memory that is not live: neither beyond what
    it was passed, nor in a buffer after its call is over. It returns, traps or
    goes on, but never has undefined behaviour. -/
theorem program_safe (p : VerifiedProg) (o : FOps) (n : Nat) (f : String) (d : Def)
    (hd : p.1.lookup f = some d) (hc : d.callable = true) (vs : List ArgV) (m : Mem Cell)
    (hf : d.Fits vs m) (hok : m.Ok) : p.1.call o n f vs m ≠ some (.error .wild) :=
  fun h => (call_behaves p o n f d vs m _ hd hc hf hok h).1 rfl

/-- A call that returns leaves live exactly the blocks that were: every buffer
    it or its callees allocated has been freed. -/
theorem program_frees (p : VerifiedProg) (o : FOps) (n : Nat) (f : String) (d : Def)
    (hd : p.1.lookup f = some d) (hc : d.callable = true) (vs : List ArgV) (m m' : Mem Cell)
    (hf : d.Fits vs m) (hok : m.Ok) (v : Option (Sigma GTy.den))
    (h : p.1.call o n f vs m = some (.ok (v, m'))) : m'.size = m.size :=
  ((call_behaves p o n f d vs m _ hd hc hf hok h).2 v m' rfl).1

/-- A live block no pointer in `writes(…)` points into is as it was when the
    call returns, whatever was called on the way. -/
theorem program_writes (p : VerifiedProg) (o : FOps) (n : Nat) (f : String) (d : Def)
    (hd : p.1.lookup f = some d) (hc : d.callable = true) (vs : List ArgV) (m m' : Mem Cell)
    (hf : d.Fits vs m) (hok : m.Ok) (v : Option (Sigma GTy.den))
    (h : p.1.call o n f vs m = some (.ok (v, m')))
    (rs ws : List String) (he : d.effect = some (rs, ws)) (l : Loc) (hlive : m.size l.1 ≠ none)
    (hl : ∀ a ∈ ws, l.1 ≠ ((bindEnv d.names vs).ptr a).1) : m'.get l = m.get l :=
  ((call_behaves p o n f d vs m _ hd hc hf hok h).2 v m' rfl).2.2 rs ws he l hlive hl

theorem lookup_relayout (p : Prog) (lay : Fn → List Record) (f : String) :
    (p.relayout lay).lookup f = (p.lookup f).map (Def.relayout lay) := by
  induction p with
  | nil => rfl
  | cons d p ih =>
    obtain ⟨g, d⟩ := d
    have e : Prog.relayout ((g, d) :: p) lay = (g, d.relayout lay) :: Prog.relayout p lay := rfl
    rw [e, List.lookup_cons, List.lookup_cons]
    cases f == g
    · exact ih
    · rfl

/-- **Layout cannot be seen**: however its structs are laid out, a program means the
    same. That the machine code follows is the printer's part. -/
theorem layout_irrelevant (o : FOps) (p : Prog) (lay : Fn → List Record) (n : Nat) :
    (p.relayout lay).call o n = p.call o n := by
  induction n with
  | zero => rfl
  | succ n ih =>
    funext f vs m
    simp only [Prog.call, Prog.enter, lookup_relayout, ih]
    cases p.lookup f with
    | none => rfl
    | some d => cases d <;> rfl

end Wyve
