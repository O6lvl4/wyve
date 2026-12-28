import Wyve.Exp
/-! `int xs[2][3]` is one array of 6, as it is in C. `xs[i][j]` is the element `i * 3 + j` of it, and `j` is checked by itself:
    the check of the whole would let `xs[0][4]` through. The parser writes `#grid` and `#at` for the two. -/
namespace Wyve

/-- The arrays that have more than one length, and the lengths. -/
abbrev Grids := List (String × List SExpr)

/-- A subscript that stops the program unless it is less than `size`. -/
def within (line : Nat) (size i : SExpr) : E SExpr := do
  let wide : SExpr → SExpr | .int n => .int n | e => .cast .u64 e
  match size, i with
  | .int n, .int k => if k < n then return i else throw [{ msg := s!"`[{k}]` is past the end: there are {n}", line }]
  -- `last - (last - i)` is `i`, and traps if that is more than `last`
  | _, _ =>
    let last : SExpr := match size with | .int n => .int (n - 1) | e => .bin .sub (wide e) (.int 1)
    return .bin .sub last (.bin .sub last (wide i))

/-- The one subscript that several are. -/
def Grids.flat (g : Grids) (line : Nat) (a : String) (i : SExpr) : E SExpr := do
  let wide : SExpr → SExpr | .int n => .int n | e => .cast .u64 e
  match g.lookup (headOf a), i with
  | some sizes, .call "#at" _ (i :: js) =>
    unless js.length + 1 == sizes.length do throw [{ msg := s!"`{headOf a}` takes {sizes.length} subscripts, not {js.length + 1}", line }]
    let first : SExpr ← match sizes, i with
      | .int n :: _, .int _ => within line (.int n) i
      | _, _ => pure (wide i)
    ((sizes.drop 1).zip js).foldlM (init := first) fun (sum : SExpr) ((n, j) : SExpr × SExpr) => do
      let j ← within line n j
      return match sum, n, j with
        | .int a, .int n, .int j => .int (a * n + j)
        | _, _, _ => .bin .add (.bin .mul sum (wide n)) j
  | some sizes, _ => throw [{ msg := s!"`{headOf a}` takes {sizes.length} subscripts: a row of it is no value by itself", line }]
  | none, .call "#at" _ _ => throw [{ msg := s!"`{a}` takes one subscript here", line, notes := ["in a block, and in a method that it is passed to, `int xs[2][3]` is one array of 6", "for a character of a string in an array, give the string a name first"] }]
  | none, _ => return i

partial def Grids.expr (g : Grids) (line : Nat) (e : SExpr) : E SExpr := do
  let go := g.expr line
  match e with
  | .index a (.call "#at" n (i :: js)) =>
    let i ← go i
    let js ← js.mapM go
    return .index a (← g.flat line a (.call "#at" n (i :: js)))
  | .index a i => return .index a (← g.flat line a (← go i))
  | .bin op a b => return .bin op (← go a) (← go b)
  | .bit op a b => return .bit op (← go a) (← go b)
  | .logic k a b => return .logic k (← go a) (← go b)
  | .cmp k a b => return .cmp k (← go a) (← go b)
  | .rem a b => return .rem (← go a) (← go b)
  | .neg a => return .neg (← go a)
  | .not a => return .not (← go a)
  | .cast t a => return .cast t (← go a)
  | .fma a b c => return .fma (← go a) (← go b) (← go c)
  | .cond a b c => return .cond (← go a) (← go b) (← go c)
  | .call i s as =>
    if (g.lookup i).isSome && (s == "count" || s == "length") then throw [{ msg := s!"`{i}` has {(g.lookup i).get!.length} lengths, so it has no `{s}`", line }]
    return .call i s (← as.mapM go)
  | .send x s as => return .send (← go x) s (← as.mapM go)
  | .var x =>
    if (g.lookup (headOf x)).isSome && x == headOf x ++ ".count" then throw [{ msg := s!"`{headOf x}` has {(g.lookup (headOf x)).get!.length} lengths, so it has no `count`", line }]
    return e
  | e => return e

/-- `sizes`, multiplied. -/
def sizeOfGrid (sizes : List SExpr) : SExpr := match sizes with
  | [] => .int 1
  | n :: ns => ns.foldl (fun a b => match a, b with | .int a, .int b => .int (a * b) | a, b => .bin .mul a b) n

partial def Grids.stmts (g : Grids) : List SStmt → E (List SStmt)
  | [] => return []
  | s :: ss => do
    let e (l : Nat) := g.expr l
    let sizes (x : String) (n : SExpr) (l : Nat) : E (SExpr × Grids) := match n with
      | .call "#grid" _ sizes => do
        if sizes.any (· matches .int 0) then throw [{ msg := s!"a length of `{x}` is 0", line := l }]
        return (sizeOfGrid sizes, (x, sizes) :: g)
      | n => return (← e l n, g.filter (·.1 != x))
    let (s, g') ← match s with
      | .buffer t x n l => do let (n, g) ← sizes x n l; pure (SStmt.buffer t x n l, g)
      | .records t x n l => do let (n, g) ← sizes x n l; pure (SStmt.records t x n l, g)
      | .log ps l => return .log (← ps.mapM fun (p, x) => return (p, ← e l x)) l :: (← g.stmts ss)
      | .assign a (.call "#at" n is) add v l => pure (.assign a (← g.flat l a (.call "#at" n (← is.mapM (e l)))) add (← e l v) l, g)
      | .assign a i add v l => pure (.assign a (← g.flat l a (← e l i)) add (← e l v) l, g)
      | .setVar x add v l => pure (.setVar x add (← e l v) l, g)
      | .decl t x v l => pure (.decl t x (← e l v) l, g)
      | .ite c a b l => pure (.ite (← e l c) (← g.stmts a) (← g.stmts b) l, g)
      | .while c b u l => pure (.while (← e l c) (← g.stmts b) (← g.stmts u) l, g)
      | .ret v l => pure (.ret (← v.mapM (e l)) l, g)
      | .expr v l => pure (.expr (← e l v) l, g)
      | .leave s l => pure (.leave s l, g)
      | .record t x es k l => pure (.record t x (← es.mapM (e l)) k l, g)
      | .pointer t x v l => pure (.pointer t x (← e l v) l, g)
      | .growing t x v l => pure (.growing t x (← e l v) l, g)
      | .pool b l => pure (.pool (← g.stmts b) l, g)
      | .loop i lo k hi b l => pure (.loop i lo k (← e l hi) (← g.stmts b) l, g)
    return s :: (← Grids.stmts g' ss)

def Module.gridded (m : Module) : E Module := do
  return { m with impls := ← m.impls.mapM fun ((n, defs, l) : String × List (Sig × List SStmt) × Nat) => do
    return (n, ← defs.mapM fun ((d, b) : Sig × List SStmt) => do return (d, ← Grids.stmts [] b), l) }

end Wyve
