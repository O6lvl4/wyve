import Wyve.Flow
/-
  What each whole number can be, and the checks that this makes idle.

  A table gives variables the least and the most that they can be. `bare` works through a statement with
  it: an operation whose result always fits loses its check, one at a time, and an assignment changes the
  table. There is always an answer: of what is not known, it is all that the type has.

  `GS.bare_ok` proves, once for all of this, that a statement does the same without these checks.
-/
namespace Wyve

/-- The whole number that a value is; of a float or a `BOOL` nothing is said, which is 0. -/
def GTy.int : (t : GTy) → t.den → Int
  | .i32, v => v.toInt | .i64, v => v.toInt | .u64, v => v.toNat | .u8, v => v.toNat | _, _ => 0

/-- The least and the most. -/
abbrev Span := Int × Int

def GTy.span : GTy → Span
  | .i32 => (-0x80000000, 0x7fffffff) | .i64 => (-0x8000000000000000, 0x7fffffffffffffff)
  | .u64 => (0, 0xffffffffffffffff) | .u8 => (0, 255) | _ => (0, 0)

/-- Is there arithmetic on it that may trap? -/
def GTy.counts : GTy → Bool | .i32 | .i64 | .u64 => true | _ => false

/-- What a cast of whole numbers takes and gives. -/
def GTy.isWhole : GTy → Bool | .i32 | .i64 | .u64 | .u8 => true | _ => false

def Span.within (s : Span) (t : GTy) : Bool := decide (t.span.1 ≤ s.1) && decide (s.2 ≤ t.span.2)

def Span.join (s r : Span) : Span := (min s.1 r.1, max s.2 r.2)

/-- What is known of the variables. -/
abbrev Ranges := List ((GTy × String) × Span)

def Ranges.at (A : Ranges) (t : GTy) (x : String) : Span := (A.lookup (t, x)).getD t.span

def Ranges.put (A : Ranges) (t : GTy) (x : String) (s : Span) : Ranges := ((t, x), s) :: A

/-- What holds whichever of the two does. -/
def Ranges.join (A C : Ranges) : Ranges := A.map fun p => (p.1, Span.join (A.at p.1.1 p.1.2) (C.at p.1.1 p.1.2))

/-- From where to where the result goes, if it is that of whole numbers without an end. -/
def IOp.span : IOp → Span → Span → Option Span
  | .add, a, b | .wadd, a, b => some (a.1 + b.1, a.2 + b.2)
  | .sub, a, b | .wsub, a, b => some (a.1 - b.2, a.2 - b.1)
  | .mul, a, b | .wmul, a, b => some (Span.join (min (a.1 * b.1) (a.2 * b.1), max (a.1 * b.1) (a.2 * b.1)) (min (a.1 * b.2) (a.2 * b.2), max (a.1 * b.2) (a.2 * b.2)))
  | _, _, _ => none

/-- The same without its check. -/
def IOp.bare : IOp → IOp | .add => .wadd | .sub => .wsub | .mul => .wmul | op => op

/-- Without a sign, these give no more than what they start from. -/
def IOp.shrinks : IOp → Bool | .sub | .div | .rem | .shr => true | _ => false

/-- The result of `a op b`, if it fits whatever they are. -/
def fitting (t : GTy) (op : IOp) (a b : Span) : Option Span := if t.counts then (op.span a b).filter (·.within t) else none

def GE.range (A : Ranges) : {t : GTy} → GE t → Span
  | t, .var _ x => A.at t x
  | _, .i32 v => (v.toInt, v.toInt)
  | _, .i64 v => (v.toInt, v.toInt)
  | _, .u64 v => (v.toNat, v.toNat)
  | _, .u8 v => (v.toNat, v.toNat)
  | _, .bin t op a b => match fitting t op (a.range A) (b.range A) with
    | some s => s
    | none => if t == .u64 && op.shrinks then (0, (a.range A).2) else t.span
  | _, .conv a b e => if a.isWhole && b.isWhole && (e.range A).within b then e.range A else b.span
  | t, _ => t.span

/-- `e` without the checks that are idle. -/
def GE.bare (A : Ranges) : {t : GTy} → GE t → GE t
  | _, .bin t op a b => .bin t (if (fitting t op (a.range A) (b.range A)).isSome then op.bare else op) (a.bare A) (b.bare A)
  | _, .neg t a => .neg t (a.bare A)
  | _, .fma a b c => .fma (a.bare A) (b.bare A) (c.bare A)
  | _, .cmp t c a b => .cmp t c (a.bare A) (b.bare A)
  | _, .conv a b e => .conv a b (e.bare A)
  | _, .bits a b e => .bits a b (e.bare A)
  | _, .load t arr len i => .load t arr len (i.bare A)
  | _, e => e

/-- `st` without the checks that are idle, and what is known after it. -/
def GS.bare (A : Ranges) : GS → GS × Ranges
  | .skip => (.skip, A)
  | .assume a b => (.assume a b, A)
  | .set t x e => (.set t x (e.bare A), A.put t x (e.range A))
  | .store t arr len i e => (.store t arr len (i.bare A) (e.bare A), A)
  | .seq a b =>
    let (a', A1) := a.bare A
    let (b', A2) := b.bare A1
    (.seq a' b', A2)
  | .ite c a b =>
    let (a', A1) := a.bare A
    let (b', A2) := b.bare A
    (.ite (c.bare A) a' b', A1.join A2)
  | .while c b => (.while (c.bare []) (b.bare []).1, [])
  | st => (st, [])

/-! ### Is there a check left? -/

def GE.clear : {t : GTy} → GE t → Bool
  | _, .var .. | _, .i32 _ | _, .i64 _ | _, .u64 _ | _, .u8 _ => true
  | _, .bin _ op a b => [.wadd, .wsub, .wmul, .and, .or, .xor].contains op && a.clear && b.clear
  | _, .conv .u8 .i64 e | _, .conv .i32 .i64 e => e.clear
  | _, _ => false

/-- None in what those in `L` are set to? -/
def GS.clearOn (L : List String) : GS → Bool
  | .set .i64 x e => !L.contains x || e.clear
  | .seq a b | .ite _ a b => a.clearOn L && b.clearOn L
  | _ => true

/-- Only assignments and branches: no loop, no call, nothing that gets a name. -/
def GS.flat : GS → Bool
  | .skip | .assume .. | .set .. => true
  | .seq a b | .ite _ a b => a.flat && b.flat
  | _ => false

end Wyve
