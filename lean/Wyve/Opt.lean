import Wyve.Flow
import Wyve.Range
import Wyve.Cpu
/-
  What LLVM cannot find out by itself, found here and told to it. Four things:

  - which of two counters stays behind the other (`at <= i` in a partition), so that
    the check of one makes that of the other idle;
  - that a sum of small numbers cannot overflow, so that it can be vectorized;
  - that a count of something in a loop cannot, as it is at most the loop's variable;
  - that nothing overflows in a branch while the numbers are small.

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

/-- In the loop `for (; i < h; i++) { s += (WYVInt64)e; }` with `e` an `int` or a `WYVByte`, `a` is the sum and `st` the
    step: a condition under which `s` stays within 64 bits, and the sum without the check. -/
def GS.widenSum (c : GE .bool) (a st : GS) : Option (GE .bool × GS) :=
  match c, a, st with
  | .cmp .u64 .lt (.var _ i) (.var _ h),
    .set .i64 s (.bin _ .add (.var _ s') (.conv t _ e)), .set .u64 i' (.bin _ .add (.var _ i'') (.u64 k)) =>
    if s' = s ∧ i' = i ∧ i'' = i ∧ k = 1 ∧ h ≠ i ∧ (t = .i32 ∨ t = .u8) then
      -- `s` is within 2^61 of zero, and `h` is below 2^31
      let a : GE .i64 := .bin .i64 .shr (.var .i64 s) (.i64 61)
      some (.cmp .i64 .eq (.bin .i64 .add (.bin .i64 .mul a (.bin .i64 .add a (.i64 1)))
          (.conv .u64 .i64 (.bin .u64 .shr (.var .u64 h) (.u64 31)))) (.i64 0),
        .set .i64 s (.bin .i64 .wadd (.var .i64 s) (.conv t .i64 e)))
    else none
  | _, _, _ => none

/-- The same for the whole body. It may begin with giving what is added a name, as `for (int x in xs)` does. -/
def GS.widen (c : GE .bool) : GS → Option (GE .bool × GS)
  | .seq (.seq (.set t x e) a) st =>
    if t = .i32 ∨ t = .u8 then (GS.widenSum c a st).map fun (g, a') => (g, .seq (.seq (.set t x e) a') st) else none
  | .seq a st => (GS.widenSum c a st).map fun (g, a') => (g, .seq a' st)
  | _ => none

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

/-! ### Small numbers

`if (x % 2 == 0) { x = x / 2; } else { x = 3 * x + 1; }`: the check in one branch keeps LLVM from
working out both and picking one, so there is a jump that no processor can foresee. While all
the numbers are below 2^48, which one question tells, nothing there can overflow. -/

/-- `k * x + d`, with a `k` that is not 0. -/
def GE.linear : {t : GTy} → GE t → Option (String × Nat × Nat)
  | .u64, .var _ x => some (x, 1, 0)
  | _, .bin .u64 .add a (.u64 c) => a.linear.map fun (x, k, d) => (x, k, d + c.toNat)
  | _, .bin .u64 .mul a (.u64 c) => if c.toNat = 0 then none else a.linear.map fun (x, k, d) => (x, k * c.toNat, d * c.toNat)
  | _, .bin .u64 .mul (.u64 c) (.var _ x) => if c.toNat = 0 then none else some (x, c.toNat, 0)
  | _, _ => none

/-- `k * x` without a check, for a `k` of one or two bits. -/
def timesOf (x : String) (k : Nat) : Option (GE .u64) :=
  if k = 1 then some (.var .u64 x) else
  ((List.range 8).find? fun s => k = 2 ^ s ∨ k = 2 ^ s + 1).map fun s =>
    let up : GE .u64 := .bin .u64 .shl (.var .u64 x) (.u64 (BitVec.ofNat 64 s))
    if k = 2 ^ s then up else .bin .u64 .wadd up (.var .u64 x)

/-- With that in place of a product: LLVM counts one as work that is better not done for nothing. -/
def GE.thin : {t : GTy} → GE t → GE t
  | _, .bin .u64 .wmul (.u64 k) (.var _ x) => (timesOf x k.toNat).getD (.bin .u64 .wmul (.u64 k) (.var .u64 x))
  | _, .bin .u64 .wmul (.var _ x) (.u64 k) => (timesOf x k.toNat).getD (.bin .u64 .wmul (.var .u64 x) (.u64 k))
  | _, e => e

def GE.cheap : {t : GTy} → GE t → GE t
  | _, .bin t op a b => (GE.bin t op a.cheap b.cheap).thin
  | _, e => e

def GS.cheap : GS → GS
  | .seq a b => .seq a.cheap b.cheap
  | .ite c a b => .ite c a.cheap b.cheap
  | .set t x e => .set t x e.cheap
  | st => st

/-- `b` without the checks that are idle if the variables are in `A` before. -/
def GS.freed (b : GS) (A : Ranges) : GS := (b.bare A).1.cheap

/-- `j + 1` rounds of `while (c) b` like this, or fewer if it ends before. -/
def GS.turns (c : GE .bool) (b : GS) : Nat → Ranges → GS
  | 0, A => b.freed A
  | j + 1, A => .seq (b.freed A) (.ite c (b.turns c j (b.bare A).2) .skip)

/-- The same for all of these. -/
def Ranges.all (t : GTy) (L : List String) (s : Span) : Ranges := L.map fun x => ((t, x), s)

/-- What is worked out from what, where there is a check to get rid of. -/
def GS.sums : GS → List String
  | .seq a b | .ite _ a b => a.sums ++ b.sums
  | .set .u64 _ e => match e.linear with | some (x, k, d) => if k = 1 ∧ d = 0 then [] else [x] | none => []
  | _ => []

/-- Only numbers in variables, and a branch with a check in it. -/
def GS.plain : GS → Bool
  | .skip | .assume .. => true
  | .set _ _ e => e.places.isEmpty
  | .seq a b | .ite _ a b => a.plain && b.plain
  | _ => false

def GS.forks : GS → Bool
  | .seq a b => a.forks || b.forks
  | .ite _ a b => !a.sums.isEmpty || !b.sums.isEmpty
  | _ => false

def orOf : List String → GE .u64
  | [] => .u64 0
  | [x] => .var .u64 x
  | x :: xs => .bin .u64 .or (.var .u64 x) (orOf xs)

/-- The body of a loop, with that asked first. -/
def GS.easy (b : GS) : GS :=
  let L := b.sums.eraseDups
  let b' := b.freed (.all .u64 L (0, 0xffffffffffff))
  if b.plain && b.forks && b'.sums.isEmpty && L.length ≤ 3 then .ite (.cmp .u64 .lt (orOf L) (.u64 0x1000000000000)) b' b else b

/-! ### Small numbers with a sign

`v = v * 10 + c - 48`: three checks, one after the other, in what the next round waits for. One question
about `v` does for all three. It is asked for each assignment, so the rest of the loop may be anything. -/

/-- How many checks there are to get rid of, and in which variables. -/
def GE.checks : {t : GTy} → GE t → Nat
  | _, .bin .i64 _ a b => a.checks + b.checks + 1
  | _, _ => 0

def GE.signedVars : {t : GTy} → GE t → List String
  | .i64, .var _ x => [x]
  | _, .bin .i64 _ a b => a.signedVars ++ b.signedVars
  | _, _ => []

/-- `x = e`, with that asked first. -/
def GS.brief (x : String) (e : GE .i64) : GS :=
  match e.signedVars.eraseDups with
  | [y] =>
    let e' := e.bare [((.i64, y), (0, 0xffffffffffff))]
    if 2 ≤ e.checks ∧ !e.clear ∧ e'.clear then .ite (.cmp .i64 .eq (.bin .i64 .shr (.var .i64 y) (.i64 48)) (.i64 0)) (.set .i64 x e') (.set .i64 x e)
    else .set .i64 x e
  | _ => .set .i64 x e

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

/-! ### Several rounds at once

Even one question a round is felt in a loop of five instructions. What is below 2^32 stays below
2^48 for some rounds, so it is asked once for eight of them. This is a pass of its own: a loop
now needs fewer steps of the model than the source says, so `opt_same` does not hold for it, but
`best_correct` does: one of the two ends with a result if and only if the other does. -/

/-! The same for numbers with a sign, and for the end of the loop. In `if (c == ',') { sum += v; v = 0; }
else { v = v * 10 + c - 48; }` one question for eight rounds tells that nothing about `v` can overflow, and
one that eight rounds are left: LLVM then drops the test of `i` in each of them, and the bounds of `s[i]`.
The jump on `c` stays. To work out both branches and pick is twice as fast where no processor foresees
the commas, and three times as slow where it does, as each round then waits for the one before. -/

/-- The variables that get a value by several checks in a row, and those that it is made of. -/
def GS.signed : GS → List String
  | .seq a b | .ite _ a b => a.signed ++ b.signed
  | .set .i64 x e => if 2 ≤ e.checks then x :: e.signedVars else []
  | _ => []

def liftOf : List String → GE .i64
  | [] => .i64 0
  | [x] => .bin .i64 .wadd (.var .i64 x) (.i64 0x1000000000)
  | x :: xs => .bin .i64 .or (.bin .i64 .wadd (.var .i64 x) (.i64 0x1000000000)) (liftOf xs)

/-- Are they all from -2^36 to 2^36? -/
def tameOf (L : List String) : GE .bool := .cmp .i64 .eq (.bin .i64 .shr (liftOf L) (.i64 37)) (.i64 0)

def joinOf : List String → GE .i64
  | [] => .i64 0
  | [x] => .var .i64 x
  | x :: xs => .bin .i64 .or (.var .i64 x) (joinOf xs)

/-- Are they all from 0 to 2^n, without that? -/
def underOf (L : List String) (n : Nat) : GE .bool := .cmp .i64 .eq (.bin .i64 .shr (joinOf L) (.i64 (BitVec.ofNat 64 n))) (.i64 0)

/-- `h - i ≥ k` -/
def leftOf (i h : String) (k : Nat) : GE .bool := .cmp .u64 .ge (.bin .u64 .wsub (.var .u64 h) (.var .u64 i)) (.u64 (BitVec.ofNat 64 k))

/-- What one of `L` is added to. -/
def GS.totals (L : List String) : GS → List String
  | .seq a b | .ite _ a b => a.totals L ++ b.totals L
  | .set .i64 x (.bin _ .add (.var _ y) (.var _ z)) => if y = x ∧ z ∈ L ∧ x ∉ L then [x] else []
  | _ => []

/-- `j + 1` rounds, or fewer if it ends before. After every twelve it asks whether those in `L` are below 2^23 again. -/
def GS.again (c : GE .bool) (b : GS) (L : List String) : Nat → Ranges → GS
  | 0, A => b.freed A
  | j + 1, A =>
    let A' := (b.bare A).2
    if (j + 1) % 12 = 0 then .seq (b.freed A) (.ite c (.ite (underOf L 23) (b.again c L j (.all .i64 L (0, 0x7fffff) ++ A')) .skip) .skip)
    else .seq (b.freed A) (.ite c (b.again c L j A') .skip)

/-- What is asked before eight rounds, and what the answer tells. -/
def Asking.eight (q : Asking) (L : List String) : GE .bool := match q with | .under => underOf L 31 | _ => tameOf L
def Asking.span : Asking → Span | .under => (0, 0x7fffffff) | _ => (-0x1000000000, 0xfffffffff)

/-- Several rounds of `while (i < h) b` if they are small, or else one. The rounds look for the end, so they do for a
    few as well. That there are eight left is asked only so that LLVM makes a copy that does not look. -/
def GS.calmly (q : Asking) (c : GE .bool) (b : GS) : Option GS :=
  let L := b.signed.eraseDups
  let t := b.turns c 7 (.all .i64 L q.span)
  let s : GS := .ite (q.eight L) t b
  match c with
  | .cmp .u64 .lt (.var _ i) (.var _ h) => if !L.isEmpty && L.length ≤ 3 && b.flat && t.clearOn L then some (.ite (leftOf i h 8) s s) else none
  | _ => none

/-- For a loop with many rounds: when to take it, and its body. There what is done with a few to go hardly counts,
    and more code for it only got in the way. -/
def GS.longer (q : Asking) (c : GE .bool) (b : GS) : Option (GE .bool × GS) :=
  let L := b.signed.eraseDups
  let M := (b.totals L).eraseDups
  let l := b.again c L 47 (.all .i64 L (0, 0x7fffff) ++ .all .i64 M (0, 0x1fffffffffffffff))
  let last : GS := .ite (underOf L 23) (b.turns c 11 (.all .i64 L (0, 0x7fffff))) b
  let large : GS := .ite (tameOf L) (b.turns c 7 (.all .i64 L Asking.small.span)) b
  match c with
  | .cmp .u64 .lt (.var _ i) (.var _ h) => if b.flat then
      if q = .many ∧ l.clearOn L = true then some (leftOf i h 48, .ite (leftOf i h 48) (.ite (underOf L 23) (.ite (underOf M 61) l b) large) last)
      else some (leftOf i h 48, .ite (leftOf i h 8) (.ite (q.eight L) (b.turns c 7 (.all .i64 L q.span)) b) b)
    else none
  | _ => none

def GS.rounds : GS → GS
  | .seq a b => .seq a.rounds b.rounds
  | .ite c a b => .ite c a.rounds b.rounds
  | .while c b =>
    let L := b.sums.eraseDups
    let t := b.turns c 7 (.all .u64 L (0, 0xffffffff))
    if b.plain && b.forks && t.sums.isEmpty && L.length ≤ 3 then
      .while c (.ite (.cmp .u64 .lt (orOf L) (.u64 0x100000000)) t b.easy)
    else match b.calmly asking c with
      | some b' => match b.longer asking c with
        | some (g, l) => .ite g (.while c l) (.while c b')
        | none => .while c b'
      | none => .while c b.rounds.easy
  | st => st

/-- Every other assignment with several checks. -/
def GS.briefs : GS → GS
  | .seq a b => .seq a.briefs b.briefs
  | .ite c a b => .ite c a.briefs b.briefs
  | .while c b => .while c b.briefs
  | .set .i64 x e => GS.brief x e
  | st => st

def Def.rounds : Def → Def
  | .fn f => if f.accel.isSome then .fn f else .fn { f with body := f.body.rounds.briefs }
  | d => d

def Prog.rounds (p : Prog) : Prog := p.map fun d => (d.1, d.2.rounds)

/-- What is compiled. -/
def Prog.best (p : Prog) : Prog := p.opt.rounds

end Wyve
