import Wyve.Transpose
import Wyve.Proofs.Outer
/-
  Through the tiles or by the loops: the same transposed block.
-/
namespace Wyve
open Sme

/-- `H` rows of `K` at `a`, to become `K` rows of `H` at `b`. -/
structure Turn where
  (H K : Nat)
  (a b : Loc)
  m : Mem Cell

namespace Turn
open Patch
variable (B : Turn)

def atA (i p : Nat) : Loc := B.a.up (i * B.K + p)
def atB (p i : Nat) : Loc := B.b.up (p * B.H + i)

/-- Memory when the elements in `d` have been moved, and nothing else changed. -/
structure Stage (d : Nat → Nat → Bool) (m : Mem Cell) : Prop where
  size : m.size = B.m.size
  next : m.next = B.m.next
  out : m.out = B.m.out
  done : ∀ p i, p < B.K → i < B.H →
    m.get (B.atB p i) = if d p i then GTy.f32.toCell (GTy.f32.ofCell (B.m.get (B.atA i p))) else B.m.get (B.atB p i)
  rest : ∀ l, (∀ p i, p < B.K → i < B.H → l ≠ B.atB p i) → m.get l = B.m.get l

structure Good : Prop where
  va : ∀ i p, i < B.H → p < B.K → B.m.valid (B.atA i p) = true
  vb : ∀ p i, p < B.K → i < B.H → B.m.valid (B.atB p i) = true
  ne : ∀ i p p' i', i < B.H → p < B.K → p' < B.K → i' < B.H → B.atA i p ≠ B.atB p' i'

variable {B}

theorem Stage.congr {d d' : Nat → Nat → Bool} {m : Mem Cell} (h : B.Stage d m)
    (e : ∀ p i, p < B.K → i < B.H → d p i = d' p i) : B.Stage d' m :=
  ⟨h.size, h.next, h.out, fun p i hp hi => by rw [h.done p i hp hi, e p i hp hi], h.rest⟩

theorem Stage.zero : B.Stage (fun _ _ => false) B.m := ⟨rfl, rfl, rfl, fun _ _ _ _ => rfl, fun _ _ => rfl⟩

theorem Stage.unique {d : Nat → Nat → Bool} {m m' : Mem Cell} (h : B.Stage d m)
    (h' : B.Stage d m') : m = m' := by
  refine Mem.ext' (fun l => ?_) (h.size.trans h'.size.symm) (h.next.trans h'.next.symm) (h.out.trans h'.out.symm)
  by_cases e : ∃ p i, p < B.K ∧ i < B.H ∧ l = B.atB p i
  · obtain ⟨p, i, hp, hi, rfl⟩ := e
    rw [h.done p i hp hi, h'.done p i hp hi]
  · have e : ∀ p i, p < B.K → i < B.H → l ≠ B.atB p i := fun p i hp hi he => e ⟨p, i, hp, hi, he⟩
    rw [h.rest l e, h'.rest l e]

theorem Stage.valid {d : Nat → Nat → Bool} {m : Mem Cell} (h : B.Stage d m) (l : Loc) :
    m.valid l = B.m.valid l := by simp only [Mem.valid, h.size]

theorem Stage.source (g : B.Good) {d : Nat → Nat → Bool} {m : Mem Cell} (h : B.Stage d m) {i p : Nat}
    (hi : i < B.H) (hp : p < B.K) : m.get (B.atA i p) = B.m.get (B.atA i p) :=
  h.rest _ fun p' i' hp' hi' => g.ne i p p' i' hi hp hp' hi'

theorem atB_inj {p i p' i' : Nat} (hi : i < B.H) (hi' : i' < B.H) (h : B.atB p i = B.atB p' i') :
    p = p' ∧ i = i' :=
  cell_inj (S := B.H) (T := 0) (C := B.H) (by omega) hi hi' (by have := up_inj h; omega)

/-! ### The loops -/

structure Env (B : Turn) (u : Trans) (env : GEnv) : Prop where
  a : env.ptr u.a = B.a
  b : env.ptr u.out = B.b
  la : (env.size u.la).toNat = B.H * B.K
  lb : (env.size u.lo).toNat = B.K * B.H
  sa : B.H * B.K < 2 ^ 62

def upTo (p i : Nat) : Nat → Nat → Bool := fun p' i' => p' < p ∨ (p' = p ∧ i' < i)

theorem step_eval {o : FOps} (g : B.Good) {u : Trans} {env : GEnv} (he : B.Env u env) {call : CallSem} {n p i : Nat}
    (hp : p < B.K) (hi : i < B.H) {f : Frame} (st : Still env f) (er : (f.vars.get .u64 u.rows).toNat = B.H)
    (ec : (f.vars.get .u64 u.cols).toNat = B.K) (ep : (f.vars.get .u64 u.p).toNat = p)
    (ei : (f.vars.get .u64 u.i).toNat = i) (hs : B.Stage (upTo p i) f.mem) :
    ∃ m, u.step.eval o call n f = some (.norm { f with mem := m }) ∧ B.Stage (upTo p (i + 1)) m := by
  have ha := row_lt hi hp
  have hb := row_lt hp hi
  have sa := he.sa
  have sb : B.K * B.H < 2 ^ 62 := by rw [Nat.mul_comm]; exact sa
  have e1 := at_eval (o := o) ei ec ep (by omega)
  have e2 := at_eval (o := o) ep er ei (by omega)
  have a1 := access_ok st he.la sa ha he.a (by rw [hs.valid]; exact g.va i p hi hp)
  have a2 := access_ok st he.lb sb hb he.b (by rw [hs.valid]; exact g.vb p i hp hi)
  have g1 : f.mem.get (B.a.up (i * B.K + p)) = B.m.get (B.atA i p) := hs.source g hi hp
  refine ⟨f.mem.set (B.atB p i) (GTy.f32.toCell (GTy.f32.ofCell (B.m.get (B.atA i p)))), ?_, hs.size, hs.next, hs.out, fun p' i' hp' hi' => ?_, fun l hl => ?_⟩
  · simp only [Trans.step, GS.eval, GE.eval, e1, e2, a1, a2, bind, Except.bind, pure, Except.pure,
      Res.ofExcept, g1]
    rfl
  · by_cases e : B.atB p' i' = B.atB p i
    · obtain ⟨rfl, rfl⟩ := atB_inj hi' hi e
      simp [Mem.set, upTo]
    · have : ¬(p' = p ∧ i' = i) := fun h => e (by rw [h.1, h.2])
      simp only [Mem.set, e, if_false]
      rw [hs.done p' i' hp' hi']
      congr 1
      simp only [upTo, decide_eq_true_eq, eq_iff_iff]
      omega
  · simp only [Mem.set, hl p i hp hi, if_false]; exact hs.rest l hl

theorem body_eval {o : FOps} (g : B.Good) {u : Trans} {env : GEnv} (he : B.Env u env) {call : CallSem} {n : Nat}
    (hu : u.p ≠ u.i) (hr : u.rows ≠ u.p ∧ u.rows ≠ u.i) (hc : u.cols ≠ u.p ∧ u.cols ≠ u.i)
    (hK : B.K < n) (hH : B.H < n) {f : Frame} (st : Still env f) (er : (f.vars.get .u64 u.rows).toNat = B.H)
    (ec : (f.vars.get .u64 u.cols).toNat = B.K) (hm : f.mem = B.m) :
    ∃ f', u.body.eval o call n f = some (.norm f') ∧ B.Stage (fun _ _ => true) f'.mem := by
  have bK : B.K < 2 ^ 64 := by rw [← ec]; exact BitVec.isLt _
  have bH : B.H < 2 ^ 64 := by rw [← er]; exact BitVec.isLt _
  have keep {x y : String} {f : Frame} {k : Nat} (v : BitVec 64) (h : y ≠ x)
      (e : (f.vars.get .u64 y).toNat = k) : ((f.vars.set .u64 x v).get .u64 y).toNat = k :=
    (congrArg BitVec.toNat (get_set_ne (t := .u64) v h)).trans e
  obtain ⟨f', e, h⟩ := count_eval (o := o) (call := call) (iv := u.p) (hi := u.cols)
    (b := .count u.i u.rows u.step)
    (fun p f => (Still env f ∧ (f.vars.get .u64 u.rows).toNat = B.H) ∧ (f.vars.get .u64 u.cols).toNat = B.K ∧ B.Stage (upTo p 0) f.mem)
    hK bK (fun _ _ h => h.2.1) (fun _ _ v h => ⟨⟨h.1.1, keep v hr.1 h.1.2⟩, keep v hc.1 h.2.1, h.2.2⟩)
    (fun p f hp h ep => by
      obtain ⟨f', e, h⟩ := count_eval (o := o) (call := call) (iv := u.i) (hi := u.rows) (b := u.step)
        (fun i f => (Still env f ∧ (f.vars.get .u64 u.rows).toNat = B.H) ∧ (f.vars.get .u64 u.cols).toNat = B.K ∧
          (f.vars.get .u64 u.p).toNat = p ∧ B.Stage (upTo p i) f.mem)
        hH bH (fun _ _ h => h.1.2)
        (fun _ _ v h => ⟨⟨h.1.1, keep v hr.2 h.1.2⟩, keep v hc.2 h.2.1, keep v hu h.2.2.1, h.2.2.2⟩)
        (fun i f hi h ei => by
          obtain ⟨m, e, hs⟩ := step_eval (o := o) g he (call := call) (n := n) hp hi h.1.1 h.1.2 h.2.1 h.2.2.1 ei h.2.2.2
          exact ⟨_, e, ei, h.1, h.2.1, h.2.2.1, hs⟩)
        f ⟨h.1, h.2.1, ep, h.2.2⟩
      refine ⟨f', e, h.2.2.1, h.1, h.2.1, h.2.2.2.congr fun p' i' _ hi' => ?_⟩
      simp only [upTo, decide_eq_decide]; omega)
    f ⟨⟨st, er⟩, ec, by rw [hm]; exact Stage.zero.congr fun p i _ _ => by simp [upTo]⟩
  exact ⟨f', e, h.2.2.congr fun p i hp _ => by simp [upTo, hp]⟩

/-! ### The tiles -/

structure Args (B : Turn) (u : Trans) (x : Ctx) : Prop where
  rows : x.arg u.rows = B.H
  cols : x.arg u.cols = B.K
  a : x.ptr u.a = B.a
  b : x.ptr u.out = B.b
  hH : B.H ≤ 2 * x.w

theorem Args.at {u : Trans} {x : Ctx} (h : B.Args u x) (i : Nat) : B.Args u { x with up := i } :=
  ⟨h.rows, h.cols, h.a, h.b, h.hH⟩

/-- The tiles hold the first `n` rows of chunk `t`. -/
def Tiles (B : Turn) (w t n : Nat) (za : Nat → Nat → Nat → BitVec 32) : Prop :=
  ∀ q r c, q < 2 → r < w → c < w → q * w + r < n → q * w + r < B.H → t * w + c < B.K →
    za q r c = GTy.f32.ofCell (B.m.get (B.atA (q * w + r) (t * w + c)))

theorem min_cases (a b : Nat) : (Nat.min a b = a ∧ a ≤ b) ∨ (Nat.min a b = b ∧ b ≤ a) := by
  simp only [Nat.min_def]; split <;> omega

theorem fill_exec {o : FOps} (g : B.Good) {u : Trans} {x : Ctx} (h : B.Args u x) (q t : Nat) (hq : q < 2) (s : St)
    {d : Nat → Nat → Bool} (hm : B.Stage d s.mem) (ht : B.Tiles x.w t (q * x.w) s.za) :
    ∃ s', (u.fill q).exec o x t s = some s' ∧ s'.mem = s.mem ∧ B.Tiles x.w t ((q + 1) * x.w) s'.za := by
  let y : Ctx := { x with up := t }
  let op : Op := .loadRow q .i ⟨.mul .up .vl, .arg u.cols⟩ u.a
    (.add (.mul (.add (half q) .i) (.arg u.cols)) (.mul .up .vl))
  obtain ⟨s', e, h1, h2⟩ := times_inv (f := op.exec o y) (n := Nat.min (B.H - q * x.w) x.w) (s := s)
    (fun k s' => s'.mem = s.mem ∧ B.Tiles x.w t (q * x.w + k) s'.za) ⟨rfl, ht⟩ (fun k s' hk hs => by
      have hk' : k < B.H - q * x.w ∧ k < x.w := Nat.lt_min.mp hk
      have hrow : q * x.w + k < B.H := by omega
      let l : Loc := (x.ptr u.a).up ((q * x.w + k) * x.arg u.cols + t * x.w)
      let on : Nat → Bool := fun c => t * x.w + c < x.arg u.cols
      have cell (c : Nat) : l.up c = B.atA (q * x.w + k) (t * x.w + c) := by
        simp only [l]; rw [up_up, h.a, h.cols, Nat.add_assoc]; rfl
      have ok : lanesOk s'.mem x.w on l = true := lanesOk_iff fun c _ hc => by
        rw [cell, hs.1, hm.valid]
        exact g.va _ _ hrow (by simpa only [on, h.cols, decide_eq_true_eq] using hc)
      refine ⟨{ s' with za := (fun t' r' => if t' = q ∧ r' = k then lanes s'.mem on l else s'.za t' r') },
        if_pos ⟨hk'.2, ok⟩, hs.1, ?_⟩
      intro q' r c hq' hr hc hn hR hC
      show (if q' = q ∧ r = k then lanes s'.mem on l else s'.za q' r) c = _
      by_cases e : q' = q ∧ r = k
      · obtain ⟨rfl, rfl⟩ := e
        rw [if_pos ⟨rfl, rfl⟩]
        have : on c = true := by simpa only [on, h.cols, decide_eq_true_eq] using hC
        simp only [lanes, this, if_true]
        rw [cell, hs.1, hm.source g hR hC]
      · rw [if_neg e]
        refine hs.2 q' r c hq' hr hc ?_ hR hC
        have : (q' = 0 ∨ q' = 1) ∧ (q = 0 ∨ q = 1) := by omega
        rcases this with ⟨rfl | rfl, rfl | rfl⟩ <;> omega)
  refine ⟨s', ?_, h1, fun q' r c hq' hr hc hn hR hC => h2 q' r c hq' hr hc ?_ hR hC⟩
  · simp only [Trans.fill, Code.exec, Ix.eval, half, h.rows]; exact e
  · have := min_cases (B.H - q * x.w) x.w
    have : (q' = 0 ∨ q' = 1) ∧ (q = 0 ∨ q = 1) := by omega
    rcases this with ⟨rfl | rfl, rfl | rfl⟩ <;> omega

theorem drain_exec {o : FOps} (g : B.Good) {u : Trans} {x : Ctx} (h : B.Args u x) (t : Nat) (s : St)
    (ht : B.Tiles x.w t (2 * x.w) s.za) (hm : B.Stage (fun p _ => p < t * x.w) s.mem) :
    ∃ s', u.drain.exec o x t s = some s' ∧ B.Stage (fun p _ => p < (t + 1) * x.w) s'.mem := by
  let y : Ctx := { x with up := t }
  obtain ⟨s', e, _, h2⟩ := times_inv (f := (Code.seq (.op (u.drainOp 0)) (.op (u.drainOp 1))).exec o y)
    (n := Nat.min (B.K - t * x.w) x.w) (s := s)
    (fun k s' => s'.za = s.za ∧ B.Stage (fun p _ => p < t * x.w + k) s'.mem) ⟨rfl, hm⟩ (fun k s' hk hs => by
      have hk' : k < B.K - t * x.w ∧ k < x.w := Nat.lt_min.mp hk
      have hrow : t * x.w + k < B.K := by omega
      let l (q : Nat) : Loc := (x.ptr u.out).up ((t * x.w + k) * x.arg u.rows + q * x.w)
      let on (q : Nat) : Nat → Bool := fun c => q * x.w + c < x.arg u.rows
      have on' (q c : Nat) : on q c = true ↔ q * x.w + c < B.H := by simp only [on, h.rows, decide_eq_true_eq]
      have cell (q c : Nat) : (l q).up c = B.atB (t * x.w + k) (q * x.w + c) := by
        simp only [l]; rw [up_up, h.b, h.rows, Nat.add_assoc]; rfl
      have ok (m : Mem Cell) (e : m.size = B.m.size) (q : Nat) : lanesOk m x.w (on q) (l q) = true :=
        lanesOk_iff fun c _ hc => by
          rw [cell]; simp only [Mem.valid, e]; exact g.vb _ _ hrow ((on' q c).mp hc)
      let m1 := writeLanes s'.mem x.w (on 0) (l 0) (fun r => s'.za 0 r k)
      let m2 := writeLanes m1 x.w (on 1) (l 1) (fun r => s'.za 1 r k)
      have e1 : (u.drainOp 0).exec o y k s' = some { s' with mem := m1 } := if_pos ⟨hk'.2, ok _ hs.2.size 0⟩
      have e2 : (u.drainOp 1).exec o y k { s' with mem := m1 } = some { s' with mem := m2 } :=
        if_pos ⟨hk'.2, ok m1 hs.2.size 1⟩
      refine ⟨{ s' with mem := m2 }, by simp only [Code.exec, e1, Option.bind, e2], hs.1, hs.2.size, hs.2.next, hs.2.out, ?_, ?_⟩
      · intro p i hp hi
        show m2.get _ = _
        by_cases e : p = t * x.w + k
        · subst e
          rw [if_pos (by simp)]
          have hH := h.hH
          by_cases c : i < x.w
          · have a0 := cell 0 i
            rw [show 0 * x.w + i = i by omega] at a0
            rw [write_miss (fun c' _ hc' e' => by
              rw [cell] at e'
              have := (atB_inj hi ((on' _ _).mp hc') e').2; omega), ← a0,
              write_hit c ((on' _ _).mpr (by omega))]
            have := ht 0 i k (by omega) c hk'.2 (by omega) (by omega) hrow
            rw [show 0 * x.w + i = i by omega] at this
            rw [hs.1]; exact congrArg GTy.f32.toCell this
          · have ej : 1 * x.w + (i - x.w) = i := by omega
            have a1 := cell 1 (i - x.w)
            rw [ej] at a1
            rw [← a1, write_hit (by omega) ((on' _ _).mpr (by omega))]
            have := ht 1 (i - x.w) k (by omega) (by omega) hk'.2 (by omega) (by omega) hrow
            rw [ej] at this
            rw [hs.1]; exact congrArg GTy.f32.toCell this
        · rw [write_miss (fun c' _ hc' e' => by rw [cell] at e'; exact e (atB_inj hi ((on' _ _).mp hc') e').1),
            write_miss (fun c' _ hc' e' => by rw [cell] at e'; exact e (atB_inj hi ((on' _ _).mp hc') e').1),
            hs.2.done p i hp hi]
          congr 1
          simp only [decide_eq_true_eq, eq_iff_iff]; omega
      · intro q hq
        show m2.get _ = _
        rw [write_miss (fun c' _ hc' e' => by rw [cell] at e'; exact hq _ _ hrow ((on' _ _).mp hc') e'),
          write_miss (fun c' _ hc' e' => by rw [cell] at e'; exact hq _ _ hrow ((on' _ _).mp hc') e')]
        exact hs.2.rest q hq)
  refine ⟨s', by simp only [Trans.drain, Code.exec, Ix.eval, h.cols]; exact e, h2.congr fun p _ hp _ => ?_⟩
  have := min_cases (B.K - t * x.w) x.w
  have : (t + 1) * x.w = t * x.w + x.w := Nat.succ_mul _ _
  simp only [decide_eq_decide]; omega

theorem code_exec {o : FOps} (g : B.Good) {u : Trans} {x : Ctx} (h : B.Args u x) (s : St) (hm : s.mem = B.m) :
    ∃ s', u.code.exec o x 0 s = some s' ∧ B.Stage (fun _ _ => true) s'.mem := by
  obtain ⟨s', e, h1⟩ := times_inv (f := (Code.seq (u.fill 0) (.seq (u.fill 1) u.drain)).exec o { x with up := 0 })
    (n := (B.K + (x.w - 1)) / x.w) (s := s) (fun t s => B.Stage (fun p _ => p < t * x.w) s.mem)
    (by show B.Stage _ s.mem; rw [hm]; exact Stage.zero.congr fun _ _ _ _ => by simp) (fun t s _ hs => by
      have h := h.at 0
      obtain ⟨s1, e1, m1, t1⟩ := fill_exec (o := o) g h 0 t (by omega) s hs (fun _ _ _ _ _ _ hn => by omega)
      obtain ⟨s2, e2, m2, t2⟩ := fill_exec (o := o) g h 1 t (by omega) s1 (by rw [m1]; exact hs) (by simpa using t1)
      obtain ⟨s3, e3, m3⟩ := drain_exec (o := o) g h t s2 t2 (by rw [m2, m1]; exact hs)
      exact ⟨s3, by simp only [Code.exec] at e1 e2 e3 ⊢; rw [e1, Option.bind, e2, Option.bind, e3], m3⟩)
  refine ⟨s', by simp only [Trans.code, Code.exec, Ix.eval, h.cols]; simp only [Code.exec] at e; exact e,
    h1.congr fun p i hp hi => ?_⟩
  -- with no lanes there are no rows either
  have hw : 0 < x.w := by have := h.hH; omega
  have d := Nat.div_add_mod (B.K + (x.w - 1)) x.w
  have r := Nat.mod_lt (B.K + (x.w - 1)) hw
  rw [Nat.mul_comm] at d
  simp only [decide_eq_true_eq]
  omega

end Turn

/-! ### A call -/

def TransFn.turn (k : TransFn) (vs : List ArgV) (m : Mem Cell) : Turn :=
  let env := bindEnv k.fn.names vs
  { H := (argSize k.fn.names vs k.u.rows).toNat, K := (argSize k.fn.names vs k.u.cols).toNat,
    a := env.ptr k.u.a, b := env.ptr k.u.out, m }

/-- What `@noalias` on the output promises. -/
def Turn.Apart (B : Turn) : Prop :=
  ∀ i p p' i', i < B.H → p < B.K → p' < B.K → i' < B.H → B.atA i p ≠ B.atB p' i'

/-- **Turning a block in the tiles does what the source says**, on the same terms
    as `outer_correct`. -/
theorem transpose_correct (p : Prog) (o : FOps) (k : TransFn) (f : String) (hl : p.lookup f = some (.fn k.fn))
    (vs : List ArgV) (m : Mem Cell) (w : Nat)
    (hf : (bindEnv k.fn.names vs).Fits k.fn.bounds m)
    (hg : k.u.guard.holds (k.fn.ctx vs w) = true) (ha : (k.turn vs m).Apart) :
    ∃ m', (∀ s : St, s.mem = m → ∃ s', k.u.code.exec o (k.fn.ctx vs w) 0 s = some s' ∧ s'.mem = m') ∧
      ∃ N, ∀ n, N ≤ n → p.call o n f vs m = some (.ok (none, m')) := by
  have side := k.side
  simp only [Trans.sideOk, Bool.and_eq_true, List.isEmpty_iff, Option.isNone_iff_eq_none, decide_eq_true_eq,
    bne_iff_ne, List.all_eq_true] at side
  obtain ⟨⟨hh, hgv⟩, side⟩ := side
  obtain ⟨⟨⟨⟨⟨⟨⟨⟨hb, hr⟩, ma⟩, mo⟩, fa⟩, fo⟩, _⟩, npi⟩, nx⟩ := side
  simp only [Trans.guard, Guard.holds, List.all_cons, List.all_nil, Bool.and_true, decide_eq_true_eq, Ix.eval, Fn.ctx] at hg
  obtain ⟨sa, a1, a2, a3, a4⟩ := hf _ _ ma
  obtain ⟨sb, b1, b2, b3, b4⟩ := hf _ _ mo
  have ea := product_size fa a4
  have eb := product_size fo b4
  have good : (k.turn vs m).Good :=
    { va := fun i p hi hp => inside a1 a2 a3 (by rw [ea]; exact Patch.row_lt hi hp)
      vb := fun p i hp hi => inside b1 b2 b3 (by rw [eb]; exact Patch.row_lt hp hi)
      ne := ha }
  have env : (k.turn vs m).Env k.u (bindEnv k.fn.names vs) := ⟨rfl, rfl, ea, eb, ea ▸ a4⟩
  have var (x : String) : ((bindVars k.fn.names vs).get .u64 x).toNat = (argSize k.fn.names vs x).toNat :=
    congrArg BitVec.toNat (bindVars_u64 _ _ _)
  have xr := nx k.u.rows (by simp)
  have xc := nx k.u.cols (by simp)
  have args : (k.turn vs m).Args k.u (k.fn.ctx vs w) := ⟨rfl, rfl, rfl, rfl, hg⟩
  obtain ⟨s0, _, st⟩ := Turn.code_exec (o := o) good args ⟨fun _ _ => 0, fun _ _ _ => 0, m⟩ rfl
  refine ⟨s0.mem, fun s hs => ?_, (k.turn vs m).K + (k.turn vs m).H + 2, fun n hn => ?_⟩
  · obtain ⟨s', e, st'⟩ := Turn.code_exec (o := o) good args s hs
    exact ⟨s', e, st'.unique st⟩
  · obtain ⟨n, rfl⟩ : ∃ n', n = n' + 1 := ⟨n - 1, by omega⟩
    obtain ⟨f', e, st'⟩ := Turn.body_eval (o := o) good env (call := Prog.call o p n) (n := n + 1) npi xr xc
      (by omega) (by omega) (f := { vars := bindVars k.fn.names vs, mem := m, env := bindEnv k.fn.names vs, gone := boundIn k.fn.body.binds })
      (still_start (by rw [k.shape]; rfl) _ _ _) (var _) (var _) rfl
    exact call_plain hl hb hr hgv hh k.shape e (st'.unique st)

end Wyve
