import Std.Data.HashMap
import Wyve.Parse
/-! What constants come to: `const int BYTES = 4 * WORDS;`. After this each is a literal. As everywhere,
    a result has to fit its type, and types change only by a cast. -/
namespace Wyve

/-- Every value of the first type is one of the second, too, so it can become one without a cast. An `int` has
    more digits than a `float`, and a `WYVInt64` more than a `double`. -/
def GTy.widens : GTy → GTy → Bool
  | .u8, .i32 | .u8, .i64 | .u8, .u64 | .u8, .f32 | .u8, .f64 | .i32, .i64 | .i32, .f64 | .f32, .f64 => true
  | _, _ => false

/-- The type in which two values meet; a whole number that is written out is of any. -/
def GTy.common : Option GTy → Option GTy → Option GTy
  | none, b => b
  | a, none => a
  | some a, some b => some (if a.widens b then b else a)

/-- The same for `+` and the like, which make an `int` of bytes, as in C. -/
def GTy.worked (a b : Option GTy) : Option GTy := match GTy.common a b with
  | some .u8 => some .i32
  | t => t

/-- Whole numbers that are written out, with something to work out between them, as in `1 / 2`: the type that C
    works in. Alone, one is of the type that is needed. -/
partial def SExpr.written (e : SExpr) : Option GTy :=
  let rec most : SExpr → Option Nat
    | .int n => some n
    | .neg a => most a
    | .bin _ a b | .rem a b | .bit _ a b => do return max (← most a) (← most b)
    | _ => none
  match e with
  | .int _ | .neg (.int _) => none
  | e => (most e).map fun n => if n < 2 ^ 31 then .i32 else .i64

/-- A whole number as a `float` or a `double`, if it is one exactly. -/
def exactFloat (n : Int) : Option Float32 :=
  let x := Float32.ofInt n
  if n.natAbs < 2 ^ 63 && x.abs.toUInt64.toNat == n.natAbs then some x else none
def exactDouble (n : Int) : Option Float :=
  let x := Float.ofInt n
  if n.natAbs < 2 ^ 63 && x.abs.toUInt64.toNat == n.natAbs then some x else none

instance : Inhabited Constant := ⟨⟨"", none, .int 0, 0⟩⟩

inductive Settled
  | int (n : Int)
  | bool (yes : Bool)
  | float (x : Float32)
  | double (x : Float)
  | text (bytes : List (BitVec 8))
  deriving Inhabited

def Settled.literal : Settled → SExpr
  | .int n => if n < 0 then .neg (.int n.natAbs) else .int n.natAbs
  | .bool yes => .bool yes
  | .float x => .float x.toBits
  | .double x => .double x.toBits
  | .text b => .string b

/-- The least and the first too large, of a type of whole numbers. -/
def GTy.range : GTy → Option (Int × Int)
  | .i32 => some (-2 ^ 31, 2 ^ 31)
  | .i64 => some (-2 ^ 63, 2 ^ 63)
  | .u64 => some (0, 2 ^ 64)
  | .u8 => some (0, 256)
  | _ => none

inductive Worked | no | now | yes (k : Settled)
  deriving Inhabited

abbrev W := StateT (Array Worked) (Except Diag)

def typeWritten : Option GTy → String
  | some t => ((typeNames.find? (·.2 == t)).map (·.1)).getD "?"
  | none => "WYVString"

structure Constants where
  all : Array Constant
  /-- which one a name is, in the file of a line -/
  find : Nat → String → Option Nat

namespace Constants

variable (cs : Constants)

/-- What an expression says of its own type. A whole number is of any. -/
partial def typeOf (c : Constant) : SExpr → Option GTy
  | .float _ => some .f32
  | .double _ => some .f64
  | .bool _ | .cmp .. | .logic .. | .not _ => some .bool
  | .cast t _ => some t
  | .var x => ((cs.find (c.line / fileLines) x).bind (cs.all[·]?)).bind (·.type)
  | .neg a => typeOf c a
  | .bit .shl a b | .bit .shr a b => GTy.worked ((typeOf c a).orElse fun _ => typeOf c b) none
  | .bin _ a b | .rem a b | .bit _ a b => GTy.worked (typeOf c a) (typeOf c b)
  | .cond _ a b => GTy.common (typeOf c a) (typeOf c b)
  | _ => none

mutual
/-- The value of constant `k`. -/
partial def value (k : Nat) : W Settled := do
  match (← get)[k]! with
  | .yes v => return v
  | .now => throw { msg := s!"`{cs.all[k]!.name}` needs its own value", line := cs.all[k]!.line }
  | .no =>
    modify (·.set! k .now)
    let c := cs.all[k]!
    let v ← match c.type with
      | some t => work k t c.value
      | none => match c.value with
        | .string b => pure (.text b)
        | .var x => named k none x
        | _ => throw { msg := s!"`{c.name}` is a `WYVString`: it needs a text, `@\"…\"`, or another constant", line := c.line }
    modify (·.set! k (.yes v))
    return v

/-- The value of the constant `x`, for constant `k`. A number has its type once it is put to use. -/
partial def named (k : Nat) (t : Option GTy) (x : String) : W Settled := do
  let c := cs.all[k]!
  let wrong {α} (msg : String) : W α := throw { msg, line := c.line }
  let some j := cs.find (c.line / fileLines) x | wrong s!"`{c.name}` needs a value that is known when compiling, and `{x}` is no constant"
  let d := cs.all[j]!
  if j == k then wrong s!"`{c.name}` needs its own value"
  if d.line / fileLines == c.line / fileLines && j ≥ k then wrong s!"`{c.name}` needs `{x}`, which is declared further down"
  let v ← value j
  if d.type == t || (v matches .int _ && (t.bind (·.range)).isSome) then return v
  wrong s!"`{c.name}` is a `{typeWritten c.type}`, and this is not one"

/-- The value of an expression in constant `k`, as a `t`. -/
partial def work (k : Nat) (t : GTy) (e : SExpr) : W Settled := do
  let c := cs.all[k]!
  let wrong {α} (msg : String) : W α := throw { msg, line := c.line }
  let other {α} : W α := wrong s!"`{c.name}` is a `{typeWritten c.type}`, and this is not one"
  let fit (n : Int) : W Settled := do
    let some (lo, hi) := t.range | other
    if n < 0 && lo == 0 then wrong s!"`{c.name}` cannot be negative"
    unless lo ≤ n && n < hi do wrong s!"`{c.name}` does not fit `{typeWritten (some t)}`"
    return .int n
  let whole (e : SExpr) : W Int := do
    let .int n ← work k t e | other
    return n
  let truth (e : SExpr) : W Bool := do
    let .bool b ← work k .bool e | other
    return b
  let isFloat := t == .f32 || t == .f64
  -- a whole number where a `float` or a `double` is needed has to be one exactly
  let plain (n : Int) : W Settled := do
    if t == .f32 then
      let some x := exactFloat n | wrong s!"`{c.name}` would be {n}, which no `float` is exactly"
      return .float x
    if t == .f64 then
      let some x := exactDouble n | wrong s!"`{c.name}` would be {n}, which no `double` is exactly"
      return .double x
    fit n
  -- worked out in its own type first, and then made wider
  if let some s := if isFloat then (typeOf cs c e).orElse fun _ => e.written else none then if s != t then
    if s.range.isNone && !s.widens t then other
    match ← work k s e with
    | .int n => return ← plain n
    | .float x => return .double x.toFloat
    | _ => other
  match e with
  | .int n => plain n
  | .float b => if t == .f32 then return .float (Float32.ofBits b) else other
  | .double b => if t == .f64 then return .double (Float.ofBits b) else other
  | .bool b => if t == .bool then return .bool b else other
  | .var x => match ← named k t x with
    | .int n => fit n
    | v => return v
  | .neg (.int n) => plain (-(n : Int))
  | .neg a => match ← work k t a with
    | .int n => fit (-n)
    | .float x => return .float (-x)
    | .double x => return .double (-x)
    | _ => other
  | .bin op a b => match ← work k t a, ← work k t b with
    | .int m, .int n => match op with
      | .add => fit (m + n)
      | .sub => fit (m - n)
      | .mul => fit (m * n)
      | .div => if n == 0 then wrong "division by zero" else fit (m.tdiv n)
    | .float x, .float y => return .float (match op with | .add => x + y | .sub => x - y | .mul => x * y | .div => x / y)
    | .double x, .double y => return .double (match op with | .add => x + y | .sub => x - y | .mul => x * y | .div => x / y)
    | _, _ => other
  | .rem a b =>
    let (m, n) := (← whole a, ← whole b)
    if n == 0 then wrong "division by zero"
    -- the quotient has to fit as well
    discard <| fit (m.tdiv n)
    fit (m.tmod n)
  | .bit op a b =>
    let some (lo, hi) := t.range | other
    let size := (hi - lo).toNat
    let bits := size.log2
    let m ← whole a
    if op == .shl || op == .shr then
      let n ← whole b
      unless 0 ≤ n && n < bits do wrong s!"a shift by {n}, in a type of {bits} bits"
      return ← fit (if op == .shl then m * 2 ^ n.toNat else m >>> n.toNat)
    -- `~a` is `a ^ -1`, also where there is no -1
    let n ← match b with | .neg (.int 1) => pure (-1) | _ => whole b
    let (x, y) := ((m % size).toNat, (n % size).toNat)
    let r : Nat := match op with | .and => x &&& y | .or => x ||| y | _ => x ^^^ y
    fit (if (r : Int) < hi then r else r - size)
  | .cmp op a b =>
    if t != .bool then other
    let of := (GTy.common (typeOf cs c a) (typeOf cs c b)).getD .i32
    match ← work k of a, ← work k of b with
    | .int m, .int n => return .bool (match op with | .lt => m < n | .le => m ≤ n | .gt => m > n | .ge => m ≥ n | .eq => m == n | .ne => m != n)
    | .bool m, .bool n => match op with | .eq => return .bool (m == n) | .ne => return .bool (m != n) | _ => other
    | .float m, .float n => return .bool (match op with | .lt => m < n | .le => m ≤ n | .gt => n < m | .ge => n ≤ m | .eq => m == n | .ne => m != n)
    | .double m, .double n => return .bool (match op with | .lt => m < n | .le => m ≤ n | .gt => n < m | .ge => n ≤ m | .eq => m == n | .ne => m != n)
    | _, _ => other
  | .logic and a b =>
    if t != .bool then other
    let (m, n) := (← truth a, ← truth b)
    return .bool (if and then m && n else m || n)
  | .not a => if t != .bool then other else return .bool (!(← truth a))
  | .cond q a b =>
    let (yes, no) := (← work k t a, ← work k t b)
    return if ← truth q then yes else no
  | .cast u a =>
    if u != t then other
    -- between whole numbers, as when running: the value has to fit
    match (typeOf cs c a).filter (·.range.isSome) with
    | some v =>
      if t.range.isNone then other
      let .int n ← work k v a | other
      fit n
    | none => work k t a
  | _ => wrong s!"`{c.name}` needs a value that is known when compiling"
end

/-- All of them, in their order. -/
def literals : Except Diag (List (String × SExpr)) := do
  let work : W (List (String × SExpr)) := (List.range cs.all.size).mapM fun k => return (cs.all[k]!.name, (← cs.value k).literal)
  return (← work.run (Array.replicate cs.all.size .no)).1

end Constants

/-- With the constants worked out, where a file sees all of them. -/
def Module.worked (m : Module) : Except Diag Module := do
  let names := m.defs.zipIdx.foldl (fun (h : Std.HashMap String Nat) (d, k) => h.insertIfNew d.name k) {}
  let consts ← (Constants.mk m.defs.toArray fun _ x => names[x]?).literals
  return { m with consts, constsIn := m.defs.map (·.line / fileLines) }

def parse (src : String) : Except Diag Module := do
  (← parseModule.run (← tokensOf src 1).toList).1.worked

end Wyve
