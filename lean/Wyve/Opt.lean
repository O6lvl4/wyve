import Wyve.Flow
/-
  What LLVM cannot find out by itself, found here and told to it. Three things:

  - which of two counters stays behind the other (`at <= i` in a partition), so that
    the check of one makes that of the other idle;
  - that a sum of small numbers cannot overflow, so that it can be vectorized;
  - that a count of something in a loop cannot, as it is at most the loop's variable.

  `opt_same` proves that a program means the same after this.
-/
namespace Wyve

/-! ### What stays below what -/

/-- `x + k` or `x - k`: by how much it differs from `x`. -/
def GE.step (x : String) : GE .u64 → Option Int
  | .bin _ .add (.var _ z) (.u64 k) => if z = x then some k.toNat else none
  | .bin _ .sub (.var _ z) (.u64 k) => if z = x then some (-k.toNat) else none
  | _ => none

/-- The least and the most that the variable `x` grows by, if control goes on after. -/
def GS.moves (x : String) : GS → Option (Int × Int)
  | .set t y e => if h : t = .u64 ∧ y = x then ((h.1 ▸ e : GE .u64).step x).map fun d => (d, d) else some (0, 0)
  | .seq a b => match a.moves x, b.moves x with
    | some (l, h), some (l', h') => some (l + l', h + h')
    | _, _ => none
  | .ite _ a b => match a.moves x, b.moves x with
    | some (l, h), some (l', h') => some (min l l', max h h')
    | _, _ => none
  | .while _ b => if b.moves x = some (0, 0) then some (0, 0) else none
  | .call c => if c.dst = some (.u64, x) ∨ c.bind.map (fun b => lengthName b.1) = some x ∨ x ∈ c.takes.map (·.2) ∨ (.u64, x) ∈ c.also then none else some (0, 0)
  | _ => some (0, 0)

/-- What stands for the number 0 among the variables. -/
def zero : String := "0"

def GS.shifts (st : GS) (x : String) : Option (Int × Int) := if x = zero then some (0, 0) else st.moves x

/-- Pairs of variables, the first at most the second. -/
abbrev Facts := List (String × String)

/-- Those that hold after `st` if they did before. -/
def Facts.kept (F : Facts) (st : GS) : Facts :=
  F.filter fun p => match st.shifts p.1, st.shifts p.2 with
    | some (_, h), some (l, _) => decide (h ≤ l)
    | _, _ => false

def GE.name : GE .u64 → Option String
  | .var _ y => if y = zero then none else some y
  | .u64 k => if k = 0 then some zero else none
  | _ => none

/-- `x = y`, or `x = 0`. -/
def GS.copy : GS → Option (String × String)
  | .set t x e => if x = zero then none else if h : t = .u64 then ((h ▸ e : GE .u64).name).map fun y => (x, y) else none
  | _ => none

/-- The variable that is set, whatever to: it is at least 0, and so at least what is at most 0. -/
def GS.sets : GS → Option String
  | .set .u64 x _ => if x = zero then none else some x
  | _ => none

def Facts.floor (F : Facts) (st : GS) : Facts := match st.sets with
  | some x => (zero, x) :: (F.filter fun p => p.2 = zero ∧ p.1 ≠ x).map fun p => (p.1, x)
  | none => []

/-- What is known after `st`. -/
def Facts.after (F : Facts) : GS → Facts
  | .seq a b => (F.after a).after b
  | st => (F.kept st ++ match st.copy with
    | some (x, y) => if x = y then [] else
        (x, y) :: (y, x) :: ((F.filter fun p => p.1 = y ∧ p.2 ≠ x).map (fun p => (x, p.2)) ++
          (F.filter fun p => p.2 = y ∧ p.1 ≠ x).map fun p => (p.1, x))
    | none => F.floor st).take 64

/-! ### Sums that cannot overflow -/

/-- The loop `for (; i < h; i++) { s += (WYVInt64)e; }` with `e` an `int` or a `WYVByte`: a
    condition under which `s` stays within 64 bits, and the body without the check. -/
def GS.widen (c : GE .bool) (b : GS) : Option (GE .bool × GS) :=
  match c, b with
  | .cmp .u64 .lt (.var _ i) (.var _ h),
    .seq (.set .i64 s (.bin _ .add (.var _ s') (.conv t _ e))) (.set .u64 i' (.bin _ .add (.var _ i'') (.u64 k))) =>
    if s' = s ∧ i' = i ∧ i'' = i ∧ k = 1 ∧ h ≠ i ∧ (t = .i32 ∨ t = .u8) then
      -- `s` is within 2^61 of zero, and `h` is below 2^31
      let a : GE .i64 := .bin .i64 .shr (.var .i64 s) (.i64 61)
      some (.cmp .i64 .eq (.bin .i64 .add (.bin .i64 .mul a (.bin .i64 .add a (.i64 1)))
          (.conv .u64 .i64 (.bin .u64 .shr (.var .u64 h) (.u64 31)))) (.i64 0),
        .seq (.set .i64 s (.bin .i64 .wadd (.var .i64 s) (.conv t .i64 e))) (.set .u64 i (.bin .u64 .add (.var .u64 i) (.u64 1))))
    else none
  | _, _ => none

/-! ### The pass -/

def GE.vars : {t : GTy} → GE t → List String
  | _, .var _ x => [x]
  | _, .bin _ _ a b | _, .cmp _ _ a b => a.vars ++ b.vars
  | _, .neg _ a | _, .conv _ _ a | _, .bits _ _ a => a.vars
  | _, .fma a b c => a.vars ++ b.vars ++ c.vars
  | _, .load _ _ _ i => i.vars
  | _, _ => []

/-- The variables that say where to read. -/
def GE.places : {t : GTy} → GE t → List String
  | _, .bin _ _ a b | _, .cmp _ _ a b => a.places ++ b.places
  | _, .neg _ a | _, .conv _ _ a | _, .bits _ _ a => a.places
  | _, .fma a b c => a.places ++ b.places ++ c.places
  | _, .load _ _ _ i => i.vars
  | _, _ => []

def GS.places : GS → List String
  | .set _ _ e => e.places
  | .store _ _ _ i e => i.vars ++ e.places
  | .seq a b => a.places ++ b.places
  | .ite c a b => c.places ++ a.places ++ b.places
  | .while c b => c.places ++ b.places
  | _ => []

/-- What the variables in `P` get their values from: an index may go through another variable. -/
def GS.feeds (P : List String) : GS → List String
  | .set .u64 x e => if P.contains x then e.vars else []
  | .seq a b | .ite _ a b => a.feeds P ++ b.feeds P
  | .while _ b => b.feeds P
  | _ => []

/-! ### Counts that cannot overflow -/

/-- In a round of `while (i < …)`, what is below the largest number there is: `i`, and what
    is at most `i`. -/
def Facts.below (F : Facts) : GE .bool → List String
  | .cmp .u64 .lt (.var _ i) _ => if i = zero then [] else i :: (F.filter fun p => p.1 ≠ zero ∧ p.2 = i).map (·.1)
  | _ => []

/-- `x + 1` without a check, for `x` among these, as long as they stay as they are. -/
def GS.loose (L : List String) : GS → GS
  | .seq a b => .seq (a.loose L) (b.loose (L.filter fun x => a.moves x = some (0, 0)))
  | .ite c a b => .ite c (a.loose L) (b.loose L)
  | .set .u64 x (.bin _ .add (.var _ y) (.u64 k)) =>
    if y ∈ L ∧ k = 1 then .set .u64 x (.bin .u64 .wadd (.var .u64 y) (.u64 1)) else .set .u64 x (.bin .u64 .add (.var .u64 y) (.u64 k))
  | st => st

/-- LLVM sees for itself what does not change, and needs only what bounds an access. -/
def Facts.useful (F : Facts) (b : GS) : Facts :=
  let places := b.places ++ b.feeds b.places
  (F.filter fun p => p.1 != zero && p.2 != zero && places.contains p.1 && b.moves p.1 != some (0, 0) && b.moves p.2 != some (0, 0)).take 8

def Facts.assumed (F : Facts) (b : GS) : GS := F.foldr (fun p b => .seq (.assume p.1 p.2) b) b

/-- Does an index in `st` come from `x`? `P` are the places of the whole loop. -/
def GS.needs (P : List String) (st : GS) (x : String) : Bool := st.places.contains x || (st.feeds P).contains x

/-- `st`, told each of these just before it is needed, and in the branch that needs it: said
    at the top of a loop, it would keep every value of the loop's variable alive in all copies
    that LLVM makes of the body, also where nothing is asked of it. -/
def GS.told (P : List String) (U : Facts) : GS → GS
  | .seq a b =>
    let still (p : String × String) := decide (a.moves p.1 = some (0, 0)) && decide (a.moves p.2 = some (0, 0))
    let late (p : String × String) := !a.needs P p.1 && still p
    let only (p : String × String) := a.needs P p.1 && !b.needs P p.1
    Facts.assumed (U.filter fun p => !late p && !only p && (a.needs P p.1 || b.needs P p.1))
      (.seq (a.told P (U.filter only)) (b.told P (U.filter late)))
  | .ite c a b =>
    let now (p : String × String) := c.places.contains p.1
    Facts.assumed (U.filter now) (.ite c (a.told P (U.filter fun p => !now p)) (b.told P (U.filter fun p => !now p)))
  | st => Facts.assumed (U.filter fun p => st.needs P p.1) st

/-! ### Loops that start at a square

`if (!composite[i]) { count++; for (j = i * i; j < n; j += i) … }`, once `i * i` has passed `n`,
does no more than count. But the inner loop keeps LLVM from seeing that, so the `if` stays a branch
that no processor can foresee. Here that is asked first, and then there is a body without the loop. -/

def GS.rests (st : GS) (x : String) : Bool := decide (st.moves x = some (0, 0))

/-- No loops, no calls, and nothing that gets a name. -/
def GS.straight : GS → Bool
  | .skip | .set .. | .store .. | .assume .. => true
  | .seq a b | .ite _ a b => a.straight && b.straight
  | _ => false

/-- `i * i`, for an `i` below 2^32, in a way that shows LLVM that it fits. -/
def squareOf (i : String) : GE .u64 :=
  let low : GE .u64 := .bin .u64 .and (.var .u64 i) (.u64 0xffffffff)
  .bin .u64 .mul low low

/-- `j = i * i`: `j`, and the statement with `squareOf`. In front there may be a line for `wyvec why`. -/
def GS.square (i h : String) : GS → Option (String × GS)
  | .set .u64 j (.bin _ .mul (.var _ a) (.var _ b)) =>
    if a = i ∧ b = i ∧ j ≠ i ∧ j ≠ h then some (j, .set .u64 j (squareOf i)) else none
  | .seq (.assume p q) s => (s.square i h).map fun (j, s') => (j, .seq (.assume p q) s')
  | _ => none

/-- `st` for when `i * i` is no less than `h`, if it ends with a loop from there to `h`. `k` has been
    set to `i * i`. The loop is still one, as every loop takes a step of the model. -/
def GS.short (i h : String) : Option String → GS → Option GS
  | k, .seq x r => match x.square i h with
    | some (j, x') => (r.short i h (some j)).map (.seq x')
    | none => if x.straight && x.rests i && x.rests h && k.all x.rests then (r.short i h k).map (.seq x) else none
  | some j, .while (.cmp .u64 .lt (.var _ a) (.var _ b)) r =>
    if a = j ∧ b = h ∧ r.straight then some (.while (.cmp .u64 .lt (.u64 0) (.u64 0)) .skip) else none
  | _, _ => none

/-- The body of a loop over `i` to `h`, with that asked first. -/
def GS.hurry (i h : String) : GS → Option GS
  | .seq x r => match x.hurry i h with
    | some x' => if r.straight then some (.seq x' r) else none
    | none => if x.straight && x.rests i && x.rests h then (r.hurry i h).map (.seq x) else none
  | .ite c a r => if !r.straight then none else
    (a.short i h none).map fun a' => .ite (.cmp .u64 .lt (squareOf i) (.var .u64 h)) (.ite c a r) (.ite c a' r)
  | _ => none

/-- `while (c) b`, twice if `b` can do with less: up to 2^32, `i * i` cannot overflow. -/
def GS.split (c : GE .bool) (b : GS) : GS :=
  match c with
  | .cmp .u64 .lt (.var _ i) (.var _ h) => match b.hurry i h with
    | some b' => if b.rests h && b.binds.isEmpty && b'.binds.isEmpty then
        .ite (.cmp .u64 .le (.var .u64 h) (.u64 0x100000000)) (.while c b') (.while c b) else .while c b
    | none => .while c b
  | _ => .while c b

def GS.opt (F : Facts) : GS → GS
  | .seq a b => .seq (a.opt F) (b.opt (F.after a))
  | .ite c a b => .ite c (a.opt F) (b.opt F)
  | .while c b => match GS.widen c b with
    | some (g, b') => .ite g (.while c b') (.while c b)
    | none => GS.split c (((b.opt (F.kept b)).loose ((F.kept b).below c)).told (b.places ++ b.feeds b.places) ((F.kept b).useful b))
  | st => st

def Def.opt : Def → Def
  -- the matrix unit's functions are known by their shape
  | .fn f => if f.accel.isSome then .fn f else .fn { f with body := f.body.opt [] }
  | d => d

def Prog.opt (p : Prog) : Prog := p.map fun d => (d.1, d.2.opt)

end Wyve
