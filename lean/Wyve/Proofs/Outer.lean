import Wyve.Outer
import Wyve.Proofs.Store
import Wyve.Proofs.Fn
/-
  The matrix unit computes exactly what the three loops say: same operations,
  same order for every element of `c`, so the same bits.
-/
namespace Wyve
open Sme

/-- The sizes, places and starting memory of one block. -/
structure Patch where
  (R C D S T : Nat)
  (a b c : Loc)
  m : Mem Cell

namespace Patch
variable (B : Patch) (o : FOps)

def atA (p i : Nat) : Loc := B.a.up (p * B.R + i)
def atB (p j : Nat) : Loc := B.b.up (p * B.C + j)
def atC (i j : Nat) : Loc := B.c.up (i * B.S + B.T + j)

/-- The cell of `c[i][j]` after `n` steps of `p`. -/
def acc (i j : Nat) : Nat → Cell
  | 0 => B.m.get (B.atC i j)
  | n + 1 => GTy.f32.toCell (o.fma (GTy.f32.ofCell (B.m.get (B.atA n i))) (GTy.f32.ofCell (B.m.get (B.atB n j)))
      (GTy.f32.ofCell (acc i j n)))

/-- Memory when element `(i, j)` has had `t i j` steps, and nothing else changed. -/
structure Stage (t : Nat → Nat → Nat) (m : Mem Cell) : Prop where
  size : m.size = B.m.size
  next : m.next = B.m.next
  out : m.out = B.m.out
  done : ∀ i j, i < B.R → j < B.C → m.get (B.atC i j) = B.acc o i j (t i j)
  rest : ∀ l, (∀ i j, i < B.R → j < B.C → l ≠ B.atC i j) → m.get l = B.m.get l

/-- What the bounds, `@noalias` and the guard give. -/
structure Good : Prop where
  fit : B.T + B.C ≤ B.S
  va : ∀ p i, p < B.D → i < B.R → B.m.valid (B.atA p i) = true
  vb : ∀ p j, p < B.D → j < B.C → B.m.valid (B.atB p j) = true
  vc : ∀ i j, i < B.R → j < B.C → B.m.valid (B.atC i j) = true
  na : ∀ p i i' j', p < B.D → i < B.R → i' < B.R → j' < B.C → B.atA p i ≠ B.atC i' j'
  nb : ∀ p j i' j', p < B.D → j < B.C → i' < B.R → j' < B.C → B.atB p j ≠ B.atC i' j'

variable {B o}

theorem Stage.congr {t t' : Nat → Nat → Nat} {m : Mem Cell} (h : B.Stage o t m)
    (e : ∀ i j, i < B.R → j < B.C → t i j = t' i j) : B.Stage o t' m :=
  ⟨h.size, h.next, h.out, fun i j hi hj => by rw [h.done i j hi hj, e i j hi hj], h.rest⟩

theorem cell_float (v : BitVec 32) : GTy.f32.ofCell (GTy.f32.toCell v) = v := by
  simp only [GTy.ofCell, GTy.toCell]; rw [BitVec.setWidth_setWidth_of_le _ (by omega)]; simp

/-- After a step the cell holds a float and nothing else. -/
theorem acc_float (i j : Nat) {n : Nat} (h : 0 < n) : GTy.f32.toCell (GTy.f32.ofCell (B.acc o i j n)) = B.acc o i j n := by
  cases n with
  | zero => omega
  | succ n => simp only [acc, cell_float]

theorem Stage.zero : B.Stage o (fun _ _ => 0) B.m := ⟨rfl, rfl, rfl, fun _ _ _ _ => rfl, fun _ _ => rfl⟩

theorem Stage.unique {t : Nat → Nat → Nat} {m m' : Mem Cell} (h : B.Stage o t m)
    (h' : B.Stage o t m') : m = m' := by
  refine Mem.ext' (fun l => ?_) (h.size.trans h'.size.symm) (h.next.trans h'.next.symm) (h.out.trans h'.out.symm)
  by_cases e : ∃ i j, i < B.R ∧ j < B.C ∧ l = B.atC i j
  · obtain ⟨i, j, hi, hj, rfl⟩ := e
    rw [h.done i j hi hj, h'.done i j hi hj]
  · have e : ∀ i j, i < B.R → j < B.C → l ≠ B.atC i j := fun i j hi hj he => e ⟨i, j, hi, hj, he⟩
    rw [h.rest l e, h'.rest l e]

theorem Stage.valid {t : Nat → Nat → Nat} {m : Mem Cell} (h : B.Stage o t m) (l : Loc) :
    m.valid l = B.m.valid l := by simp only [Mem.valid, h.size]

theorem cell_inj {S T C i j i' j' : Nat} (hS : T + C ≤ S) (hj : j < C) (hj' : j' < C)
    (h : i * S + T + j = i' * S + T + j') : i = i' ∧ j = j' := by
  rcases Nat.lt_trichotomy i i' with g | g | g
  · have := Nat.mul_le_mul_right S (show i + 1 ≤ i' from g)
    rw [Nat.succ_mul] at this; omega
  · subst g; omega
  · have := Nat.mul_le_mul_right S (show i' + 1 ≤ i from g)
    rw [Nat.succ_mul] at this; omega

theorem up_inj {l : Loc} {a b : Nat} (h : l.up a = l.up b) : a = b := by
  simp only [Loc.up, Prod.mk.injEq, true_and] at h; omega

theorem atC_inj (g : B.Good) {i j i' j' : Nat} (hj : j < B.C) (hj' : j' < B.C)
    (h : B.atC i j = B.atC i' j') : i = i' ∧ j = j' := cell_inj g.fit hj hj' (up_inj h)

/-! ### The loops -/

theorem get_set_ne {s : Store String} {t t' : GTy} {x y : String} (v : t.den) (h : y ≠ x) :
    (s.set t x v).get t' y = s.get t' y := by
  exact Store.get_set_ne _ _ _ _ _ _ h

theorem get_set_eq {s : Store String} {t : GTy} {x : String} (v : t.den) :
    (s.set t x v).get t x = v := Store.get_set _ _ _ _

/-- A counting loop, given what its body does to an invariant that does not
    mention the counter. -/
theorem count_eval {call : CallSem} {n : Nat} {iv hi : String} {b : GS} {H : Nat}
    (P : Nat → Frame → Prop) (hn : H < n) (hH : H < 2 ^ 64)
    (hP : ∀ k f, P k f → (f.vars.get .u64 hi).toNat = H)
    (hset : ∀ k f v, P k f → P k { f with vars := f.vars.set .u64 iv v })
    (hb : ∀ k f, k < H → P k f → (f.vars.get .u64 iv).toNat = k →
      ∃ f', b.eval o call n f = some (.norm f') ∧ (f'.vars.get .u64 iv).toNat = k ∧ P (k + 1) f')
    (f : Frame) (h0 : P 0 f) :
    ∃ f', (GS.count iv hi b).eval o call n f = some (.norm f') ∧ P H f' := by
  have key : ∀ d k f g, k + d = H → d < g → P k f → (f.vars.get .u64 iv).toNat = k →
      ∃ f', loop (fun f => (GE.ucmp .lt (.var .u64 iv) (.var .u64 hi)).eval o f)
        ((GS.seq b (.set .u64 iv (.ubin .add (.var .u64 iv) (.u64 1)))).eval o call n) g f = some (.norm f') ∧ P H f' := by
    intro d
    induction d with
    | zero =>
      intro k f g hk hg hf hv
      obtain ⟨g, rfl⟩ : ∃ g', g = g' + 1 := ⟨g - 1, by omega⟩
      refine ⟨f, ?_, by simpa [show k = H by omega] using hf⟩
      have h1 := hP k f hf
      simp only [loop, GE.eval, compare, Cmp.int, bind, Except.bind, pure, Except.pure]
      rw [show decide (((f.vars.get .u64 iv).toNat : Int) < ((f.vars.get .u64 hi).toNat : Int)) = false from by
        rw [h1, hv]; simp; omega]
    | succ d ih =>
      intro k f g hk hg hf hv
      obtain ⟨g, rfl⟩ : ∃ g', g = g' + 1 := ⟨g - 1, by omega⟩
      have h1 := hP k f hf
      obtain ⟨f', e, hv', hf'⟩ := hb k f (by omega) hf hv
      have hs := hset (k + 1) f' (BitVec.ofNat 64 (k + 1)) hf'
      obtain ⟨r, er, hr⟩ := ih (k + 1) _ g (by omega) (by omega) hs (by
        show ((f'.vars.set .u64 iv (BitVec.ofNat 64 (k + 1))).get .u64 iv).toNat = k + 1
        rw [get_set_eq]
        exact Nat.mod_eq_of_lt (by omega))
      refine ⟨r, ?_, hr⟩
      rw [loop]
      have hc : (GE.ucmp .lt (.var .u64 iv) (.var .u64 hi)).eval o f = .ok true := by
        simp only [GE.eval, compare, Cmp.int, bind, Except.bind, pure, Except.pure]
        rw [h1, hv]; simp; omega
      rw [hc]
      have hq : (GS.seq b (.set .u64 iv (.ubin .add (.var .u64 iv) (.u64 1)))).eval o call n f =
          some (.norm { f' with vars := f'.vars.set .u64 iv (BitVec.ofNat 64 (k + 1)) }) := by
        have one : (1 : BitVec 64).toNat = 1 := rfl
        simp only [GS.eval, e, GE.eval, arith, IOp.u64, bind, Except.bind, pure, Except.pure, hv', one,
          show k + 1 < 2 ^ 64 by omega, if_true, Res.ofExcept]
      simp only [hq]
      exact er
  obtain ⟨f', e, h⟩ := key H 0 { f with vars := f.vars.set .u64 iv (BitVec.ofNat 64 0) } n (by omega) hn
    (hset 0 f _ h0) (by show ((f.vars.set .u64 iv (BitVec.ofNat 64 0)).get .u64 iv).toNat = 0; rw [get_set_eq]; rfl)
  refine ⟨f', ?_, h⟩
  simp only [GS.count, GS.eval, GE.eval, bind, Except.bind, pure, Except.pure, Res.ofExcept]
  exact e

theorem at_eval {f : Frame} {x y z : String} {X Y Z : Nat}
    (hx : (f.vars.get .u64 x).toNat = X) (hy : (f.vars.get .u64 y).toNat = Y)
    (hz : (f.vars.get .u64 z).toNat = Z) (h : X * Y + Z < 2 ^ 64) :
    (GE.at x y z).eval o f = .ok (BitVec.ofNat 64 (X * Y + Z)) := by
  have h' : X * Y < 2 ^ 64 := by omega
  simp only [GE.at, GE.eval, arith, IOp.u64, bind, Except.bind, hx, hy, h', if_true, BitVec.toNat_ofNat,
    Nat.mod_eq_of_lt h', hz, h]

/-- The arrays of `f` are those of `env`, all of them there. -/
def Still (env : GEnv) (f : Frame) : Prop := f.env = env ∧ ∀ x, f.gone x = false

theorem access_ok {env : GEnv} {f : Frame} (still : Still env f) {arr len : String} {k N : Nat} {l : Loc}
    (hN : (env.size len).toNat = N) (hs : N < 2 ^ 62) (hk : k < N) (hl : env.ptr arr = l)
    (hv : f.mem.valid (l.up k) = true) : f.at arr len (BitVec.ofNat 64 k) = .ok (l.up k) := by
  have e : (BitVec.ofNat 64 k).toNat = k := Nat.mod_eq_of_lt (by omega)
  simp only [Frame.at, still.2, still.1, Bool.false_eq_true, if_false, access, e, hN, hk, if_true, hl]
  rw [if_pos ⟨by omega, hv⟩]; rfl

/-- The environment and variables describe the block. -/
structure Env (B : Patch) (u : Outer) (env : GEnv) : Prop where
  a : env.ptr u.a = B.a
  b : env.ptr u.b = B.b
  c : env.ptr u.c = B.c
  la : (env.size u.la).toNat = B.D * B.R
  lb : (env.size u.lb).toNat = B.D * B.C
  lc : (env.size u.lc).toNat = B.R * B.S
  sa : B.D * B.R < 2 ^ 62
  sb : B.D * B.C < 2 ^ 62
  sc : B.R * B.S < 2 ^ 62

structure Vars (B : Patch) (u : Outer) (env : GEnv) (f : Frame) : Prop where
  still : Still env f
  rows : (f.vars.get .u64 u.rows).toNat = B.R
  cols : (f.vars.get .u64 u.cols).toNat = B.C
  depth : (f.vars.get .u64 u.depth).toNat = B.D
  stride : (f.vars.get .u64 u.stride).toNat = B.S
  col : (f.vars.get .u64 u.col).toNat = B.T

theorem Vars.set {u : Outer} {env : GEnv} {f : Frame} (h : B.Vars u env f) {x : String} (v : BitVec 64)
    (hx : ∀ y ∈ [u.rows, u.cols, u.depth, u.stride, u.col], y ≠ x) :
    B.Vars u env { f with vars := f.vars.set .u64 x v } := by
  simp only [List.mem_cons, List.not_mem_nil, or_false, forall_eq_or_imp, forall_eq] at hx
  obtain ⟨h1, h2, h3, h4, h5⟩ := hx
  constructor
  · exact h.still
  · exact (congrArg BitVec.toNat (get_set_ne (t := .u64) v h1)).trans h.rows
  · exact (congrArg BitVec.toNat (get_set_ne (t := .u64) v h2)).trans h.cols
  · exact (congrArg BitVec.toNat (get_set_ne (t := .u64) v h3)).trans h.depth
  · exact (congrArg BitVec.toNat (get_set_ne (t := .u64) v h4)).trans h.stride
  · exact (congrArg BitVec.toNat (get_set_ne (t := .u64) v h5)).trans h.col

theorem row_lt {p D R i : Nat} (hp : p < D) (hi : i < R) : p * R + i < D * R := by
  have := Nat.mul_le_mul_right R (show p + 1 ≤ D from hp)
  rw [Nat.succ_mul] at this; omega

/-- How far the loops are: `p` full steps, then `i` rows, then `j` elements. -/
def upTo (p i j : Nat) : Nat → Nat → Nat := fun i' j' => if i' < i ∨ (i' = i ∧ j' < j) then p + 1 else p

theorem step_eval (g : B.Good) {u : Outer} {env : GEnv} (he : B.Env u env) {call : CallSem} {n : Nat}
    {p i j : Nat} (hp : p < B.D) (hi : i < B.R) (hj : j < B.C) {f : Frame} (hv : B.Vars u env f)
    (ep : (f.vars.get .u64 u.p).toNat = p) (ei : (f.vars.get .u64 u.i).toNat = i)
    (ej : (f.vars.get .u64 u.j).toNat = j) (hs : B.Stage o (upTo p i j) f.mem) :
    ∃ m, u.step.eval o call n f = some (.norm { f with mem := m }) ∧ B.Stage o (upTo p i (j + 1)) m := by
  have ha := row_lt hp hi
  have hb := row_lt hp hj
  have hc : i * B.S + B.T + j < B.R * B.S := by
    have := row_lt hi (show B.T + j < B.S by have := g.fit; omega); omega
  have := he.sa; have := he.sb; have := he.sc
  have e1 := at_eval (o := o) ep hv.rows ei (by omega)
  have e2 := at_eval (o := o) ep hv.cols ej (by omega)
  have e3 : u.cell.eval o f = .ok (BitVec.ofNat 64 (i * B.S + B.T + j)) := by
    have h := at_eval (o := o) ei hv.stride hv.col (by omega)
    have h' : i * B.S + B.T < 2 ^ 64 := by omega
    simp only [Outer.cell, GE.eval, h, arith, IOp.u64, bind, Except.bind, BitVec.toNat_ofNat,
      Nat.mod_eq_of_lt h', ej]
    rw [if_pos (by omega)]
  have a1 := access_ok hv.still he.la he.sa ha he.a (by rw [hs.valid]; exact g.va p i hp hi)
  have a2 := access_ok hv.still he.lb he.sb hb he.b (by rw [hs.valid]; exact g.vb p j hp hj)
  have a3 := access_ok hv.still he.lc he.sc hc he.c (by rw [hs.valid]; exact g.vc i j hi hj)
  have g1 : f.mem.get (B.a.up (p * B.R + i)) = B.m.get (B.atA p i) :=
    hs.rest _ fun i' j' hi' hj' => g.na p i i' j' hp hi hi' hj'
  have g2 : f.mem.get (B.b.up (p * B.C + j)) = B.m.get (B.atB p j) :=
    hs.rest _ fun i' j' hi' hj' => g.nb p j i' j' hp hj hi' hj'
  have g3 : f.mem.get (B.c.up (i * B.S + B.T + j)) = B.acc o i j p := by
    have := hs.done i j hi hj
    rwa [show upTo p i j i j = p by simp [upTo]] at this
  refine ⟨f.mem.set (B.atC i j) (B.acc o i j (p + 1)), ?_, ?_⟩
  · simp only [Outer.step, GS.eval, GE.eval, e1, e2, e3, a1, a2, a3, bind, Except.bind, pure, Except.pure,
      Res.ofExcept, g1, g2, g3]
    rfl
  · refine ⟨hs.size, hs.next, hs.out, fun i' j' hi' hj' => ?_, fun l hl => ?_⟩
    · by_cases e : B.atC i' j' = B.atC i j
      · obtain ⟨rfl, rfl⟩ := atC_inj g hj' hj e
        simp [Mem.set, upTo]
      · have : ¬(i' = i ∧ j' = j) := fun h => e (by rw [h.1, h.2])
        simp only [Mem.set, e, if_false]
        rw [hs.done i' j' hi' hj']
        congr 1
        simp only [upTo]
        by_cases c : i' < i ∨ (i' = i ∧ j' < j)
        · rw [if_pos c, if_pos (by omega)]
        · rw [if_neg c, if_neg (by omega)]
    · simp only [Mem.set, hl i j hi hj, if_false]; exact hs.rest l hl

theorem body_eval (g : B.Good) {u : Outer} {env : GEnv} (he : B.Env u env) {call : CallSem} {n : Nat}
    (hu : u.p ≠ u.i ∧ u.p ≠ u.j ∧ u.i ≠ u.j)
    (hx : ∀ y ∈ [u.rows, u.cols, u.depth, u.stride, u.col], y ≠ u.p ∧ y ≠ u.i ∧ y ≠ u.j)
    (hD : B.D < n) (hR : B.R < n) (hC : B.C < n) {f : Frame} (hv : B.Vars u env f) (hm : f.mem = B.m) :
    ∃ f', u.body.eval o call n f = some (.norm f') ∧ B.Stage o (fun _ _ => B.D) f'.mem := by
  have lt64 (x : BitVec 64) : x.toNat < 2 ^ 64 := x.isLt
  have bD : B.D < 2 ^ 64 := by rw [← hv.depth]; exact lt64 _
  have bR : B.R < 2 ^ 64 := by rw [← hv.rows]; exact lt64 _
  have bC : B.C < 2 ^ 64 := by rw [← hv.cols]; exact lt64 _
  have keep {x y : String} {f : Frame} {k : Nat} (v : BitVec 64) (h : y ≠ x)
      (e : (f.vars.get .u64 y).toNat = k) : ((f.vars.set .u64 x v).get .u64 y).toNat = k :=
    (congrArg BitVec.toNat (get_set_ne (t := .u64) v h)).trans e
  obtain ⟨f', e, h⟩ := count_eval (o := o) (call := call) (iv := u.p) (hi := u.depth)
    (b := .count u.i u.rows (.count u.j u.cols u.step))
    (fun p f => B.Vars u env f ∧ B.Stage o (fun _ _ => p) f.mem) hD bD (fun _ _ h => h.1.depth)
    (fun _ _ v h => ⟨h.1.set v fun y hy => (hx y hy).1, h.2⟩)
    (fun p f hp h ep => by
      obtain ⟨f', e, h⟩ := count_eval (o := o) (call := call) (iv := u.i) (hi := u.rows)
        (b := .count u.j u.cols u.step)
        (fun i f => B.Vars u env f ∧ (f.vars.get .u64 u.p).toNat = p ∧ B.Stage o (upTo p i 0) f.mem) hR bR
        (fun _ _ h => h.1.rows)
        (fun _ _ v h => ⟨h.1.set v fun y hy => (hx y hy).2.1, keep v hu.1 h.2.1, h.2.2⟩)
        (fun i f hi h ei => by
          obtain ⟨f', e, h⟩ := count_eval (o := o) (call := call) (iv := u.j) (hi := u.cols) (b := u.step)
            (fun j f => B.Vars u env f ∧ (f.vars.get .u64 u.p).toNat = p ∧ (f.vars.get .u64 u.i).toNat = i ∧
              B.Stage o (upTo p i j) f.mem) hC bC (fun _ _ h => h.1.cols)
            (fun _ _ v h => ⟨h.1.set v fun y hy => (hx y hy).2.2, keep v hu.2.1 h.2.1, keep v hu.2.2 h.2.2.1, h.2.2.2⟩)
            (fun j f hj h ej => by
              obtain ⟨m, e, hs⟩ := step_eval g he (call := call) (n := n) hp hi hj h.1 h.2.1 h.2.2.1 ej h.2.2.2
              exact ⟨_, e, ej, ⟨h.1.still, h.1.rows, h.1.cols, h.1.depth, h.1.stride, h.1.col⟩, h.2.1, h.2.2.1, hs⟩)
            f ⟨h.1, h.2.1, ei, h.2.2⟩
          refine ⟨f', e, h.2.2.1, h.1, h.2.1, h.2.2.2.congr fun i' j' _ hj' => ?_⟩
          simp only [upTo]
          by_cases c : i' < i ∨ (i' = i ∧ j' < B.C)
          · rw [if_pos c, if_pos (by omega)]
          · rw [if_neg c, if_neg (by omega)])
        f ⟨h.1, ep, h.2.congr fun i j _ _ => by simp [upTo]⟩
      refine ⟨f', e, h.2.1, h.1, h.2.2.congr fun i' j' hi' _ => ?_⟩
      simp [upTo, hi'])
    f ⟨hv, by rw [hm]; exact Stage.zero⟩
  exact ⟨f', e, h.2⟩

/-! ### The matrix unit -/

theorem times_inv {S : Type} {f : Nat → S → Option S} (P : Nat → S → Prop) {n : Nat} {s : S} (h0 : P 0 s)
    (hs : ∀ k s, k < n → P k s → ∃ s', f k s = some s' ∧ P (k + 1) s') :
    ∃ s', times f n s = some s' ∧ P n s' := by
  induction n with
  | zero => exact ⟨s, rfl, h0⟩
  | succ n ih =>
    obtain ⟨s1, e1, h1⟩ := ih fun k s hk => hs k s (by omega)
    obtain ⟨s2, e2, h2⟩ := hs n s1 (by omega) h1
    exact ⟨s2, by simp only [times, e1, Option.bind, e2], h2⟩

theorem lanesOk_iff {m : Mem Cell} {w : Nat} {on : Nat → Bool} {l : Loc}
    (h : ∀ k, k < w → on k = true → m.valid (l.up k) = true) : lanesOk m w on l = true := by
  simp only [lanesOk, List.all_eq_true, List.mem_range, Bool.or_eq_true, Bool.not_eq_true']
  intro k hk
  cases e : on k
  · exact .inl rfl
  · exact .inr (h k hk e)

theorem write_hit {m : Mem Cell} {w : Nat} {on : Nat → Bool} {l : Loc} {v : Nat → BitVec 32} {k : Nat}
    (hk : k < w) (h : on k = true) : (writeLanes m w on l v).get (l.up k) = GTy.f32.toCell (v k) := by
  have e : (l.2 + (k : Int) - l.2).toNat = k := by omega
  show (if l.1 = l.1 ∧ l.2 ≤ l.2 + (k : Int) ∧ l.2 + (k : Int) < l.2 + w ∧ on (l.2 + (k : Int) - l.2).toNat = true
    then GTy.f32.toCell (v (l.2 + (k : Int) - l.2).toNat) else m.get (l.up k)) = GTy.f32.toCell (v k)
  rw [e, if_pos ⟨rfl, by omega, by omega, h⟩]

theorem write_miss {m : Mem Cell} {w : Nat} {on : Nat → Bool} {l q : Loc} {v : Nat → BitVec 32}
    (h : ∀ k, k < w → on k = true → q ≠ l.up k) : (writeLanes m w on l v).get q = m.get q := by
  simp only [writeLanes]
  refine if_neg fun ⟨h1, h2, h3, h4⟩ => h _ (by omega) h4 ?_
  obtain ⟨q1, q2⟩ := q
  simp only at h1 h2 h3
  simp only [Loc.up, Prod.mk.injEq]
  exact ⟨h1, by omega⟩

/-- The arguments describe the block, and it fits the tiles. -/
structure Args (B : Patch) (u : Outer) (x : Ctx) : Prop where
  rows : x.arg u.rows = B.R
  cols : x.arg u.cols = B.C
  depth : x.arg u.depth = B.D
  stride : x.arg u.stride = B.S
  col : x.arg u.col = B.T
  a : x.ptr u.a = B.a
  b : x.ptr u.b = B.b
  c : x.ptr u.c = B.c
  hR : B.R ≤ 2 * x.w
  hC : B.C ≤ 2 * x.w
  hD : 0 < B.D

/-- The tiles hold the block after `t` steps, in the first `n` rows. -/
def Tiles (B : Patch) (o : FOps) (w n t : Nat) (za : Nat → Nat → Nat → BitVec 32) : Prop :=
  ∀ q k r c, q < 2 → k < 2 → r < w → c < w → q * w + r < n → q * w + r < B.R → k * w + c < B.C →
    za (2 * q + k) r c = GTy.f32.ofCell (B.acc o (q * w + r) (k * w + c) t)

theorem rowAt_eval {u : Outer} {x : Ctx} (h : B.Args u x) (q k i : Nat) :
    (u.rowAt q k).eval x i = (q * x.w + i) * B.S + B.T + k * x.w := by
  simp only [Outer.rowAt, half, Ix.eval, h.stride, h.col]

theorem up_up (l : Loc) (a b : Nat) : (l.up a).up b = l.up (a + b) := by
  simp only [Loc.up, Prod.mk.injEq, true_and]; omega

theorem rows_ok (g : B.Good) {u : Outer} {x : Ctx} (h : B.Args u x) {m : Mem Cell}
    (hm : m.size = B.m.size) {q i : Nat} (hi : q * x.w + i < B.R) (k : Nat) :
    lanesOk m x.w ((u.rowPred u.cols k).on x i) ((x.ptr u.c).up ((u.rowAt q k).eval x i)) = true := by
  refine lanesOk_iff fun c _ hc => ?_
  simp only [Outer.rowPred, Pred.on, half, Ix.eval, h.cols, decide_eq_true_eq] at hc
  have := g.vc _ _ hi hc
  rw [rowAt_eval h, up_up, h.c]
  simp only [Mem.valid, hm]
  simpa only [Mem.valid, atC, Nat.add_assoc] using this

theorem load_rows_times (g : B.Good) {u : Outer} {x : Ctx} (h : B.Args u x) (q : Nat) (s : St) (hm : s.mem = B.m)
    (ht : B.Tiles o x.w (q * x.w) 0 s.za) (hq : q < 2) :
    ∃ s', times ((u.bothTiles .loadRow q).exec o x) (Nat.min (B.R - q * x.w) x.w) s = some s' ∧ s'.mem = B.m ∧ B.Tiles o x.w ((q + 1) * x.w) 0 s'.za := by
  obtain ⟨s', e, h1, h2⟩ := times_inv
    (f := (u.bothTiles .loadRow q).exec o x)
    (n := Nat.min (B.R - q * x.w) x.w) (s := s)
    (fun k s => s.mem = B.m ∧ B.Tiles o x.w (q * x.w + k) 0 s.za) ⟨hm, ht⟩ (fun k s hk hs => by
      have hk' : k < B.R - q * x.w ∧ k < x.w := Nat.lt_min.mp hk
      have ok (j : Nat) := rows_ok g h (m := s.mem) (by rw [hs.1]) (q := q) (i := k) (by omega) j
      let l (j : Nat) := lanes s.mem ((u.rowPred u.cols j).on x k) ((x.ptr u.c).up ((u.rowAt q j).eval x k))
      let s1 : St := { s with za := (fun t' r' => if t' = 2 * q ∧ r' = k then l 0 else s.za t' r') }
      let s2 : St := { s with za := (fun t' r' => if t' = 2 * q + 1 ∧ r' = k then l 1 else s1.za t' r') }
      have e1 : (Op.loadRow (2 * q) .i (u.rowPred u.cols 0) u.c (u.rowAt q 0)).exec o x k s = some s1 :=
        if_pos ⟨hk'.2, ok 0⟩
      have e2 : (Op.loadRow (2 * q + 1) .i (u.rowPred u.cols 1) u.c (u.rowAt q 1)).exec o x k s1 = some s2 :=
        if_pos ⟨hk'.2, ok 1⟩
      refine ⟨s2, by simp only [Outer.bothTiles, Code.exec, e1, Option.bind, e2], hs.1, ?_⟩
      intro q' k' r c hq' hk2 hr hc hn hR hC
      have val (j : Nat) (hj : j * x.w + c < B.C) : l j c = GTy.f32.ofCell (B.acc o (q * x.w + k) (j * x.w + c) 0) := by
        have on : (u.rowPred u.cols j).on x k c = true := by
          simp only [Outer.rowPred, Pred.on, half, Ix.eval, h.cols, decide_eq_true_eq]; exact hj
        simp only [l, lanes, on, if_true]
        rw [rowAt_eval h, up_up, h.c, hs.1]
        simp only [acc, atC, Nat.add_assoc]
      show (if 2 * q' + k' = 2 * q + 1 ∧ r = k then l 1 else if 2 * q' + k' = 2 * q ∧ r = k then l 0
        else s.za (2 * q' + k') r) c = _
      by_cases e : q' = q ∧ r = k
      · obtain ⟨rfl, rfl⟩ := e
        have : k' = 0 ∨ k' = 1 := by omega
        rcases this with rfl | rfl
        · rw [if_neg (by omega), if_pos ⟨rfl, rfl⟩]; exact val 0 hC
        · rw [if_pos ⟨rfl, rfl⟩]; exact val 1 hC
      · rw [if_neg (by omega), if_neg (by omega)]
        refine hs.2 q' k' r c hq' hk2 hr hc ?_ hR hC
        have : (q' = 0 ∨ q' = 1) ∧ (q = 0 ∨ q = 1) := by omega
        rcases this with ⟨rfl | rfl, rfl | rfl⟩ <;> omega)
  refine ⟨s', e, h1, fun q' k' r c hq' hk' hr hc hn hR hC => h2 q' k' r c hq' hk' hr hc ?_ hR hC⟩
  · have : (q' = 0 ∨ q' = 1) ∧ (q = 0 ∨ q = 1) := by omega
    have : Nat.min (B.R - q * x.w) x.w = B.R - q * x.w ∨ Nat.min (B.R - q * x.w) x.w = x.w := by
      simp only [Nat.min_def]; split <;> simp
    rcases ‹(q' = 0 ∨ q' = 1) ∧ (q = 0 ∨ q = 1)› with ⟨rfl | rfl, rfl | rfl⟩ <;> omega

theorem Args.at {u : Outer} {x : Ctx} (h : B.Args u x) (i : Nat) : B.Args u { x with up := i } :=
  ⟨h.rows, h.cols, h.depth, h.stride, h.col, h.a, h.b, h.c, h.hR, h.hC, h.hD⟩

theorem load_rows (g : B.Good) {u : Outer} {x : Ctx} (h : B.Args u x) (q i : Nat) (s : St) (hm : s.mem = B.m)
    (ht : B.Tiles o x.w (q * x.w) 0 s.za) (hq : q < 2) :
    ∃ s', (u.eachRow .loadRow q).exec o x i s = some s' ∧ s'.mem = B.m ∧ B.Tiles o x.w ((q + 1) * x.w) 0 s'.za := by
  simp only [Outer.eachRow, Code.exec, Ix.eval, half, h.rows]
  exact load_rows_times g (h.at i) q s hm ht hq

theorem add_steps_times (g : B.Good) {u : Outer} {x : Ctx} (h : B.Args u x) (s : St) (hm : s.mem = B.m)
    (ht : B.Tiles o x.w (2 * x.w) 0 s.za) :
    ∃ s', times (u.addStep.exec o x) B.D s = some s' ∧ s'.mem = B.m ∧
      B.Tiles o x.w (2 * x.w) B.D s'.za := by
  obtain ⟨s', e, h1, h2⟩ := times_inv (f := u.addStep.exec o x) (n := B.D) (s := s)
    (fun p s => s.mem = B.m ∧ B.Tiles o x.w (2 * x.w) p s.za) ⟨hm, ht⟩ (fun p s hp hs => by
      have oa (q : Nat) : lanesOk s.mem x.w ((u.rowPred u.rows q).on x p) ((x.ptr u.a).up (p * x.arg u.rows + q * x.w)) = true := by
        refine lanesOk_iff fun c _ hc => ?_
        simp only [Outer.rowPred, Pred.on, half, Ix.eval, h.rows, decide_eq_true_eq] at hc
        rw [up_up, h.a, hs.1, h.rows, Nat.add_assoc]; exact g.va p _ hp hc
      have ob (q : Nat) : lanesOk s.mem x.w ((u.rowPred u.cols q).on x p) ((x.ptr u.b).up (p * x.arg u.cols + q * x.w)) = true := by
        refine lanesOk_iff fun c _ hc => ?_
        simp only [Outer.rowPred, Pred.on, half, Ix.eval, h.cols, decide_eq_true_eq] at hc
        rw [up_up, h.b, hs.1, h.cols, Nat.add_assoc]; exact g.vb p _ hp hc
      let la (q : Nat) := lanes s.mem ((u.rowPred u.rows q).on x p) ((x.ptr u.a).up (p * x.arg u.rows + q * x.w))
      let lb (q : Nat) := lanes s.mem ((u.rowPred u.cols q).on x p) ((x.ptr u.b).up (p * x.arg u.cols + q * x.w))
      let z : Nat → Nat → BitVec 32 := fun y =>
        if y = 3 then lb 1 else if y = 2 then lb 0 else if y = 1 then la 1 else if y = 0 then la 0 else s.z y
      let add (t q k zn zm : Nat) (za : Nat → Nat → Nat → BitVec 32) : Nat → Nat → Nat → BitVec 32 := fun t' r c =>
        if t' = t ∧ (u.rowPred u.rows q).on x p r = true ∧ (u.rowPred u.cols k).on x p c = true then
          o.fma (z zn r) (z zm c) (za t' r c) else za t' r c
      let za := add 3 1 1 1 3 (add 2 1 0 1 2 (add 1 0 1 0 3 (add 0 0 0 0 2 s.za)))
      have e : u.addStep.exec o x p s = some ⟨z, za, s.mem⟩ := by
        simp only [Outer.addStep, Code.exec, Op.exec, Ix.eval, half, oa, ob, if_true, Option.bind]
        rfl
      refine ⟨_, e, hs.1, ?_⟩
      intro q k r c hq hk hr hc hn hR hC
      have old := hs.2 q k r c hq hk hr hc hn hR hC
      have pr : (u.rowPred u.rows q).on x p r = true := by
        simp only [Outer.rowPred, Pred.on, half, Ix.eval, h.rows, decide_eq_true_eq]; exact hR
      have pc : (u.rowPred u.cols k).on x p c = true := by
        simp only [Outer.rowPred, Pred.on, half, Ix.eval, h.cols, decide_eq_true_eq]; exact hC
      have va : la q r = GTy.f32.ofCell (B.m.get (B.atA p (q * x.w + r))) := by
        simp only [la, lanes, pr, if_true]
        rw [up_up, h.a, hs.1, h.rows, Nat.add_assoc]; rfl
      have vb : lb k c = GTy.f32.ofCell (B.m.get (B.atB p (k * x.w + c))) := by
        simp only [lb, lanes, pc, if_true]
        rw [up_up, h.b, hs.1, h.cols, Nat.add_assoc]; rfl
      have : (q = 0 ∨ q = 1) ∧ (k = 0 ∨ k = 1) := by omega
      simp only [acc, cell_float, ← va, ← vb, ← old]
      rcases this with ⟨rfl | rfl, rfl | rfl⟩ <;> simp [za, add, z, pr, pc])
  exact ⟨s', e, h1, h2⟩

theorem add_steps (g : B.Good) {u : Outer} {x : Ctx} (h : B.Args u x) (i : Nat) (s : St) (hm : s.mem = B.m)
    (ht : B.Tiles o x.w (2 * x.w) 0 s.za) :
    ∃ s', (Code.loop (.arg u.depth) u.addStep).exec o x i s = some s' ∧ s'.mem = B.m ∧
      B.Tiles o x.w (2 * x.w) B.D s'.za := by
  simp only [Code.exec, Ix.eval, h.depth]
  exact add_steps_times g (h.at i) s hm ht

theorem store_rows_times (g : B.Good) {u : Outer} {x : Ctx} (h : B.Args u x) (q : Nat) (hq : q < 2) (s : St)
    (ht : B.Tiles o x.w (2 * x.w) B.D s.za)
    (hm : B.Stage o (fun i _ => if i < q * x.w then B.D else 0) s.mem) :
    ∃ s', times ((u.bothTiles .storeRow q).exec o x) (Nat.min (B.R - q * x.w) x.w) s = some s' ∧ B.Tiles o x.w (2 * x.w) B.D s'.za ∧
      B.Stage o (fun i _ => if i < (q + 1) * x.w then B.D else 0) s'.mem := by
  obtain ⟨s', e, h1, h2⟩ := times_inv
    (f := (u.bothTiles .storeRow q).exec o x)
    (n := Nat.min (B.R - q * x.w) x.w) (s := s)
    (fun k s => B.Tiles o x.w (2 * x.w) B.D s.za ∧
      B.Stage o (fun i _ => if i < q * x.w + k then B.D else 0) s.mem) ⟨ht, hm⟩ (fun k s hk hs => by
      have hk' : k < B.R - q * x.w ∧ k < x.w := Nat.lt_min.mp hk
      have hrow : q * x.w + k < B.R := by omega
      have ok (m : Mem Cell) (e : m.size = B.m.size) (j : Nat) := rows_ok g h (m := m) e hrow j
      have at' (j c : Nat) : ((x.ptr u.c).up ((u.rowAt q j).eval x k)).up c = B.atC (q * x.w + k) (j * x.w + c) := by
        rw [rowAt_eval h, up_up, h.c]; simp only [atC, Nat.add_assoc]
      have on' (j c : Nat) : (u.rowPred u.cols j).on x k c = true ↔ j * x.w + c < B.C := by
        simp only [Outer.rowPred, Pred.on, half, Ix.eval, h.cols, decide_eq_true_eq]
      let m1 := writeLanes s.mem x.w ((u.rowPred u.cols 0).on x k) ((x.ptr u.c).up ((u.rowAt q 0).eval x k)) (s.za (2 * q) k)
      let m2 := writeLanes m1 x.w ((u.rowPred u.cols 1).on x k) ((x.ptr u.c).up ((u.rowAt q 1).eval x k)) (s.za (2 * q + 1) k)
      refine ⟨{ s with mem := m2 }, by
        simp only [Outer.bothTiles, Code.exec, Op.exec, Ix.eval, hk'.2, ok s.mem hs.2.size, and_self, if_true, Option.bind]
        rw [if_pos ⟨trivial, ok m1 hs.2.size 1⟩], hs.1, hs.2.size, hs.2.next, hs.2.out, ?_, ?_⟩
      · intro i' j' hi' hj'
        by_cases e : i' = q * x.w + k
        · subst e
          rw [if_pos (by omega)]
          have hC := h.hC
          by_cases c : j' < x.w
          · have t := hs.1 q 0 k j' hq (by omega) hk'.2 c (by
              have := h.hR; omega) hrow (by omega)
            rw [show 0 * x.w + j' = j' by omega] at t
            have a0 := at' 0 j'
            rw [show 0 * x.w + j' = j' by omega] at a0
            show m2.get _ = _
            rw [write_miss (fun c' _ hc' e' => by
              rw [at'] at e'
              have := (atC_inj g hj' ((on' _ _).mp hc') e').2; omega), ← a0,
              write_hit c ((on' _ _).mpr (by omega))]
            show GTy.f32.toCell (s.za (2 * q) k j') = _
            rw [show s.za (2 * q) k j' = _ from t, acc_float _ _ h.hD]
          · have t := hs.1 q 1 k (j' - x.w) hq (by omega) hk'.2 (by omega) (by
              have := h.hR; omega) hrow (by omega)
            have ej : 1 * x.w + (j' - x.w) = j' := by omega
            rw [ej] at t
            have a1 := at' 1 (j' - x.w)
            rw [ej] at a1
            show m2.get _ = _
            rw [← a1, write_hit (by omega) ((on' _ _).mpr (by omega))]
            rw [t, acc_float _ _ h.hD]
        · show m2.get _ = _
          rw [write_miss (fun c' _ hc' e' => by
              rw [at'] at e'; exact e (atC_inj g hj' ((on' _ _).mp hc') e').1),
            write_miss (fun c' _ hc' e' => by
              rw [at'] at e'; exact e (atC_inj g hj' ((on' _ _).mp hc') e').1), hs.2.done i' j' hi' hj']
          congr 1
          by_cases c : i' < q * x.w + k
          · rw [if_pos c, if_pos (by omega)]
          · rw [if_neg c, if_neg (by omega)]
      · intro l hl
        show m2.get _ = _
        rw [write_miss (fun c' _ hc' e' => by
            rw [at'] at e'; exact hl _ _ hrow ((on' _ _).mp hc') e'),
          write_miss (fun c' _ hc' e' => by
            rw [at'] at e'; exact hl _ _ hrow ((on' _ _).mp hc') e')]
        exact hs.2.rest l hl)
  refine ⟨s', e, h1, h2.congr fun i' j' hi' _ => ?_⟩
  have : Nat.min (B.R - q * x.w) x.w = B.R - q * x.w ∧ B.R - q * x.w ≤ x.w ∨ (Nat.min (B.R - q * x.w) x.w = x.w ∧ x.w ≤ B.R - q * x.w) := by
    simp only [Nat.min_def]; split <;> omega
  have e1 : (q + 1) * x.w = q * x.w + x.w := Nat.succ_mul _ _
  by_cases c : i' < (q + 1) * x.w
  · rw [if_pos c, if_pos (by omega)]
  · rw [if_neg c, if_neg (by omega)]

theorem store_rows (g : B.Good) {u : Outer} {x : Ctx} (h : B.Args u x) (q i : Nat) (hq : q < 2) (s : St)
    (ht : B.Tiles o x.w (2 * x.w) B.D s.za)
    (hm : B.Stage o (fun i _ => if i < q * x.w then B.D else 0) s.mem) :
    ∃ s', (u.eachRow .storeRow q).exec o x i s = some s' ∧ B.Tiles o x.w (2 * x.w) B.D s'.za ∧
      B.Stage o (fun i _ => if i < (q + 1) * x.w then B.D else 0) s'.mem := by
  simp only [Outer.eachRow, Code.exec, Ix.eval, half, h.rows]
  exact store_rows_times g (h.at i) q hq s ht hm

/-- The matrix unit's run never leaves live memory, and finishes the block. -/
theorem code_exec (g : B.Good) {u : Outer} {x : Ctx} (h : B.Args u x) (s : St) (hm : s.mem = B.m) :
    ∃ s', u.code.exec o x 0 s = some s' ∧ B.Stage o (fun _ _ => B.D) s'.mem := by
  obtain ⟨s1, e1, m1, t1⟩ := load_rows (o := o) g h 0 0 s hm (fun _ _ _ _ _ _ _ _ hn => by omega) (by omega)
  obtain ⟨s2, e2, m2, t2⟩ := load_rows (o := o) g h 1 0 s1 m1 (by simpa using t1) (by omega)
  obtain ⟨s3, e3, m3, t3⟩ := add_steps (o := o) g h 0 s2 m2 t2
  obtain ⟨s4, e4, t4, g4⟩ := store_rows (o := o) g h 0 0 (by omega) s3 t3
    (by rw [m3]; exact Stage.zero.congr fun i j _ _ => by simp)
  obtain ⟨s5, e5, _, g5⟩ := store_rows (o := o) g h 1 0 (by omega) s4 t4 (by simpa using g4)
  refine ⟨s5, ?_, g5.congr fun i j hi _ => if_pos (by have := h.hR; omega)⟩
  simp only [Outer.code]
  rw [Code.exec, Code.exec, e1, Option.bind, e2, Option.bind, Code.exec, e3, Option.bind, Code.exec, e4, Option.bind, e5]

end Patch

/-! ### A call -/

theorem bindVars_u64 (names : List String) (vs : List ArgV) (x : String) :
    (bindVars names vs).get .u64 x = argSize names vs x := by
  simp only [bindVars, Store.get, Store.look, argSize]
  split
  · next t v h =>
    rw [h]
    split
    · next e => subst e; rfl
    · next e => cases t <;> first | rfl | exact absurd rfl e
  · next h =>
    split
    · next v h' => exact absurd h' (h _ _)
    · rfl

/-- What a call passes, as a block. -/
def OuterFn.block (k : OuterFn) (vs : List ArgV) (m : Mem Cell) : Patch :=
  let n (x : String) := (argSize k.fn.names vs x).toNat
  let env := bindEnv k.fn.names vs
  { R := n k.u.rows, C := n k.u.cols, D := n k.u.depth, S := n k.u.stride, T := n k.u.col,
    a := env.ptr k.u.a, b := env.ptr k.u.b, c := env.ptr k.u.c, m }

/-- What `@noalias` on `c` promises: no element of `a` or `b` that is used is one
    of the block's own. -/
structure Patch.Apart (B : Patch) : Prop where
  a : ∀ p i i' j', p < B.D → i < B.R → i' < B.R → j' < B.C → B.atA p i ≠ B.atC i' j'
  b : ∀ p j i' j', p < B.D → j < B.C → i' < B.R → j' < B.C → B.atB p j ≠ B.atC i' j'

theorem product_size {names : List String} {vs : List ArgV} {x a b : String} (h : factors x = some (a, b))
    (hs : ((bindEnv names vs).size x).toNat < 2 ^ 62) :
    ((bindEnv names vs).size x).toNat = (argSize names vs a).toNat * (argSize names vs b).toNat := by
  simp only [bindEnv, h, BitVec.toNat_ofNat, Nat.min_def] at hs ⊢
  generalize (argSize names vs a).toNat * (argSize names vs b).toNat = q at hs ⊢
  by_cases c : q ≤ 2 ^ 64 - 1
  · rw [if_pos c]; omega
  · rw [if_neg c] at hs; omega

theorem inside {m : Mem Cell} {l : Loc} {s n k : Nat} (h : m.size l.1 = some s) (h0 : 0 ≤ l.2)
    (h1 : l.2 + (n : Int) ≤ s) (hk : k < n) : m.valid (l.up k) = true := by
  simp only [Mem.valid, Loc.up, h, Bool.and_eq_true, decide_eq_true_eq]; omega

/-- How a function that binds nothing along the way starts out. -/
theorem still_start {fn : Fn} (h : fn.body.binds = []) (env : GEnv) (vars : Store String) (m : Mem Cell) :
    Patch.Still env { vars, mem := m, env, gone := boundIn fn.body.binds } := ⟨rfl, fun x => by simp [boundIn, h]⟩

/-- A call of a function without buffers or result whose body runs to its end. -/
theorem call_plain {p : Prog} {o : FOps} {fn : Fn} {f : String} (hl : p.lookup f = some (.fn fn))
    (hb : fn.bufs = []) (hr : fn.ret = none) (hv : fn.gives = none) (hh : fn.hands = []) {b : GS} (hs : fn.body = b) {vs : List ArgV} {m m' : Mem Cell}
    {n : Nat} {f' : Frame}
    (e : b.eval o (Prog.call o p n) (n + 1) { vars := bindVars fn.names vs, mem := m, env := bindEnv fn.names vs, gone := boundIn fn.body.binds } = some (.norm f'))
    (em : f'.mem = m') : p.call o (n + 1) f vs m = some (.ok (none, m')) := by
  subst hs
  have rel : m'.release m.next m.next = m' := by
    refine Mem.ext' (fun _ => rfl) (funext fun c => ?_) rfl rfl
    simp only [Mem.release]
    exact if_neg (by omega)
  simp only [Prog.call, Prog.enter, hl, Fn.scoped, hb, allocBufs, Fn.run, e, fallOff, hr, hv, hh, List.isEmpty_nil, Option.isNone_none, Bool.and_self, if_true,
    Option.map, closeBufs, em, rel]

/-- **The matrix unit does what the source says.** For a caller that keeps its
    `@bounds` and `@noalias` promises, and a block that passes the guard, the
    program for the matrix unit, on vectors of any length `w` and whatever its
    registers held before, touches only live memory and leaves exactly the memory
    that the call of the source leaves, which returns. -/
theorem outer_correct (p : Prog) (o : FOps) (k : OuterFn) (f : String) (hl : p.lookup f = some (.fn k.fn))
    (vs : List ArgV) (m : Mem Cell) (w : Nat)
    (hf : (bindEnv k.fn.names vs).Fits k.fn.bounds m)
    (hg : k.u.guard.holds (k.fn.ctx vs w) = true) (ha : (k.block vs m).Apart) :
    ∃ m', (∀ s : St, s.mem = m → ∃ s', k.u.code.exec o (k.fn.ctx vs w) 0 s = some s' ∧ s'.mem = m') ∧
      ∃ N, ∀ n, N ≤ n → p.call o n f vs m = some (.ok (none, m')) := by
  have side := k.side
  simp only [Outer.sideOk, Bool.and_eq_true, List.isEmpty_iff, Option.isNone_iff_eq_none, decide_eq_true_eq,
    bne_iff_ne, List.all_eq_true] at side
  obtain ⟨⟨hh, hgv⟩, side⟩ := side
  obtain ⟨⟨⟨⟨⟨⟨⟨⟨⟨⟨⟨⟨hb, hr⟩, ma⟩, mb⟩, mc⟩, fa⟩, fb⟩, fc⟩, _⟩, npi⟩, npj⟩, nij⟩, nx⟩ := side
  simp only [Outer.guard, Guard.holds, List.all_cons, List.all_nil, Bool.and_true, Bool.and_eq_true,
    decide_eq_true_eq, Ix.eval, Fn.ctx] at hg
  obtain ⟨g0, g1, g2, g3, g4⟩ := hg
  obtain ⟨sa, a1, a2, a3, a4⟩ := hf _ _ ma
  obtain ⟨sb, b1, b2, b3, b4⟩ := hf _ _ mb
  obtain ⟨sc, c1, c2, c3, c4⟩ := hf _ _ mc
  have ea := product_size fa a4
  have eb := product_size fb b4
  have ec := product_size fc c4
  have env : (k.block vs m).Env k.u (bindEnv k.fn.names vs) :=
    ⟨rfl, rfl, rfl, ea, eb, ec, ea ▸ a4, eb ▸ b4, ec ▸ c4⟩
  have fit : (k.block vs m).T + (k.block vs m).C ≤ (k.block vs m).S := by
    simp only [OuterFn.block]; omega
  have good : (k.block vs m).Good :=
    { fit
      va := fun p i hp hi => inside a1 a2 a3 (by rw [ea]; exact Patch.row_lt hp hi)
      vb := fun p j hp hj => inside b1 b2 b3 (by rw [eb]; exact Patch.row_lt hp hj)
      vc := fun i j hi hj => inside c1 c2 c3 (by
        rw [ec, Nat.add_assoc]; exact Patch.row_lt hi (Nat.lt_of_lt_of_le (Nat.add_lt_add_left hj _) fit))
      na := ha.a, nb := ha.b }
  have vars (m' : Mem Cell) : (k.block vs m).Vars k.u (bindEnv k.fn.names vs)
      { vars := bindVars k.fn.names vs, mem := m', env := bindEnv k.fn.names vs, gone := boundIn k.fn.body.binds } := by
    refine ⟨still_start (by rw [k.shape]; rfl) _ _ _, ?_, ?_, ?_, ?_, ?_⟩ <;> exact congrArg BitVec.toNat (bindVars_u64 _ _ _)
  have args : (k.block vs m).Args k.u (k.fn.ctx vs w) := ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl, g1, g2, g0⟩
  have run (call : CallSem) (n : Nat) (h1 : (k.block vs m).D < n) (h2 : (k.block vs m).R < n)
      (h3 : (k.block vs m).C < n) := Patch.body_eval (o := o) good env (call := call) ⟨npi, npj, nij⟩
        (fun y hy => ⟨(nx y hy).1.1, (nx y hy).1.2, (nx y hy).2⟩) h1 h2 h3 (vars m) rfl
  obtain ⟨s0, _, st⟩ := Patch.code_exec (o := o) good args ⟨fun _ _ => 0, fun _ _ _ => 0, m⟩ rfl
  refine ⟨s0.mem, fun s hs => ?_, (k.block vs m).D + (k.block vs m).R + (k.block vs m).C + 2, fun n hn => ?_⟩
  · obtain ⟨s', e, st'⟩ := Patch.code_exec (o := o) good args s hs
    exact ⟨s', e, st'.unique st⟩
  · obtain ⟨n, rfl⟩ : ∃ n', n = n' + 1 := ⟨n - 1, by omega⟩
    obtain ⟨f', e, st'⟩ := run (Prog.call o p n) (n + 1) (by omega) (by omega) (by omega)
    have em : f'.mem = s0.mem := st'.unique st
    exact call_plain hl hb hr hgv hh k.shape e em

end Wyve
