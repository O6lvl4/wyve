import Wyve.Fn
/-
  Typed storage gives back what was last put in.
-/
namespace Wyve

theorem Store.look_put {K} [DecidableEq K] (t : GTy) (k : K) (v d : t.den) (l : List (K × Sigma GTy.den)) :
    look t k d (put t k v l) = v := by
  induction l with
  | nil => simp [put, look]
  | cons e l ih =>
    obtain ⟨k', t', w⟩ := e
    simp only [put]
    split
    · simp [look]
    · next h => simp only [look, dif_neg h, ih]

theorem Store.look_put_ne {K} [DecidableEq K] (t t' : GTy) (k k' : K) (v : t.den) (d : t'.den)
    (h : ¬(k' = k ∧ t' = t)) (l : List (K × Sigma GTy.den)) : look t' k' d (put t k v l) = look t' k' d l := by
  have h' : ¬(k = k' ∧ t = t') := fun e => h ⟨e.1.symm, e.2.symm⟩
  induction l with
  | nil => simp only [put, look, dif_neg h']
  | cons e l ih =>
    obtain ⟨k₁, t₁, w⟩ := e
    simp only [put]
    split
    · next e =>
      obtain ⟨rfl, rfl⟩ := e
      simp only [look, dif_neg h']
    · simp only [look, ih]

theorem Store.get_set {K} [DecidableEq K] (s : Store K) (t : GTy) (k : K) (v : t.den) :
    (s.set t k v).get t k = v := look_put ..

theorem Store.get_set_other {K} [DecidableEq K] (s : Store K) (t t' : GTy) (k k' : K) (v : t.den)
    (h : ¬(k' = k ∧ t' = t)) : (s.set t k v).get t' k' = s.get t' k' := look_put_ne _ _ _ _ _ _ h _

theorem Store.get_set_ne {K} [DecidableEq K] (s : Store K) (t t' : GTy) (k k' : K) (v : t.den)
    (h : k' ≠ k) : (s.set t k v).get t' k' = s.get t' k' := get_set_other _ _ _ _ _ _ fun e => h e.1

end Wyve
