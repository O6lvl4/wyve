import Wyve.Core
/- What the block model gives for free. -/
namespace Wyve
variable {F : Type}

@[ext] theorem Mem.ext' {m n : Mem F} (h1 : ∀ l, m.get l = n.get l) (h2 : m.size = n.size)
    (h3 : m.next = n.next) (h4 : m.out = n.out) : m = n := by
  cases m; cases n; simp only [Mem.mk.injEq]; exact ⟨funext h1, h2, h3, h4⟩

/-- Every live block was handed out before `next`. Holds of an empty memory,
    and is kept by every operation. -/
def Mem.Ok (m : Mem F) : Prop := ∀ b n, m.size b = some n → b < m.next

theorem Mem.Ok.set {m : Mem F} (h : m.Ok) (l : Loc) (v : F) : (m.set l v).Ok := h

theorem Mem.Ok.alloc {m : Mem F} (h : m.Ok) (n : Nat) (v : F) : (m.alloc n v).1.Ok := by
  intro b k hb
  simp only [Mem.alloc] at hb ⊢
  split at hb
  · omega
  · have := h b k hb; omega

theorem Mem.Ok.free {m : Mem F} (h : m.Ok) (b : Nat) : (m.free b).Ok := by
  intro c n hc
  simp only [Mem.free] at hc
  split at hc
  · exact absurd hc (by simp)
  · exact h c n hc

/-- A new allocation overlaps nothing that was valid before it. -/
theorem alloc_apart {m : Mem F} (h : m.Ok) (n : Nat) (v : F) (l : Loc) (hl : m.valid l = true)
    (k : Int) : l ≠ ((m.alloc n v).2, k) := by
  intro e
  subst e
  simp only [Mem.valid, Mem.alloc] at hl
  split at hl
  · next hs => have := h _ _ hs; omega
  · exact absurd hl (by simp)

/-- A new allocation is usable, and leaves what was valid as it was. -/
theorem alloc_valid (m : Mem F) (n : Nat) (v : F) (k : Int) (h0 : 0 ≤ k) (h1 : k < n) :
    (m.alloc n v).1.valid ((m.alloc n v).2, k) = true := by
  simp [Mem.valid, Mem.alloc, h0, h1]

theorem alloc_keeps {m : Mem F} (h : m.Ok) (n : Nat) (v : F) (l : Loc) (hl : m.valid l = true) :
    (m.alloc n v).1.valid l = true ∧ (m.alloc n v).1.get l = m.get l := by
  have hne : l.1 ≠ m.next := fun e => alloc_apart h n v l hl l.2 (Prod.ext e rfl)
  simp only [Mem.valid] at hl ⊢
  simp only [Mem.alloc, if_neg hne]
  exact ⟨hl, trivial⟩

/-- Nothing in a freed block is valid, and no later allocation revives it. -/
theorem free_invalid (m : Mem F) (b : Nat) (k : Int) : (m.free b).valid (b, k) = false := by
  simp [Mem.valid, Mem.free]

theorem free_stays_invalid {m : Mem F} (b : Nat) (hb : b < m.next) (n : Nat) (v : F) (k : Int) :
    (((m.free b).alloc n v).1).valid (b, k) = false := by
  have : b ≠ m.next := by omega
  simp [Mem.valid, Mem.free, Mem.alloc, this]

/-- `valid` is exact: a block of `n` ends at `n`, and starts at 0. -/
theorem valid_iff (m : Mem F) (b n : Nat) (h : m.size b = some n) (k : Int) :
    m.valid (b, k) = true ↔ 0 ≤ k ∧ k < n := by
  simp [Mem.valid, h]

theorem Mem.set_comm (m : Mem F) (p q : Loc) (v w : F) (h : p ≠ q) :
    (m.set p v).set q w = (m.set q w).set p v := by
  refine Mem.ext' (fun l => ?_) rfl rfl rfl
  simp only [Mem.set]
  by_cases h1 : l = p <;> by_cases h2 : l = q
  · exact absurd (h1.symm.trans h2) h
  · rw [if_neg h2, if_pos h1, if_pos h1]
  · rw [if_pos h2, if_neg h1, if_pos h2]
  · rw [if_neg h2, if_neg h1, if_neg h1, if_neg h2]

end Wyve
