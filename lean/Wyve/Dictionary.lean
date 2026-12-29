import Wyve.ElabFn
/-
  `WYVMutableDictionary<double> *sums`, from strings to numbers. It is rewritten to arrays
  that grow before anything else looks at a function, so that the checks and the theorems
  about those are all there is to it:

    sums.keys    the bytes of all keys. They stay where they are, also those of keys that are gone, as a
                 `WYVString *` that was taken from here has no others
    sums.ends    where key `i` is in there, times 2^28, plus how long it is; key 0 is none, and 0
    sums.values  the value of key `i`; that of none is 0
    sums.slots   the hash table: for each slot, a key's number, or 0

  An array of strings is the first two of these. In a dictionary of structs the values are
  `sums$values`, an array of those, as any that a program has; key 0 has one with zeros in it.
-/
namespace Wyve

/-- What it is: a dictionary to values of the type, or an array of strings, which may be one
    that does not change. -/
inductive Field | number (t : GTy) | text | struct (type : String) | none
  deriving Inhabited

/-- What there is to know about a struct in a dictionary. -/
structure Shape where
  type : String
  /-- the one with zeros in it -/
  zero : SExpr
  /-- what is at the end of a path -/
  field : String → Field
  /-- does the method of the struct write to `self`? -/
  changing : String → String → Bool
  /-- is this field an array? -/
  isList : String → Bool := fun _ => false

/-- That there is nothing at the end of this path. -/
def Shape.lacks (s : Shape) (path : String) : String :=
  if s.type == boxName then s!"a string has no field `{path.drop (boxField.length + 1)}`" else s!"`{s.type}` has no field `{path}`"

inductive Table | values (t : GTy) (changes : Bool) | structs (s : Shape) (changes : Bool) | strings (changes : Bool)

/-- The dictionaries and the arrays of strings in scope, and the structs of the module. -/
structure Dictionaries where
  shapes : String → Option Shape
  all : List (String × Table) := []

def Dictionaries.lookup (ds : Dictionaries) (x : String) : Option Table := ds.all.lookup x
def Dictionaries.with (ds : Dictionaries) (x : String) (t : Table) : Dictionaries := { ds with all := (x, t) :: ds.all }
/-- `d.ball.x`, as a field in the dictionary `d` of structs. -/
def Dictionaries.inside (ds : Dictionaries) (a : String) : Option (String × Shape × Bool × String) :=
  let h := (a.splitOn ".").headD a
  if h == a then none else match ds.lookup h with
    | some (.structs s c) => some (h, s, c, (a.drop (h.length + 1)).toString)
    | _ => none

def stringsOps : String := "an array of strings has `names[i]`, `names.count`, `addObject:`, `removeLastObject`, `removeAllObjects`, `sort` and `componentsJoinedByString:`"
def Table.ops : Table → String

  | .values .. => "a dictionary has `d[key]`, `d.count`, `containsKey:`, `keyAtIndex:`, `valueAtIndex:`, `removeAllObjects`, `indexesSortedByKey` and `indexesSortedByValue`"
  | .structs s _ => (if s.type == boxName then "a dictionary of strings" else "a dictionary of structs") ++ " has `d[key]`, `d.count`, `containsKey:`, `keyAtIndex:`, `valueAtIndex:`, `removeAllObjects` and `indexesSortedByKey`"
  | .strings _ => stringsOps

/-- `sums.keys` and the others. -/
def part (d p : String) : String := s!"{d}.{p}"
/-- The structs in a dictionary. The name has no point in it, as what follows one is a field. -/
def structsOf (d : String) : String := d ++ "$values"

def u64Of (n : Nat) : SExpr := .int n

/-- `[WYVTable find:key …]`: its number, or 0. -/
def findKey (d : String) (key : SExpr) : SExpr :=
  .call "WYVTable" "find:keys:used:ends:count:slots:room:"
    [key, .var (part d "keys"), .var (countName (part d "keys")), .var (part d "ends"), .var (countName (part d "ends")),
     .var (part d "slots"), .var (countName (part d "slots"))]

/-- Key `i`, or string `i`. -/
def keyAt (d : String) (i : SExpr) : SExpr :=
  let (keys, ends) := (part d "keys", part d "ends")
  .call "WYVTable" "keyAt:keys:used:ends:count:" [.cast .u64 i, .var keys, .var (countName keys), .var ends, .var (countName ends)]

/-- What the program sees as `sums.count`. -/
def sizeOf (d : String) : SExpr := .bin .sub (.var (countName (part d "ends"))) (.int 1)

/-- `d[key]`, or `d[key].ball`: the dictionary and the type of the struct. -/
def Dictionaries.element (ds : Dictionaries) : SExpr → Option (String × String)
  | .index a _ => match ds.lookup a with
    | some (.structs s _) => some (a, s.type)
    | _ => (ds.inside a).bind fun (d, s, _, f) => match s.field f with | .struct t => some (d, t) | _ => none
  | _ => none

mutual
/-- A dictionary is passed as the arrays it is made of. -/
partial def passTables (ds : Dictionaries) (line : Nat) (a : SExpr) : E (List SExpr) := match a with
  | .var x => match ds.lookup x with
    | some (.values _ changes) => do
      unless changes do err line s!"`{x}` is a `{constantName}`, which cannot be passed yet; make it a `{dictionaryName}`"
      return ["keys", "ends", "values", "slots"].map (.var <| part x ·)
    | some (.structs _ changes) => do
      unless changes do err line s!"`{x}` is a `{constantName}`, which cannot be passed yet; make it a `{dictionaryName}`"
      return [.var (part x "keys"), .var (part x "ends"), .var (structsOf x), .var (part x "slots")]
    | some (.strings changes) =>
      -- one that does not change can only be read, and `+ 0` keeps it from being taken for one that can grow
      return ["keys", "ends"].map fun p => if changes then .var (part x p) else .bin .add (.var (part x p)) (.int 0)
    | none => return [← a.tables ds line]
  -- a row of strings: see `Rows.lean`. Before the first string there is one that is none
  | .bin .add (.var x) (.bit .wadd start many) => match ds.lookup x with
    | some (.strings _) => return [.bin .add (.var (part x "keys")) (.int 0), .bin .add (.var (part x "ends")) (.bit .wadd (← start.tables ds line) (.bin .add (← many.tables ds line) (.int 1)))]
    | _ => return [← a.tables ds line]
  | _ => return [← a.tables ds line]

partial def SExpr.tables (ds : Dictionaries) (line : Nat) : SExpr → E SExpr
  | .var x => match ds.all.find? fun d => countName d.1 == x || manyOf d.1 == x || (lengthName d.1 == x && d.2 matches .strings false) with
    | some (d, _) => return sizeOf d
    | none => match ds.lookup x with
      | some t@(.values ..) | some t@(.structs ..) => err line s!"`{x}` is a dictionary; {t.ops}"
      | some (.strings _) => err line s!"`{x}` is not a string; {stringsOps}"
      | none => return .var x
  | .index a i => do
    let i ← i.tables ds line
    match ds.lookup a with
    | none => match ds.inside a with
      | some (d, s, _, f) =>
        if s.field f matches .none && !f.endsWith ".length" && !f.endsWith ".#" && !f.endsWith ".count" then err line (s.lacks f)
        return .index s!"{structsOf d}.{f}" (findKey d i)
      | none =>
        -- `names[i].length`
        if a.endsWith ".length" then
          let names := (a.dropEnd ".length".length).toString
          if ds.lookup names matches some (.strings _) then return .send (keyAt names i) "length" []
        return .index a i
    | some (.structs ..) => return .index (structsOf a) (findKey a i)
    | some (.strings _) => return keyAt a i
    | some (.values t _) => return .call "WYVTable" s!"{t.word}At:in:count:" [findKey a i, .var (part a "values"), .var (countName (part a "values"))]
  | .bin op a b => return .bin op (← a.tables ds line) (← b.tables ds line)
  | .bit op a b => return .bit op (← a.tables ds line) (← b.tables ds line)
  | .logic k a b => return .logic k (← a.tables ds line) (← b.tables ds line)
  | .cmp k a b => return .cmp k (← a.tables ds line) (← b.tables ds line)
  | .rem a b => return .rem (← a.tables ds line) (← b.tables ds line)
  | .neg a => return .neg (← a.tables ds line)
  | .not a => return .not (← a.tables ds line)
  | .cast t a => return .cast t (← a.tables ds line)
  | .cond c a b => return .cond (← c.tables ds line) (← a.tables ds line) (← b.tables ds line)
  | .fma a b c => return .fma (← a.tables ds line) (← b.tables ds line) (← c.tables ds line)
  | .send x s as => do
    if let some (_, t) := ds.element x then if let some shape := ds.shapes t then if shape.changing t s then
      err line s!"`{s}` changes what is in a dictionary: send it in a statement of its own" (unsupported := true)
    let x ← x.tables ds line
    -- a field of `[d valueAtIndex:i]`
    if let (.index a i, true) := (x, s.startsWith ".") then return .index (a ++ s) i
    return .send x s (← as.flatMapM fun a => passTables ds line a)
  | .call d s as => do
    let as ← as.flatMapM fun a => passTables ds line a
    let some table := ds.lookup d |
      if s == "#at:" then err line s!"`{d}` is neither an array of strings nor a dictionary"
      return .call d s as
    let (keys, ends, values) := (part d "keys", part d "ends", part d "values")
    if s == "#at:" then return keyAt d (as.headD (.int 0))
    match table, s, as with
    | .strings _, "componentsJoinedByString:", [by_] =>
      return .call "WYVTable" "join:used:ends:count:by:" [.var keys, .var (countName keys), .var ends, .var (countName ends), by_]
    | .strings _, _, _ => err line s!"{stringsOps}; there is no `{s}`"
    | .structs .., "valueAtIndex:", [i] => return .index (structsOf d) (.bin .add i (.int 1))
    | .structs s _, "indexesSortedByValue", [] => if s.type == boxName then err line (unsupported := true) "sorting a dictionary by strings that are its values" else err line "structs have no order of their own: put them in an array, and sort that with `sortUsingComparator:`"
    | .structs .., "containsKey:", [k] => return .cmp .ne (findKey d k) (.int 0)
    | .structs .., "keyAtIndex:", [i] => return keyAt d i
    | .structs .., "indexesSortedByKey", [] => return .call "WYVTable" "sortKeys:used:ends:count:" [.var keys, .var (countName keys), .var ends, .var (countName ends)]
    | .structs .., _, _ => err line s!"{table.ops}; there is no `{s}`"
    | .values t _, _, _ => match s, as with
    | "containsKey:", [k] => return .cmp .ne (findKey d k) (.int 0)
    | "keyAtIndex:", [i] => return keyAt d i
    | "valueAtIndex:", [i] => return .call "WYVTable" s!"{t.word}At:in:count:" [.bin .add i (.int 1), .var values, .var (countName values)]
    | "indexesSortedByKey", [] => return .call "WYVTable" "sortKeys:used:ends:count:" [.var keys, .var (countName keys), .var ends, .var (countName ends)]
    | "indexesSortedByValue", [] => return .call "WYVTable" s!"{t.word}Order:count:" [.var values, .var (countName values)]
    | _, _ => err line s!"{table.ops}; there is no `{s}`"
  | e => return e
end

/-- The value of a key that is not there. -/
def noneOf (t : GTy) : SExpr := if t = .bool then .bool false else .cast t (.int 0)

/-- `d` with nothing in it but the key that is none. -/
def emptied (d values : String) (none : SExpr) (line : Nat) : List SStmt :=
  let add (a : String) (e : SExpr) : SStmt := .expr (.call a "addObject:" [e]) line
  [add (part d "ends") (.int 0), add values none]

/-- Puts a string into the bytes `keys`, and is the number that says where it is. -/
def placeOfText (s : SExpr) (keys : String) : SExpr := .call "WYVTable" "put:into:" [s, .var keys]

/-- A block of its own, for the names in it. -/
def block (b : List SStmt) (line : Nat) : SStmt := .ite (.bool true) b [] line

/-- First `first`, and then `use` with the number of the key, which is there from now on, with `none` for a value
    if it was not before. -/
def withKey (d values : String) (none : SExpr) (key : SExpr) (line : Nat) (first : List SStmt) (use : SExpr → SStmt) : SStmt :=
  let (keys, ends, slots) := (part d "keys", part d "ends", part d "slots")
  let push (a : String) (e : SExpr) : SStmt := .expr (.call a "addObject:" [e]) line
  block (first ++ [
    .record "WYVString" ".k" [key] false line,
    .decl .u64 ".at" (findKey d (.var ".k")) line,
    .ite (.cmp .eq (.var ".at") (.int 0)) [
      .setVar ".at" false (.var (countName ends)) line,
      .decl .u64 ".to" (placeOfText (.var ".k") keys) line,
      push ends (.var ".to"),
      push values none,
      -- never more than half full, so that a search soon ends
      .decl .u64 ".from" (.var ".at") line,
      .ite (.cmp .gt (.bin .mul (.var (countName ends)) (.int 2)) (.var (countName slots))) [
        .decl .u64 ".more" (.var (countName slots)) line,
        .loop ".j" 0 0 (.var ".more") [push slots (.int 0)] line,
        .setVar ".from" false (.int 1) line] [] line,
      .expr (.call "WYVTable" "note:from:keys:used:ends:count:slots:room:"
        [.var ".at", .var ".from", .var keys, .var (countName keys), .var ends, .var (countName ends), .var slots, .var (countName slots)]) line] [] line,
    use (.var ".at")]) line

/-- `d[key] = e;` or `d[key] += e;` -/
def putKey (d : String) (t : GTy) (key : SExpr) (add : Bool) (e : SExpr) (line : Nat) : SStmt :=
  withKey d (part d "values") (noneOf t) key line [.decl t ".v" e line] fun at_ => .assign (part d "values") at_ add (.var ".v") line

/-- `d[key] = e;` for a struct, or `d[key].hits += e;`, where `path` is `.hits`. -/
def putStruct (d : String) (s : Shape) (path : String) (field : Field) (key : SExpr) (add : Bool) (e : SExpr) (line : Nat) : E SStmt := do
  let first ← match field with
    | .number t => pure (SStmt.decl t "$v" (e.fit t) line)
    | .text => if add then err line "a string has no `+`; join them with `stringByAppendingString:`" else pure (.record "WYVString" "$v" [e] false line)
    | .struct t => if add then err line s!"a `{t}` has no `+`" else pure (.record t "$v" [e] false line)
    | .none => err line (s.lacks (path.drop 1).toString)
  return withKey d (structsOf d) s.zero key line [first] fun at_ => .assign (structsOf d ++ path) at_ add (.var "$v") line

/-- `[names addObject:text]` -/
def addString (d : String) (text : SExpr) (line : Nat) : SStmt :=
  block [.record "WYVString" ".k" [text] false line,
    .decl .u64 ".to" (placeOfText (.var ".k") (part d "keys")) line,
    .expr (.call (part d "ends") "addObject:" [.var ".to"]) line] line

/-- A new array of strings, with none in it. -/
def noStrings (d : String) (line : Nat) : List SStmt :=
  [.growing "WYVByte" (part d "keys") (.int 64) line, .growing "WYVUInt64" (part d "ends") (.int 8) line,
   .expr (.call (part d "ends") "addObject:" [.int 0]) line]

/-- `[text componentsSeparatedByString:@","]`, which is the text and what it is cut at. -/
def splitting : SExpr → Option (SExpr × SExpr)
  | .call t "componentsSeparatedByString:" [by_] => some (.var t, by_)
  | .send t "componentsSeparatedByString:" [by_] => some (t, by_)
  | _ => none

mutual
partial def SStmt.tables (ds : Dictionaries) : SStmt → E (List SStmt)
  | .growing type x room l => do
    match (type.splitOn " ") with
    | ["dictionary", type] =>
      let (values, blank) ← match typeNames.lookup type, ds.shapes type with
        | some t, _ => pure (part x "values", noneOf t)
        | _, some s => pure (structsOf x, s.zero)
        | _, _ => err l (unsupported := true) s!"a dictionary of `{type}`: it can hold structs, {", ".intercalate (typeNames.map (·.1))}"
      let grow (a type : String) (n : Nat) : SStmt := .growing type a (.int n) l
      return [grow (part x "keys") "WYVByte" 64, grow (part x "ends") "WYVUInt64" 8, grow values type 8, grow (part x "slots") "WYVUInt64" 16] ++ emptied x values blank l ++
        [.loop ".j" 0 0 (.int 16) [.expr (.call (part x "slots") "addObject:" [.int 0]) l] l]
    | ["WYVString"] => return noStrings x l
    | ["frozen"] => return []
    | _ => return [.growing type x (← room.tables ds l) l]
  | .pointer "WYVString" x e l | .pointer "mutable WYVString" x e l => do
    let some (text, by_) := splitting e | err l s!"an array of strings is made by `[{growingName}<WYVString *> array]` or `[text componentsSeparatedByString:@\",\"]`"
    return noStrings x l ++ [.expr (.call "WYVTable" "split:by:to:ends:" [← text.tables ds l, ← by_.tables ds l, .var (part x "keys"), .var (part x "ends")]) l]
  | .assign a i add e l => do
    let (i, e) := (← i.tables ds l, ← e.tables ds l)
    match ds.lookup a with
    | some (.values t changes) => do
      unless changes do err l s!"`{a}` does not change; make it a `{dictionaryName}`"
      return [putKey a t i add e l]
    | some (.strings _) => err l s!"a string in an array does not change; {stringsOps}"
    | some (.structs s changes) => do
      unless changes do err l s!"`{a}` does not change; make it a `{dictionaryName}`"
      return [← putStruct a s "" (.struct s.type) i add e l]
    | none => match ds.inside a with
      | some (d, s, changes, f) => do
        unless changes do err l s!"`{d}` does not change; make it a `{dictionaryName}`"
        if s.isList f then err l s!"giving an array to a `{s.type}` in a dictionary" (unsupported := true) (notes := ["take it out, change it, and put it back"])
        return [← putStruct d s ("." ++ f) (s.field f) i add e l]
      | none => return [.assign a i add e l]
  | .setVar x add e l => return [.setVar x add (← e.tables ds l) l]
  | .decl t x e l => return [.decl t x (← e.tables ds l) l]
  | .ite c a b l => return [.ite (← c.tables ds l) (← tablesIn ds a) (← tablesIn ds b) l]
  | .while c b s l => return [.while (← c.tables ds l) (← tablesIn ds b) (← tablesIn ds s) l]
  | .ret e l => return [.ret (← e.mapM (·.tables ds l)) l]
  | .expr (.call d "removeAllObjects" []) l =>
    let allGone (values : String) (none : SExpr) : List SStmt :=
      [part d "ends", values].map (fun a => SStmt.expr (.call a "removeAllObjects" []) l) ++ emptied d values none l ++
        [.loop ".j" 0 0 (.var (countName (part d "slots"))) [.assign (part d "slots") (.var ".j") false (.int 0) l] l]
    match ds.lookup d with
    | none => return [.expr (.call d "removeAllObjects" []) l]
    | some (.strings changes) => do
      unless changes do err l s!"`{d}` does not change; make it a `{growingName}<WYVString *>`"
      return [.expr (.call (part d "ends") "removeAllObjects" []) l, .expr (.call (part d "ends") "addObject:" [.int 0]) l]
    | some (.values t changes) => do
      unless changes do err l s!"`{d}` does not change; make it a `{dictionaryName}`"
      return allGone (part d "values") (noneOf t)
    | some (.structs s changes) => do
      unless changes do err l s!"`{d}` does not change; make it a `{dictionaryName}`"
      return allGone (structsOf d) s.zero
  -- a method that changes a struct in a dictionary: there is one from now on
  | .expr e@(.send x@(.index a i) s as) l => do
    let some (d, t) := ds.element x | return [.expr (← e.tables ds l) l]
    let some shape := ds.shapes t | return [.expr (← e.tables ds l) l]
    unless shape.changing t s do return [.expr (← e.tables ds l) l]
    let some (.structs own changes) := ds.lookup d | return [.expr e l]
    unless changes do err l s!"`{d}` does not change; make it a `{dictionaryName}`"
    let as ← as.flatMapM fun a => passTables ds l a
    return [withKey d (structsOf d) own.zero (← i.tables ds l) l [] fun at_ => .expr (.send (.index (structsOf d ++ (a.drop d.length).toString) at_) s as) l]
  | .expr (.call d s as) l => do
    let some (.strings changes) := ds.lookup d | return [.expr (← (SExpr.call d s as).tables ds l) l]
    let (keys, ends) := (part d "keys", part d "ends")
    if ["addObject:", "removeLastObject", "sort"].contains s && !changes then err l s!"`{d}` does not change; make it a `{growingName}<WYVString *>`"
    match s, as with
    | "addObject:", [e] => return [addString d (← e.tables ds l) l]
    | "removeLastObject", [] =>
      return [.expr (.call ends "removeLastObject" []) l]
    | "sort", [] => return [.expr (.call "WYVTable" "sort:used:ends:count:" [.var keys, .var (countName keys), .var ends, .var (countName ends)]) l]
    | _, _ => return [.expr (← (SExpr.call d s as).tables ds l) l]
  | .expr e l => return [.expr (← e.tables ds l) l]
  | .buffer t x n l => return [.buffer t x (← n.tables ds l) l]
  | .records t x n l => return [.records t x (← n.tables ds l) l]
  | .record t x es k l => return [.record t x (← es.mapM (·.tables ds l)) k l]
  | .loop iv lo sub hi b l => return [.loop iv lo sub (← hi.tables ds l) (← tablesIn ds b) l]
  | .log ps l => return [.log (← ps.mapM fun (p, e) => return (p, ← e.tables ds l)) l]
  | .pointer t x e l => return [.pointer t x (← e.tables ds l) l]
  | .pool b l => return [.pool (← tablesIn ds b) l]
  | s@(.leave ..) => return [s]

/-- Statements one after the other: a dictionary is there from where it is declared on. -/
partial def tablesIn (ds : Dictionaries) : List SStmt → E (List SStmt)
  | [] => return []
  | s :: rest => do
    let first ← s.tables ds
    let ds := match s with
      | .growing type x _ _ => match type.splitOn " " with
        | ["dictionary", type] => ds.with x (match typeNames.lookup type, ds.shapes type with | none, some s => .structs s true | t, _ => .values (t.getD .i32) true)
        | ["frozen"] => ds.with x (match ds.lookup x with | some (.values t _) => .values t false | some (.structs s _) => .structs s false | _ => .strings false)
        | ["WYVString"] => ds.with x (.strings true)
        | _ => ds
      | .pointer "WYVString" x _ _ => ds.with x (.strings false)
      | .pointer "mutable WYVString" x _ _ => ds.with x (.strings true)
      | _ => ds
    return first ++ (← tablesIn ds rest)
end

/-- A dictionary as a parameter is four arrays that can grow; an array of strings is two, that can or cannot. -/
def Sig.tables (shapes : String → Option Shape) (s : Sig) : E (Sig × Dictionaries) := do
  let kind (p : Param) : Option String := match p.ty with
    | .record t _ _ => match t.splitOn " " with | ["dictionary", t] => some t | ["growing", "WYVString"] | ["reading", "WYVString"] => some "WYVString" | _ => none
    | _ => none
  let ds ← s.params.filterMapM fun p => match kind p with
    | none => return none
    | some "WYVString" => return some (p.name, .strings !p.ty.isConst)
    | some t => match typeNames.lookup t, shapes t with
      | some ty, _ => return some (p.name, Table.values ty true)
      | _, some s => return some (p.name, .structs s true)
      | _, _ => err s.line (unsupported := true) s!"a dictionary of `{t}`"
  let params := s.params.flatMap fun p => match kind p with
    | none => [p]
    | some t => ([(part p.name "keys", "WYVByte"), (part p.name "ends", "WYVUInt64")] ++ if t == "WYVString" then [] else
        [(if (typeNames.lookup t).isSome then part p.name "values" else structsOf p.name, t), (part p.name "slots", "WYVUInt64")]).map fun (q, t) =>
        ⟨q, .record ((if p.ty.isConst then "reading " else "growing ") ++ t) true p.ty.isConst, p.noalias⟩
  let effect := s.contracts.effect.map fun e =>
    { e with reads := e.reads.flatMap fun x => if ds.any (·.1 == x) then [part x "keys", part x "ends"] else [x] }
  return ({ s with params, contracts := { s.contracts with effect } }, { shapes, all := ds })

def Sig.hasTable (s : Sig) : Bool := s.params.any fun p => match p.ty with | .record t _ _ => t.startsWith "dictionary " || t == "growing WYVString" || t == "reading WYVString" | _ => false

/-- Is there one anywhere in it? Then the module needs the part of the prelude they use. -/
partial def SStmt.hasTable : SStmt → Bool
  | .growing type .. => type.startsWith "dictionary " || type == "WYVString"
  | .pointer type .. => type == "WYVString" || type == "mutable WYVString"
  | .ite _ a b _ => a.any (·.hasTable) || b.any (·.hasTable)
  | .while _ b _ _ | .pool b _ | .loop _ _ _ _ b _ => b.any (·.hasTable)
  | _ => false

/-- Is `[xs sort]` anywhere in it? -/
partial def SStmt.hasSort : SStmt → Bool
  | .expr (.call _ "sort" []) _ => true
  | .ite _ a b _ => a.any (·.hasSort) || b.any (·.hasSort)
  | .while _ b _ _ | .pool b _ | .loop _ _ _ _ b _ => b.any (·.hasSort)
  | _ => false

/-- Is `[xs addObjectsFromArray:ys]`? -/
partial def SStmt.hasCopy : SStmt → Bool
  | .expr (.call _ "addObjectsFromArray:" _) _ => true
  | .ite _ a b _ => a.any (·.hasCopy) || b.any (·.hasCopy)
  | .while _ b _ _ | .pool b _ | .loop _ _ _ _ b _ => b.any (·.hasCopy)
  | _ => false

end Wyve
