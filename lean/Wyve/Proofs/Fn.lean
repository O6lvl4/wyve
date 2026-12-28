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

/-- The array `x` has at least `n` live elements, as far as `f` stands. -/
def Frame.Has (f : Frame) (x n : String) : Prop :=
  ∃ s, f.mem.size (f.env.ptr x).1 = some s ∧
    0 ≤ (f.env.ptr x).2 ∧ (f.env.ptr x).2 + (f.env.size n).toNat ≤ s ∧ (f.env.size n).toNat < 2 ^ 62

theorem at_not_wild {f : Frame} {arr len : String} (h : f.gone arr = false → f.Has arr len) (i : BitVec 64) :
    f.at arr len i ≠ .error .wild := by
  unfold Frame.at
  split
  · simp
  next hg =>
  obtain ⟨s, h1, h2, h3, h4⟩ := h (by simpa using hg)
  unfold access
  split
  · next hi =>
    have : f.mem.valid ((f.env.ptr arr).1, (f.env.ptr arr).2 + i.toNat) = true := by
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

theorem rebits_tame (o : FOps) (a b : GTy) (v : a.den) : Tame (rebits o a b v) := by
  unfold Tame; cases a <;> cases b <;> simp only [rebits] <;> repeat (first | split | simp)

theorem GE.tame (o : FOps) {f : Frame} {t : GTy} (e : GE t)
    (h : ∀ p ∈ e.loads, ∀ i, f.at p.1 p.2 i ≠ .error .wild) : Tame (e.eval o f) := by
  induction e with
  | var | i32 | u64 | f32 | i64 | f64 | u8 | size => exact tame_ok _
  | neg t a ih => exact (ih h).bind fun _ => tame_ok _
  | conv a b e ih => exact (ih h).bind fun _ => convert_tame o a b _
  | bits a b e ih => exact (ih h).bind fun _ => rebits_tame o a b _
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

theorem evalArgs_tame (o : FOps) {f : Frame} (as : List GArg)
    (h : ∀ p ∈ as.flatMap GArg.loads, ∀ i, f.at p.1 p.2 i ≠ .error .wild) :
    Tame (evalArgs o f as) := by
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

theorem alloc_trap {f : Frame} {k : Nat} {x : String} {n : BitVec 64} {e : Stop}
    (h : f.alloc k x n = .error e) : e ≠ .wild := by
  unfold Frame.alloc at h; split at h <;> simp at h; subst h; simp
theorem open_trap {f : Frame} {k : Nat} {e : Stop} (h : f.open k = .error e) : e ≠ .wild := by
  unfold Frame.open at h; split at h <;> simp at h; subst h; simp
theorem close_trap {f : Frame} {k : Nat} {e : Stop} (h : f.close k = .error e) : e ≠ .wild := by
  unfold Frame.close at h
  split at h
  · simp at h; subst h; simp
  · split at h <;> simp at h; subst h; simp

/-- The arrays in what a call returned: a returned one, or one of those handed back. -/
def Val.Holds (v : Option Val) (l : Loc) (n : BitVec 64) : Prop :=
  v = some (.arr l n) ∨ ∃ k, (l, n, k) ∈ Val.handed v

theorem no_holds {l : Loc} {n : BitVec 64} : ¬Val.Holds none l n := by simp [Val.Holds, Val.handed]
theorem val_holds {t : GTy} {v : t.den} {l : Loc} {n : BitVec 64} : ¬Val.Holds (some (.val t v)) l n := by simp [Val.Holds, Val.handed]

/-- A returned array is part of one of `R`, as `f` has it. -/
def Frame.Gives (f : Frame) (R : List (String × String)) (v : Option Val) : Prop :=
  ∀ l n, Val.Holds v l n → ∃ a len, (a, len) ∈ R ∧ f.gone a = false ∧ ∃ off : Nat,
    l = ((f.env.ptr a).1, (f.env.ptr a).2 + off) ∧ off + n.toNat ≤ (f.env.size len).toNat

/-- `I` holds where a statement leaves off, or did when it returned, and it did not go wild. -/
def Res.Keeps (I : Frame → Prop) (R : List (String × String)) : Res → Prop
  | .norm f => I f
  | .stop (.ok (v, m)) => ∃ f, I f ∧ f.mem = m ∧ f.Gives R v
  | .stop (.error x) => x ≠ .wild

theorem alloc_trap' {f : Frame} {k : Nat} {x : String} {n : BitVec 64} {e : Stop}
    (h : f.alloc k x n = .error e) : e ≠ .wild := by
  unfold Frame.alloc at h; split at h <;> simp at h; subst h; simp
theorem lit_trap {f : Frame} {k : Nat} {x : String} {d : List (BitVec 8)} {e : Stop}
    (h : f.lit k x d = .error e) : e ≠ .wild := by
  unfold Frame.lit at h
  cases ha : f.alloc k x (BitVec.ofNat 64 d.length) with
  | error e' => rw [ha] at h; simp only [Except.map, Except.error.injEq] at h; subst h; exact alloc_trap' ha
  | ok g => rw [ha] at h; exact absurd h (by simp [Except.map])
theorem mapM_tame {α β} {g : α → Except Stop β} (h : ∀ a, Tame (g a)) : ∀ l : List α, Tame (l.mapM g)
  | [] => by simpa using tame_ok _
  | a :: l => by
    rw [List.mapM_cons]
    exact (h a).bind fun _ => (mapM_tame h l).bind fun _ => tame_ok _
theorem bytes_tame {f : Frame} {a n : String} (h : ∀ i, f.at a n i ≠ .error .wild) : Tame (f.bytes a n) :=
  mapM_tame (fun _ => (show Tame (f.at a n _) from h _).bind fun _ => tame_ok _) _
/-- Joining is naming some constant. -/
theorem join_lit {f f' : Frame} {k : Nat} {x a an b bn : String} (h : f.join k x a an b bn = .ok f') :
    ∃ d, f.lit k x d = .ok f' := by
  unfold Frame.join at h
  cases ha : f.bytes a an with
  | error e => rw [ha] at h; exact absurd h (by simp [bind, Except.bind])
  | ok p => cases hb : f.bytes b bn with
    | error e => rw [ha, hb] at h; exact absurd h (by simp [bind, Except.bind])
    | ok q => rw [ha, hb] at h; exact ⟨p ++ q, h⟩
theorem join_trap {f : Frame} {k : Nat} {x a an b bn : String} {e : Stop} (h1 : ∀ i, f.at a an i ≠ .error .wild)
    (h2 : ∀ i, f.at b bn i ≠ .error .wild) (h : f.join k x a an b bn = .error e) : e ≠ .wild := by
  have : Tame (f.join k x a an b bn) :=
    (bytes_tame h1).bind fun _ => (bytes_tame h2).bind fun _ => fun h => lit_trap h rfl
  rw [h] at this; exact fun he => this (by rw [he])
theorem put_trap {f : Frame} {k : Nat} {x : String} {n : BitVec 64} {d : List Cell} {e : Stop}
    (h : f.put k x n d = .error e) : e ≠ .wild := by
  unfold Frame.put at h
  cases ha : f.alloc k x n with
  | error e' => rw [ha] at h; simp only [Except.map, Except.error.injEq] at h; subst h; exact alloc_trap' ha
  | ok g => rw [ha] at h; exact absurd h (by simp [Except.map])
theorem grow_put {f f' : Frame} {k : Nat} {x n : String} (h : f.grow k x n = .ok f') : ∃ v d, f.put k x v d = .ok f' := by
  unfold Frame.grow at h
  split at h
  · simp only [bind, Except.bind] at h
    split at h
    · exact absurd h (by simp)
    · next d _ => exact ⟨_, d, h⟩
  · exact absurd h (by simp)
theorem grow_trap {f : Frame} {k : Nat} {x n : String} {e : Stop} (h1 : ∀ i, f.at x (sizeName x) i ≠ .error .wild)
    (h : f.grow k x n = .error e) : e ≠ .wild := by
  have : Tame (f.grow k x n) := by
    unfold Frame.grow
    split
    · have hm : Tame ((List.range (f.env.size (sizeName x)).toNat).mapM fun i => do
          return f.mem.get (← f.at x (sizeName x) (BitVec.ofNat 64 i)) : Except Stop (List Cell)) :=
        mapM_tame (fun i => (show Tame (f.at x _ _) from h1 _).bind fun _ => tame_ok _) _
      exact hm.bind fun _ => fun h => put_trap h rfl
    · simp [Tame]
  rw [h] at this; exact fun he => this (by rw [he])
theorem mapM_got {α β} {g : α → Except Stop β} : ∀ {l : List α} {d : List β}, l.mapM g = .ok d →
    d.length = l.length ∧ ∀ i (h : i < l.length), ∃ v, g l[i] = .ok v ∧ d[i]? = some v
  | [], d, h => by
    have : d = [] := by simpa [pure, Except.pure] using h.symm
    subst this; exact ⟨rfl, fun i h => absurd h (Nat.not_lt_zero i)⟩
  | a :: l, d, h => by
    rw [List.mapM_cons] at h
    simp only [bind, Except.bind] at h
    split at h
    · exact absurd h (by simp)
    · next v hv =>
      split at h
      · exact absurd h (by simp)
      · next vs hvs =>
        have : d = v :: vs := by simpa [pure, Except.pure] using h.symm
        subst this
        obtain ⟨h1, h2⟩ := mapM_got hvs
        refine ⟨by simp [h1], fun i hi => ?_⟩
        cases i with
        | zero => exact ⟨v, hv, rfl⟩
        | succ i => simpa using h2 i (by simpa using hi)

/-- An array that grew is as long as asked, no shorter than it was, holds what it held and
    then zeros, and nothing that was in memory before has changed. -/
theorem grow_keeps {f f' : Frame} {k : Nat} {x n : String} (h : f.grow k x n = .ok f') :
    f'.env.size (sizeName x) = f.vars.get .u64 n ∧
    (f.env.size (sizeName x)).toNat ≤ (f.vars.get .u64 n).toNat ∧
    (∀ i : BitVec 64, i.toNat < (f.vars.get .u64 n).toNat → ∃ l', f'.at x (sizeName x) i = .ok l' ∧
      if i.toNat < (f.env.size (sizeName x)).toNat
        then ∃ l, f.at x (sizeName x) i = .ok l ∧ f'.mem.get l' = f.mem.get l
        else f'.mem.get l' = 0) ∧
    ∀ l : Loc, l.1 ≠ f.mem.next → f'.mem.get l = f.mem.get l := by
  unfold Frame.grow at h
  split at h
  · next hle =>
    simp only [bind, Except.bind] at h
    split at h
    · exact absurd h (by simp)
    · next d hd =>
      obtain ⟨len, got⟩ := mapM_got hd
      simp only [List.length_range] at len got
      unfold Frame.put Frame.alloc at h
      split at h
      · next hk =>
        simp only [Except.map, Except.ok.injEq] at h
        subst h
        refine ⟨by simp [GEnv.bind], hle, fun i hi => ?_, fun l hl => ?_⟩
        · refine ⟨(f.mem.next, (i.toNat : Int)), ?_, ?_⟩
          · simp only [Frame.at, access, GEnv.bind, if_true, Bool.false_eq_true, if_false, hi]
            rw [if_pos]
            · simp
            · refine ⟨by omega, ?_⟩
              simp [Mem.valid, Mem.fill, Mem.alloc]; omega
          · split
            · next hin =>
              obtain ⟨v, hv, hdi⟩ := got i.toNat hin
              simp only [List.getElem_range, BitVec.ofNat_toNat, BitVec.setWidth_eq, pure, Except.pure] at hv
              cases ha : f.at x (sizeName x) i with
              | error e => rw [ha] at hv; exact absurd hv (by simp)
              | ok l =>
                rw [ha] at hv
                refine ⟨l, rfl, ?_⟩
                have : f.mem.get l = v := by simpa using hv
                simp [Mem.fill, List.getD, hdi, this]
            · next hout =>
              have : d[i.toNat]? = none := List.getElem?_eq_none (by omega)
              simp [Mem.fill, Mem.alloc, List.getD, this]
        · simp [Mem.fill, Mem.alloc, hl]
      · exact absurd h (by simp [Except.map])
  · exact absurd h (by simp)

theorem receive₀_trap {f : Frame} {c : CallNode} {v : Option Val} {m : Mem Cell} {e : Stop}
    (h : f.receive₀ c v m = .error e) : e ≠ .wild := by
  unfold Frame.receive₀ at h
  split at h
  · exact absurd h (by simp)
  · split at h
    · split at h
      · exact absurd h (by simp)
      · simp only [Except.error.injEq] at h; subst h; simp
    · simp only [Except.error.injEq] at h; subst h; simp

theorem rename_trap {f : Frame} {k : Nat} {x : String} {l : Loc} {n : BitVec 64} {e : Stop}
    (h : f.rename k x l n = .error e) : e ≠ .wild := by
  unfold Frame.rename at h; split at h <;> simp at h; subst h; simp

theorem name_trap {f : Frame} {k : Nat} {x a an : String} {e : Stop} (h : f.name k x a an = .error e) : e ≠ .wild := by
  unfold Frame.name at h
  split at h
  · simp only [Except.error.injEq] at h; subst h; simp
  · exact rename_trap h

theorem take_trap {e : Stop} : ∀ {ts : List ((String × GTy × Nat) × String)} {os : List (Loc × BitVec 64 × BitVec 64)} {f : Frame},
    f.take ts os = .error e → e ≠ .wild
  | [], _, f, h => absurd h (by simp [Frame.take])
  | _ :: _, [], f, h => by simp only [Frame.take, Except.error.injEq] at h; subst h; simp
  | ((x, t, k), c) :: ts, (l, n, m) :: os, f, h => by
    rw [Frame.take] at h
    split at h
    · next he => simp only [Except.error.injEq] at h; subst h; exact rename_trap he
    · exact take_trap h

theorem receive_trap {f : Frame} {c : CallNode} {v : Option Val} {m : Mem Cell} {e : Stop}
    (h : f.receive c v m = .error e) : e ≠ .wild := by
  unfold Frame.receive at h
  split at h
  · next he => simp only [Except.error.injEq] at h; subst h; exact receive₀_trap he
  · exact take_trap h

/-- What each array taken back keeps, taking them all keeps. The memory does not change. -/
theorem take_keeps {I : Frame → Prop} : ∀ {ts : List ((String × GTy × Nat) × String)} {os : List (Loc × BitVec 64 × BitVec 64)} {f f' : Frame},
    f.take ts os = .ok f' → I f →
    (∀ t ∈ ts, ∀ q ∈ os, ∀ g g', I g → g.mem = f.mem → g.rename t.1.2.2 t.1.1 q.1 q.2.1 = .ok g' →
      I { g' with vars := g'.vars.set .u64 t.2 q.2.2 }) → I f'
  | [], _, f, f', h, hf, _ => by simp only [Frame.take, Except.ok.injEq] at h; subst h; exact hf
  | _ :: _, [], f, f', h, _, _ => absurd h (by simp [Frame.take])
  | ((x, t, k), c) :: ts, (l, n, m) :: os, f, f', h, hf, hs => by
    rw [Frame.take] at h
    split at h
    · exact absurd h (by simp)
    · next g hg =>
      have hm : g.mem = f.mem := by
        unfold Frame.rename at hg
        split at hg
        · simp only [Except.ok.injEq] at hg; subst hg; rfl
        · exact absurd hg (by simp)
      refine take_keeps h (hs _ List.mem_cons_self _ List.mem_cons_self f g hf rfl hg) fun t' ht' q hq g₁ g₂ hi he hr => ?_
      exact hs t' (List.mem_cons_of_mem _ ht') q (List.mem_cons_of_mem _ hq) g₁ g₂ hi (he.trans hm) hr

theorem loop_keeps {I : Frame → Prop} {R : List (String × String)} {c : Frame → Except Stop Bool} {b : Frame → Option Res}
    (hc : ∀ f, I f → Tame (c f)) (hb : ∀ f, I f → ∀ r, b f = some r → r.Keeps I R) (n : Nat)
    (f : Frame) (hf : I f) (r : Res) (h : loop c b n f = some r) : r.Keeps I R := by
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
theorem GS.keeps (o : FOps) (I : Frame → Prop) (R : List (String × String)) (S : CallSem) (n : Nat) (st : GS)
    (hv : ∀ f v, I f → I { f with vars := v })
    (hr : ∀ p ∈ st.reads, ∀ f, I f → ∀ i, f.at p.1 p.2 i ≠ .error .wild)
    (hw : ∀ p ∈ st.writes, ∀ f, I f → ∀ i, f.at p.1 p.2 i ≠ .error .wild ∧
      ∀ l v, f.at p.1 p.2 i = .ok l → I { f with mem := f.mem.set l v })
    (hc : ∀ c ∈ st.calls, ∀ f vs r, I f → evalArgs o f c.args = .ok vs →
      f.mayPass c vs = true → S c.fn vs f.mem = some r →
      r ≠ .error .wild ∧ ∀ v m', r = .ok (v, m') → ∀ f', f.receive c v m' = .ok f' → I f')
    (ha : ∀ b ∈ st.binds, ∀ f n f', I f → f.alloc b.2.2 b.1 n = .ok f' → I f')
    (hl : ∀ k x d, (x, GTy.u8, k) ∈ st.binds → ∀ f f', I f → f.lit k x d = .ok f' → I f')
    (hp : ∀ k t x n d, (x, t, k) ∈ st.binds → ∀ f f', I f → f.put k x n d = .ok f' → I f')
    (hR : ∀ q ∈ st.returns, q ∈ R)
    (hfr : st.frank = true)
    (ho : ∀ f k f', I f → f.open k = .ok f' → I f')
    (hx : ∀ f k f', I f → f.close k = .ok f' → I f')
    (hn : ∀ q ∈ st.named, ∀ f f', I f → f.name q.1.2.2 q.1.1 q.2.1 q.2.2 = .ok f' → I f')
    (f : Frame) (hf : I f) (r : Res) (h : st.eval o S n f = some r) : r.Keeps I R := by
  induction st generalizing f r with
  | skip => simp only [GS.eval, Option.some.injEq] at h; subst h; exact hf
  | ret => simp only [GS.eval, Option.some.injEq] at h; subst h; exact ⟨f, hf, rfl, fun _ _ e => absurd e no_holds⟩
  | hand v xs more =>
    simp only [GS.eval, Option.some.injEq] at h; subst h
    unfold Frame.hand
    split
    · next hq =>
      simp only [List.all_eq_true, Bool.not_eq_true'] at hq
      refine ⟨f, hf, rfl, fun l n e => ?_⟩
      rcases e with e | ⟨k, e⟩
      · exact absurd e (by simp)
      · simp only [Val.handed, List.mem_map, Prod.mk.injEq] at e
        obtain ⟨x, hx, rfl, rfl, _⟩ := e
        exact ⟨x.1, sizeName x.1, hR _ (by simp only [GS.returns, List.mem_map]; exact ⟨x, hx, rfl⟩), hq x hx, 0, by simp, by omega⟩
    · exact fun e => absurd e (by simp)
  | name k t x a an =>
    simp only [GS.eval, Option.some.injEq] at h; subst h
    cases hq : f.name k x a an with
    | error e => exact name_trap hq
    | ok f' => exact hn ((x, t, k), a, an) (by simp [GS.named]) f f' hf hq
  | alloc k t x n =>
    have := n.tame o (f := f) fun p hp => hr p hp f hf
    simp only [GS.eval, Option.some.injEq] at h; subst h
    cases hv : n.eval o f with
    | error x => rw [hv] at this; exact fun he => this (by rw [he])
    | ok v =>
      show (Res.ofExcept (f.alloc k x v)).Keeps I R
      cases hq : f.alloc k x v with
      | error e => exact alloc_trap hq
      | ok f' => exact ha (x, t, k) (by simp [GS.binds]) f v f' hf hq
  | assume a b => exact absurd hfr (by simp [GS.frank])
  | lit k x d =>
    simp only [GS.eval, Option.some.injEq] at h; subst h
    cases hq : f.lit k x d with
    | error e => exact lit_trap hq
    | ok f' => exact hl k x d (by simp [GS.binds]) f f' hf hq
  | join k x a an b bn =>
    simp only [GS.eval, Option.some.injEq] at h; subst h
    cases hq : f.join k x a an b bn with
    | error e => exact join_trap (hr (a, an) (by simp [GS.reads]) f hf) (hr (b, bn) (by simp [GS.reads]) f hf) hq
    | ok f' => obtain ⟨d, hd⟩ := join_lit hq; exact hl k x d (by simp [GS.binds]) f f' hf hd
  | grow k t x n =>
    simp only [GS.eval, Option.some.injEq] at h; subst h
    cases hq : f.grow k x n with
    | error e => exact grow_trap (hr (x, sizeName x) (by simp [GS.reads]) f hf) hq
    | ok f' => obtain ⟨v, d, hd⟩ := grow_put hq; exact hp k t x v d (by simp [GS.binds]) f f' hf hd
  | retp a len off n =>
    simp only [GS.eval, Option.some.injEq] at h; subst h
    unfold Frame.part
    simp only
    split
    · next hq =>
      simp only [Bool.and_eq_true, Bool.not_eq_true', decide_eq_true_eq] at hq
      refine ⟨f, hf, rfl, fun l m e => ?_⟩
      rcases e with e | ⟨k, e⟩
      case inr => exact absurd e (by simp [Val.handed])
      simp only [Option.some.injEq, Val.arr.injEq] at e
      obtain ⟨rfl, rfl⟩ := e
      exact ⟨a, len, hR _ (by simp [GS.returns]), hq.1, _, rfl, hq.2⟩
    · exact fun e => absurd e (by simp)
  | «open» k =>
    simp only [GS.eval, Option.some.injEq] at h; subst h
    cases hq : f.open k with
    | error e => exact open_trap hq
    | ok f' => exact ho f k f' hf hq
  | close k =>
    simp only [GS.eval, Option.some.injEq] at h; subst h
    cases hq : f.close k with
    | error e => exact close_trap hq
    | ok f' => exact hx f k f' hf hq
  | set t x e =>
    have := e.tame o (f := f) fun p hp => hr p hp f hf
    simp only [GS.eval, Option.some.injEq] at h; subst h
    cases hv' : e.eval o f with
    | error x => rw [hv'] at this; exact fun he => this (by rw [he])
    | ok v => exact hv f _ hf
  | retv t e =>
    have := e.tame o (f := f) fun p hp => hr p hp f hf
    simp only [GS.eval, Option.some.injEq] at h; subst h
    cases hv : e.eval o f with
    | error x => rw [hv] at this; exact fun he => this (by rw [he])
    | ok v => exact ⟨f, hf, rfl, fun _ _ e => absurd e val_holds⟩
  | store t arr len i e =>
    have h1 := i.tame o (f := f) fun p hp => hr p (by simp [GS.reads, hp]) f hf
    have h2 := e.tame o (f := f) fun p hp => hr p (by simp [GS.reads, hp]) f hf
    simp only [GS.eval, Option.some.injEq] at h; subst h
    cases hi : i.eval o f with
    | error x => rw [hi] at h1; exact fun he => h1 (by rw [he])
    | ok a =>
      cases hv : e.eval o f with
      | error x => rw [hv] at h2; exact fun he => h2 (by rw [he])
      | ok v =>
        have h3 := hw (arr, len) (by simp [GS.writes]) f hf a
        cases ha' : f.at arr len a with
        | error x =>
          simp only [bind, Except.bind, ha', Res.ofExcept]
          exact fun he => h3.1 (by simp only; rw [ha', he])
        | ok l =>
          simp only [bind, Except.bind, ha', Res.ofExcept]
          exact h3.2 l _ ha'
  | seq a b iha ihb =>
    simp only [GS.eval] at h
    cases ha' : a.eval o S n f with
    | none => rw [ha'] at h; exact absurd h (by simp)
    | some r' =>
      rw [ha'] at h
      have := iha (fun p hp => hr p (by simp [GS.reads, hp])) (fun p hp => hw p (by simp [GS.writes, hp]))
        (fun c h => hc c (by simp [GS.calls, h])) (fun b h => ha b (by simp [GS.binds, h])) (fun k x d h => hl k x d (by simp [GS.binds, h])) (fun k t x n d h => hp k t x n d (by simp [GS.binds, h])) (fun q h => hR q (by simp [GS.returns, h])) (by simp only [GS.frank, Bool.and_eq_true] at hfr; first | exact hfr.1 | exact hfr.2) (fun q h => hn q (by simp [GS.named, h])) f hf r' ha'
      cases r' with
      | norm f' =>
        exact ihb (fun p hp => hr p (by simp [GS.reads, hp])) (fun p hp => hw p (by simp [GS.writes, hp]))
          (fun c h => hc c (by simp [GS.calls, h])) (fun b h => ha b (by simp [GS.binds, h])) (fun k x d h => hl k x d (by simp [GS.binds, h])) (fun k t x n d h => hp k t x n d (by simp [GS.binds, h])) (fun q h => hR q (by simp [GS.returns, h])) (by simp only [GS.frank, Bool.and_eq_true] at hfr; first | exact hfr.1 | exact hfr.2) (fun q h => hn q (by simp [GS.named, h])) f' this r h
      | stop r' => simp only [Option.some.injEq] at h; subst h; exact this
  | ite c a b iha ihb =>
    have hq := c.tame o (f := f) fun p hp => hr p (by simp [GS.reads, hp]) f hf
    simp only [GS.eval] at h
    cases hv : c.eval o f with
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
          (fun c h => hc c (by simp [GS.calls, h])) (fun b h => ha b (by simp [GS.binds, h])) (fun k x d h => hl k x d (by simp [GS.binds, h])) (fun k t x n d h => hp k t x n d (by simp [GS.binds, h])) (fun q h => hR q (by simp [GS.returns, h])) (by simp only [GS.frank, Bool.and_eq_true] at hfr; first | exact hfr.1 | exact hfr.2) (fun q h => hn q (by simp [GS.named, h])) f hf r h
      | false =>
        exact ihb (fun p hp => hr p (by simp [GS.reads, hp]))
          (fun p hp => hw p (by simp [GS.writes, hp]))
          (fun c h => hc c (by simp [GS.calls, h])) (fun b h => ha b (by simp [GS.binds, h])) (fun k x d h => hl k x d (by simp [GS.binds, h])) (fun k t x n d h => hp k t x n d (by simp [GS.binds, h])) (fun q h => hR q (by simp [GS.returns, h])) (by simp only [GS.frank, Bool.and_eq_true] at hfr; first | exact hfr.1 | exact hfr.2) (fun q h => hn q (by simp [GS.named, h])) f hf r h
  | «while» c b ih =>
    exact loop_keeps (fun f hf => c.tame o fun p hp => hr p (by simp [GS.reads, hp]) f hf)
      (fun f hf r hb => ih (fun p hp => hr p (by simp [GS.reads, hp]))
        (fun p hp => hw p (by simpa [GS.writes] using hp))
        (fun c h => hc c (by simpa [GS.calls] using h)) (fun b h => ha b (by simpa [GS.binds] using h)) (fun k x d h => hl k x d (by simpa [GS.binds] using h)) (fun k t x n d h => hp k t x n d (by simpa [GS.binds] using h)) (fun q h => hR q (by simpa [GS.returns] using h)) hfr (fun q h => hn q (by simpa [GS.named] using h)) f hf r hb) n f hf r h
  | call c =>
    have hargs := evalArgs_tame o c.args (f := f) fun p hp => hr p hp f hf
    simp only [GS.eval] at h
    cases hv : evalArgs o f c.args with
    | error x =>
      rw [hv] at h hargs
      simp only [Option.some.injEq] at h; subst h
      exact fun he => hargs (by rw [he])
    | ok vs =>
      rw [hv] at h
      simp only at h
      split at h
      · next hl' =>
        have hcall := hc c (by simp [GS.calls]) f vs
        split at h
        · exact absurd h (by simp)
        · next x he =>
          simp only [Option.some.injEq] at h; subst h
          exact fun hx => (hcall _ hf hv hl' he).1 (by rw [hx])
        · next v m he =>
          simp only [Option.some.injEq] at h; subst h
          cases hq : f.receive c v m with
          | error e => exact receive_trap hq
          | ok f' => exact (hcall _ hf hv hl' he).2 v m rfl f' hq
      · simp only [Option.some.injEq] at h; subst h; exact fun he => absurd he (by simp)

/-! ### Whole programs -/

/-- The caller's side of a call to `d`. -/
def Def.Fits (d : Def) (vs : List ArgV) (m : Mem Cell) : Prop :=
  (bindEnv d.names vs).Fits d.bounds m

/-- Nothing in the program allocates from a pool. -/
def Prog.Poolless (p : Prog) : Prop := ∀ f fn, p.lookup f = some (.fn fn) → fn.body.binds = []

/-- What a call may do: anything but go wild. Every block that was live stays so,
    with its length. Its buffers are gone, so what may be new is only what it left in
    the caller's pool: nothing, if nobody allocates from one. And live blocks its
    `writes(…)` do not point into are as they were. -/
def Behaves (poolless : Prop) (d : Def) (vs : List ArgV) (m : Mem Cell) (r : Outcome) : Prop :=
  -- a returned array is live, and new or part of one that was passed; one that is handed back, of one
  -- that was passed to be grown
  (∀ v l n m', r = .ok (v, m') → Val.Holds v l n → (∃ s, m'.size l.1 = some s ∧ 0 ≤ l.2 ∧ l.2 + n.toNat ≤ s ∧ n.toNat < 2 ^ 62) ∧
    (m.next ≤ l.1 ∨ ∃ x k, (x, k) ∈ d.bounds ∧ d.yields x = true ∧ ((bindEnv d.names vs).ptr x).1 = l.1)) ∧
  r ≠ .error .wild ∧ ∀ v m', r = .ok (v, m') → (∀ c, c < m.next → m'.size c = m.size c) ∧ m'.Ok ∧
    (poolless → m'.size = m.size) ∧ m.next ≤ m'.next ∧
    ∀ rs ws, d.effect = some (rs, ws) → ∀ l : Loc, m.size l.1 ≠ none →
      (∀ a ∈ ws, l.1 ≠ ((bindEnv d.names vs).ptr a).1) → m'.get l = m.get l

theorem argOf_ptr {o : FOps} {f : Frame} {as : List GArg} {vs : List ArgV}
    (h : evalArgs o f as = .ok vs) {names : List String} {x a : String} {e : GE .u64}
    (hx : argOf names as x = some (.ptr a e)) :
    ∃ k, argOf names vs x = some (.ptr ((f.env.ptr a).1, (f.env.ptr a).2 + k.toNat) k) := by
  induction as generalizing names vs with
  | nil => simp [argOf] at hx
  | cons b as ih =>
    cases names with
    | nil => simp [argOf] at hx
    | cons n names =>
      cases b with
      | ptr y e' =>
        simp only [evalArgs] at h
        cases hw : e'.eval o f with
        | error e => rw [hw] at h; exact absurd h (by simp [bind, Except.bind])
        | ok w =>
          cases hv : evalArgs o f as with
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
        cases hw : e'.eval o f with
        | error e => rw [hw] at h; exact absurd h (by simp [bind, Except.bind])
        | ok w =>
          cases hv : evalArgs o f as with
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
theorem passed_ptr {o : FOps} {f : Frame} {c : CallNode} {vs : List ArgV}
    (h : evalArgs o f c.args = .ok vs) {x a : String} (hx : c.passed x = some a) :
    ∃ k, argOf c.names vs x = some (.ptr ((f.env.ptr a).1, (f.env.ptr a).2 + k.toNat) k) ∧
      (bindEnv c.names vs).ptr x = ((f.env.ptr a).1, (f.env.ptr a).2 + k.toNat) := by
  unfold CallNode.passed at hx
  split at hx
  · next b e hb =>
    simp only [Option.some.injEq] at hx; subst hx
    obtain ⟨k, hk⟩ := argOf_ptr h hb
    exact ⟨k, hk, by simp only [bindEnv, hk]⟩
  · exact absurd hx (by simp)

theorem passed_here {f : Frame} {c : CallNode} {vs : List ArgV} (h : f.mayPass c vs = true) {x a : String}
    (hx : c.passed x = some a) : f.gone a = false := by
  unfold CallNode.passed at hx
  split at hx
  · next b e hb =>
    simp only [Option.some.injEq] at hx; subst hx
    simp only [Frame.mayPass, Bool.and_eq_true, List.all_eq_true] at h
    have := h.1 _ (List.of_mem_zip (mem_of_lookup hb)).2
    simpa [GArg.gone] using this
  · exact absurd hx (by simp)

theorem passed_arg {c : CallNode} {x a : String} (hx : c.passed x = some a) : ∃ e, GArg.ptr a e ∈ c.args := by
  unfold CallNode.passed at hx
  split at hx
  · next b e hb =>
    simp only [Option.some.injEq] at hx; subst hx
    exact ⟨e, (List.of_mem_zip (mem_of_lookup hb)).2⟩
  · exact absurd hx (by simp)

/-- What is passed to be grown is among the places. -/
theorem passed_place {c : CallNode} {x a : String} (hx : c.passed x = some a) (hp : isPlace x = true) : ∃ e, GArg.ptr a e ∈ c.places := by
  unfold CallNode.passed at hx
  split at hx
  · next b e hb =>
    simp only [Option.some.injEq] at hx; subst hx
    exact ⟨e, List.mem_filterMap.mpr ⟨(x, .ptr b e), mem_of_lookup hb, by simp [hp]⟩⟩
  · exact absurd hx (by simp)

/-- An allowed call hands its callee buffers as long as the callee expects. -/
theorem callOk_fits {p : Prog} {fn : Fn} {c : CallNode} (hc : callOk p fn c = true) {d : Def}
    (hd : p.lookup c.fn = some d) {o : FOps} {f : Frame} {vs : List ArgV}
    (hf : ∀ x n, (x, n) ∈ fn.arrays → f.gone x = false → f.Has x n) (hv : evalArgs o f c.args = .ok vs)
    (hl : f.mayPass c vs = true) : d.Fits vs f.mem := by
  unfold callOk at hc
  rw [hd] at hc
  simp only [Bool.and_eq_true, beq_iff_eq, List.all_eq_true] at hc
  have hnames := hc.1.1.1.1.1.1.1.1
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
      obtain ⟨s, h1, h2, h3, h4⟩ := hf a len (mem_of_lookup hlen) (passed_here hl ha)
      simp only [Frame.mayPass, Bool.and_eq_true, lengthsOk, List.all_eq_true] at hl
      have hchk := hl.2 (x, n, len) (List.contains_iff_mem.mp this)
      obtain ⟨k, hk, hp⟩ := passed_ptr hv ha
      simp only [hk, decide_eq_true_eq] at hchk
      rw [← hnames, hp]
      exact ⟨s, h1, by simp only; omega, by simp only; omega, by omega⟩

theorem ok_same {m m' : Mem Cell} (h : m.Ok) (hs : m'.size = m.size) (hn : m'.next = m.next) : m'.Ok := by
  intro b n hb; rw [hs] at hb; rw [hn]; exact h b n hb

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
    m.Ok → ∀ q, Behaves q (.kernel k) vs m r := by
  intro hok q
  simp only [Def.callable, Bool.and_eq_true, List.all_eq_true] at hk
  simp only [Prog.call, Prog.enter, hd] at h
  rw [runSafe_eq k.1.bounds true k.1.body hk.1 o.cells _ m (by
    intro x n hx
    obtain ⟨s, h1, h2, h3, _⟩ := hf x n (mem_of_lookup hx)
    exact ⟨s, h1, h2, h3⟩)] at h
  simp only [Option.some.injEq] at h; subst h
  refine ⟨fun v l n m' e hh => ?_, by simp, fun v m' he => ?_⟩
  · simp only [Except.ok.injEq, Prod.mk.injEq] at e; exact absurd (e.1 ▸ hh) no_holds
  simp only [Except.ok.injEq, Prod.mk.injEq] at he
  obtain ⟨_, rfl⟩ := he
  refine ⟨fun _ _ => congrFun (kernel_size _ _ _ _) _, ok_same hok (kernel_size _ _ _ _) (kernel_next _ _ _ _), fun _ => kernel_size _ _ _ _, Nat.le_of_eq (kernel_next _ _ _ _).symm, fun rs ws hw l _ hl => ?_⟩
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
    · simp only [GEnv.add, GEnv.bind, if_neg hq.1, Mem.alloc]
      rw [if_neg (by omega)]; exact h1
    · simp only [GEnv.add, GEnv.bind, if_neg hq.1, if_neg (show k ≠ sizeName b.name from hq.2)]; exact ⟨h2, h3, h4⟩
  · simp only [List.mem_singleton, Prod.mk.injEq] at hx
    obtain ⟨rfl, rfl⟩ := hx
    refine ⟨n.toNat, by simp [GEnv.add, GEnv.bind, Mem.alloc], ?_⟩
    simp only [GEnv.add, GEnv.bind, Buf.size, if_true]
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
    have ht := b.len.tame o (f := { vars, mem := m, env }) (by rw [hl]; simp)
    simp only [allocBufs]
    cases hv : b.len.eval o { vars, mem := m, env } with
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
            simp only [GEnv.add, GEnv.bind, if_neg (Ne.symm hx.1)]
          · intro x hx
            by_cases hb : (bs.any (·.name == x)) = true
            · have := h7 x hb; omega
            · have hx' : b.name = x := by
                simp only [List.any_cons, Bool.or_eq_true, beq_iff_eq] at hx
                exact hx.resolve_right hb
              rw [h6 x (by simpa using hb)]
              simp only [GEnv.add, GEnv.bind, hx', if_true]
              exact Nat.le_refl _
      · rw [if_neg hn]; simp

theorem puts_keeps (ps : List (Loc × BitVec 8)) : ∀ m : Mem Cell, (m.puts ps).size = m.size ∧ (m.puts ps).next = m.next := by
  induction ps with
  | nil => intro m; exact ⟨rfl, rfl⟩
  | cons p ps ih => intro m; simp only [Mem.puts]; exact ⟨(ih _).1, (ih _).2⟩

/-- It writes to the places it is given, and nowhere else. -/
theorem puts_get (ps : List (Loc × BitVec 8)) : ∀ (m : Mem Cell) (l : Loc), (∀ p ∈ ps, p.1 ≠ l) → (m.puts ps).get l = m.get l := by
  induction ps with
  | nil => intro m l _; rfl
  | cons p ps ih =>
    intro m l h
    simp only [Mem.puts]
    rw [ih _ l fun q hq => h q (List.mem_cons_of_mem _ hq)]
    simp only [Mem.set, if_neg (Ne.symm (h p List.mem_cons_self))]

/-- Whatever the system answers: no block comes or goes, only `into` is written to, one thing
    more has been asked, and no array comes back. -/
theorem ask_keeps {o : FOps} {op : Sys} {env : GEnv} {vars : Store String} {m m' : Mem Cell} {v : Option Val}
    (h : op.ask o env vars m = some (v, m')) :
    m'.size = m.size ∧ m'.next = m.next ∧ (∀ l, (op.fills = true → l ∉ env.places "into" "count") → m'.get l = m.get l) ∧
      (∃ e, e.op = op ∧ m'.out = e :: m.out) ∧ ∀ l n, ¬Val.Holds v l n := by
  simp only [Sys.ask] at h
  split at h
  · simp only [Option.some.injEq, Prod.mk.injEq] at h
    obtain ⟨rfl, rfl⟩ := h
    refine ⟨(puts_keeps _ _).1, (puts_keeps _ _).2, fun l hl => ?_, ⟨_, rfl, rfl⟩, fun l n => ?_⟩
    · refine puts_get _ _ _ fun p hp e => ?_
      have hr := (List.of_mem_zip hp).1
      unfold Sys.room at hr
      split at hr
      · next hf => exact hl hf (e ▸ hr)
      · exact absurd hr (by simp)
    · cases op.ret with
      | none => exact no_holds
      | some t => exact val_holds
  · exact absurd h (by simp)

theorem places_valid {env : GEnv} {m : Mem Cell} {x n : String} {ls : Lengths} (h : env.Fits ls m) (hx : (x, n) ∈ ls) :
    (env.places x n).all m.valid = true := by
  obtain ⟨s, h1, h2⟩ := h x n hx
  simp only [GEnv.places, List.all_eq_true, List.mem_map, List.mem_range]
  rintro l ⟨k, hk, rfl⟩
  simp only [Mem.valid, h1, Bool.and_eq_true, decide_eq_true_eq]
  omega

/-- Given what its bounds promise, asking touches no other memory. -/
theorem ask_some {o : FOps} {op : Sys} {vs : List ArgV} {m : Mem Cell} (hf : (Def.sys op).Fits vs m) :
    op.ask o (bindEnv (Def.sys op).names vs) (bindVars (Def.sys op).names vs) m ≠ none := by
  simp only [Sys.ask]
  rw [if_pos]
  · simp
  · simp only [Bool.and_eq_true]
    constructor
    · unfold Sys.given
      split
      · next h => exact places_valid hf (by simp [Def.bounds, h])
      · rfl
    · unfold Sys.room
      split
      · next h => exact places_valid hf (by simp [Def.bounds, h])
      · rfl

/-- How a call stands at any point: its own arrays are where they were, everything it
    bound from a pool that is still open is live, and no pool of its own reaches
    into what was there before. -/
structure Stands (p : Prog) (fn : Fn) (Src : Nat → Prop) (env : GEnv) (m₁ : Mem Cell) (keepSet : Loc → Prop) (get₀ : Loc → Cell) (f : Frame) : Prop where
  size : ∀ c, c < m₁.next → f.mem.size c = m₁.size c
  ok : f.mem.Ok
  next : m₁.next ≤ f.mem.next
  same : p.Poolless → f.mem.size = m₁.size
  kept : ∀ l, keepSet l → f.mem.get l = get₀ l
  ptr : ∀ x, (∀ b ∈ fn.body.binds, b.1 ≠ x) → f.env.ptr x = env.ptr x
  len : ∀ n, (∀ b ∈ fn.body.binds, sizeName b.1 ≠ n) → f.env.size n = env.size n
  bound : ∀ b ∈ fn.body.binds, f.gone b.1 = false → f.Has b.1 (sizeName b.1) ∧ f.level b.1 = b.2.2 ∧
    ∀ a as, a :: as <:+ f.marks → b.2.2 ≤ as.length → (f.env.ptr b.1).1 < a
  marks : ∀ a ∈ f.marks, m₁.next ≤ a
  tie : ∀ b ∈ fn.body.binds, f.gone b.1 = false → fn.tied.contains b.1 = false → Src (f.env.ptr b.1).1

theorem Stands.mem_same {p : Prog} {fn : Fn} {Src : Nat → Prop} {env : GEnv} {m₁ : Mem Cell} {K : Loc → Prop} {g : Loc → Cell}
    {f : Frame} (h : Stands p fn Src env m₁ K g f) {m : Mem Cell} (hs : ∀ c, c < f.mem.next → m.size c = f.mem.size c)
    (ho : m.Ok) (hn : f.mem.next ≤ m.next) (hq : p.Poolless → m.size = f.mem.size)
    (hk : ∀ l, K l → m.get l = f.mem.get l) : Stands p fn Src env m₁ K g { f with mem := m } where
  size c hc := (hs c (Nat.lt_of_lt_of_le hc h.next)).trans (h.size c hc)
  ok := ho
  next := Nat.le_trans h.next hn
  same q := (hq q).trans (h.same q)
  kept l hl := (hk l hl).trans (h.kept l hl)
  ptr := h.ptr
  len := h.len
  bound b hb hg := by
    obtain ⟨⟨s, h1, h2⟩, h3⟩ := h.bound b hb hg
    exact ⟨⟨s, by simp only; rw [hs _ (h.ok _ _ h1)]; exact h1, h2⟩, h3⟩
  marks := h.marks
  tie := h.tie

/-- What `bindsOk` says of two arrays bound along the way. -/
theorem binds_apart {fn : Fn} (h : fn.bindsOk = true) {b c : String × GTy × Nat} (hb : b ∈ fn.body.binds)
    (hc : c ∈ fn.body.binds) : (b.1 = c.1 → b.2.2 = c.2.2) ∧ (b.1 ≠ c.1 → sizeName b.1 ≠ sizeName c.1) := by
  simp only [Fn.bindsOk, List.all_eq_true, Bool.and_eq_true, Bool.or_eq_true, bne_iff_ne, beq_iff_eq] at h
  have := (h b hb).2 c hc
  exact ⟨fun e => (this.1.resolve_left (fun n => n e)).2, fun e => this.2.resolve_left e⟩

/-- Bind an array: one that is live, and nothing that is tied unless it says so. -/
theorem Stands.rebind {p : Prog} {fn : Fn} {Src : Nat → Prop} {env : GEnv} {m₁ : Mem Cell} {K : Loc → Prop} {g : Loc → Cell}
    {f : Frame} (h : Stands p fn Src env m₁ K g f) (hb : fn.bindsOk = true) {b : String × GTy × Nat}
    (hm : b ∈ fn.body.binds) (hk : f.marks.length = b.2.2) {l : Loc} {n : BitVec 64}
    (hl : ∃ s, f.mem.size l.1 = some s ∧ 0 ≤ l.2 ∧ l.2 + n.toNat ≤ s ∧ n.toNat < 2 ^ 62)
    (hs : fn.tied.contains b.1 = false → Src l.1) :
    Stands p fn Src env m₁ K g { f with
      env := f.env.bind b.1 l n
      gone := fun y => if y = b.1 then false else f.gone y
      level := fun y => if y = b.1 then b.2.2 else f.level y } := by
  refine ⟨h.size, h.ok, h.next, h.same, h.kept, fun x hx => ?_, fun k hk => ?_, fun c hc hg => ?_, h.marks,
    fun c hc hg ht => ?_⟩
  · simp only [GEnv.bind]; rw [if_neg (fun e => hx b hm e.symm)]; exact h.ptr x hx
  · simp only [GEnv.bind]; rw [if_neg (fun e => hk b hm e.symm)]; exact h.len k hk
  · have ap := binds_apart hb hm hc
    by_cases ex : c.1 = b.1
    · obtain ⟨s, h1, h2⟩ := hl
      refine ⟨⟨s, ?_, ?_⟩, ?_, fun a as hs hle => ?_⟩
      · simp only [GEnv.bind, ex, if_true]; exact h1
      · simp only [GEnv.bind, ex, if_true]; exact h2
      · simp only [ex, if_true]; exact ap.1 ex.symm
      · have := hs.length_le
        have e2 := ap.1 ex.symm
        simp only [List.length_cons] at this
        omega
    · simp only [if_neg ex] at hg
      obtain ⟨⟨s, h1, h2⟩, h3, h4⟩ := h.bound c hc hg
      have en := ap.2 (fun e => ex e.symm)
      refine ⟨⟨s, ?_, ?_⟩, ?_, ?_⟩
      · simp only [GEnv.bind, if_neg ex]; exact h1
      · simp only [GEnv.bind, if_neg ex, if_neg (Ne.symm en)]; exact h2
      · simp only [if_neg ex]; exact h3
      · simp only [GEnv.bind, if_neg ex]; exact h4
  · by_cases ex : c.1 = b.1
    · simp only [GEnv.bind, ex, if_true]; exact hs (ex ▸ ht)
    · simp only [if_neg ex] at hg
      simp only [GEnv.bind, if_neg ex]; exact h.tie c hc hg ht

theorem Stands.alloc {p : Prog} {fn : Fn} {Src : Nat → Prop} {env : GEnv} {m₁ : Mem Cell} {K : Loc → Prop} {g : Loc → Cell}
    (hK : ∀ l, K l → l.1 < m₁.next) (hf : p.Poolless → fn.body.binds = []) (hS : ∀ c, m₁.next ≤ c → Src c)
    {f f' : Frame} (h : Stands p fn Src env m₁ K g f) (hb : fn.bindsOk = true) {b : String × GTy × Nat}
    (hm : b ∈ fn.body.binds) {n : BitVec 64} (e : f.alloc b.2.2 b.1 n = .ok f') : Stands p fn Src env m₁ K g f' := by
  unfold Frame.alloc at e
  split at e
  case isFalse => exact absurd e (by simp)
  next hc =>
  simp only [Except.ok.injEq] at e; subst e
  have hn := h.next
  have h' := h.mem_same (m := (f.mem.alloc n.toNat 0).1)
    (fun c hc => by simp only [Mem.alloc]; rw [if_neg (by omega)]) (h.ok.alloc _ _) (Nat.le_succ _)
    (fun q => by rw [hf q] at hm; exact absurd hm (by simp))
    (fun l hl => by have := hK l hl; simp only [Mem.alloc]; rw [if_neg (by omega)])
  exact h'.rebind hb hm hc.1 (l := (f.mem.next, 0)) (n := n)
    ⟨n.toNat, by simp [Mem.alloc], by simp, by simp, hc.2⟩ (fun _ => hS _ hn)

theorem Stands.lit {p : Prog} {fn : Fn} {Src : Nat → Prop} {env : GEnv} {m₁ : Mem Cell} {K : Loc → Prop} {g : Loc → Cell}
    (hK : ∀ l, K l → l.1 < m₁.next) (hf : p.Poolless → fn.body.binds = []) (hS : ∀ c, m₁.next ≤ c → Src c)
    {f f' : Frame} (h : Stands p fn Src env m₁ K g f) (hb : fn.bindsOk = true) {k : Nat} {x : String}
    (hm : (x, GTy.u8, k) ∈ fn.body.binds) {d : List (BitVec 8)} (e : f.lit k x d = .ok f') : Stands p fn Src env m₁ K g f' := by
  unfold Frame.lit at e
  cases ha : f.alloc k x (BitVec.ofNat 64 d.length) with
  | error x => rw [ha] at e; exact absurd e (by simp [Except.map])
  | ok q =>
    rw [ha] at e
    simp only [Except.map, Except.ok.injEq] at e; subst e
    have h' := h.alloc hK hf hS hb hm ha
    refine h'.mem_same (fun _ _ => rfl) (ok_same h'.ok rfl rfl) (Nat.le_refl _) (fun _ => rfl) fun l hl => ?_
    have := hK l hl; have := h.next
    simp only [Mem.fill]
    rw [if_neg (by rintro ⟨e, _⟩; omega)]

theorem Stands.put {p : Prog} {fn : Fn} {Src : Nat → Prop} {env : GEnv} {m₁ : Mem Cell} {K : Loc → Prop} {g : Loc → Cell}
    (hK : ∀ l, K l → l.1 < m₁.next) (hf : p.Poolless → fn.body.binds = []) (hS : ∀ c, m₁.next ≤ c → Src c)
    {f f' : Frame} (h : Stands p fn Src env m₁ K g f) (hb : fn.bindsOk = true) {k : Nat} {t : GTy} {x : String}
    (hm : (x, t, k) ∈ fn.body.binds) {n : BitVec 64} {d : List Cell} (e : f.put k x n d = .ok f') : Stands p fn Src env m₁ K g f' := by
  unfold Frame.put at e
  cases ha : f.alloc k x n with
  | error x => rw [ha] at e; exact absurd e (by simp [Except.map])
  | ok q =>
    rw [ha] at e
    simp only [Except.map, Except.ok.injEq] at e; subst e
    have h' := h.alloc hK hf hS hb hm ha
    refine h'.mem_same (fun _ _ => rfl) (ok_same h'.ok rfl rfl) (Nat.le_refl _) (fun _ => rfl) fun l hl => ?_
    have := hK l hl; have := h.next
    simp only [Mem.fill]
    rw [if_neg (by rintro ⟨e, _⟩; omega)]

theorem Stands.open {p : Prog} {fn : Fn} {Src : Nat → Prop} {env : GEnv} {m₁ : Mem Cell} {K : Loc → Prop} {g : Loc → Cell}
    {f f' : Frame} (h : Stands p fn Src env m₁ K g f) {k : Nat} (e : f.open k = .ok f') : Stands p fn Src env m₁ K g f' := by
  unfold Frame.open at e
  split at e
  case isFalse => exact absurd e (by simp)
  simp only [Except.ok.injEq] at e; subst e
  refine ⟨h.size, h.ok, h.next, h.same, h.kept, h.ptr, h.len, fun b hb hg => ?_, fun a ha => ?_, h.tie⟩
  · obtain ⟨⟨s, h1, h2⟩, h3, h4⟩ := h.bound b hb hg
    refine ⟨⟨s, h1, h2⟩, h3, fun a as hs hl => ?_⟩
    rcases List.suffix_cons_iff.mp hs with e | hs
    · simp only [List.cons.injEq] at e
      rw [e.1]; exact h.ok _ _ h1
    · exact h4 a as hs hl
  · rcases List.mem_cons.mp ha with rfl | ha
    · exact h.next
    · exact h.marks a ha

theorem release_ok {m : Mem Cell} (h : m.Ok) (a b : Nat) : (m.release a b).Ok := by
  intro c n hc
  simp only [Mem.release] at hc
  split at hc
  · exact absurd hc (by simp)
  · exact h c n hc

theorem Stands.close {p : Prog} {fn : Fn} {Src : Nat → Prop} {env : GEnv} {m₁ : Mem Cell} {K : Loc → Prop} {g : Loc → Cell}
    (h₁ : m₁.Ok) {f f' : Frame} (h : Stands p fn Src env m₁ K g f) {k : Nat} (e : f.close k = .ok f') :
    Stands p fn Src env m₁ K g f' := by
  unfold Frame.close at e
  split at e
  · exact absurd e (by simp)
  next a as hm =>
  split at e
  case isFalse => exact absurd e (by simp)
  next hk =>
  simp only [Except.ok.injEq] at e; subst e
  have hin : a ∈ f.marks := by rw [hm]; simp
  have ha := h.marks a hin
  refine ⟨fun c hc => ?_, release_ok h.ok _ _, h.next, fun q => ?_, h.kept, h.ptr, h.len, fun b hb hg => ?_, fun c hc => ?_,
    fun b hb hg => h.tie b hb (by simp only [Bool.or_eq_false_iff] at hg; exact hg.1)⟩
  · simp only [Mem.release]; rw [if_neg (by omega)]; exact h.size c hc
  · funext c
    simp only [Mem.release]
    split
    · next hc =>
      cases hs : m₁.size c with
      | none => rfl
      | some n => have := h₁ c n hs; omega
    · exact congrFun (h.same q) c
  · simp only [Bool.or_eq_false_iff, decide_eq_false_iff_not] at hg
    obtain ⟨⟨s, h1, h2⟩, h3, h4⟩ := h.bound b hb hg.1
    have hlt := h4 a as (by rw [hm]; exact List.suffix_refl _) (by omega)
    refine ⟨⟨s, ?_, h2⟩, h3, fun c cs hs => h4 c cs (by rw [hm]; exact hs.trans (List.suffix_cons _ _))⟩
    simp only [Mem.release]; rw [if_neg (by omega)]; exact h1
  · exact h.marks c (by rw [hm]; exact List.mem_cons_of_mem _ hc)

theorem calls_bind {st : GS} {c : CallNode} (h : c ∈ st.calls) {b : String × GTy × Nat}
    (hb : b ∈ c.bind.toList ++ c.takes.map (·.1)) : b ∈ st.binds := by
  induction st with
  | seq a b iha ihb | ite _ a b iha ihb =>
    simp only [GS.calls, GS.binds, List.mem_append] at h ⊢; exact h.imp iha ihb
  | «while» c b ih => exact ih h
  | call c' =>
    simp only [GS.calls, List.mem_singleton] at h; subst h; exact hb
  | _ => simp [GS.calls] at h

theorem named_binds {st : GS} {q : (String × GTy × Nat) × String × String} (h : q ∈ st.named) :
    q.1 ∈ st.binds ∧ q.2 ∈ st.reads := by
  induction st with
  | seq a b iha ihb =>
    simp only [GS.named, GS.binds, GS.reads, List.mem_append] at h ⊢
    exact h.elim (fun h => ⟨.inl (iha h).1, .inl (iha h).2⟩) fun h => ⟨.inr (ihb h).1, .inr (ihb h).2⟩
  | ite c a b iha ihb =>
    simp only [GS.named, GS.binds, GS.reads, List.mem_append] at h ⊢
    exact h.elim (fun h => ⟨.inl (iha h).1, .inl (.inr (iha h).2)⟩) fun h => ⟨.inr (ihb h).1, .inr (ihb h).2⟩
  | «while» c b ih => simp only [GS.reads, List.mem_append]; exact ⟨(ih h).1, .inr (ih h).2⟩
  | name => simp only [GS.named, List.mem_singleton] at h; subst h; simp [GS.binds, GS.reads]
  | _ => simp [GS.named] at h

theorem returns_reads {st : GS} {q : String × String} (h : q ∈ st.returns) : q ∈ st.reads := by
  induction st with
  | seq a b iha ihb | ite _ a b iha ihb =>
    simp only [GS.returns, GS.reads, List.mem_append] at h ⊢
    rcases h with h | h
    · simp [iha h]
    · simp [ihb h]
  | «while» c b ih => simp only [GS.reads, List.mem_append]; exact .inr (ih h)
  | retp | hand => exact h
  | _ => simp [GS.returns] at h

theorem call_behaves (p : VerifiedProg) (o : FOps) (n : Nat) : ∀ (f : String) (d : Def) (vs : List ArgV)
    (m : Mem Cell) (r : Outcome), p.1.lookup f = some d → d.callable = true → d.Fits vs m → m.Ok →
    p.1.call o n f vs m = some r → Behaves p.1.Poolless d vs m r := by
  induction n with
  | zero => intro f d vs m r _ _ _ _ h; exact absurd h (by simp [Prog.call])
  | succ n ih =>
    intro f d vs m r hd hcl hf hok h
    cases d with
    | kernel k => exact kernel_behaves o k hcl vs m hf n p.1 f hd r h hok _
    | sys op =>
      simp only [Prog.call, Prog.enter, hd] at h
      cases hp : op.ask o (bindEnv (Def.sys op).names vs) (bindVars (Def.sys op).names vs) m with
      | none => exact absurd hp (ask_some hf)
      | some q =>
        obtain ⟨v', m₂⟩ := q
        rw [hp] at h
        simp only [Option.some.injEq] at h; subst h
        obtain ⟨h1, h2, _, _, h5⟩ := ask_keeps hp
        refine ⟨fun v l n m' e hh => ?_, by simp, fun v m'' he => ?_⟩
        · simp only [Except.ok.injEq, Prod.mk.injEq] at e
          exact absurd (e.1 ▸ hh) (h5 l n)
        · simp only [Except.ok.injEq, Prod.mk.injEq] at he
          obtain ⟨_, rfl⟩ := he
          exact ⟨fun _ _ => congrFun h1 _, ok_same hok h1 h2, fun _ => h1, by rw [h2]; exact Nat.le_refl _,
            fun rs ws he => absurd he (by simp [Def.effect])⟩
    | fn fn =>
      have hv : fn.verify p.1 = true := by
        have := p.2
        simp only [Prog.verify, List.all_eq_true] at this
        have := this _ (mem_of_lookup hd)
        simp only [Bool.and_eq_true] at this
        exact this.2
      simp only [Fn.verify, Bool.and_eq_true, List.all_eq_true, beq_iff_eq] at hv
      obtain ⟨⟨⟨⟨⟨⟨⟨hrd, hwr⟩, heff⟩, hcalls⟩, hfresh⟩, hbinds⟩, hrets⟩, hfrank⟩ := hv
      simp only [Fn.returnsOk, Fn.returnsOkFor, Bool.and_eq_true, List.all_eq_true, Bool.not_eq_true'] at hrets
      obtain ⟨⟨⟨⟨⟨hties, hloose⟩, hflow⟩, hflow'⟩, hnamed⟩, hrets⟩ := hrets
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
        exact ⟨fun _ _ _ _ he => absurd he (by simp), fun he => hspec (by simpa using he), fun v m' he => absurd he (by simp)⟩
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
      have hpool : p.1.Poolless → fn.body.binds = [] := fun q => q f fn hd
      -- a function with an `@effect` binds nothing along the way
      have still : ∀ e, fn.effect = some e → ∀ b, b ∉ fn.body.binds := by
        intro e he b hb
        simp only [Fn.bindsOk, List.all_eq_true, Bool.and_eq_true] at hbinds
        have := (hbinds b hb).1.1
        rw [he] at this; exact absurd this (by simp)
      -- a pointer of `writes(…)`, or a buffer, never leads to an undeclared live block
      have clear : ∀ ws : List String, ∀ a, (ws.contains a || fn.isBuf a) = true → ∀ l : Loc,
          m.size l.1 ≠ none → (∀ a ∈ ws, l.1 ≠ (env₀.ptr a).1) → l.1 ≠ (env.ptr a).1 := by
        intro ws a ha l hlive hl
        cases hb : fn.isBuf a with
        | true => have := hbuf a hb; have := live _ hlive; omega
        | false =>
          rw [hb, Bool.or_false, List.contains_iff_mem] at ha
          rw [hptr a hb]; exact hl a ha
      let K : Loc → Prop := fun l => ∃ rs ws, fn.effect = some (rs, ws) ∧ m.size l.1 ≠ none ∧
        ∀ a ∈ ws, l.1 ≠ (env₀.ptr a).1
      have hK : ∀ l, K l → l.1 < m₁.next := fun l ⟨_, _, _, hl, _⟩ => Nat.lt_of_lt_of_le (live _ hl) hnext
      let Src : Nat → Prop := fun c => m₁.next ≤ c ∨ ∃ x k, (x, k) ∈ fn.bounds ∧ fn.yields x = true ∧ (env₀.ptr x).1 = c
      let I : Frame → Prop := Stands p.1 fn Src env m₁ K m.get
      have fits : ∀ f', I f' → ∀ x n, (x, n) ∈ fn.arrays → f'.gone x = false → f'.Has x n := by
        intro f' hm x n hx hg
        simp only [Fn.arrays] at hx
        rcases List.mem_append.mp hx with hx | hx
        · have hap : ∀ b ∈ fn.body.binds, b.1 ≠ x ∧ sizeName b.1 ≠ n := by
            intro b hb
            simp only [Fn.bindsOk, List.all_eq_true, Bool.and_eq_true, bne_iff_ne] at hbinds
            have := (hbinds b hb).1.2 (x, n) hx
            exact ⟨fun e => this.1 e.symm, fun e => this.2 e.symm⟩
          obtain ⟨s, h1, h2⟩ := hfit₁ x n hx
          unfold Frame.Has
          rw [hm.ptr x fun b hb => (hap b hb).1, hm.len n fun b hb => (hap b hb).2]
          exact ⟨s, by rw [hm.size _ (hok₁ _ _ h1)]; exact h1, h2⟩
        · obtain ⟨b, hb, e⟩ := List.mem_map.mp hx
          simp only [Prod.mk.injEq] at e
          obtain ⟨rfl, rfl⟩ := e
          exact (hm.bound b hb hg).1
      -- an array that is not tied leads to something new, or to what was passed
      have src : ∀ f', I f' → ∀ x n, (x, n) ∈ fn.arrays → f'.gone x = false → fn.tied.contains x = false →
          Src (f'.env.ptr x).1 := by
        intro f' hm x n hx hg ht
        simp only [Fn.arrays] at hx
        rcases List.mem_append.mp hx with hx' | hx'
        · have hap : ∀ b ∈ fn.body.binds, b.1 ≠ x := by
            intro b hb
            simp only [Fn.bindsOk, List.all_eq_true, Bool.and_eq_true, bne_iff_ne] at hbinds
            exact fun e => ((hbinds b hb).1.2 (x, n) hx').1 e.symm
          rcases List.mem_append.mp hx' with hx' | hx'
          · refine .inr ⟨x, n, hx', (Bool.or_eq_true_iff.mp (hloose (x, n) hx')).resolve_right (by rw [ht]; simp), ?_⟩
            have : fn.isBuf x = false := by
              cases hb : fn.isBuf x with
              | false => rfl
              | true =>
                obtain ⟨b, hb, e⟩ := List.any_eq_true.mp hb
                have := hties b hb
                rw [eq_of_beq e, ht] at this; exact absurd this (by simp)
            rw [hm.ptr x hap, hptr x this]
          · obtain ⟨b, hb, e⟩ := List.mem_map.mp hx'
            have := hties b hb
            rw [(Prod.mk.inj e).1, ht] at this; exact absurd this (by simp)
        · obtain ⟨b, hb, e⟩ := List.mem_map.mp hx'
          have := hm.tie b hb
          rw [(Prod.mk.inj e).1] at this; exact this hg ht
      have hk := GS.keeps o I fn.body.returns (p.1.call o n) (n + 1) fn.body
        (fun f' v hm => ⟨hm.size, hm.ok, hm.next, hm.same, hm.kept, hm.ptr, hm.len, hm.bound, hm.marks, hm.tie⟩)
        (fun q hq f' hm i => at_not_wild (fits f' hm _ _ (mem_of_lookup (hrd q hq))) i)
        (fun q hq f' hm i => ⟨at_not_wild (fits f' hm _ _ (mem_of_lookup (hwr q hq))) i, fun l v hl => by
          refine hm.mem_same (fun _ _ => rfl) (ok_same hm.ok rfl rfl) (Nat.le_refl _) (fun _ => rfl) ?_
          rintro l' ⟨rs, ws, he, hlive, hl'⟩
          rw [he] at heff
          simp only [Bool.and_eq_true, List.all_eq_true] at heff
          have hne : l' ≠ l := by
            intro e
            apply clear ws q.1 (heff.2 q hq) l' hlive hl'
            unfold Frame.at at hl
            split at hl
            · exact absurd hl (by simp)
            unfold access at hl
            dsimp only at hl
            split at hl
            · split at hl
              · simp only [Except.ok.injEq] at hl
                rw [e, ← hl, hm.ptr q.1 fun b hb => absurd hb (still _ he b)]
              · exact absurd hl (by simp)
            · exact absurd hl (by simp)
          simp only [Mem.set, if_neg hne]⟩)
        (fun c hc f' vs' r' hm hargs hpass hcall => by
          have hok' := hcalls c hc
          cases hd' : p.1.lookup c.fn with
          | none => unfold callOk at hok'; rw [hd'] at hok'; exact absurd hok' (by simp)
          | some d' =>
            have hfit' := callOk_fits hok' hd' (fits f' hm) hargs hpass
            unfold callOk at hok'
            rw [hd'] at hok'
            simp only [Bool.and_eq_true, beq_iff_eq, List.all_eq_true] at hok'
            have hb := ih c.fn d' vs' f'.mem r' hd' hok'.2 hfit' hm.ok hcall
            refine ⟨hb.2.1, fun v m'' he f'' hrec => ?_⟩
            obtain ⟨b1, b2, b3, b4, b5⟩ := hb.2.2 v m'' he
            suffices hm' : I { f' with mem := m'' } by
              -- an array that comes back is new, or part of one that was passed
              have origin : ∀ b ∈ c.bind.toList ++ c.takes.map (·.1), ∀ l n', Val.Holds v l n' → fn.tied.contains b.1 = false → Src l.1 := by
                intro b hbm l n' hh ht
                rcases (hb.1 v l n' m'' he hh).2 with hs | ⟨y, k', hy, hyield, hs⟩
                · exact .inl (Nat.le_trans hm.next hs)
                · have hb' := hok'.1.1.2 _ hy
                  simp only at hb'
                  split at hb'
                  · exact absurd hb' (by simp)
                  · next a ha =>
                    split at hb'
                    · exact absurd hb' (by simp)
                    · next len hlen' =>
                      obtain ⟨_, _, hp⟩ := passed_ptr hargs ha
                      rw [← hok'.1.1.1.1.1.1.1.1, hp] at hs
                      rw [← hs]
                      refine src f' hm a len (mem_of_lookup hlen') (passed_here hpass ha) ?_
                      rcases List.mem_append.mp hbm with hbm | hbm
                      · have := hflow c hc b hbm
                        simp only [Bool.or_eq_true, ht, Bool.false_eq_true, false_or, List.all_eq_true] at this
                        obtain ⟨e, he⟩ := passed_arg ha
                        simpa using this _ he
                      · have := hflow' c hc b hbm
                        simp only [Bool.or_eq_true, ht, Bool.false_eq_true, false_or, List.all_eq_true] at this
                        -- something is handed back, so the callee only yields what came to be grown
                        have hpl : isPlace y = true := by
                          have hne : c.takes.isEmpty = false := by
                            cases ht' : c.takes with
                            | nil => rw [ht'] at hbm; exact absurd hbm (by simp)
                            | cons => rfl
                          have hh := hok'.1.1.1.2
                          simp only [hne, Bool.false_eq_true, false_or, Bool.or_eq_true, Bool.not_eq_true'] at hh
                          cases d' with
                          | fn f' => simpa [Def.yields, Fn.yields, show f'.hands.isEmpty = false from hh] using hyield
                          | _ => exact absurd hh (by simp [Def.hands])
                        obtain ⟨e, he⟩ := passed_place ha hpl
                        simpa using this _ he
              unfold Frame.receive at hrec
              split at hrec
              · exact absurd hrec (by simp)
              next g hg =>
              have h1 : I g ∧ g.mem = m'' := by
                unfold Frame.receive₀ at hg
                split at hg
                · simp only [Except.ok.injEq] at hg; subst hg
                  exact ⟨⟨hm'.size, hm'.ok, hm'.next, hm'.same, hm'.kept, hm'.ptr, hm'.len, hm'.bound, hm'.marks, hm'.tie⟩, rfl⟩
                · next x t k hbd =>
                  have hmem : (x, t, k) ∈ c.bind.toList ++ c.takes.map (·.1) := by simp [hbd]
                  split at hg
                  · next l n' =>
                    split at hg
                    · next hlen =>
                      simp only [Except.ok.injEq] at hg; subst hg
                      have hl := (hb.1 _ l n' m'' he (.inl rfl)).1
                      have hm2 : I { f' with mem := m'', vars := f'.vars.set .u64 (lengthName x) n' } :=
                        ⟨hm'.size, hm'.ok, hm'.next, hm'.same, hm'.kept, hm'.ptr, hm'.len, hm'.bound, hm'.marks, hm'.tie⟩
                      exact ⟨hm2.rebind hbinds (calls_bind hc hmem) hlen hl fun ht => origin _ hmem l n' (.inl rfl) ht, rfl⟩
                    · exact absurd hg (by simp)
                  · exact absurd hg (by simp)
              refine take_keeps (I := I) hrec h1.1 fun t ht q hq g₁ g₂ hi hmem hr => ?_
              have ht' : t.1 ∈ c.bind.toList ++ c.takes.map (·.1) := List.mem_append_right _ (List.mem_map.mpr ⟨t, ht, rfl⟩)
              have hh : Val.Holds v q.1 q.2.1 := .inr ⟨q.2.2, hq⟩
              unfold Frame.rename at hr
              split at hr
              · next hlen =>
                simp only [Except.ok.injEq] at hr; subst hr
                have hl := (hb.1 v q.1 q.2.1 m'' he hh).1
                rw [← h1.2, ← hmem] at hl
                have h2 := hi.rebind hbinds (calls_bind hc ht') hlen hl fun ht => origin _ ht' q.1 q.2.1 hh ht
                exact ⟨h2.size, h2.ok, h2.next, h2.same, h2.kept, h2.ptr, h2.len, h2.bound, h2.marks, h2.tie⟩
              · exact absurd hr (by simp)
            refine hm.mem_same b1 b2 b4 b3 ?_
            rintro l ⟨rs, ws, hef, hlive, hl⟩
            have heffs := hok'.1.2
            rw [hef] at heffs
            simp only at heffs
            split at heffs
            · exact absurd heffs (by simp)
            · next rs' ws' hef' =>
              simp only [Bool.and_eq_true, List.all_eq_true] at heffs
              refine b5 rs' ws' hef' l ?_ ?_
              · rw [hm.size _ (hK l ⟨rs, ws, hef, hlive, hl⟩), hsize _ (live _ hlive)]; exact hlive
              · intro x hx
                have hx := heffs.2 x hx
                simp only [Option.any_eq_true] at hx
                obtain ⟨a, ha, haw⟩ := hx
                obtain ⟨k, _, hp⟩ := passed_ptr hargs ha
                rw [← hok'.1.1.1.1.1.1.1.1, hp, hm.ptr a fun b hb => absurd hb (still _ hef b)]
                exact clear ws a haw l hlive hl)
        (fun b hb f' n' f'' hm e => hm.alloc hK hpool (fun _ h => .inl h) hbinds hb e)
        (fun k x d hb f' f'' hm e => hm.lit hK hpool (fun _ h => .inl h) hbinds hb e)
        (fun k t x n d hb f' f'' hm e => hm.put hK hpool (fun _ h => .inl h) hbinds hb e)
        (fun _ h => h) hfrank
        (fun f' k f'' hm e => hm.open e)
        (fun f' k f'' hm e => hm.close hok₁ e)
        (fun q hq f' f'' hm e => by
          obtain ⟨hb1, hb2⟩ := named_binds hq
          unfold Frame.name at e
          split at e
          · exact absurd e (by simp)
          next hg =>
          have hg : f'.gone q.2.1 = false := by simpa using hg
          have harr := mem_of_lookup (hrd q.2 hb2)
          unfold Frame.rename at e
          split at e
          · next hlen =>
            simp only [Except.ok.injEq] at e; subst e
            refine hm.rebind hbinds hb1 hlen (fits f' hm _ _ harr hg) fun ht => src f' hm _ _ harr hg ?_
            have := hnamed q hq
            simpa only [Bool.or_eq_true, ht, Bool.false_eq_true, false_or, Bool.not_eq_true'] using this
          · exact absurd e (by simp))
        { vars := bindVars fn.names vs, mem := m₁, env, gone := boundIn fn.body.binds }
        ⟨fun _ _ => rfl, hok₁, Nat.le_refl _, fun _ => rfl,
          fun l ⟨_, _, _, hlive, _⟩ => hget l (live _ hlive), fun _ _ => rfl, fun _ _ => rfl,
          fun b hb hg => by
            have : boundIn fn.body.binds b.1 = true := List.any_eq_true.mpr ⟨b, hb, by simp⟩
            simp only [this] at hg; exact absurd hg (by simp),
          fun a ha => absurd ha (by simp),
          fun b hb hg => by
            have : boundIn fn.body.binds b.1 = true := List.any_eq_true.mpr ⟨b, hb, by simp⟩
            simp only [this] at hg; exact absurd hg (by simp)⟩
      -- the body keeps `I`; freeing the buffers gives back what was there
      have hr₀ : r₀ ≠ .error .wild ∧ ∀ v m', r₀ = .ok (v, m') → ∃ f', I f' ∧ f'.mem = m' ∧ f'.Gives fn.body.returns v := by
        unfold Fn.run at h
        cases hb : fn.body.eval o (p.1.call o n) (n + 1) { vars := bindVars fn.names vs, mem := m₁, env, gone := boundIn fn.body.binds } with
        | none => rw [hb] at h; exact absurd h (by simp)
        | some r' =>
          rw [hb] at h
          have := hk r' hb
          cases r' with
          | norm f' =>
            simp only [Option.some.injEq] at h; subst h
            unfold fallOff
            split
            · refine ⟨by simp, fun v m' he => ?_⟩
              simp only [Except.ok.injEq, Prod.mk.injEq] at he
              exact ⟨f', this, he.2, fun _ _ e => absurd (he.1 ▸ e) no_holds⟩
            · exact ⟨by simp, fun v m' he => absurd he (by simp)⟩
          | stop r' =>
            simp only [Option.some.injEq] at h; subst h
            match r', this with
            | .error x, this =>
              exact ⟨fun he => this (by simpa using he), fun v m' he => absurd he (by simp)⟩
            | .ok (v, m1), this =>
              refine ⟨by simp, fun v' m' he => ?_⟩
              simp only [Except.ok.injEq, Prod.mk.injEq] at he
              exact he.1 ▸ he.2 ▸ this
      match r₀, hr₀, hclose with
      | .error e, hr₀, hclose =>
        subst hclose
        exact ⟨fun _ _ _ _ he => absurd he (by simp [closeBufs]), fun he => hr₀.1 (by simpa [closeBufs] using he), fun v m' he => absurd he (by simp [closeBufs])⟩
      | .ok (v₀, m₂), hr₀, hclose =>
        subst hclose
        obtain ⟨f', hI, rfl, hgive⟩ := hr₀.2 v₀ m₂ rfl
        refine ⟨fun v l n' m' he hh => ?_, by simp [closeBufs], fun v m' he => ?_⟩
        · simp only [closeBufs, Except.ok.injEq, Prod.mk.injEq] at he
          obtain ⟨rfl, rfl⟩ := he
          obtain ⟨a, len, hR, hg, off, rfl, hle⟩ := hgive l n' hh
          have harr := mem_of_lookup (hrd (a, len) (returns_reads hR))
          obtain ⟨s, h1, h2, h3, h4⟩ := fits f' hI a len harr hg
          have hsrc := src f' hI a len harr hg (hrets _ hR)
          have hout : ¬(m.next ≤ (f'.env.ptr a).1 ∧ (f'.env.ptr a).1 < m₁.next) := by
            rintro ⟨q1, q2⟩
            rcases hsrc with q | ⟨x, k, hx, _, q⟩
            · omega
            · obtain ⟨s', k1, _⟩ := hfit x k hx
              have := hok _ _ k1; omega
          refine ⟨⟨s, ?_, by simp only; omega, by simp only; omega, by omega⟩, ?_⟩
          · simp only [Mem.release]; rw [if_neg hout]; exact h1
          · rcases hsrc with q | q
            · exact .inl (Nat.le_trans hnext q)
            · exact .inr q
        simp only [closeBufs, Except.ok.injEq, Prod.mk.injEq] at he
        obtain ⟨_, rfl⟩ := he
        refine ⟨fun c hc => ?_, release_ok hI.ok _ _, fun q => ?_, Nat.le_trans hnext hI.next,
          fun rs ws he l hlive hl => hI.kept l ⟨rs, ws, he, hlive, hl⟩⟩
        · simp only [Mem.release]
          rw [if_neg (by omega), hI.size c (Nat.lt_of_lt_of_le hc hnext), hsize c hc]
        funext c
        simp only [Mem.release, hI.same q]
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
  fun h => (call_behaves p o n f d vs m _ hd hc hf hok h).2.1 rfl

/-- When a pool closes, everything allocated since it was opened is dead, by whatever
    calls, and every array bound in it is gone. -/
theorem pool_frees {f f' : Frame} {k : Nat} (hok : f.mem.Ok) (h : f.close k = .ok f') :
    ∃ a as, f.marks = a :: as ∧ (∀ c, a ≤ c → f'.mem.size c = none) ∧
      ∀ x, k < f.level x → f'.gone x = true := by
  unfold Frame.close at h
  split at h
  · exact absurd h (by simp)
  next a as hm =>
  split at h
  case isFalse => exact absurd h (by simp)
  simp only [Except.ok.injEq] at h; subst h
  refine ⟨a, as, hm, fun c hc => ?_, fun x hx => by simp [hx]⟩
  simp only [Mem.release]
  split
  · rfl
  · next hn =>
    cases hs : f.mem.size c with
    | none => rfl
    | some n => have := hok c n hs; omega

/-- In a program that allocates from no pool, a call that returns leaves live exactly
    the blocks that were: every buffer it or its callees allocated has been freed. -/
theorem program_frees (p : VerifiedProg) (o : FOps) (n : Nat) (f : String) (d : Def)
    (hd : p.1.lookup f = some d) (hc : d.callable = true) (vs : List ArgV) (m m' : Mem Cell)
    (hf : d.Fits vs m) (hok : m.Ok) (v : Option Val) (hq : p.1.Poolless)
    (h : p.1.call o n f vs m = some (.ok (v, m'))) : m'.size = m.size :=
  ((call_behaves p o n f d vs m _ hd hc hf hok h).2.2 v m' rfl).2.2.1 hq

/-- With pools too, whatever was live before a call still is after it. -/
theorem program_spares (p : VerifiedProg) (o : FOps) (n : Nat) (f : String) (d : Def)
    (hd : p.1.lookup f = some d) (hc : d.callable = true) (vs : List ArgV) (m m' : Mem Cell)
    (hf : d.Fits vs m) (hok : m.Ok) (v : Option Val)
    (h : p.1.call o n f vs m = some (.ok (v, m'))) (c s : Nat) (hs : m.size c = some s) : m'.size c = some s := by
  rw [((call_behaves p o n f d vs m _ hd hc hf hok h).2.2 v m' rfl).1 c (hok c s hs)]; exact hs

/-- A live block no pointer in `writes(…)` points into is as it was when the
    call returns, whatever was called on the way. -/
theorem program_writes (p : VerifiedProg) (o : FOps) (n : Nat) (f : String) (d : Def)
    (hd : p.1.lookup f = some d) (hc : d.callable = true) (vs : List ArgV) (m m' : Mem Cell)
    (hf : d.Fits vs m) (hok : m.Ok) (v : Option Val)
    (h : p.1.call o n f vs m = some (.ok (v, m')))
    (rs ws : List String) (he : d.effect = some (rs, ws)) (l : Loc) (hlive : m.size l.1 ≠ none)
    (hl : ∀ a ∈ ws, l.1 ≠ ((bindEnv d.names vs).ptr a).1) : m'.get l = m.get l :=
  ((call_behaves p o n f d vs m _ hd hc hf hok h).2.2 v m' rfl).2.2.2.2 rs ws he l hlive hl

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
