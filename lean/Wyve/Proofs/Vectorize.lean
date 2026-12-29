import Wyve.Verify
import Wyve.Proofs.Memory
/-
  Vectorizing an accepted loop changes nothing, bit for bit.

  `runBlocks` is the vector schedule: split the iterations into blocks, and
  within a block run each statement for all lanes (every load before any
  store) before moving to the next statement.

  Pointers may overlap. What rules out harm is `Apart`, the exact meaning of
  the `@noalias` the caller agreed to: it speaks only of elements the kernel
  really touches.
-/
namespace Wyve
variable {F : Type}

/-- One statement, all lanes: values are computed from the incoming memory. -/
def Assign.runLanes (o : Ops F) (env : Env F) (is : List Int) (m : Mem F) (a : Assign) : Mem F :=
  is.foldl (fun m' i => m'.set (env.loc a.arr (a.idx.at i)) (a.rhs.eval o env m i)) m

def runBlock (o : Ops F) (env : Env F) (body : List Assign) (m : Mem F) (is : List Int) : Mem F :=
  body.foldl (Assign.runLanes o env is) m

def runBlocks (o : Ops F) (env : Env F) (body : List Assign) (m : Mem F)
    (blocks : List (List Int)) : Mem F :=
  blocks.foldl (runBlock o env body) m

theorem Expr.eval_congr (o : Ops F) (env : Env F) (m m' : Mem F) (i : Int) (e : Expr)
    (h : ∀ l ∈ e.loads, m.get (env.loc l.1 (l.2.at i)) = m'.get (env.loc l.1 (l.2.at i))) :
    e.eval o env m i = e.eval o env m' i := by
  induction e with
  | lit | var => rfl
  | load a x => exact h (a, x) (by simp [Expr.loads])
  | bin op a b iha ihb =>
    simp only [Expr.loads, List.mem_append] at h
    simp only [Expr.eval, iha fun l hl => h l (.inl hl), ihb fun l hl => h l (.inr hl)]
  | neg a ih | exp a ih => simp only [Expr.eval, ih h]
  | fma a b c iha ihb ihc =>
    simp only [Expr.loads, List.mem_append] at h
    simp only [Expr.eval, iha fun l hl => h l (.inl hl), ihb fun l hl => h l (.inr (.inl hl)),
      ihc fun l hl => h l (.inr (.inr hl))]

/-- What `a` writes in one of the iterations `is`, `b` does not touch in another. -/
def Clear (env : Env F) (is : List Int) (a b : Assign) : Prop :=
  ∀ i ∈ is, ∀ j ∈ is, i ≠ j → ∀ u ∈ b.touches,
    env.loc a.arr (a.idx.at i) ≠ env.loc u.1 (u.2.at j)

theorem Clear.tail {env : Env F} {i : Int} {is : List Int} {a b : Assign}
    (h : Clear env (i :: is) a b) : Clear env is a b :=
  fun x hx y hy => h x (by simp [hx]) y (by simp [hy])

/-- What the caller promises by `@noalias`: among the elements the kernel
    touches, a written one is never reached through another pointer when either
    of the two pointers is `@noalias`. -/
def Kernel.Apart (k : Kernel) (env : Env F) (steps : List (Assign × Int)) : Prop :=
  ∀ s ∈ steps, ∀ t ∈ steps, ∀ u ∈ t.1.touches, u.1 ≠ s.1.arr →
    (k.isNoalias s.1.arr || k.isNoalias u.1) = true →
    env.loc s.1.arr (s.1.idx.at s.2) ≠ env.loc u.1 (u.2.at t.2)

theorem Idx.at_ne {x : Idx} (h : x.iv = true) {i j : Int} (hne : i ≠ j) : x.at i ≠ x.at j := by
  simp only [Idx.at, h, if_true]; omega

theorem legal_clear {k : Kernel} {body : List Assign} {env : Env F} {is : List Int}
    (hl : legalBody body = true) (hs : k.separated body = true)
    (ha : k.Apart env (is.flatMap fun i => body.map (·, i))) :
    ∀ a ∈ body, ∀ b ∈ body, Clear env is a b := by
  intro a hab b hbb i hi j hj hne u hu
  simp only [legalBody, List.all_eq_true, Bool.and_eq_true, Bool.or_eq_true, bne_iff_ne,
    beq_iff_eq] at hl
  simp only [Kernel.separated, List.all_eq_true, Bool.or_eq_true, beq_iff_eq] at hs
  obtain ⟨hiv, hall⟩ := hl a hab
  obtain ⟨hw, hr⟩ := hall b hbb
  by_cases he : u.1 = a.arr
  · have : u.2 = a.idx := by
      simp only [Assign.touches, List.mem_append, List.mem_singleton] at hu
      rcases hu with hu | rfl
      · exact (hr u hu).resolve_left (fun n => n he)
      · exact hw.resolve_left (fun n => n he)
    rw [he, this]
    intro e
    have := congrArg Prod.snd e
    simp only [Env.loc] at this
    exact Idx.at_ne hiv hne (by omega)
  · refine ha (a, i) ?_ (b, j) ?_ u hu he ?_
    · exact List.mem_flatMap.mpr ⟨i, hi, List.mem_map.mpr ⟨a, hab, rfl⟩⟩
    · exact List.mem_flatMap.mpr ⟨j, hj, List.mem_map.mpr ⟨b, hbb, rfl⟩⟩
    · have := hs a hab b hbb u hu
      simp only [Bool.or_eq_true]
      rcases this with (h | h) | h
      · exact absurd h he
      · exact .inl h
      · exact .inr h

theorem eval_set (o : Ops F) (env : Env F) {b : Assign} (l : Loc) (j : Int)
    (h : ∀ u ∈ b.touches, l ≠ env.loc u.1 (u.2.at j)) (m : Mem F) (v : F) :
    b.rhs.eval o env (m.set l v) j = b.rhs.eval o env m j := by
  apply Expr.eval_congr
  intro u hu
  simp only [Mem.set]
  exact if_neg fun e => h u (by simp [Assign.touches, hu]) e.symm

/-- Different iterations of accepted statements commute. -/
theorem Assign.run_comm (o : Ops F) (env : Env F) {is : List Int} {a b : Assign}
    (hab : Clear env is a b) (hba : Clear env is b a) {i j : Int} (hi : i ∈ is) (hj : j ∈ is)
    (hne : i ≠ j) (m : Mem F) :
    b.run o env j (a.run o env i m) = a.run o env i (b.run o env j m) := by
  simp only [Assign.run, eval_set o env _ j (hab i hi j hj hne),
    eval_set o env _ i (hba j hj i hi (Ne.symm hne))]
  exact Mem.set_comm m _ _ _ _ (hab i hi j hj hne (b.arr, b.idx) (by simp [Assign.touches]))

theorem runLanes_eq (o : Ops F) (env : Env F) {a : Assign} (is : List Int)
    (h : Clear env is a a) (hn : is.Nodup) (m : Mem F) :
    a.runLanes o env is m = is.foldl (fun m i => a.run o env i m) m := by
  suffices H : ∀ m', (∀ i ∈ is, a.rhs.eval o env m' i = a.rhs.eval o env m i) →
      is.foldl (fun m' i => m'.set (env.loc a.arr (a.idx.at i)) (a.rhs.eval o env m i)) m'
        = is.foldl (fun m i => a.run o env i m) m' from H m fun _ _ => rfl
  induction is with
  | nil => intros; rfl
  | cons i is ih =>
    intro m' hm
    rw [List.nodup_cons] at hn
    simp only [List.foldl_cons]
    rw [ih h.tail hn.2]
    · simp only [Assign.run, hm i (by simp)]
    · intro j hj
      rw [eval_set o env _ j (h i (by simp) j (by simp [hj]) (fun e : i = j => hn.1 (e ▸ hj)))]
      exact hm j (by simp [hj])

/-- A statement at iteration `i` moves past a whole other iteration. -/
theorem body_past (o : Ops F) (env : Env F) {is : List Int} (a : Assign) (rest : List Assign)
    (h : ∀ b ∈ rest, Clear env is a b ∧ Clear env is b a) {i j : Int} (hi : i ∈ is) (hj : j ∈ is)
    (hne : i ≠ j) (m : Mem F) :
    runBody o env rest (a.run o env i m) j = a.run o env i (runBody o env rest m j) := by
  induction rest generalizing m with
  | nil => rfl
  | cons b rest ih =>
    simp only [runBody, List.foldl_cons]
    have hb := h b (by simp)
    rw [Assign.run_comm o env hb.1 hb.2 hi hj hne]
    exact ih (fun c hc => h c (by simp [hc])) _

theorem iters_past (o : Ops F) (env : Env F) {all : List Int} (a : Assign) (rest : List Assign)
    (h : ∀ b ∈ rest, Clear env all a b ∧ Clear env all b a) (i : Int) (hi : i ∈ all)
    (is : List Int) (hsub : ∀ j ∈ is, j ∈ all) (hni : i ∉ is) (m : Mem F) :
    is.foldl (fun m i => a.run o env i m) (runBody o env rest m i)
      = runBody o env rest (is.foldl (fun m i => a.run o env i m) m) i := by
  induction is generalizing m with
  | nil => rfl
  | cons j is ih =>
    simp only [List.mem_cons, not_or] at hni
    simp only [List.foldl_cons]
    rw [← body_past o env a rest h (hsub j (by simp)) hi (Ne.symm hni.1)]
    exact ih (fun k hk => hsub k (by simp [hk])) hni.2 _

/-- Loop distribution. -/
theorem distribute (o : Ops F) (env : Env F) (a : Assign) (rest : List Assign) (is : List Int)
    (h : ∀ b ∈ rest, Clear env is a b ∧ Clear env is b a) (hn : is.Nodup) (m : Mem F) :
    runIters o env (a :: rest) m is
      = runIters o env rest (is.foldl (fun m i => a.run o env i m) m) is := by
  induction is generalizing m with
  | nil => rfl
  | cons i is ih =>
    rw [List.nodup_cons] at hn
    simp only [runIters, List.foldl_cons] at ih ⊢
    rw [ih (fun b hb => ⟨(h b hb).1.tail, (h b hb).2.tail⟩) hn.2]
    have : runBody o env (a :: rest) m i = runBody o env rest (a.run o env i m) i := rfl
    rw [this, iters_past o env a rest h i (by simp) is (fun j hj => by simp [hj]) hn.1]

theorem runBlock_eq (o : Ops F) (env : Env F) (body : List Assign) (is : List Int)
    (h : ∀ a ∈ body, ∀ b ∈ body, Clear env is a b) (hn : is.Nodup) (m : Mem F) :
    runBlock o env body m is = runIters o env body m is := by
  induction body generalizing m with
  | nil =>
    simp only [runBlock, runIters, List.foldl_nil]
    clear hn h
    induction is with
    | nil => rfl
    | cons i is ih => simpa [runBody] using ih
  | cons a rest ih =>
    rw [distribute o env a rest is (fun b hb => ⟨h a (by simp) b (by simp [hb]),
      h b (by simp [hb]) a (by simp)⟩) hn]
    rw [← runLanes_eq o env is (h a (by simp) a (by simp)) hn]
    exact ih (fun x hx y hy => h x (by simp [hx]) y (by simp [hy])) _

/-- **Any** way of cutting a loop's iterations into vector blocks, of any
    widths and with any remainder, gives exactly the scalar result, provided
    no iteration touches what another one writes. -/
theorem vectorize_exact (o : Ops F) (env : Env F) (body : List Assign) (blocks : List (List Int))
    (h : ∀ a ∈ body, ∀ b ∈ body, Clear env blocks.flatten a b) (hn : blocks.flatten.Nodup)
    (m : Mem F) :
    runBlocks o env body m blocks = runIters o env body m blocks.flatten := by
  induction blocks generalizing m with
  | nil => rfl
  | cons b bs ih =>
    rw [List.flatten_cons, List.nodup_append] at hn
    have hsub : ∀ {xs : List Int}, (∀ x ∈ xs, x ∈ (b :: bs).flatten) →
        ∀ a ∈ body, ∀ c ∈ body, Clear env xs a c :=
      fun hx a ha c hc i hi j hj => h a ha c hc i (hx i hi) j (hx j hj)
    simp only [runBlocks, List.foldl_cons, List.flatten_cons, runIters, List.foldl_append] at ih ⊢
    rw [ih (hsub fun x hx => by rw [List.flatten_cons]; exact List.mem_append_right _ hx) hn.2.1,
      runBlock_eq o env body b
        (hsub fun x hx => by rw [List.flatten_cons]; exact List.mem_append_left _ hx) hn.1]
    rfl

theorem iters_nodup (lo hi : Nat) : (iters lo hi).Nodup := by
  unfold iters
  exact (List.nodup_range' (step := 1)).map _ (fun _ _ h e => h (Int.ofNat.inj e))

/-- Every loop of a kernel that passed `verify` may be vectorized so, for any
    caller that keeps its `@noalias` promise. -/
theorem verified_vectorize_exact (k : Verified) (v : Vectorize) (hv : k.1.vectorize = some v)
    (o : Ops F) (env : Env F) (hap : k.1.Apart env (k.1.body.flatMap (Stmt.steps env)))
    (iv : String) (lo : Nat) (hi : Bound) (body : List Assign) (ln : Nat)
    (hs : Stmt.loop iv lo hi body ln ∈ k.1.body)
    (blocks : List (List Int)) (hb : blocks.flatten = iters lo (hi.eval env)) (m : Mem F) :
    runBlocks o env body m blocks = (Stmt.loop iv lo hi body ln).run o env m := by
  have hk := k.2
  simp only [verify, hv, Bool.and_eq_true, List.all_eq_true] at hk
  have hvec := hk.2.2 _ hs
  simp only [Stmt.vecOk, Bool.and_eq_true] at hvec
  have hap' : k.1.Apart env ((iters lo (hi.eval env)).flatMap fun i => body.map (·, i)) :=
    fun s hs' t ht => hap s (List.mem_flatMap.mpr ⟨_, hs, hs'⟩) t (List.mem_flatMap.mpr ⟨_, hs, ht⟩)
  rw [vectorize_exact o env body blocks (hb ▸ legal_clear hvec.1 hvec.2 hap')
    (hb ▸ iters_nodup _ _), hb]
  rfl

end Wyve
