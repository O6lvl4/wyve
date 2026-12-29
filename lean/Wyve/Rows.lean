import Wyve.Grid
/-!
  Arrays of arrays. `WYVMutableArray<WYVArray<int> *> *rows` is rewritten to three arrays that grow, before anything else
  looks at a function:

      rows$items     what is in all rows, one after the other
      rows$starts    where row `i` begins in there
      rows$counts    how many it has

  A row is copied when it is added, as a string or a struct is. `WYVArray<int> *row = rows[i];` is no copy: `row` stands for that
  part of `rows$items`. Only what is put in anew goes to `rows$items`, at its end, and nothing is taken out of it, so a row stays as it is
  whatever happens to `rows` after that.
-/
namespace Wyve

/-- What a name is here: rows, of what, and whether there can be more of them; or a part of the array `items`. -/
inductive Row
  | rows (type : String) (changes : Bool)
  | view (type items : String) (start many : SExpr)

abbrev Rows := List (String × Row)

def itemsOf (x : String) : String := x ++ "$items"
def startsOf (x : String) : String := x ++ "$starts"
def countsOf (x : String) : String := x ++ "$counts"

/-- The `int` in `[int]`. -/
def rowType (t : String) : Option String := if t.startsWith "[" then some ((t.drop 1).dropEnd 1).toString else none

/-- `x`, or `x.count` and the like, as the name `x` and what follows it. -/
def Rows.at? (rs : Rows) (path : String) : Option (String × Row × String) :=
  rs.findSome? fun (x, r) => if path == x || path.startsWith (x ++ ".") then some (x, r, (path.drop x.length).toString) else none

/-- Subscript `i` of the row `x`, checked, unless it is where a `for (… in x)` is, which goes no further than `many`. -/
def inRow (line : Nat) (x : String) (many i : SExpr) : E SExpr := match i with
  | .var v => if walkedBy v == some x then return i else within line many i
  | i => within line many i

def isCount (rest : String) : Bool := rest == ".count" || rest == ".length" || rest == ".#"

def rowsOps : String := "an array of arrays has `rows[i]`, `rows[i][j]`, `rows.count`, `addObject:`, `removeLastObject` and `removeAllObjects`"
def rowOps : String := "a row has `row[j]` and `row.count`, can be gone through with `for`, added to another array, and passed where a `WYVArray<…> *` is taken"

def wide : SExpr → SExpr | .int n => .int n | e => .cast .u64 e

/-- `many` elements of `items`, from `start` on, as an argument: see `FCtx.call`. -/
def partOf (items : String) (start many : SExpr) : SExpr := .bin .add (.var items) (.bit .wadd start many)

/-- Is it there to be worked out, and not to do something? Then it may be written twice. -/
partial def SExpr.isPure : SExpr → Bool
  | .call .. | .send .. | .block .. => false
  | .index _ a | .neg a | .not a | .cast _ a => a.isPure
  | .bin _ a b | .bit _ a b | .logic _ a b | .cmp _ a b | .rem a b => a.isPure && b.isPure
  | .fma a b c | .cond a b c => a.isPure && b.isPure && c.isPure
  | _ => true

mutual
partial def Rows.expr (rs : Rows) (line : Nat) (e : SExpr) : E SExpr := do
  let go := rs.expr line
  let once (e : SExpr) : E SExpr := do
    let e ← go e
    unless e.isPure do err line (unsupported := true) "a call in the subscript of an array of arrays: put its result in a variable first"
    return wide e
  match e with
  | .var x => match rs.at? x with
    | some (x, .rows .., rest) => if isCount rest then return .var (countName (startsOf x)) else err line s!"`{x}` cannot be used like this: {rowsOps}"
    | some (x, .view _ _ _ many, rest) => if isCount rest then return many else err line s!"`{x}` cannot be used like this: {rowOps}"
    | none => return e
  | .index a i => match rs.at? a with
    | none => return .index a (← go i)
    | some (x, .rows .., rest) => match i with
      | .call "#at" _ [i, j] =>
        let i ← once i
        return .index (itemsOf x ++ rest) (.bin .add (.index (startsOf x) i) (← within line (.index (countsOf x) i) (← go j)))
      | .call "#at" .. => err line s!"`{x}` takes two subscripts at most"
      | i =>
        if isCount rest then return .index (countsOf x) (← go i)
        err line (if rest.isEmpty then s!"a row of `{x}` cannot be used like this: {rowOps}" else s!"a row has no field `{(rest.drop 1).toString}`")
    | some (x, .view _ items start many, rest) =>
      if i matches .call "#at" .. then err line s!"`{x}` takes one subscript"
      return .index (items ++ rest) (.bin .add start (← inRow line x many (← go i)))
  | .call "#at:" _ _ => return e
  | .call "#list" _ _ => err line s!"give this array a name first: `{arrayName}<int> *xs = @[…];`"
  | .call x s as => match rs.at? x, s, as with
    | some (x, .view _ items start many, ""), "#at:", [i] => return .call items "#at:" [.bin .add start (← inRow line x many (← go i))]
    | some (x, r, ""), _, _ =>
      if as.isEmpty && (s == "count" || s == "length") then return ← go (.var (countName x))
      err line (match r with | .rows .. => s!"{rowsOps}; there is no `{s}`" | .view .. => s!"{rowOps}; there is no `{s}`")
    | _, _, _ => return .call x s (← as.flatMapM (rs.arg line))
  | .send (.index a i) s as =>
    if as.isEmpty && (s == "count" || s == "length") then if let some (x, .rows .., "") := rs.at? a then if !(i matches .call "#at" ..) then
      return .index (countsOf x) (← go i)
    return .send (← go (.index a i)) s (← as.flatMapM (rs.arg line))
  | .send x s as => return .send (← go x) s (← as.flatMapM (rs.arg line))
  | .block _ body _ =>
    if let some (x, _) := rs.find? fun (x, _) => body.any (·.kind == .ident x) then
      err line (unsupported := true) s!"`{x}`, an array of arrays or a row of one, inside of a block"
    return e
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
  | .int _ | .float _ | .double _ | .string _ | .bool _ => return e

/-- An argument: rows are passed as the three arrays they are, a row as a part of one. -/
partial def Rows.arg (rs : Rows) (line : Nat) (a : SExpr) : E (List SExpr) := do
  match a with
  | .var x => match rs.at? x with
    | some (x, .rows .., "") => return [.var (itemsOf x), .var (startsOf x), .var (countsOf x)]
    | some (_, .view _ items start many, "") => return [partOf items start many]
    | _ => return [← rs.expr line a]
  | .index b i => match rs.at? b, i with
    | some (_, .rows .., ""), .call "#at" .. => return [← rs.expr line a]
    | some (x, .rows .., ""), i =>
      let i ← rs.expr line i
      unless i.isPure do err line (unsupported := true) "a call in the subscript of an array of arrays: put its result in a variable first"
      return [partOf (itemsOf x) (.index (startsOf x) (wide i)) (.index (countsOf x) (wide i))]
    | _, _ => return [← rs.expr line a]
  | _ => return [← rs.expr line a]
end

/-- What a row holds, if `e` is one. -/
def Rows.rowOf (rs : Rows) (e : SExpr) : Option String := match e with
  | .var y => match rs.at? y with | some (_, .view t _ _ _, "") => some t | _ => none
  | .index y i => if i matches .call "#at" .. then none else match rs.at? y with | some (_, .rows t _, "") => some t | _ => none
  | _ => none

/-- What puts the array `e` at the end of the items of `x`. -/
def Rows.copy (rs : Rows) (line : Nat) (type items : String) (e : SExpr) : E (List SStmt) := do
  let add (e : SExpr) : SStmt := .expr (.call items "addObject:" [e]) line
  let each (many : SExpr) (at_ : SExpr → SExpr) : SStmt := .loop ".rowsj" 0 0 many [add (at_ (.var ".rowsj"))] line
  let whole (xs : String) : SStmt :=
    if (typeNames.lookup type).isSome && type != "BOOL" then .expr (.call items "addObjectsFromArray:" [.var xs]) line
    else each (.var (manyOf xs)) fun j => .index xs j
  let part (own from_ : String) (start many : SExpr) : E (List SStmt) := do
    unless own == type do err line s!"a row of `{own}` where one of `{type}` is needed"
    return [.decl .u64 ".rowsfirst" start line, .decl .u64 ".rowsmany" many line, each (.var ".rowsmany") fun j => .index from_ (.bin .add (.var ".rowsfirst") j)]
  match e with
  | .call "#list" _ es => es.mapM fun e => return add (← rs.expr line e)
  | .var y => match rs.at? y with
    | some (_, .view own from_ start many, "") => part own from_ start many
    | some _ => err line s!"`{y}` is an array of arrays, and a row is one array"
    | none => return [whole y]
  | .index y i => match rs.at? y, i with
    | some (y, .rows own _, ""), i =>
      if i matches .call "#at" .. then err line "this is an element, and a row is an array: `@[…]` around it makes one"
      let i ← rs.expr line i
      return .decl .u64 ".rowsrow" (wide i) line :: (← part own (itemsOf y) (.index (startsOf y) (.var ".rowsrow")) (.index (countsOf y) (.var ".rowsrow")))
    | _, _ => err line "a row is an array: its name, a row of another, `@[…]`, or a call that returns one"
  | .call .. | .send .. => return [.pointer (if type == "WYVString" then "mutable WYVString" else type) ".rowsmade" (← rs.expr line e) line, whole ".rowsmade"]
  | _ => err line "a row is an array: its name, a row of another, `@[…]`, or a call that returns one"

partial def Rows.stmts (rs : Rows) : List SStmt → E (List SStmt)
  | [] => return []
  | s :: ss => do
    let e (l : Nat) := rs.expr l
    let block (b : List SStmt) (l : Nat) : SStmt := .ite (.bool true) b [] l
    let push (a : String) (v : SExpr) (l : Nat) : SStmt := .expr (.call a "addObject:" [v]) l
    let next (rs : Rows) (first : List SStmt) : E (List SStmt) := return first ++ (← Rows.stmts rs ss)
    let changing (x : String) (yes : Bool) (l : Nat) : E Unit := do
      unless yes do err l s!"`{x}` does not change; make it a `{growingName}<…>`"
    match s with
    | .growing "frozen" x n l => match rs.lookup x with
      | some (.rows t _) => next ((x, .rows t false) :: rs) []
      | _ => next rs [.growing "frozen" x n l]
    | .growing t x n l => match rowType t with
      | none => next (if t == "fixed" then rs else rs.filter (·.1 != x)) [.growing t x (← e l n) l]
      | some t =>
        next ((x, .rows t true) :: rs) [.growing t (itemsOf x) (.int 8) l, .growing "WYVUInt64" (startsOf x) (← e l n) l, .growing "WYVUInt64" (countsOf x) (.int 8) l]
    | .pointer t x v l =>
      if (rowType t).isSome then err l s!"`{x}` needs its rows: `@[@[…], …]`, or `[{growingName} array]` for one that grows"
      let view (own items : String) (first : List SStmt) (start many : SExpr) : E (List SStmt) := do
        unless own == t do err l s!"`{x}` is to hold `{t}`, and this row holds `{own}`"
        let (a, n) := (x ++ "$from", x ++ "$many")
        next ((x, .view t items (.var a) (.var n)) :: rs) (first ++ [.decl .u64 a start l, .decl .u64 n many l])
      match v with
      | .var y => match rs.at? y with
        | some (_, .view own items start many, "") => view own items [] start many
        | _ => next (rs.filter (·.1 != x)) [.pointer t x (← e l v) l]
      | .index y i => match rs.at? y, i with
        | some (_, .rows .., ""), .call "#at" .. => err l "this is an element, and not an array"
        | some (y, .rows own _, ""), i =>
          let at_ := x ++ "$row"
          view own (itemsOf y) [.decl .u64 at_ (wide (← e l i)) l] (.index (startsOf y) (.var at_)) (.index (countsOf y) (.var at_))
        | _, _ => next (rs.filter (·.1 != x)) [.pointer t x (← e l v) l]
      | v => next (rs.filter (·.1 != x)) [.pointer t x (← e l v) l]
    | .expr (.call x f as) l =>
      let plain : E (List SStmt) := do next rs [.expr (← e l (.call x f as)) l]
      match rs.lookup x with
      | some (.rows t yes) =>
        if f == "removeLastObject" || f == "removeAllObjects" then
          changing x yes l
          return ← next rs [.expr (.call (startsOf x) f []) l, .expr (.call (countsOf x) f []) l]
        if f == "addObject:" then if let [v] := as then
          changing x yes l
          let items := itemsOf x
          return ← next rs [block (.decl .u64 ".rowsfrom" (.var (countName items)) l :: (← rs.copy l t items v) ++
            [push (startsOf x) (.var ".rowsfrom") l, push (countsOf x) (.bin .sub (.var (countName items)) (.var ".rowsfrom")) l]) l]
        plain
      | some _ => plain
      | none =>
        if f == "addObjectsFromArray:" then if let [v] := as then if let some own := rs.rowOf v then
          return ← next rs [block (← rs.copy l own x v) l]
        plain
    | .assign a i add v l => match rs.at? a, i with
      | some (x, .rows t yes, ""), i => do
        if i matches .call "#at" .. then err l s!"a row of `{x}` does not change: put a new one in its place, `{x}[i] = …`"
        changing x yes l
        if add then err l "an array has no `+`"
        let items := itemsOf x
        next rs [block (.decl .u64 ".rowsto" (wide (← e l i)) l :: .decl .u64 ".rowsfrom" (.var (countName items)) l :: (← rs.copy l t items v) ++
          [.assign (startsOf x) (.var ".rowsto") false (.var ".rowsfrom") l, .assign (countsOf x) (.var ".rowsto") false (.bin .sub (.var (countName items)) (.var ".rowsfrom")) l]) l]
      | some (x, _, _), _ => err l s!"a row does not change, and `{x}` is one or has some"
      | none, .call "#at" n is => next rs [.assign a (.call "#at" n (← is.mapM (e l))) add (← e l v) l]
      | none, i => next rs [.assign a (← e l i) add (← e l v) l]
    | .loop i lo k hi b l =>
      -- the array that must not change in there, by the name it has now
      let i' := match walkedBy i with
        | some x => match rs.lookup x with | some (.rows ..) => ".each." ++ startsOf x ++ (i.drop (".each." ++ x).length).toString | _ => i
        | none => i
      let b := if i == i' then b else b.map (·.subst [(i, .var i')])
      next rs [.loop i' lo k (← e l hi) (← Rows.stmts (rs.filter (·.1 != i)) b) l]
    | .setVar x add v l =>
      if (rs.at? x).isSome then err l s!"`{x}` stays what it is: give the other array a name of its own"
      next rs [.setVar x add (← e l v) l]
    | .log ps l => next rs [.log (← ps.mapM fun (p, x) => return (p, ← e l x)) l]
    | .decl t x v l => next (rs.filter (·.1 != x)) [.decl t x (← e l v) l]
    | .ite c a b l => next rs [.ite (← e l c) (← Rows.stmts rs a) (← Rows.stmts rs b) l]
    | .while c b u l => next rs [.while (← e l c) (← Rows.stmts rs b) (← Rows.stmts rs u) l]
    | .ret v l => next rs [.ret (← v.mapM (e l)) l]
    | .expr v l => next rs [.expr (← e l v) l]
    | .leave s l => next rs [.leave s l]
    | .record t x es k l => next (rs.filter (·.1 != x)) [.record t x (← es.mapM (e l)) k l]
    | .records t x n l => next (rs.filter (·.1 != x)) [.records t x (← e l n) l]
    | .buffer t x n l => next (rs.filter (·.1 != x)) [.buffer t x (← e l n) l]
    | .pool b l => next rs [.pool (← Rows.stmts rs b) l]

/-- The rows among the parameters of a method, and the method with three arrays for each. -/
def Sig.rowed (s : Sig) : Sig × Rows :=
  let kind (p : Param) : Option (String × Bool) := match p.ty with
    | .record t _ _ => match t.splitOn " " with
      | ["growing", t] => (rowType t).map (·, true)
      | ["reading", t] => (rowType t).map (·, false)
      | _ => none
    | _ => none
  let params := s.params.flatMap fun p => match kind p with
    | none => [p]
    | some (t, yes) => [(itemsOf p.name, t), (startsOf p.name, "WYVUInt64"), (countsOf p.name, "WYVUInt64")].map fun (x, t) =>
      ⟨x, .record ((if yes then "growing " else "reading ") ++ t) true !yes, p.noalias⟩
  ({ s with params }, s.params.filterMap fun p => (kind p).map fun (t, yes) => (p.name, .rows t yes))

def Module.rowed (m : Module) : E Module := do
  let sigs (is : List (String × List Sig × Nat)) := is.map fun ((n, ss, l) : String × List Sig × Nat) => (n, ss.map (·.rowed.1), l)
  return { m with
    ifaces := sigs m.ifaces, extensions := sigs m.extensions
    impls := ← m.impls.mapM fun ((n, defs, l) : String × List (Sig × List SStmt) × Nat) => do
      return (n, ← defs.mapM fun ((d, b) : Sig × List SStmt) => do let (d, rs) := d.rowed; return (d, ← rs.stmts b), l) }

end Wyve
