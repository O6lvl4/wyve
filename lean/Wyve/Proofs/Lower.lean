import Wyve.Lower
/- The register code of a loop body computes exactly the loop body. -/
namespace Wyve
variable {F : Type}

/-- The operand does not depend on registers from `n` up. -/
def Operand.Below (n : Nat) : Operand → Prop
  | .reg k => k < n
  | _ => True

theorem Operand.Below.mono {n m : Nat} {v : Operand} (hv : v.Below n) (h : n ≤ m) : v.Below m := by
  cases v with
  | reg k => exact Nat.lt_of_lt_of_le hv h
  | _ => trivial

theorem Operand.eval_congr (o : Ops F) (env : Env F) {r r' : Nat → F} {n : Nat} {v : Operand}
    (hv : v.Below n) (h : ∀ k < n, r' k = r k) : v.eval o env r' = v.eval o env r := by
  cases v with
  | reg k => exact h k hv
  | _ => rfl

theorem Operand.eval_setReg (o : Ops F) (env : Env F) (r : Nat → F) (n : Nat) (v : F) :
    (Operand.reg n).eval o env (setReg r n v) = v := by simp [Operand.eval, setReg]

theorem lowerExpr_correct (o : Ops F) (env : Env F) (i : Int) (e : Expr) (n : Nat) (s : State F) :
    let c := lowerExpr e n
    let s' := execCode o env i s c.1
    n ≤ c.2.2 ∧ c.2.1.Below c.2.2 ∧ s'.mem = s.mem ∧ (∀ k < n, s'.regs k = s.regs k) ∧
      c.2.1.eval o env s'.regs = e.eval o env s.mem i := by
  induction e generalizing n s with
  | lit | var => simp [lowerExpr, execCode, Operand.Below, Operand.eval, Expr.eval]
  | load a x =>
    refine ⟨by simp [lowerExpr], by simp [lowerExpr, Operand.Below], rfl, ?_, ?_⟩
    · intro k hk
      simp [lowerExpr, execCode, Instr.exec, setReg, Nat.ne_of_lt hk]
    · simp [lowerExpr, execCode, Instr.exec, setReg, Operand.eval, Expr.eval]
  | neg a ih | exp a ih =>
    obtain ⟨h1, h2, h3, h4, h5⟩ := ih n s
    simp only [lowerExpr, execCode, List.foldl_append, List.foldl_cons, List.foldl_nil,
      Instr.exec] at *
    refine ⟨Nat.le_succ_of_le h1, Nat.lt_succ_self _, h3, ?_, ?_⟩
    · intro k hk
      simp only [setReg]
      rw [if_neg (Nat.ne_of_lt (Nat.lt_of_lt_of_le hk h1)), h4 k hk]
    · rw [Operand.eval_setReg, h5]; rfl
  | fma a b c iha ihb ihc =>
    obtain ⟨a1, a2, a3, a4, a5⟩ := iha n s
    obtain ⟨b1, b2, b3, b4, b5⟩ := ihb (lowerExpr a n).2.2 (execCode o env i s (lowerExpr a n).1)
    obtain ⟨c1, c2, c3, c4, c5⟩ := ihc (lowerExpr b (lowerExpr a n).2.2).2.2
      (execCode o env i (execCode o env i s (lowerExpr a n).1) (lowerExpr b (lowerExpr a n).2.2).1)
    have ha := (Operand.eval_congr o env (a2.mono b1) c4).trans ((Operand.eval_congr o env a2 b4).trans a5)
    have hb := (Operand.eval_congr o env b2 c4).trans b5
    simp only [lowerExpr, execCode, List.foldl_append, List.foldl_cons, List.foldl_nil,
      Instr.exec] at *
    refine ⟨Nat.le_succ_of_le (Nat.le_trans a1 (Nat.le_trans b1 c1)), Nat.lt_succ_self _,
      c3.trans (b3.trans a3), ?_, ?_⟩
    · intro k hk
      simp only [setReg]
      have hk' := Nat.lt_of_lt_of_le hk a1
      have hk'' := Nat.lt_of_lt_of_le hk' b1
      rw [if_neg (Nat.ne_of_lt (Nat.lt_of_lt_of_le hk'' c1)), c4 k hk'', b4 k hk', a4 k hk]
    · rw [Operand.eval_setReg, ha, hb, c5, b3, a3]; rfl
  | bin op a b iha ihb =>
    obtain ⟨a1, a2, a3, a4, a5⟩ := iha n s
    obtain ⟨b1, b2, b3, b4, b5⟩ := ihb (lowerExpr a n).2.2 (execCode o env i s (lowerExpr a n).1)
    simp only [lowerExpr, execCode, List.foldl_append, List.foldl_cons, List.foldl_nil,
      Instr.exec] at *
    refine ⟨Nat.le_succ_of_le (Nat.le_trans a1 b1), Nat.lt_succ_self _, b3.trans a3, ?_, ?_⟩
    · intro k hk
      simp only [setReg]
      have hk' := Nat.lt_of_lt_of_le hk a1
      rw [if_neg (Nat.ne_of_lt (Nat.lt_of_lt_of_le hk' b1)), b4 k hk', a4 k hk]
    · rw [Operand.eval_setReg, Operand.eval_congr o env a2 b4, a5, b5, a3]; rfl

/-- Running the lowered body leaves the memory `runBody` specifies. -/
theorem lowerBody_correct (o : Ops F) (env : Env F) (i : Int) (body : List Assign) (n : Nat)
    (s : State F) :
    (execCode o env i s (lowerBody body n).1).mem = runBody o env body s.mem i := by
  induction body generalizing n s with
  | nil => rfl
  | cons a as ih =>
    obtain ⟨_, _, h3, _, h5⟩ := lowerExpr_correct o env i a.rhs n s
    simp only [lowerBody, lowerAssign, execCode, List.foldl_append, List.foldl_cons,
      List.foldl_nil] at *
    rw [ih]
    simp only [Instr.exec, runBody, List.foldl_cons, Assign.run, h3, h5]

end Wyve
