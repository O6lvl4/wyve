import Wyve.Fn
import Wyve.Proofs.Bounds
import Wyve.Proofs.Memory
/-
  No call into a verified program leaves live memory, however deep it goes, and
  each writes only where its `@effect` lets it.
-/
namespace Wyve

/-- What the caller promises by `@bounds(x: n)`. (No buffer has 2^62 elements.) -/
def GEnv.Fits (env : GEnv) (ls : Lengths) (m : Mem (BitVec 32)) : Prop :=
  ∀ x n, ls.lookup x = some n → ∃ s, m.size (env.ptr x).1 = some s ∧
    0 ≤ (env.ptr x).2 ∧ (env.ptr x).2 + (env.size n).toNat ≤ s ∧ (env.size n).toNat < 2 ^ 62

theorem access_not_wild {env : GEnv} {ls : Lengths} {m : Mem (BitVec 32)} (h : env.Fits ls m)
    {arr len : String} (hl : ls.lookup arr = some len) (i : BitVec 64) :
    access env m arr len i ≠ .error .wild := by
  obtain ⟨s, h1, h2, h3, h4⟩ := h arr len hl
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

theorem evalArgs_tame (o : FOps) {env : GEnv} {f : Frame} (as : List GArg)
    (h : ∀ p ∈ as.flatMap GArg.loads, ∀ i, access env f.mem p.1 p.2 i ≠ .error .wild) :
    Tame (evalArgs o env f as) := by
  induction as with
  | nil => exact tame_ok _
  | cons a as ih =>
    have ih := ih fun p hp => h p (by simp only [List.flatMap_cons, List.mem_append]; exact .inr hp)
    cases a with
    | ptr x => exact Tame.bind ih fun _ => tame_ok _
    | val t e =>
      exact (e.tame o fun p hp => h p (by
        simp only [List.flatMap_cons, List.mem_append]; exact .inl hp)).bind fun _ => ih.bind fun _ => tame_ok _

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
theorem GS.keeps (o : FOps) (env : GEnv) (I : Mem (BitVec 32) → Prop) (S : CallSem) (n : Nat) (st : GS)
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
def Def.Fits (d : Def) (vs : List ArgV) (m : Mem (BitVec 32)) : Prop :=
  (bindEnv d.names vs).Fits d.bounds m

/-- What a call may do: anything but go wild, and to memory only what its
    `@effect` admits. Blocks its `writes(…)` do not point into stay as they were. -/
def Behaves (d : Def) (vs : List ArgV) (m : Mem (BitVec 32)) (r : Outcome) : Prop :=
  r ≠ .error .wild ∧ ∀ v m', r = .ok (v, m') → m'.size = m.size ∧
    ∀ rs ws, d.effect = some (rs, ws) → ∀ l : Loc,
      (∀ a ∈ ws, l.1 ≠ ((bindEnv d.names vs).ptr a).1) → m'.get l = m.get l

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

theorem argOf_ptr {o : FOps} {env : GEnv} {f : Frame} {as : List GArg} {vs : List ArgV}
    (h : evalArgs o env f as = .ok vs) {names : List String} {x a : String}
    (hx : argOf names as x = some (.ptr a)) : argOf names vs x = some (.ptr (env.ptr a)) := by
  induction as generalizing names vs with
  | nil => simp [argOf] at hx
  | cons b as ih =>
    cases names with
    | nil => simp [argOf] at hx
    | cons n names =>
      cases b with
      | ptr y =>
        simp only [evalArgs] at h
        cases hv : evalArgs o env f as with
        | error e => rw [hv] at h; exact absurd h (by simp [bind, Except.bind])
        | ok ws =>
          rw [hv] at h
          simp only [bind, Except.bind, pure, Except.pure, Except.ok.injEq] at h; subst h
          have := ih hv (names := names)
          simp only [argOf, List.zip_cons_cons, List.lookup_cons] at hx this ⊢
          split at hx
          · simp only [Option.some.injEq, GArg.ptr.injEq] at hx; rw [hx]
          · exact this hx
      | val t e =>
        simp only [evalArgs] at h
        cases hw : e.eval o env f with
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

theorem passed_ptr {o : FOps} {env : GEnv} {f : Frame} {c : CallNode} {vs : List ArgV}
    (h : evalArgs o env f c.args = .ok vs) {x a : String} (hx : c.passed x = some a) :
    (bindEnv c.names vs).ptr x = env.ptr a := by
  unfold CallNode.passed at hx
  split at hx
  · next b hb =>
    simp only [Option.some.injEq] at hx; subst hx
    simp only [bindEnv, argOf_ptr h hb]
  · exact absurd hx (by simp)

/-- An allowed call hands its callee buffers as long as the callee expects. -/
theorem callOk_fits {p : Prog} {fn : Fn} {c : CallNode} (hc : callOk p fn c = true) {d : Def}
    (hd : p.lookup c.fn = some d) {o : FOps} {env : GEnv} {f : Frame} {vs : List ArgV}
    {m : Mem (BitVec 32)} (hf : env.Fits fn.bounds m) (hv : evalArgs o env f c.args = .ok vs)
    (hl : lengthsOk env c.names c.checks vs = true) : d.Fits vs m := by
  unfold callOk at hc
  rw [hd] at hc
  simp only [Bool.and_eq_true, beq_iff_eq, List.all_eq_true] at hc
  have hnames := hc.1.1.1.1.1.1
  have hb := hc.1.1.2
  intro x n hx
  have := hb _ (mem_of_lookup hx)
  simp only at this
  split at this
  · exact absurd this (by simp)
  · next a ha =>
    split at this
    · exact absurd this (by simp)
    · next len hlen =>
      obtain ⟨s, h1, h2, h3, h4⟩ := hf a len hlen
      simp only [lengthsOk, List.all_eq_true] at hl
      have hchk := hl (n, len) (List.contains_iff_mem.mp this)
      simp only at hchk
      split at hchk
      · next v hv' =>
        simp only [decide_eq_true_eq] at hchk
        have hs : (bindEnv d.names vs).size n = v := by rw [← hnames]; simp only [bindEnv, hv']
        have hp : (bindEnv d.names vs).ptr x = env.ptr a := by rw [← hnames]; exact passed_ptr hv ha
        rw [hs, hp]
        exact ⟨s, h1, h2, by omega, by omega⟩
      · exact absurd hchk (by simp)

theorem kernel_size (o : Ops (BitVec 32)) (env : Env (BitVec 32)) (body : List Stmt)
    (m : Mem (BitVec 32)) : (run o env body m).size = m.size := by
  rw [run_steps]
  generalize body.flatMap (Stmt.steps env) = ps
  induction ps generalizing m with
  | nil => rfl
  | cons q ps ih => rw [List.foldl_cons, ih]; rfl

theorem kernel_behaves (o : FOps) (k : Verified) (hk : (Def.kernel k).callable = true) (vs : List ArgV)
    (m : Mem (BitVec 32)) (hf : (Def.kernel k).Fits vs m) (n : Nat) (p : Prog) (f : String)
    (hd : p.lookup f = some (.kernel k)) (r : Outcome) (h : p.call o (n + 1) f vs m = some r) :
    Behaves (.kernel k) vs m r := by
  simp only [Def.callable, Bool.and_eq_true, List.all_eq_true] at hk
  simp only [Prog.call, Prog.enter, hd] at h
  rw [runSafe_eq k.1.bounds true k.1.body hk.1 o.toOps _ m (by
    intro x n hx
    obtain ⟨s, h1, h2, h3, _⟩ := hf x n hx
    exact ⟨s, h1, h2, h3⟩)] at h
  simp only [Option.some.injEq] at h; subst h
  refine ⟨by simp, fun v m' he => ?_⟩
  simp only [Except.ok.injEq, Prod.mk.injEq] at he
  obtain ⟨_, rfl⟩ := he
  refine ⟨kernel_size _ _ _ _, fun rs ws hw l hl => ?_⟩
  simp only [Def.effect, Option.map_eq_some_iff] at hw
  obtain ⟨e, he, hw⟩ := hw
  simp only [Prod.mk.injEq] at hw
  refine effect_writes k e he o.toOps _ m l ?_
  intro a ha j hj
  have hb : l.1 = ((bindEnv (Def.kernel k).names vs).ptr a).1 := by rw [hj]; rfl
  exact hl a (hw.2 ▸ ha) hb

theorem call_behaves (p : VerifiedProg) (o : FOps) (n : Nat) : ∀ (f : String) (d : Def) (vs : List ArgV)
    (m : Mem (BitVec 32)) (r : Outcome), p.1.lookup f = some d → d.callable = true → d.Fits vs m →
    p.1.call o n f vs m = some r → Behaves d vs m r := by
  induction n with
  | zero => intro f d vs m r _ _ _ h; exact absurd h (by simp [Prog.call])
  | succ n ih =>
    intro f d vs m r hd hcl hf h
    cases d with
    | kernel k => exact kernel_behaves o k hcl vs m hf n p.1 f hd r h
    | fn fn =>
      have hv : fn.verify p.1 = true := by
        have := p.2
        simp only [Prog.verify, List.all_eq_true] at this
        exact this _ (mem_of_lookup hd)
      simp only [Fn.verify, Bool.and_eq_true, List.all_eq_true, beq_iff_eq] at hv
      obtain ⟨⟨⟨hrd, hwr⟩, heff⟩, hcalls⟩ := hv
      simp only [Prog.call, Prog.enter, hd] at h
      have hnames : (Def.fn fn).names = fn.names := rfl
      have hfit : (bindEnv fn.names vs).Fits fn.bounds m := hf
      unfold Behaves
      rw [hnames]
      generalize bindEnv fn.names vs = env at h hfit ⊢
      let I : Mem (BitVec 32) → Prop := fun m' => m'.size = m.size ∧
        ∀ rs ws, fn.effect = some (rs, ws) → ∀ l : Loc,
          (∀ a ∈ ws, l.1 ≠ (env.ptr a).1) → m'.get l = m.get l
      have fits : ∀ m', I m' → env.Fits fn.bounds m' := by
        intro m' hm x n hx
        obtain ⟨s, h1, h2⟩ := hfit x n hx
        exact ⟨s, by rw [hm.1]; exact h1, h2⟩
      have hk := GS.keeps o env I (p.1.call o n) (n + 1) fn.body
        (fun q hq m' hm i => access_not_wild (fits m' hm) (hrd q hq) i)
        (fun q hq m' hm i => ⟨access_not_wild (fits m' hm) (hwr q hq) i, fun l v hl => by
          refine ⟨hm.1, fun rs ws he l' hl' => ?_⟩
          rw [he] at heff
          simp only [Bool.and_eq_true, List.all_eq_true, List.contains_iff_mem] at heff
          have hne : l' ≠ l := by
            intro e
            apply hl' q.1 (heff.2 q hq)
            unfold access at hl
            dsimp only at hl
            split at hl
            · split at hl
              · simp only [Except.ok.injEq] at hl; rw [e, ← hl]
              · exact absurd hl (by simp)
            · exact absurd hl (by simp)
          simp only [Mem.set, if_neg hne]
          exact hm.2 rs ws he l' hl'⟩)
        (fun c hc f' vs' m' r' hm hargs hlen hcall => by
          have hok := hcalls c hc
          cases hd' : p.1.lookup c.fn with
          | none => unfold callOk at hok; rw [hd'] at hok; exact absurd hok (by simp)
          | some d' =>
            have hfit' := callOk_fits hok hd' (fits m' hm) hargs hlen
            unfold callOk at hok
            rw [hd'] at hok
            simp only [Bool.and_eq_true, beq_iff_eq, List.all_eq_true] at hok
            have hb := ih c.fn d' vs' m' r' hd' hok.2 hfit' hcall
            refine ⟨hb.1, fun v m'' he => ?_⟩
            obtain ⟨b1, b2⟩ := hb.2 v m'' he
            refine ⟨b1.trans hm.1, fun rs ws hef l hl => ?_⟩
            have heffs := hok.1.2
            rw [hef] at heffs
            simp only at heffs
            split at heffs
            · exact absurd heffs (by simp)
            · next rs' ws' hef' =>
              simp only [Bool.and_eq_true, List.all_eq_true] at heffs
              refine (b2 rs' ws' hef' l ?_).trans (hm.2 rs ws hef l hl)
              intro x hx
              have hx := heffs.2 x hx
              simp only [Option.any_eq_true, List.contains_iff_mem] at hx
              obtain ⟨a, ha, haw⟩ := hx
              rw [← hok.1.1.1.1.1.1, passed_ptr hargs ha]
              exact hl a haw)
        ⟨bindVars fn.names vs, m⟩ ⟨rfl, fun _ _ _ _ _ => rfl⟩
      unfold Fn.run at h
      cases hb : fn.body.eval o env (p.1.call o n) (n + 1) ⟨bindVars fn.names vs, m⟩ with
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
          | .error x, this => exact ⟨fun he => this (by simpa using he), fun v m' he => absurd he (by simp)⟩
          | .ok (v, m1), this =>
            refine ⟨by simp, fun v' m' he => ?_⟩
            simp only [Except.ok.injEq, Prod.mk.injEq] at he
            exact he.2 ▸ this

/-- No call, however deep, touches memory outside what it was passed: it
    returns, traps or goes on, but never has undefined behaviour. -/
theorem program_safe (p : VerifiedProg) (o : FOps) (n : Nat) (f : String) (d : Def)
    (hd : p.1.lookup f = some d) (hc : d.callable = true) (vs : List ArgV) (m : Mem (BitVec 32))
    (hf : d.Fits vs m) : p.1.call o n f vs m ≠ some (.error .wild) :=
  fun h => (call_behaves p o n f d vs m _ hd hc hf h).1 rfl

/-- A block no pointer in `writes(…)` points into is as it was when the call
    returns, whatever was called on the way. -/
theorem program_writes (p : VerifiedProg) (o : FOps) (n : Nat) (f : String) (d : Def)
    (hd : p.1.lookup f = some d) (hc : d.callable = true) (vs : List ArgV) (m m' : Mem (BitVec 32))
    (hf : d.Fits vs m) (v : Option (Sigma GTy.den)) (h : p.1.call o n f vs m = some (.ok (v, m')))
    (rs ws : List String) (he : d.effect = some (rs, ws)) (l : Loc)
    (hl : ∀ a ∈ ws, l.1 ≠ ((bindEnv d.names vs).ptr a).1) : m'.get l = m.get l :=
  ((call_behaves p o n f d vs m _ hd hc hf h).2 v m' rfl).2 rs ws he l hl

end Wyve
