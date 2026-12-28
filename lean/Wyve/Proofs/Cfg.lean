import Wyve.Cfg
import Wyve.Verify
import Wyve.Proofs.Lower
/-
  The whole control-flow graph computes the kernel: it terminates, without
  undefined behaviour, in exactly the memory `run` specifies.
-/
namespace Wyve
variable {F : Type}

/-! ### 64-bit arithmetic does not wrap here -/

theorem toInt_small {i : Int} (h1 : -(2 ^ 63) ≤ i) (h2 : i < 2 ^ 63) :
    (BitVec.ofInt 64 i).toInt = i := by
  rw [BitVec.toInt_ofInt]
  exact Int.bmod_eq_of_le (by omega) (by omega)

theorem ofNat_toNat {n : Nat} (h : n < 2 ^ 64) : (BitVec.ofNat 64 n).toNat = n := by
  rw [BitVec.toNat_ofNat]; exact Nat.mod_eq_of_lt h

/-! ### Straight-line code -/

def Instr.small : Instr → Prop
  | .load _ _ x | .store _ x _ => x.off.natAbs < 2 ^ 61
  | _ => True

/-- What a run of straight-line code leaves alone. -/
def Keeps (s s' : CState F) : Prop :=
  s'.conds = s.conds ∧ ∀ r, (∀ k, r ≠ .index k) → s'.ints r = s.ints r

theorem Keeps.refl (s : CState F) : Keeps s s := ⟨rfl, fun _ _ => rfl⟩
theorem Keeps.trans {a b c : CState F} (h : Keeps a b) (h' : Keeps b c) : Keeps a c :=
  ⟨h'.1.trans h.1, fun r hr => (h'.2 r hr).trans (h.2 r hr)⟩

/-- A register or literal that index computations cannot disturb. -/
def IVal.Steady : IVal → Prop
  | .reg r => ∀ k, r ≠ .index k
  | _ => True

theorem IVal.Steady.eval {v : IVal} (h : v.Steady) (env : Env F) {s s' : CState F}
    (k : Keeps s s') : v.eval env s' = v.eval env s := by
  cases v with
  | reg r => exact k.2 r h
  | _ => rfl

theorem IVal.eval_setInt (env : Env F) (s : CState F) (r : IReg) (v : BitVec 64) :
    (IVal.reg r).eval env (s.setInt r v) = v := by simp [IVal.eval, CState.setInt]

theorem lowerIdx_correct (o : Ops F) (env : Env F) (iv : IVal) (tag : Nat) (x : Idx)
    (i : Nat) (hi : i < 2 ^ 62) (hx : x.off.natAbs < 2 ^ 61) (s : CState F)
    (hiv : iv.eval env s = BitVec.ofNat 64 i) :
    ∃ s', runCode o env (lowerIdx iv tag x).1 s = some s' ∧ s'.regs = s.regs ∧ s'.mem = s.mem ∧
      Keeps s s' ∧ ((lowerIdx iv tag x).2.eval env s').toInt = x.at i := by
  have hcast : BitVec.ofNat 64 i = BitVec.ofInt 64 (i : Int) := (BitVec.ofInt_natCast 64 i).symm
  unfold lowerIdx Idx.at
  by_cases h : x.iv = true
  · by_cases h0 : x.off = 0
    · refine ⟨s, by simp [h, h0, runCode], rfl, rfl, .refl s, ?_⟩
      simp only [h, h0, Bool.not_true, Bool.false_eq_true, if_false, if_true, hiv, hcast]
      rw [toInt_small (by omega) (by omega)]; omega
    · refine ⟨s.setInt (.index tag) (iv.eval env s + BitVec.ofInt 64 x.off),
        by simp [h, h0, runCode, CInstr.exec], rfl, rfl, ⟨rfl, ?_⟩, ?_⟩
      · intro r hr
        simp only [CState.setInt, if_neg (hr tag)]
      · simp only [h, h0, Bool.not_true, Bool.false_eq_true, if_false, if_true]
        rw [IVal.eval_setInt, hiv, hcast, ← BitVec.ofInt_add, toInt_small (by omega) (by omega)]
  · refine ⟨s, by simp [h, runCode], rfl, rfl, .refl s, ?_⟩
    simp only [h, Bool.not_false, if_true, IVal.eval]
    rw [toInt_small (by omega) (by omega)]; simp

theorem runCode_append (o : Ops F) (env : Env F) (a b : List CInstr) (s : CState F) :
    runCode o env (a ++ b) s = (runCode o env a s).bind (runCode o env b) := by
  simp only [runCode, List.foldlM_append]; rfl

theorem Instr.toC_correct (o : Ops F) (env : Env F) (iv : IVal) (tag : Nat) (c : Instr)
    (i : Nat) (hi : i < 2 ^ 62) (hc : c.small) (s : CState F)
    (hiv : iv.eval env s = BitVec.ofNat 64 i) :
    let t := c.exec o env i ⟨s.regs, s.mem⟩
    ∃ s', runCode o env (c.toC iv tag) s = some s' ∧ s'.regs = t.regs ∧ s'.mem = t.mem ∧
      Keeps s s' := by
  cases c with
  | load d a x =>
    obtain ⟨s', h1, h2, h3, h4, h5⟩ := lowerIdx_correct o env iv tag x i hi hc s hiv
    refine ⟨{ s' with regs := setReg s'.regs d (s'.mem.get (env.loc a (x.at i))) }, ?_, ?_, h3, h4⟩
    · simp only [Instr.toC, runCode_append, h1, Option.bind_some]
      simp [runCode, CInstr.exec, h5]
    · simp only [Instr.exec, h2, h3]
  | store a x v =>
    obtain ⟨s', h1, h2, h3, h4, h5⟩ := lowerIdx_correct o env iv tag x i hi hc s hiv
    refine ⟨{ s' with mem := s'.mem.set (env.loc a (x.at i)) (v.eval o env s'.regs) }, ?_, h2, ?_, h4⟩
    · simp only [Instr.toC, runCode_append, h1, Option.bind_some]
      simp [runCode, CInstr.exec, h5]
    · simp only [Instr.exec, h2, h3]
  | bin d op a b => exact ⟨_, rfl, rfl, rfl, rfl, fun _ _ => rfl⟩
  | neg d a | exp d a => exact ⟨_, rfl, rfl, rfl, rfl, fun _ _ => rfl⟩
  | fma d a b c => exact ⟨_, rfl, rfl, rfl, rfl, fun _ _ => rfl⟩

theorem toC_correct (o : Ops F) (env : Env F) (iv : IVal) (hs : iv.Steady) (c : List Instr)
    (i : Nat) (hi : i < 2 ^ 62) (hc : ∀ x ∈ c, x.small) (tag : Nat) (s : CState F)
    (hiv : iv.eval env s = BitVec.ofNat 64 i) :
    ∃ s', runCode o env (toC iv c tag) s = some s' ∧
      s'.mem = (execCode o env i ⟨s.regs, s.mem⟩ c).mem ∧ Keeps s s' := by
  induction c generalizing tag s with
  | nil => exact ⟨s, rfl, rfl, .refl s⟩
  | cons x xs ih =>
    obtain ⟨s1, h1, h2, h3, h4⟩ := x.toC_correct o env iv tag i hi (hc x (by simp)) s hiv
    obtain ⟨s2, g1, g2, g3⟩ := ih (fun y hy => hc y (by simp [hy])) (tag + 1) s1
      ((hs.eval env h4).trans hiv)
    refine ⟨s2, ?_, ?_, h4.trans g3⟩
    · simp only [toC, runCode_append, h1, Option.bind_some, g1]
    · rw [g2, h2, h3]; rfl

/-! ### Subscripts stay small through lowering -/

theorem lowerExpr_small (e : Expr) (n : Nat) (h : ∀ t ∈ e.loads, t.2.off.natAbs < 2 ^ 61) :
    ∀ c ∈ (lowerExpr e n).1, c.small := by
  induction e generalizing n with
  | lit | var => simp [lowerExpr]
  | load a x => simpa [lowerExpr, Instr.small, Expr.loads] using h
  | neg a ih | exp a ih =>
    intro c hc
    simp only [lowerExpr, List.mem_append, List.mem_singleton] at hc
    rcases hc with hc | rfl
    · exact ih n h c hc
    · trivial
  | fma a b c iha ihb ihc =>
    intro x hx
    simp only [Expr.loads, List.mem_append] at h
    simp only [lowerExpr, List.mem_append, List.mem_singleton] at hx
    rcases hx with ((hx | hx) | hx) | rfl
    · exact iha n (fun t ht => h t (.inl ht)) x hx
    · exact ihb _ (fun t ht => h t (.inr (.inl ht))) x hx
    · exact ihc _ (fun t ht => h t (.inr (.inr ht))) x hx
    · trivial
  | bin op a b iha ihb =>
    intro c hc
    simp only [Expr.loads, List.mem_append] at h
    simp only [lowerExpr, List.mem_append, List.mem_singleton] at hc
    rcases hc with (hc | hc) | rfl
    · exact iha n (fun t ht => h t (.inl ht)) c hc
    · exact ihb _ (fun t ht => h t (.inr ht)) c hc
    · trivial

def Assign.small (a : Assign) : Prop := ∀ t ∈ a.touches, t.2.off.natAbs < 2 ^ 61

theorem lowerBody_small (b : List Assign) (n : Nat) (h : ∀ a ∈ b, a.small) :
    ∀ c ∈ (lowerBody b n).1, c.small := by
  induction b generalizing n with
  | nil => simp [lowerBody]
  | cons a as ih =>
    intro c hc
    have ha := h a (by simp)
    simp only [Assign.small, Assign.touches, List.mem_append, List.mem_singleton] at ha
    simp only [lowerBody, lowerAssign, List.mem_append, List.mem_singleton] at hc
    rcases hc with (hc | rfl) | hc
    · exact lowerExpr_small a.rhs n (fun t ht => ha t (.inl ht)) c hc
    · exact ha _ (.inr rfl)
    · exact ih _ (fun x hx => h x (by simp [hx])) c hc

/-- One pass of a lowered body, as LLVM runs it. -/
theorem body_correct (o : Ops F) (env : Env F) (iv : IVal) (hs : iv.Steady) (b : List Assign)
    (hb : ∀ a ∈ b, a.small) (reg tag i : Nat) (hi : i < 2 ^ 62) (s : CState F)
    (hiv : iv.eval env s = BitVec.ofNat 64 i) :
    ∃ s', runCode o env (toC iv (lowerBody b reg).1 tag) s = some s' ∧
      s'.mem = runBody o env b s.mem i ∧ Keeps s s' := by
  obtain ⟨s', h1, h2, h3⟩ := toC_correct o env iv hs _ i hi (lowerBody_small b reg hb) tag s hiv
  exact ⟨s', h1, h2.trans (lowerBody_correct o env i b reg ⟨s.regs, s.mem⟩), h3⟩

/-! ### Control flow -/

/-- From block `cur`, entered from `p`, the graph halts in `m`. -/
def Halts (o : Ops F) (env : Env F) (f : List Block) (p cur : Label) (s : CState F) (m : Mem F) :
    Prop := ∃ fuel, execCfg o env f fuel p cur s = some m

theorem Halts.block {o : Ops F} {env : Env F} {f : List Block} {p : Label} {b : Block}
    (hf : f.find? (·.label = b.label) = some b) {s s1 s2 : CState F}
    (h1 : b.enter env p s = some s1) (h2 : runCode o env b.code s1 = some s2) {m : Mem F}
    (h : match b.term with
      | .ret => s2.mem = m
      | .br t => Halts o env f b.label t s2 m
      | .cbr l t e => Halts o env f b.label (if s2.conds l then t else e) s2 m) :
    Halts o env f p b.label s m := by
  cases ht : b.term with
  | ret =>
    rw [ht] at h
    exact ⟨1, by simp [execCfg, hf, h1, h2, ht, h]⟩
  | br t =>
    rw [ht] at h
    obtain ⟨n, hn⟩ := h
    exact ⟨n + 1, by simp [execCfg, hf, h1, h2, ht, hn]⟩
  | cbr l t e =>
    rw [ht] at h
    obtain ⟨n, hn⟩ := h
    exact ⟨n + 1, by simp only [execCfg, hf, h1, h2, ht, Option.bind_eq_bind, Option.bind_some, hn]⟩

def Stmt.small : Stmt → Prop
  | .assign a => a.small
  | .loop _ lo hi b _ => lo < 2 ^ 61 ∧ (∀ a ∈ b, a.small) ∧
      match hi with
      | .param _ s => s < 2 ^ 61
      | .lit h => h < 2 ^ 61

/-- The loop test decides `j < hi`. -/
theorem test_correct (o : Ops F) (env : Env F) (hsz : ∀ n, env.size n < 2 ^ 62) (l : Nat)
    (hi : Bound) (hh : match hi with | .param _ s => s < 2 ^ 61 | .lit h => h < 2 ^ 61)
    (j : Nat) (hj : j ≤ 2 ^ 62) (s : CState F) (hs : s.ints (.iv l) = BitVec.ofNat 64 j) :
    ∃ s', runCode o env (hi.toC l) s = some s' ∧ s'.mem = s.mem ∧
      s'.ints (.iv l) = s.ints (.iv l) ∧ s'.conds l = decide (j < hi.eval env) := by
  have hjn := ofNat_toNat (n := j) (by omega)
  unfold Bound.toC
  split
  · next n =>
    refine ⟨_, rfl, rfl, rfl, ?_⟩
    have := hsz n
    simp only [if_true, IVal.eval, hs, BitVec.ult, hjn, ofNat_toNat (n := env.size n) (by omega),
      Bound.eval, Nat.sub_zero]
    exact decide_eq_decide.mpr Iff.rfl
  · next n t _ =>
    refine ⟨_, rfl, rfl, by simp [CState.setInt], ?_⟩
    have := hsz n
    simp only at hh
    simp only [if_true, IVal.eval, CState.setInt, hs, BitVec.ult, BitVec.toNat_add, hjn,
      ofNat_toNat (n := t) (by omega), ofNat_toNat (n := env.size n) (by omega), Bound.eval]
    rw [Nat.mod_eq_of_lt (by omega)]
    exact decide_eq_decide.mpr (by omega)
  · next h =>
    refine ⟨_, rfl, rfl, rfl, ?_⟩
    simp only at hh
    simp only [if_true, IVal.eval, hs, BitVec.ult, hjn, ofNat_toNat (n := h) (by omega), Bound.eval]
    exact decide_eq_decide.mpr Iff.rfl

theorem iters_cons {lo hi : Nat} (h : lo < hi) : iters lo hi = (lo : Int) :: iters (lo + 1) hi := by
  unfold iters
  rw [show hi - lo = (hi - (lo + 1)) + 1 by omega, List.range'_succ]
  rfl

theorem iters_nil {lo hi : Nat} (h : hi ≤ lo) : iters lo hi = [] := by
  unfold iters
  rw [show hi - lo = 0 by omega]; rfl

/-- The loop, entered with its phi about to produce `j`. -/
theorem loop_correct (o : Ops F) (env : Env F) (hsz : ∀ n, env.size n < 2 ^ 62) (f : List Block)
    (l lo reg tag : Nat) (iv : String) (hi : Bound) (b : List Assign) (ln : Nat)
    (hsm : (Stmt.loop iv lo hi b ln).small) (cur : Label) (hcur : cur ≠ .body l)
    (hH : f.find? (·.label = Label.head l) = some
      ⟨.head l, some ⟨.iv l, [(cur, .lit (BitVec.ofNat 64 lo)), (.body l, .reg (.next l))]⟩,
        hi.toC l, .cbr l (.body l) (.done l)⟩)
    (hB : f.find? (·.label = Label.body l) = some
      ⟨.body l, none, toC (.reg (.iv l)) (lowerBody b reg).1 tag ++
        [.iadd (.next l) true (.reg (.iv l)) 1], .br (.head l)⟩)
    (after : Mem F → Mem F)
    (hE : ∀ s : CState F, Halts o env f (.head l) (.done l) s (after s.mem))
    (d j : Nat) (hd : hi.eval env - j ≤ d) (hj : j ≤ 2 ^ 62) (p : Label) (s : CState F)
    (hp : (p = cur ∧ j = lo) ∨ (p = .body l ∧ s.ints (.next l) = BitVec.ofNat 64 j)) :
    Halts o env f p (.head l) s (after (runIters o env b s.mem (iters j (hi.eval env)))) := by
  obtain ⟨_, hbs, hh⟩ := hsm
  have hbound : hi.eval env < 2 ^ 62 := by
    cases hi with
    | param n t => have := hsz n; simp only [Bound.eval]; omega
    | lit h => simp only [Bound.eval]; simp only at hh; omega
  induction d generalizing j p s with
  | zero | succ d ih =>
    have hent : ∃ s1, Block.enter env ⟨.head l, some ⟨.iv l, [(cur, .lit (BitVec.ofNat 64 lo)),
          (.body l, .reg (.next l))]⟩, hi.toC l, .cbr l (.body l) (.done l)⟩ p s = some s1 ∧
        s1.mem = s.mem ∧ s1.ints (.iv l) = BitVec.ofNat 64 j := by
      rcases hp with ⟨rfl, rfl⟩ | ⟨rfl, hn⟩
      · exact ⟨s.setInt (.iv l) (BitVec.ofNat 64 j), by simp [Block.enter, List.lookup, IVal.eval],
          rfl, by simp [CState.setInt]⟩
      · have : (Label.body l == cur) = false := by simpa using Ne.symm hcur
        exact ⟨s.setInt (.iv l) (BitVec.ofNat 64 j),
          by simp [Block.enter, List.lookup, this, IVal.eval, hn], rfl, by simp [CState.setInt]⟩
    obtain ⟨s1, he, hm1, hi1⟩ := hent
    obtain ⟨s2, ht, hm2, hi2, hc⟩ := test_correct o env hsz l hi hh j hj s1 hi1
    refine Halts.block (b := ⟨.head l, _, _, _⟩) hH he ht ?_
    simp only [hc]
    by_cases hlt : j < hi.eval env
    · first
      | omega
      | simp only [hlt, decide_true, if_true]
        obtain ⟨s3, g1, g2, g3⟩ := body_correct o env (.reg (.iv l)) (fun k => by simp) b hbs reg tag
          j (by omega) s2 (hi2.trans hi1)
        have hiv3 : s3.ints (.iv l) = BitVec.ofNat 64 j :=
          (g3.2 (.iv l) (fun k => by simp)).trans (hi2.trans hi1)
        have hjn := ofNat_toNat (n := j) (by omega)
        refine Halts.block (b := ⟨.body l, _, _, _⟩) (s1 := s2)
          (s2 := s3.setInt (.next l) (BitVec.ofNat 64 j + 1)) hB rfl ?_ ?_
        · rw [runCode_append, g1, Option.bind_some]
          have : ¬ (2 ^ 64 ≤ j + 1) := by omega
          simp [runCode, CInstr.exec, IVal.eval, hiv3, hjn, this]
        · have := ih (j + 1) (by omega) (by omega) (.body l)
            (s3.setInt (.next l) (BitVec.ofNat 64 j + 1))
            (.inr ⟨rfl, by simp [CState.setInt, BitVec.ofNat_add]⟩)
          rw [iters_cons hlt]
          simp only [runIters, List.foldl_cons] at this ⊢
          rw [← hm1, ← hm2, ← g2]
          exact this
    · simp only [hlt, decide_false, Bool.false_eq_true, if_false]
      rw [iters_nil (by omega)]
      have := hE s2
      rwa [hm2, hm1] at this

/-! ### Every block is found under its label -/

def Label.lt (l : Nat) : Label → Prop
  | .entry => True
  | .head k | .body k | .done k => k < l

theorem Label.lt_mono {x : Label} {a b : Nat} (h : x.lt a) (hab : a ≤ b) : x.lt b := by
  cases x with
  | entry => trivial
  | _ k => exact Nat.lt_of_lt_of_le h hab

def Label.outside (cur : Label) (l : Nat) : Prop := cur.lt l ∧ (∀ k, cur ≠ .head k ∧ cur ≠ .body k)

theorem lowerStmts_labels (ss : List Stmt) (cur : Label) (pre : List CInstr) (reg tag l : Nat) :
    ∀ b ∈ lowerStmts ss cur pre reg tag l, b.label = cur ∨ ¬ b.label.lt l := by
  induction ss generalizing cur pre reg tag l with
  | nil => simp [lowerStmts]
  | cons s ss ih =>
    cases s with
    | assign a => exact ih _ _ _ _ _
    | loop iv lo hi b ln =>
      intro x hx
      simp only [lowerStmts, List.mem_cons] at hx
      rcases hx with rfl | rfl | rfl | hx
      · exact .inl rfl
      · exact .inr (by simp [Label.lt])
      · exact .inr (by simp [Label.lt])
      · refine .inr ?_
        rcases ih _ _ _ _ _ x hx with h | h
        · rw [h]; simp [Label.lt]
        · exact fun h' => h (Label.lt_mono h' (Nat.le_succ l))

theorem lowerStmts_nodup (ss : List Stmt) (cur : Label) (pre : List CInstr) (reg tag l : Nat)
    (hc : cur.outside l) : ((lowerStmts ss cur pre reg tag l).map (·.label)).Nodup := by
  induction ss generalizing cur pre reg tag l with
  | nil => simp [lowerStmts]
  | cons s ss ih =>
    cases s with
    | assign a => exact ih _ _ _ _ _ hc
    | loop iv lo hi b ln =>
      have hrest := lowerStmts_labels ss (.done l) [] (lowerBody b reg).2
        (tag + (lowerBody b reg).1.length) (l + 1)
      have hnot : ∀ x : Label, x.lt (l + 1) → x ≠ .done l →
          x ∉ (lowerStmts ss (.done l) [] (lowerBody b reg).2
            (tag + (lowerBody b reg).1.length) (l + 1)).map (·.label) := by
        intro x hx hne hmem
        obtain ⟨y, hy, rfl⟩ := List.mem_map.mp hmem
        rcases hrest y hy with h | h
        · exact hne h
        · exact h hx
      have hlt : cur.lt (l + 1) := Label.lt_mono hc.1 (Nat.le_succ l)
      have hdone : cur ≠ .done l := by
        intro h; have := hc.1; rw [h] at this; simp [Label.lt] at this
      simp only [lowerStmts, List.map_cons, List.nodup_cons, List.mem_cons, not_or]
      exact ⟨⟨(hc.2 l).1, (hc.2 l).2, hnot _ hlt hdone⟩,
        ⟨by simp, hnot _ (by simp [Label.lt]) (by simp)⟩,
        hnot _ (by simp [Label.lt]) (by simp),
        ih _ _ _ _ _ ⟨by simp [Label.lt], fun k => by simp⟩⟩

theorem find_of_nodup {f : List Block} (h : (f.map (·.label)).Nodup) {b : Block} (hb : b ∈ f) :
    f.find? (·.label = b.label) = some b := by
  induction f with
  | nil => simp at hb
  | cons x xs ih =>
    rw [List.map_cons, List.nodup_cons] at h
    rcases List.mem_cons.mp hb with rfl | hb
    · simp
    · have : x.label ≠ b.label := fun e => h.1 (e ▸ List.mem_map_of_mem hb)
      rw [List.find?_cons_of_neg (by simpa using this)]
      exact ih h.2 hb

/-! ### The whole kernel -/

theorem lowerStmts_correct (o : Ops F) (env : Env F) (hsz : ∀ n, env.size n < 2 ^ 62)
    (f : List Block) (ss : List Stmt) (hss : ∀ s ∈ ss, s.small) (cur : Label) (pre : List CInstr)
    (reg tag l : Nat) (hc : cur.outside l)
    (hf : ∀ b ∈ lowerStmts ss cur pre reg tag l, f.find? (·.label = b.label) = some b)
    (p : Label) (s s1 : CState F) (hpre : runCode o env pre s = some s1) :
    Halts o env f p cur s (run o env ss s1.mem) := by
  induction ss generalizing cur pre reg tag l p s s1 with
  | nil =>
    exact Halts.block (b := ⟨cur, none, pre, .ret⟩) (hf _ (by simp [lowerStmts])) rfl hpre rfl
  | cons st ss ih =>
    have hst := hss st (by simp)
    have hrest : ∀ s ∈ ss, s.small := fun s hs => hss s (by simp [hs])
    cases st with
    | assign a =>
      obtain ⟨s2, h1, h2, _⟩ := body_correct o env (.lit 0) trivial [a]
        (by simpa using hst) reg tag 0 (by omega) s1 rfl
      have := ih hrest cur _ _ _ l hc hf p s s2
        (by rw [runCode_append, hpre, Option.bind_some]; exact h1)
      rw [h2] at this
      exact this
    | loop iv lo hi b ln =>
      simp only [lowerStmts, List.mem_cons, forall_eq_or_imp] at hf
      obtain ⟨h1, h2, h3, h4⟩ := hf
      refine Halts.block (b := ⟨cur, none, pre, .br (.head l)⟩) h1 rfl hpre ?_
      exact loop_correct o env hsz f l lo reg tag iv hi b ln hst cur (hc.2 l).2 h2 h3
        (run o env ss)
        (fun s => ih hrest (.done l) [] _ _ (l + 1) ⟨by simp [Label.lt], fun k => by simp⟩ h4
          (.head l) s s rfl)
        _ lo (Nat.le_refl _) (by have := hst.1; omega) cur s1 (.inl ⟨rfl, rfl⟩)

theorem verified_small (k : Verified) : ∀ s ∈ k.1.body, s.small := by
  have hk := k.2
  simp only [verify, Bool.and_eq_true, List.all_eq_true] at hk
  intro s hs
  have := hk.1.1.1.1.1 s hs
  cases s with
  | assign a => simpa [Stmt.smallOk, Stmt.small, Assign.small] using this
  | loop iv lo hi b ln =>
    cases hi <;>
    · simp only [Stmt.smallOk, Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true] at this
      exact ⟨this.1.1, this.1.2, this.2⟩

/-- The graph of a verified kernel, started in any registers and any memory,
    halts without undefined behaviour in the memory the source specifies.
    The one premise is that no `WYVUInt64` argument reaches 2^62. -/
theorem lowerKernel_correct (k : Verified) (o : Ops F) (env : Env F)
    (hsz : ∀ n, env.size n < 2 ^ 62) (s : CState F) :
    ∃ fuel, execCfg o env (lowerKernel k.1.body) fuel .entry .entry s
      = some (run o env k.1.body s.mem) := by
  have h0 : Label.entry.outside 0 := ⟨trivial, fun k => by simp⟩
  exact lowerStmts_correct o env hsz _ k.1.body (verified_small k) .entry [] 0 0 0 h0
    (fun _ hb => find_of_nodup (lowerStmts_nodup _ _ _ _ _ _ h0) hb) .entry s s rfl

end Wyve
