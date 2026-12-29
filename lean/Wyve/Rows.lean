import Wyve.Grid
/-!
  Arrays of arrays. `WYVMutableArray<WYVArray<int> *> *rows` is rewritten to four arrays that grow, before anything else
  looks at a function:

      rows$items     what is in all rows, one after the other
      rows$starts    where row `i` begins in there
      rows$counts    how many it has
      rows$rooms     and for how many there is room

  A row is copied when it is added, as a string or a struct is. `WYVArray<int> *row = rows[i];` is no copy: `row` stands for that
  part of `rows$items`. Only what is put in anew goes to `rows$items`, at its end, and nothing is taken out of it, so a row stays as it is
  whatever happens to `rows` after that.

  The rows of a `WYVMutableArray<WYVMutableArray<int> *> *` change where they are. One that has no room left goes to the end of the items, with
  room for twice as many. There `row` stands for `rows[i]`, whatever that has by then: as in Objective-C the two are one array.
-/
namespace Wyve

/-- What a name is here: rows, of what, and whether there can be more of them; or a part of the array `items`. -/
inductive Row
  /-- `own`: the rows themselves can change, too -/
  | rows (type : String) (changes own : Bool)
  /-- `home`: of rows that change it is this one, and may be changed by this name if it says `true` -/
  | view (type items : String) (start many : SExpr) (home : Option (String × SExpr × Bool))
  /-- for a selector: which of the arguments are rows that the method changes, and which have rows that it changes -/
  | taking (rows own : List Nat)

abbrev Rows := List (String × Row)

def itemsOf (x : String) : String := x ++ "$items"
def startsOf (x : String) : String := x ++ "$starts"
def countsOf (x : String) : String := x ++ "$counts"

def roomsOf (x : String) : String := x ++ "$rooms"
def partsOf (x : String) : List String := [itemsOf x, startsOf x, countsOf x, roomsOf x]

/-- The `int` in `[int]`, and in `[+int]`, whose rows can change. -/
def rowType (t : String) : Option (String × Bool) :=
  if t.startsWith "[+" then some (((t.drop 2).dropEnd 1).toString, true) else if t.startsWith "[" then some (((t.drop 1).dropEnd 1).toString, false) else none

/-- The selector `s`, as a name for what it takes. -/
def takingName (s : String) : String := "#" ++ s

/-- A name for one of the rows of `x`, whose place would be another's if some were taken away. -/
def Rows.heldIn (rs : Rows) (x : String) : Option String := rs.findSome? fun (y, r) => match r with
  | .view _ _ _ _ (some (x', _, _)) => if x == x' then some y else none
  | _ => none

/-- `x`, or `x.count` and the like, as the name `x` and what follows it. -/
def Rows.at? (rs : Rows) (path : String) : Option (String × Row × String) :=
  rs.findSome? fun (x, r) => if path == x || path.startsWith (x ++ ".") then some (x, r, (path.drop x.length).toString) else none

/-- Subscript `i` of the row `x`, checked, unless it is where a `for (… in x)` is, which goes no further than `many`
    if that does not change. -/
def inRow (line : Nat) (x : String) (many i : SExpr) (changes : Bool) : E SExpr := match i with
  | .var v => if walkedBy v == some x && !changes then return i else within line many i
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
    | some (x, .view _ _ _ many _, rest) => if isCount rest then return many else err line s!"`{x}` cannot be used like this: {rowOps}"
    | some (_, .taking .., _) | none => return e
  | .index a i => match rs.at? a with
    | some (_, .taking .., _) | none => return .index a (← go i)
    | some (x, .rows .., rest) => match i with
      | .call "#at" _ [i, j] =>
        let i ← once i
        return .index (itemsOf x ++ rest) (.bin .add (.index (startsOf x) i) (← within line (.index (countsOf x) i) (← go j)))
      | .call "#at" .. => err line s!"`{x}` takes two subscripts at most"
      | i =>
        if isCount rest then return .index (countsOf x) (← go i)
        err line (if rest.isEmpty then s!"a row of `{x}` cannot be used like this: {rowOps}" else s!"a row has no field `{(rest.drop 1).toString}`")
    | some (x, .view _ items start many home, rest) =>
      if i matches .call "#at" .. then err line s!"`{x}` takes one subscript"
      return .index (items ++ rest) (.bin .add start (← inRow line x many (← go i) home.isSome))
  | .call "#at:" _ _ => return e
  | .call "#list" _ _ => err line s!"give this array a name first: `{arrayName}<int> *xs = @[…];`"
  | .call x s as => match rs.at? x, s, as with
    | some (x, .view _ items start many home, ""), "#at:", [i] => return .call items "#at:" [.bin .add start (← inRow line x many (← go i) home.isSome)]
    | some (x, r, ""), _, _ =>
      if as.isEmpty && (s == "count" || s == "length") then return ← go (.var (countName x))
      err line (match r with | .view .. => s!"{rowOps}; there is no `{s}`" | _ => s!"{rowsOps}; there is no `{s}`")
    | _, _, _ => return .call x s (← rs.args line s as)
  | .send (.index a i) s as =>
    if as.isEmpty && (s == "count" || s == "length") then if let some (x, .rows .., "") := rs.at? a then if !(i matches .call "#at" ..) then
      return .index (countsOf x) (← go i)
    return .send (← go (.index a i)) s (← rs.args line s as)
  | .send x s as => return .send (← go x) s (← rs.args line s as)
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

partial def Rows.args (rs : Rows) (line : Nat) (s : String) (as : List SExpr) : E (List SExpr) := do
  if let some (.taking rows own) := rs.lookup (takingName s) then
    for (a, k) in as.zipIdx do
      if let .var x := a then if let some (.rows _ _ changing) := rs.lookup x then
        if own.contains k && !changing then err line s!"`{s}` changes the rows of what it is passed, and those of `{x}` do not change: make it a `{growingName}<{growingName}<…> *> *`"
        if rows.contains k then if let some y := rs.heldIn x then err line s!"`{s}` could take rows out of `{x}`, and `{y}` is one of them"
  as.flatMapM (rs.arg line)

/-- An argument: rows are passed as the four arrays they are, a row as a part of one. -/
partial def Rows.arg (rs : Rows) (line : Nat) (a : SExpr) : E (List SExpr) := do
  match a with
  | .var x => match rs.at? x with
    | some (x, .rows .., "") => return (partsOf x).map .var
    | some (_, .view _ items start many _, "") => return [partOf items start many]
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
  | .var y => match rs.at? y with | some (_, .view t .., "") => some t | _ => none
  | .index y i => if i matches .call "#at" .. then none else match rs.at? y with | some (_, .rows t .., "") => some t | _ => none
  | _ => none

/-- An array that is to be copied: what comes first, how many are in it, and the one at a place; or by its name, if it is no row. -/
inductive ToCopy
  | list (es : List SExpr)
  | name (first : List SStmt) (x : String)
  | part (first : List SStmt) (many : SExpr) (at_ : SExpr → SExpr)

partial def Rows.source (rs : Rows) (line : Nat) (type : String) (e : SExpr) : E ToCopy := do
  let part (own items : String) (first : List SStmt) (start many : SExpr) : E ToCopy := do
    unless own == type do err line s!"a row of `{own}` where one of `{type}` is needed"
    return .part (first ++ [.decl .u64 ".rowsfirst" start line, .decl .u64 ".rowsmany" many line]) (.var ".rowsmany") fun j => .index items (.bin .add (.var ".rowsfirst") j)
  let copies (f : String) : Bool := f == "copy" || f == "mutableCopy"
  let blank : Bool := match e with
    | .call t f [] => (t == growingName || t == arrayName) && (f == "array" || f == "new")
    | .send (.call t "#make" _) "init" [] => t == growingName || t == arrayName
    | _ => false
  if blank then return .list []
  match e with
  | .call "#list" _ es => return .list (← es.mapM (rs.expr line))
  | .var y => match rs.at? y with
    | some (_, .view own items start many _, "") => part own items [] start many
    | some _ => err line s!"`{y}` is an array of arrays, and a row is one array"
    | none => return .name [] y
  | .index y i => match rs.at? y with
    | some (y, .rows own .., "") =>
      if i matches .call "#at" .. then err line "this is an element, and a row is an array: `@[…]` around it makes one"
      part own (itemsOf y) [.decl .u64 ".rowsrow" (wide (← rs.expr line i)) line] (.index (startsOf y) (.var ".rowsrow")) (.index (countsOf y) (.var ".rowsrow"))
    | _ => err line "a row is an array: its name, a row of another, `@[…]`, or a call that returns one"
  | .call y f as =>
    if copies f && as.isEmpty then return ← rs.source line type (.var y)
    return .name [.pointer (if type == "WYVString" then "mutable WYVString" else type) ".rowsmade" (← rs.expr line e) line] ".rowsmade"
  | .send y f as =>
    if copies f && as.isEmpty then return ← rs.source line type y
    return .name [.pointer (if type == "WYVString" then "mutable WYVString" else type) ".rowsmade" (← rs.expr line e) line] ".rowsmade"
  | _ => err line "a row is an array: its name, a row of another, `@[…]`, or a call that returns one"

/-- What puts the array `e` at the end of `items`. -/
def Rows.copy (rs : Rows) (line : Nat) (type items : String) (e : SExpr) : E (List SStmt) := do
  let add (e : SExpr) : SStmt := .expr (.call items "addObject:" [e]) line
  let each (many : SExpr) (at_ : SExpr → SExpr) : SStmt := .loop ".rowsj" 0 0 many [add (at_ (.var ".rowsj"))] line
  return match ← rs.source line type e with
    | .list es => es.map add
    | .name first xs => first ++ [if (typeNames.lookup type).isSome && type != "BOOL" then .expr (.call items "addObjectsFromArray:" [.var xs]) line
        else each (.var (manyOf xs)) fun j => .index xs j]
    | .part first many at_ => first ++ [each many at_]

/-- `[rows[i] addObject:e]`, with the number of the row in `.rowsat`. -/
def addToRow (line : Nat) (type rows : String) (v : SExpr) : List SStmt :=
  let (items, starts, counts, rooms) := (itemsOf rows, startsOf rows, countsOf rows, roomsOf rows)
  let at_ : SExpr := .var ".rowsat"
  let push (e : SExpr) : SStmt := .expr (.call items "addObject:" [e]) line
  let blank : SExpr := match typeNames.lookup type with | some t => blankOf t | none => .call type "#make" []
  let blanks : SStmt := .loop ".rowsk" 0 0 (.bin .sub (.var ".rowsroom") (.var ".rowshad")) [push blank] line
  [match typeNames.lookup type with | some t => .decl t ".rowsnew" v line | none => .record type ".rowsnew" [v] false line,
   .decl .u64 ".rowshad" (.index counts at_) line,
   .ite (.cmp .eq (.var ".rowshad") (.index rooms at_)) [
     .decl .u64 ".rowsold" (.index starts at_) line,
     .decl .u64 ".rowsend" (.var (countName items)) line,
     .decl .u64 ".rowsroom" (.int 4) line,
     .ite (.cmp .gt (.var ".rowshad") (.int 2)) [.setVar ".rowsroom" false (.bin .mul (.var ".rowshad") (.int 2)) line] [] line,
     -- the last one can stay where it is
     .ite (.cmp .ne (.bin .add (.var ".rowsold") (.var ".rowshad")) (.var ".rowsend")) [
       .loop ".rowsj" 0 0 (.var ".rowshad") [push (.index items (.bin .add (.var ".rowsold") (.var ".rowsj")))] line,
       .assign starts at_ false (.var ".rowsend") line] [] line,
     blanks,
     .assign rooms at_ false (.var ".rowsroom") line] [] line,
   .assign items (.bin .add (.index starts at_) (.var ".rowshad")) false (.var ".rowsnew") line,
   .assign counts at_ false (.bin .add (.var ".rowshad") (.int 1)) line]

/-- What a statement `[row f as]` does to row `i` of `rows`. -/
def Rows.change (rs : Rows) (line : Nat) (type rows : String) (i : SExpr) (f : String) (as : List SExpr) : E (List SStmt) := do
  let counts := countsOf rows
  let at_ : SStmt := .decl .u64 ".rowsat" (wide i) line
  let block (b : List SStmt) : SStmt := .ite (.bool true) b [] line
  let less (n : SExpr) : SStmt := .assign counts (.var ".rowsat") false n line
  if f == "addObject:" then if let [v] := as then return [block (at_ :: addToRow line type rows (← rs.expr line v))]
  if f == "removeLastObject" then return [block [at_, less (.bin .sub (.index counts (.var ".rowsat")) (.int 1))]]
  if f == "removeAllObjects" then return [block [at_, less (.int 0)]]
  if f == "addObjectsFromArray:" then if let [v] := as then
    let each (many : SExpr) (item : SExpr → SExpr) : List SStmt := [.decl .u64 ".rowsall" many line, .loop ".rowsn" 0 0 (.var ".rowsall") [block (addToRow line type rows (item (.var ".rowsn")))] line]
    return [block (at_ :: (match ← rs.source line type v with
      | .list es => es.map fun e => block (addToRow line type rows e)
      | .name first xs => first ++ each (.var (manyOf xs)) fun j => .index xs j
      | .part first many item => first ++ each many item))]
  err line s!"a row that can change has `addObject:`, `addObjectsFromArray:`, `removeLastObject` and `removeAllObjects`, and `row[j] = …`; there is no `{f}`"

/-! ### Rows that a loop goes through by number

`for (j = 0; j < rows[i].count; j++) { … rows[i][j] … }` asks in each round where row `i` begins and how long it is, which
keeps the loop off vectors. While neither `i` nor `rows` changes in there, the row can have a name, as if
`WYVArray<int> *row = rows[i];` stood before the loop. The test asks for `rows[i]` whatever happens, so if there is no
such row the program stops in the same place. -/

/-- The rows `x[i]`, by the names `x` and `i`, that are asked for whenever `e` is worked out. -/
partial def Rows.asked (rs : Rows) : SExpr → List (String × String)
  | .index a (.var i) | .send (.index a (.var i)) _ [] => match rs.at? a with
    | some (x, .rows .., _) => if i.contains '.' then [] else [(x, i)]
    | _ => []
  | .bin _ a b | .cmp _ a b => rs.asked a ++ rs.asked b
  | .cast _ a => rs.asked a
  | _ => []

/-- Does it put another row in the place of one of `x`? -/
partial def SStmt.replaces (x : String) : SStmt → Bool
  | .assign a _ _ _ _ => headOf a == x
  | .ite _ a b _ => a.any (·.replaces x) || b.any (·.replaces x)
  | .while _ b u _ => b.any (·.replaces x) || u.any (·.replaces x)
  | .pool b _ | .loop _ _ _ _ b _ => b.any (·.replaces x)
  | _ => false

/-- The loop with the test `test`, the counter `j` and the body `b`, whose row `x[i]` gets the name `row`; none if it may change. -/
def Rows.naming (rs : Rows) (test : SExpr) (j : List String) (b : List SStmt) : Option (String × String × String × (SExpr → SExpr)) := do
  let (x, i) ← (rs.asked test).head?
  let some (_, .rows type _ false, _) := rs.at? x | none
  let kept := !j.contains i && !b.any fun s => s.hasBlock || s.sets.contains i || s.declares.any (fun y => y == i || y == x) || s.growsIt x || s.replaces x
  if !kept then none
  let row := s!"{x}$at${i}"
  return (type, row, i, SExpr.mapped fun
    | .index a (.call "#at" n [.var i', k]) => if i' == i && headOf a == x then .index (row ++ (a.drop x.length).toString) k else .index a (.call "#at" n [.var i', k])
    | .index a (.var i') => if i' == i && a != x && headOf a == x && isCount (a.drop x.length).toString then .var (countName row) else .index a (.var i')
    | .send (.index a (.var i')) f [] => if i' == i && a == x && isCount ("." ++ f) then .var (countName row) else .send (.index a (.var i')) f []
    | e => e)

/-- A loop, with the row it goes through named before it, if it is one of those. -/
def Rows.named (rs : Rows) (s : SStmt) : Option SStmt := do
  let before (x : String × String × String × (SExpr → SExpr)) (of : String) (s : SStmt) (l : Nat) : SStmt :=
    .ite (.bool true) [.pointer x.1 x.2.1 (.index of (.var x.2.2.1)) l, s] [] l
  let owner (test : SExpr) : String := ((rs.asked test).head?.map (·.1)).getD ""
  match s with
  | .loop j lo k hi b l =>
    let r ← rs.naming hi [j] b
    return before r (owner hi) (.loop j lo k (r.2.2.2 hi) (b.map (·.mapped r.2.2.2)) l) l
  | .ite (.bool true) [.decl t j lo l', .while c b u l''] [] l =>
    if !(lo matches .int _ | .var _) then none
    let r ← rs.naming c [j] (b ++ u)
    let go := (·.mapped r.2.2.2)
    return before r (owner c) (.ite (.bool true) [.decl t j lo l', .while (r.2.2.2 c) (b.map go) (u.map go) l''] [] l) l
  | .while c b u l =>
    let r ← rs.naming c [] (b ++ u)
    let go := (·.mapped r.2.2.2)
    return before r (owner c) (.while (r.2.2.2 c) (b.map go) (u.map go) l) l
  | _ => none

partial def Rows.stmts (rs : Rows) : List SStmt → E (List SStmt)
  | [] => return []
  | s :: ss => do
    let s := (rs.named s).getD s
    let e (l : Nat) := rs.expr l
    let block (b : List SStmt) (l : Nat) : SStmt := .ite (.bool true) b [] l
    let push (a : String) (v : SExpr) (l : Nat) : SStmt := .expr (.call a "addObject:" [v]) l
    let next (rs : Rows) (first : List SStmt) : E (List SStmt) := return first ++ (← Rows.stmts rs ss)
    let changing (x : String) (yes : Bool) (l : Nat) : E Unit := do
      unless yes do err l s!"`{x}` does not change; make it a `{growingName}<…>`"
    match s with
    | .growing "frozen" x n l => match rs.lookup x with
      | some (.rows t _ own) =>
        if own then err l s!"rows that can change in an array that does not: make it a `{growingName}`, by `[@[…] mutableCopy]`" (unsupported := true)
        next ((x, .rows t false false) :: rs) []
      | _ => next rs [.growing "frozen" x n l]
    | .growing t x n l => match rowType t with
      | none => next (if t == "fixed" then rs else rs.filter (·.1 != x)) [.growing t x (← e l n) l]
      | some (t, own) =>
        next ((x, .rows t true own) :: rs) (.growing t (itemsOf x) (.int 8) l :: ((partsOf x).drop 1).map fun a => .growing "WYVUInt64" a (.int 8) l)
    | .pointer t x v l =>
      if (rowType t).isSome then err l s!"`{x}` needs its rows: `@[@[…], …]`, or `[{growingName} array]` for one that grows"
      -- a `WYVMutableArray`; one of strings is seen to in `Dictionary.lean`
      let mutable := t.startsWith "mutable "
      let bare := if mutable then (t.drop "mutable ".length).toString else t
      let same (own : String) : E Unit := unless own == bare do err l s!"`{x}` is to hold `{bare}`, and this row holds `{own}`"
      let fixed (y : String) : E Unit := if mutable then err l s!"the rows of `{y}` do not change: make it a `{growingName}<{growingName}<{bare}> *> *`, or take a copy, `[… mutableCopy]`" else pure ()
      let view (items : String) (first : List SStmt) (start many : SExpr) : E (List SStmt) := do
        let (a, n) := (x ++ "$from", x ++ "$many")
        next ((x, .view bare items (.var a) (.var n) none) :: rs) (first ++ [.decl .u64 a start l, .decl .u64 n many l])
      let other : E (List SStmt) := do
        -- an array in a struct is seen to in `Texts.lean`
        let inStruct : Bool := match v with | .var y | .index y _ => y.contains '.' && (rs.at? y).isNone | _ => false
        if inStruct || !mutable || t == "mutable WYVString" then return ← next (rs.filter (·.1 != x)) [.pointer t x (← e l v) l]
        let copied := match v with | .call _ "mutableCopy" [] | .send _ "mutableCopy" [] => true | _ => false
        unless copied do err l s!"`{x}` can change, so it needs an array of its own: `[{growingName} array]`, or `[… mutableCopy]` for a copy of another"
        next (rs.filter (·.1 != x)) [.growing bare x (.int 8) l, block (← rs.copy l bare x v) l]
      match v with
      | .var y => match rs.at? y with
        | some (_, .view own items start many home, "") => do
          same own
          match home with
          | none => fixed y; view items [] start many
          | some (r, i, yes) =>
            if mutable && !yes then err l s!"`{y}` is a `{arrayName}`, which does not change"
            next ((x, .view bare items start many (some (r, i, mutable))) :: rs) []
        | _ => other
      | .index y i => match rs.at? y with
        | some (y, .rows own _ changing, "") => do
          if i matches .call "#at" .. then err l "this is an element, and not an array"
          same own
          let at_ := x ++ "$row"
          let (start, many) : SExpr × SExpr := (.index (startsOf y) (.var at_), .index (countsOf y) (.var at_))
          let first := SStmt.decl .u64 at_ (wide (← e l i)) l
          if !changing then fixed y; return ← view (itemsOf y) [first] start many
          next ((x, .view bare (itemsOf y) start many (some (y, .var at_, mutable))) :: rs) [first]
        | _ => other
      | _ => other
    | .expr (.send (.index a i) f as) l => match rs.at? a with
      | some (x, .rows t _ own, "") => do
        if i matches .call "#at" .. then return ← next rs [.expr (← e l (.send (.index a i) f as)) l]
        unless own do err l s!"a row of `{x}` does not change: make it a `{growingName}<{growingName}<{t}> *> *`"
        next rs (← rs.change l t x (← e l i) f as)
      | _ => next rs [.expr (← e l (.send (.index a i) f as)) l]
    | .expr (.call x f as) l =>
      let plain : E (List SStmt) := do next rs [.expr (← e l (.call x f as)) l]
      let held : E Unit := if let some y := rs.heldIn x then err l s!"`{y}` is a row of `{x}`, so none can be taken out or replaced here" else pure ()
      match rs.lookup x with
      | some (.rows t yes _) =>
        if f == "removeLastObject" || f == "removeAllObjects" then
          changing x yes l
          held
          return ← next rs (((partsOf x).drop 1).map fun a => .expr (.call a f []) l)
        if f == "addObject:" then if let [v] := as then
          changing x yes l
          let items := itemsOf x
          let many : SExpr := .var ".rowsall"
          return ← next rs [block (.decl .u64 ".rowsfrom" (.var (countName items)) l :: (← rs.copy l t items v) ++
            [.decl .u64 ".rowsall" (.bin .sub (.var (countName items)) (.var ".rowsfrom")) l, push (startsOf x) (.var ".rowsfrom") l, push (countsOf x) many l, push (roomsOf x) many l]) l]
        plain
      | some (.view t _ _ _ (some (y, i, true))) =>
        if as.isEmpty && isCount ("." ++ f) then return ← plain
        next rs (← rs.change l t y i f as)
      | some _ => plain
      | none =>
        if f == "addObjectsFromArray:" then if let [v] := as then if let some own := rs.rowOf v then
          return ← next rs [block (← rs.copy l own x v) l]
        plain
    | .assign a i add v l => match rs.at? a with
      | some (x, .rows t yes own, rest) => do
        if i matches .call "#at" .. then
          unless own do err l s!"a row of `{x}` does not change: put a new one in its place, `{x}[i] = …`, or make it a `{growingName}<{growingName}<{t}> *> *`"
          let .index a i ← e l (.index a i) | err l "no such element"
          return ← next rs [.assign a i add (← e l v) l]
        unless rest.isEmpty do err l s!"a row has no field `{(rest.drop 1).toString}`"
        changing x yes l
        if add then err l "an array has no `+`"
        if let some y := rs.heldIn x then err l s!"`{y}` is a row of `{x}`, so none can be taken out or replaced here"
        let items := itemsOf x
        let set (a : String) (v : SExpr) : SStmt := .assign a (.var ".rowsto") false v l
        next rs [block (.decl .u64 ".rowsto" (wide (← e l i)) l :: .decl .u64 ".rowsfrom" (.var (countName items)) l :: (← rs.copy l t items v) ++
          [.decl .u64 ".rowsall" (.bin .sub (.var (countName items)) (.var ".rowsfrom")) l, set (startsOf x) (.var ".rowsfrom"), set (countsOf x) (.var ".rowsall"), set (roomsOf x) (.var ".rowsall")]) l]
      | some (x, .view _ _ _ _ home, _) => do
        let some (_, _, true) := home | err l s!"`{x}` is a row that does not change; one of a `{growingName}<{growingName}<…> *> *` does, as a `{growingName}<…> *`"
        let .index a i ← e l (.index a i) | err l "no such element"
        next rs [.assign a i add (← e l v) l]
      | some _ => err l "no such array"
      | none => match i with
        | .call "#at" n is => next rs [.assign a (.call "#at" n (← is.mapM (e l))) add (← e l v) l]
        | i =>
          if let .call "#list" t es := v then if a.contains '.' then return ← next rs [.assign a (← e l i) add (.call "#list" t (← es.mapM (e l))) l]
          next rs [.assign a (← e l i) add (← e l v) l]
    | .loop i lo k hi b l =>
      -- the array that must not change in there, by the name it has now
      let i' := match walkedBy i with
        | some x => match rs.lookup x with | some (.rows ..) => ".each." ++ startsOf x ++ (i.drop (".each." ++ x).length).toString | _ => i
        | none => i
      let b := if i == i' then b else b.map (·.subst [(i, .var i')])
      next rs [.loop i' lo k (← e l hi) (← Rows.stmts (rs.filter (·.1 != i)) b) l]
    | .setVar x add v l =>
      if (rs.at? x).isSome then err l s!"`{x}` stays what it is: give the other array a name of its own"
      let v ← match v with | .call "#list" t es => if x.contains '.' then return ← next rs [.setVar x add (.call "#list" t (← es.mapM (e l))) l] else e l v | v => e l v
      next rs [.setVar x add v l]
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

/-- The type of the rows in a parameter, if it has some: what they hold, if there can be more of them, and if they change. -/
def rowsIn (p : Param) : Option (String × Bool × Bool) := match p.ty with
  | .record t _ _ => match t.splitOn " " with
    | ["growing", t] => (rowType t).map fun (t, own) => (t, true, own)
    | ["reading", t] => (rowType t).map fun (t, own) => (t, false, own)
    | _ => none
  | _ => none

/-- The rows among the parameters of a method, and the method with four arrays for each. -/
def Sig.rowed (s : Sig) : Sig × Rows :=
  let params := s.params.flatMap fun p => match rowsIn p with
    | none => [p]
    | some (t, yes, _) => ((partsOf p.name).zip [t, "WYVUInt64", "WYVUInt64", "WYVUInt64"]).map fun (x, t) =>
      ⟨x, .record ((if yes then "growing " else "reading ") ++ t) true !yes, p.noalias⟩
  ({ s with params }, s.params.filterMap fun p => (rowsIn p).map fun (t, yes, own) => (p.name, .rows t yes own))

def Module.rowed (m : Module) : E Module := do
  let sigs (is : List (String × List Sig × Nat)) := is.map fun ((n, ss, l) : String × List Sig × Nat) => (n, ss.map (·.rowed.1), l)
  let all : List Sig := (m.ifaces ++ m.extensions).flatMap (fun (_, ss, _) => ss) ++ m.impls.flatMap fun (_, defs, _) => defs.map (·.1)
  let taking : Rows := all.filterMap fun s =>
    let at_ (f : Bool × Bool → Bool) : List Nat := s.params.zipIdx.filterMap fun (p, k) => (rowsIn p).bind fun (_, yes, own) => if f (yes, own) then some k else none
    if at_ (fun _ => true) == [] then none else some (takingName s.selector, .taking (at_ (·.1)) (at_ (·.2)))
  for s in all do
    if s.params.any fun p => rowsIn p matches some (_, false, true) then
      err s.line (unsupported := true) s!"rows that can change in an array that does not: `{growingName}<{growingName}<…> *> *` has both"
  return { m with
    ifaces := sigs m.ifaces, extensions := sigs m.extensions
    impls := ← m.impls.mapM fun ((n, defs, l) : String × List (Sig × List SStmt) × Nat) => do
      return (n, ← defs.mapM fun ((d, b) : Sig × List SStmt) => do let (d, rs) := d.rowed; return (d, ← (rs ++ taking).stmts b), l) }

end Wyve
