import Wyve.Proofs.Vectorize
/-
  `@effect` tells the truth: what LLVM is told through `readonly` and
  `writeonly` follows from the check.
-/
namespace Wyve
variable {F : Type}

theorem Stmt.run_steps (o : Ops F) (env : Env F) (s : Stmt) (m : Mem F) :
    s.run o env m = (s.steps env).foldl (fun m p => p.1.run o env p.2 m) m := by
  cases s with
  | assign a => rfl
  | loop iv lo hi b ln =>
    simp only [Stmt.run, Stmt.steps, runIters]
    generalize iters lo (hi.eval env) = is
    induction is generalizing m with
    | nil => rfl
    | cons i is ih =>
      simp only [List.foldl_cons, List.flatMap_cons, List.foldl_append, ih, List.foldl_map]
      rfl

theorem run_steps (o : Ops F) (env : Env F) (body : List Stmt) (m : Mem F) :
    run o env body m
      = (body.flatMap (Stmt.steps env)).foldl (fun m p => p.1.run o env p.2 m) m := by
  induction body generalizing m with
  | nil => rfl
  | cons s ss ih =>
    simp only [run, List.foldl_cons, List.flatMap_cons, List.foldl_append] at ih ⊢
    rw [ih, Stmt.run_steps]

theorem steps_mem (env : Env F) (body : List Stmt) :
    ∀ p ∈ body.flatMap (Stmt.steps env), p.1 ∈ body.flatMap Stmt.assigns := by
  intro p hp
  rw [List.mem_flatMap] at hp ⊢
  obtain ⟨s, hs, hp⟩ := hp
  refine ⟨s, hs, ?_⟩
  cases s with
  | assign a => simp only [Stmt.steps, List.mem_singleton] at hp; simp [Stmt.assigns, hp]
  | loop iv lo hi b ln =>
    simp only [Stmt.steps, List.mem_flatMap, List.mem_map] at hp
    obtain ⟨i, _, a, ha, rfl⟩ := hp
    exact ha

theorem effectOk_iff {e : Effect} {as : List Assign} (h : effectOk e as = true) :
    ∀ a ∈ as, a.arr ∈ e.writes ∧ ∀ l ∈ a.rhs.loads, l.1 ∈ e.reads := by
  simpa [effectOk, List.all_eq_true, Bool.and_eq_true] using h

theorem verified_effect (k : Verified) (e : Effect) (he : k.1.effect = some e) :
    effectOk e k.1.assigns = true := by
  have := k.2
  simp only [verify, he, Bool.and_eq_true] at this
  exact this.1.2

/-- Every element that no pointer in `writes(…)` leads to is left as it was. -/
theorem effect_writes (k : Verified) (e : Effect) (he : k.1.effect = some e)
    (o : Ops F) (env : Env F) (m : Mem F) (l : Loc)
    (hl : ∀ a ∈ e.writes, ∀ j, l ≠ env.loc a j) :
    (run o env k.1.body m).get l = m.get l := by
  have hok := effectOk_iff (verified_effect k e he)
  rw [run_steps]
  have hmem := steps_mem env k.1.body
  generalize k.1.body.flatMap (Stmt.steps env) = ps at hmem
  induction ps generalizing m with
  | nil => rfl
  | cons p ps ih =>
    simp only [List.foldl_cons]
    rw [ih _ fun q hq => hmem q (by simp [hq])]
    simp only [Assign.run, Mem.set]
    exact if_neg (hl _ (hok p.1 (hmem p (by simp))).1 _)

/-- Nothing beyond what `reads(…)` leads to influences the result: start from
    two memories that agree there, and afterwards every element is either equal
    in both or still what it was in each. -/
theorem effect_reads (k : Verified) (e : Effect) (he : k.1.effect = some e)
    (o : Ops F) (env : Env F) (m₁ m₂ : Mem F)
    (h : ∀ a ∈ e.reads, ∀ j, m₁.get (env.loc a j) = m₂.get (env.loc a j)) (l : Loc) :
    let r₁ := run o env k.1.body m₁
    let r₂ := run o env k.1.body m₂
    r₁.get l = r₂.get l ∨ (r₁.get l = m₁.get l ∧ r₂.get l = m₂.get l) := by
  have hok := effectOk_iff (verified_effect k e he)
  simp only [run_steps]
  have hmem := steps_mem env k.1.body
  generalize k.1.body.flatMap (Stmt.steps env) = ps at hmem
  suffices H : ∀ n₁ n₂ : Mem F, (∀ a ∈ e.reads, ∀ j, n₁.get (env.loc a j) = n₂.get (env.loc a j)) →
      (∀ l, n₁.get l = n₂.get l ∨ (n₁.get l = m₁.get l ∧ n₂.get l = m₂.get l)) →
      ∀ l, (ps.foldl (fun m p => p.1.run o env p.2 m) n₁).get l
          = (ps.foldl (fun m p => p.1.run o env p.2 m) n₂).get l ∨
        ((ps.foldl (fun m p => p.1.run o env p.2 m) n₁).get l = m₁.get l ∧
          (ps.foldl (fun m p => p.1.run o env p.2 m) n₂).get l = m₂.get l) from
    H m₁ m₂ h (fun _ => .inr ⟨rfl, rfl⟩) l
  induction ps with
  | nil => intro _ _ _ hr; exact hr
  | cons p ps ih =>
    intro n₁ n₂ hag hr
    simp only [List.foldl_cons]
    have hp := (hok p.1 (hmem p (by simp))).2
    have hv : p.1.rhs.eval o env n₁ p.2 = p.1.rhs.eval o env n₂ p.2 :=
      Expr.eval_congr o env _ _ _ _ fun l hl => hag l.1 (hp l hl) _
    apply ih (fun q hq => hmem q (by simp [hq]))
    · intro b hb j
      simp only [Assign.run, Mem.set, hv, hag b hb]
    · intro l
      simp only [Assign.run, Mem.set, hv]
      split
      · exact .inl rfl
      · exact hr l

end Wyve
