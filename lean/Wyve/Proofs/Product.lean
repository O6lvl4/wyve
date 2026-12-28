import Wyve.Product
import Wyve.Proofs.Outer
/-
  The whole product: the matrix unit's program, copies and all, leaves in `c`
  what the three loops leave there.
-/
namespace Wyve
open Sme

/-- The sizes and places of one product, and memory as it was. -/
structure Whole where
  (M K N : Nat)
  (a b c : Loc)
  m : Mem Cell

namespace Whole
variable (B : Whole) (o : FOps)

def atC (i j : Nat) : Loc := B.c.up (i * B.N + j)
def valA (i p : Nat) : BitVec 32 := GTy.f32.ofCell (B.m.get (B.a.up (i * B.K + p)))
def valB (p j : Nat) : BitVec 32 := GTy.f32.ofCell (B.m.get (B.b.up (p * B.N + j)))

/-- The sum for `c[i][j]` after `p` steps. -/
def acc (i j : Nat) : Nat → BitVec 32
  | 0 => 0
  | p + 1 => o.fma (B.valA i p) (B.valB p j) (acc i j p)

/-- Is `q` an element of `c`? -/
def InC (q : Loc) : Prop := ∃ i j, i < B.M ∧ j < B.N ∧ q = B.atC i j

structure Good : Prop where
  va : ∀ i p, i < B.M → p < B.K → B.m.valid (B.a.up (i * B.K + p)) = true
  vb : ∀ p j, p < B.K → j < B.N → B.m.valid (B.b.up (p * B.N + j)) = true
  vc : ∀ i j, i < B.M → j < B.N → B.m.valid (B.atC i j) = true
  na : ∀ i p, i < B.M → p < B.K → ¬ B.InC (B.a.up (i * B.K + p))
  nb : ∀ p j, p < B.K → j < B.N → ¬ B.InC (B.b.up (p * B.N + j))

/-- Memory when the elements in `D` are finished, and nothing outside `c` has changed. -/
structure Done (D : Nat → Nat → Prop) (m : Mem Cell) : Prop where
  size : m.size = B.m.size
  next : m.next = B.m.next
  out : m.out = B.m.out
  fin : ∀ i j, i < B.M → j < B.N → D i j → m.get (B.atC i j) = GTy.f32.toCell (B.acc o i j B.K)
  rest : ∀ q, ¬ B.InC q → m.get q = B.m.get q

variable {B o}

theorem atC_inj {i j i' j' : Nat} (hj : j < B.N) (hj' : j' < B.N) (h : B.atC i j = B.atC i' j') : i = i' ∧ j = j' := by
  have := Patch.up_inj h
  exact Patch.cell_inj (S := B.N) (T := 0) (C := B.N) (by omega) hj hj' (by simpa using this)

/-! ### The loops -/

structure Env (B : Whole) (u : Product) (env : GEnv) : Prop where
  a : env.ptr u.a = B.a
  b : env.ptr u.b = B.b
  c : env.ptr u.c = B.c
  la : (env.size u.la).toNat = B.M * B.K
  lb : (env.size u.lb).toNat = B.K * B.N
  lc : (env.size u.lc).toNat = B.M * B.N
  sa : B.M * B.K < 2 ^ 62
  sb : B.K * B.N < 2 ^ 62
  sc : B.M * B.N < 2 ^ 62

structure Vars (B : Whole) (u : Product) (env : GEnv) (f : Frame) : Prop where
  still : Patch.Still env f
  rows : (f.vars.get .u64 u.rows).toNat = B.M
  inner : (f.vars.get .u64 u.inner).toNat = B.K
  cols : (f.vars.get .u64 u.cols).toNat = B.N

theorem keep {f : Frame} {t t' : GTy} {x y : String} (v : t.den) (h : y ≠ x) :
    (f.vars.set t x v).get t' y = f.vars.get t' y := Patch.get_set_ne v h

theorem Vars.set {u : Product} {env : GEnv} {f : Frame} (h : B.Vars u env f) {t : GTy} {x : String} (v : t.den)
    (h1 : u.rows ≠ x) (h2 : u.inner ≠ x) (h3 : u.cols ≠ x) : B.Vars u env { f with vars := f.vars.set t x v } :=
  ⟨h.still, (congrArg BitVec.toNat (keep (t' := .u64) v h1)).trans h.rows,
    (congrArg BitVec.toNat (keep (t' := .u64) v h2)).trans h.inner, (congrArg BitVec.toNat (keep (t' := .u64) v h3)).trans h.cols⟩

/-- No two names that matter are the same. -/
structure Names (u : Product) : Prop where
  ij : u.i ≠ u.j
  ip : u.i ≠ u.p
  jp : u.j ≠ u.p
  size : ∀ x ∈ [u.rows, u.inner, u.cols], x ≠ u.i ∧ x ≠ u.j ∧ x ≠ u.p
  sum : ∀ x ∈ [u.rows, u.inner, u.cols, u.i, u.j, u.p], x ≠ u.sum

theorem add_eval (g : B.Good) {u : Product} {env : GEnv} (he : B.Env u env) {call : CallSem} {n : Nat}
    {i j p : Nat} (hi : i < B.M) (hj : j < B.N) (hp : p < B.K) {f : Frame} (hv : B.Vars u env f)
    (ei : (f.vars.get .u64 u.i).toNat = i) (ej : (f.vars.get .u64 u.j).toNat = j) (ep : (f.vars.get .u64 u.p).toNat = p)
    (es : f.vars.get .f32 u.sum = B.acc o i j p) {D : Nat → Nat → Prop} (hd : B.Done o D f.mem) :
    u.add.eval o call n f = some (.norm { f with vars := f.vars.set .f32 u.sum (B.acc o i j (p + 1)) }) := by
  have ha := Patch.row_lt hi hp
  have hb := Patch.row_lt hp hj
  have := he.sa; have := he.sb
  have e1 := Patch.at_eval (o := o) ei hv.inner ep (by omega)
  have e2 := Patch.at_eval (o := o) ep hv.cols ej (by omega)
  have a1 := Patch.access_ok hv.still he.la he.sa ha he.a (by simp only [Mem.valid, hd.size]; exact g.va i p hi hp)
  have a2 := Patch.access_ok hv.still he.lb he.sb hb he.b (by simp only [Mem.valid, hd.size]; exact g.vb p j hp hj)
  have g1 := hd.rest _ (g.na i p hi hp)
  have g2 := hd.rest _ (g.nb p j hp hj)
  simp only [Product.add, GS.eval, GE.eval, e1, e2, a1, a2, bind, Except.bind, pure, Except.pure, Res.ofExcept, g1, g2, es]
  rfl

theorem cell_eval (g : B.Good) (hz : o.lit 0 = 0) {u : Product} (nm : Names u) {env : GEnv} (he : B.Env u env) {call : CallSem} {n : Nat}
    (hK : B.K < n) {i j : Nat} (hi : i < B.M) (hj : j < B.N) {f : Frame} (hv : B.Vars u env f)
    (ei : (f.vars.get .u64 u.i).toNat = i) (ej : (f.vars.get .u64 u.j).toNat = j)
    {D : Nat → Nat → Prop} (hd : B.Done o D f.mem) :
    ∃ f', u.cell.eval o call n f = some (.norm f') ∧ B.Vars u env f' ∧ (f'.vars.get .u64 u.i).toNat = i ∧
      (f'.vars.get .u64 u.j).toNat = j ∧ B.Done o (fun i' j' => D i' j' ∨ (i' = i ∧ j' = j)) f'.mem := by
  have ns := nm.sum; have nz := nm.size
  simp only [List.mem_cons, List.not_mem_nil, or_false, forall_eq_or_imp, forall_eq] at ns nz
  obtain ⟨s1, s2, s3, s4, s5, s6⟩ := ns
  obtain ⟨⟨r1, r2, r3⟩, ⟨k1, k2, k3⟩, ⟨c1, c2, c3⟩⟩ := nz
  have bK : B.K < 2 ^ 64 := by rw [← hv.inner]; exact (f.vars.get .u64 u.inner).isLt
  let f0 : Frame := { f with vars := f.vars.set .f32 u.sum 0 }
  have v0 : B.Vars u env f0 := hv.set (t := .f32) 0 s1 s2 s3
  obtain ⟨f1, e1, v1, i1, j1, m1, sum1⟩ := Patch.count_eval (o := o) (call := call) (n := n) (iv := u.p) (hi := u.inner) (b := u.add) (H := B.K)
    (fun p f' => B.Vars u env f' ∧ (f'.vars.get .u64 u.i).toNat = i ∧ (f'.vars.get .u64 u.j).toNat = j ∧ f'.mem = f.mem ∧
      f'.vars.get .f32 u.sum = B.acc o i j p) hK bK (fun _ _ h => h.1.inner)
    (fun p f' v h => ⟨h.1.set (t := .u64) v r3 k3 c3, (congrArg BitVec.toNat (keep (t := .u64) (t' := .u64) v nm.ip)).trans h.2.1,
      (congrArg BitVec.toNat (keep (t := .u64) (t' := .u64) v nm.jp)).trans h.2.2.1, h.2.2.2.1,
      (keep (t := .u64) (t' := .f32) v (Ne.symm s6)).trans h.2.2.2.2⟩)
    (fun p f' hp h ep => by
      have := add_eval g he (call := call) (n := n) hi hj hp h.1 h.2.1 h.2.2.1 ep h.2.2.2.2 (by rw [h.2.2.2.1]; exact hd)
      exact ⟨_, this, (congrArg BitVec.toNat (keep (t := .f32) (t' := .u64) _ s6)).trans ep, h.1.set (t := .f32) _ s1 s2 s3,
        (congrArg BitVec.toNat (keep (t := .f32) (t' := .u64) _ s4)).trans h.2.1,
        (congrArg BitVec.toNat (keep (t := .f32) (t' := .u64) _ s5)).trans h.2.2.1, h.2.2.2.1, Patch.get_set_eq _⟩)
    f0 ⟨v0, (congrArg BitVec.toNat (keep (t := .f32) (t' := .u64) _ s4)).trans ei,
      (congrArg BitVec.toNat (keep (t := .f32) (t' := .u64) _ s5)).trans ej, rfl, Patch.get_set_eq _⟩
  have hc := Patch.row_lt hi hj
  have := he.sc
  have e2 := Patch.at_eval (o := o) i1 v1.cols j1 (by omega)
  have a2 := Patch.access_ok v1.still he.lc he.sc hc he.c (by rw [m1]; simp only [Mem.valid, hd.size]; exact g.vc i j hi hj)
  refine ⟨{ f1 with mem := f1.mem.set (B.atC i j) (GTy.f32.toCell (B.acc o i j B.K)) }, ?_, ⟨v1.still, v1.rows, v1.inner, v1.cols⟩, i1, j1, ?_⟩
  · have e0 : (GS.set .f32 u.sum (.f32 0)).eval o call n f = some (.norm f0) := by
      simp only [GS.eval, GE.eval, hz, bind, Except.bind, pure, Except.pure, Res.ofExcept]; rfl
    have e3 : (GS.store .f32 u.c u.lc (.at u.i u.cols u.j) (.var .f32 u.sum)).eval o call n f1 =
        some (.norm { f1 with mem := f1.mem.set (B.atC i j) (GTy.f32.toCell (B.acc o i j B.K)) }) := by
      simp only [GS.eval, GE.eval, e2, a2, bind, Except.bind, pure, Except.pure, Res.ofExcept, sum1]; rfl
    rw [Product.cell, GS.eval, e0]
    simp only
    rw [GS.eval, e1]
    simp only
    exact e3
  · rw [m1]
    refine ⟨hd.size, hd.next, hd.out, fun i' j' hi' hj' h => ?_, fun q hq => ?_⟩
    · by_cases e : B.atC i' j' = B.atC i j
      · obtain ⟨rfl, rfl⟩ := atC_inj hj' hj e
        simp [Mem.set]
      · simp only [Mem.set, e, if_false]
        exact hd.fin i' j' hi' hj' (h.resolve_right fun h => e (by rw [h.1, h.2]))
    · have : q ≠ B.atC i j := fun e => hq ⟨i, j, hi, hj, e⟩
      simp only [Mem.set, this, if_false]; exact hd.rest q hq

theorem body_eval (g : B.Good) (hz : o.lit 0 = 0) {u : Product} (nm : Names u) {env : GEnv} (he : B.Env u env) {call : CallSem} {n : Nat}
    (hM : B.M < n) (hK : B.K < n) (hN : B.N < n) {f : Frame} (hv : B.Vars u env f) (hm : f.mem = B.m) :
    ∃ f', u.body.eval o call n f = some (.norm f') ∧ B.Done o (fun _ _ => True) f'.mem := by
  have nz := nm.size
  simp only [List.mem_cons, List.not_mem_nil, or_false, forall_eq_or_imp, forall_eq] at nz
  obtain ⟨⟨r1, r2, r3⟩, ⟨k1, k2, k3⟩, ⟨c1, c2, c3⟩⟩ := nz
  have bM : B.M < 2 ^ 64 := by rw [← hv.rows]; exact (f.vars.get .u64 u.rows).isLt
  have bN : B.N < 2 ^ 64 := by rw [← hv.cols]; exact (f.vars.get .u64 u.cols).isLt
  obtain ⟨f', e, _, h⟩ := Patch.count_eval (o := o) (call := call) (n := n) (iv := u.i) (hi := u.rows) (b := .count u.j u.cols u.cell) (H := B.M)
    (fun i f => B.Vars u env f ∧ B.Done o (fun i' _ => i' < i) f.mem) hM bM (fun _ _ h => h.1.rows)
    (fun _ _ v h => ⟨h.1.set (t := .u64) v r1 k1 c1, h.2⟩)
    (fun i f hi h ei => by
      obtain ⟨f', e, v, i1, h⟩ := Patch.count_eval (o := o) (call := call) (n := n) (iv := u.j) (hi := u.cols) (b := u.cell) (H := B.N)
        (fun j f => B.Vars u env f ∧ (f.vars.get .u64 u.i).toNat = i ∧ B.Done o (fun i' j' => i' < i ∨ (i' = i ∧ j' < j)) f.mem) hN bN
        (fun _ _ h => h.1.cols)
        (fun _ _ v h => ⟨h.1.set (t := .u64) v r2 k2 c2, (congrArg BitVec.toNat (keep (t := .u64) (t' := .u64) v nm.ij)).trans h.2.1, h.2.2⟩)
        (fun j f hj h ej => by
          obtain ⟨f', e, v, i1, j1, d⟩ := cell_eval g hz nm he (call := call) hK hi hj h.1 h.2.1 ej h.2.2
          exact ⟨f', e, j1, v, i1, d.size, d.next, d.out, fun i' j' hi' hj' h' => d.fin i' j' hi' hj' (by omega), d.rest⟩)
        f ⟨h.1, ei, h.2.size, h.2.next, h.2.out, fun i' j' hi' hj' h' => h.2.fin i' j' hi' hj' (by omega), h.2.rest⟩
      exact ⟨f', e, i1, v, h.size, h.next, h.out, fun i' j' hi' hj' h' => h.fin i' j' hi' hj' (by omega), h.rest⟩)
    f ⟨hv, by rw [hm]; exact ⟨rfl, rfl, rfl, fun _ _ _ _ h => absurd h (Nat.not_lt_zero _), fun _ _ => rfl⟩⟩
  exact ⟨f', e, h.size, h.next, h.out, fun i j hi hj _ => h.fin i j hi hj hi, h.rest⟩

end Whole
end Wyve
