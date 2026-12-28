import Wyve.ElabFn
/-
  `WYVMutableDictionary<double> *sums`, from strings to numbers. It is rewritten to arrays
  that grow before anything else looks at a function, so that the checks and the theorems
  about those are all there is to it:

    sums.keys    the bytes of all keys, one after the other
    sums.ends    where key `i` ends in there; key 0 is none, and ends at 0
    sums.values  the value of key `i`; that of none is 0
    sums.slots   the hash table: for each slot, a key's number, or 0

  An array of strings is the first two of these.
-/
namespace Wyve

/-- What it is: a dictionary to values of the type, or an array of strings, which may be one
    that does not change. -/
inductive Table | values (t : GTy) (changes : Bool) | strings (changes : Bool)
  deriving DecidableEq

/-- The dictionaries and the arrays of strings in scope. -/
abbrev Dictionaries := List (String × Table)

def stringsOps : String := "an array of strings has `names[i]`, `names.count`, `addObject:`, `removeLastObject`, `removeAllObjects`, `sort` and `componentsJoinedByString:`"
def Table.ops : Table → String

  | .values .. => "a dictionary has `d[key]`, `d.count`, `containsKey:`, `keyAtIndex:`, `valueAtIndex:`, `removeAllObjects`, `indexesSortedByKey` and `indexesSortedByValue`"
  | .strings _ => stringsOps

/-- `sums.keys` and the others. -/
def part (d p : String) : String := s!"{d}.{p}"

def u64Of (n : Nat) : SExpr := .int n

/-- `[WYVTable find:key …]`: its number, or 0. -/
def findKey (d : String) (key : SExpr) : SExpr :=
  .call "WYVTable" "find:keys:used:ends:count:slots:room:"
    [key, .var (part d "keys"), .var (countName (part d "keys")), .var (part d "ends"), .var (countName (part d "ends")),
     .var (part d "slots"), .var (countName (part d "slots"))]

/-- Key `i`, or string `i`. -/
def keyAt (d : String) (i : SExpr) : SExpr :=
  let (keys, ends) := (part d "keys", part d "ends")
  .call "WYVTable" "keyAt:keys:used:ends:count:" [i, .var keys, .var (countName keys), .var ends, .var (countName ends)]

/-- What the program sees as `sums.count`. -/
def sizeOf (d : String) : SExpr := .bin .sub (.var (countName (part d "ends"))) (.int 1)

mutual
/-- A dictionary is passed as the arrays it is made of. -/
partial def passTables (ds : Dictionaries) (line : Nat) (a : SExpr) : E (List SExpr) := match a with
  | .var x => match ds.lookup x with
    | some (.values _ changes) => do
      unless changes do err line s!"`{x}` is a `{constantName}`, which cannot be passed yet; make it a `{dictionaryName}`"
      return ["keys", "ends", "values", "slots"].map (.var <| part x ·)
    | some (.strings changes) =>
      -- one that does not change can only be read, and `+ 0` keeps it from being taken for one that can grow
      return ["keys", "ends"].map fun p => if changes then .var (part x p) else .bin .add (.var (part x p)) (.int 0)
    | none => return [← a.tables ds line]
  | _ => return [← a.tables ds line]

partial def SExpr.tables (ds : Dictionaries) (line : Nat) : SExpr → E SExpr
  | .var x => match ds.find? fun d => countName d.1 == x || manyOf d.1 == x || (lengthName d.1 == x && d.2 == .strings false) with
    | some (d, _) => return sizeOf d
    | none => match ds.lookup x with
      | some (.values t c) => err line s!"`{x}` is a dictionary; {(Table.values t c).ops}"
      | some (.strings _) => err line s!"`{x}` is not a string; {stringsOps}"
      | none => return .var x
  | .index a i => do
    let i ← i.tables ds line
    match ds.lookup a with
    | none => return .index a i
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
  | .send x s as => return .send (← x.tables ds line) s (← as.flatMapM fun a => passTables ds line a)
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
def emptied (d : String) (t : GTy) (line : Nat) : List SStmt :=
  let add (p : String) (e : SExpr) : SStmt := .expr (.call (part d p) "addObject:" [e]) line
  [add "ends" (.int 0), add "values" (noneOf t)]

/-- A block of its own, for the names in it. -/
def block (b : List SStmt) (line : Nat) : SStmt := .ite (.bool true) b [] line

/-- `d[key] = e;` or `d[key] += e;` -/
def putKey (d : String) (t : GTy) (key : SExpr) (add : Bool) (e : SExpr) (line : Nat) : SStmt :=
  let (keys, ends, values, slots) := (part d "keys", part d "ends", part d "values", part d "slots")
  let push (a : String) (e : SExpr) : SStmt := .expr (.call a "addObject:" [e]) line
  block [
    .decl t ".v" e line,
    .record "WYVString" ".k" [key] false line,
    .decl .u64 ".at" (findKey d (.var ".k")) line,
    .ite (.cmp .eq (.var ".at") (.int 0)) [
      .setVar ".at" false (.var (countName ends)) line,
      .expr (.call keys "addObjectsFromArray:" [.var ".k"]) line,
      push ends (.var (countName keys)),
      push values (noneOf t),
      -- never more than half full, so that a search soon ends
      .decl .u64 ".from" (.var ".at") line,
      .ite (.cmp .gt (.bin .mul (.var (countName ends)) (.int 2)) (.var (countName slots))) [
        .decl .u64 ".more" (.var (countName slots)) line,
        .loop ".j" 0 0 (.var ".more") [push slots (.int 0)] line,
        .setVar ".from" false (.int 1) line] [] line,
      .expr (.call "WYVTable" "note:from:keys:used:ends:count:slots:room:"
        [.var ".at", .var ".from", .var keys, .var (countName keys), .var ends, .var (countName ends), .var slots, .var (countName slots)]) line] [] line,
    .assign values (.var ".at") add (.var ".v") line] line

/-- `[names addObject:text]` -/
def addString (d : String) (text : SExpr) (line : Nat) : SStmt :=
  block [.record "WYVString" ".k" [text] false line,
    .expr (.call (part d "keys") "addObjectsFromArray:" [.var ".k"]) line,
    .expr (.call (part d "ends") "addObject:" [.var (countName (part d "keys"))]) line] line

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
      let some t := typeNames.lookup type | err l (unsupported := true) s!"a dictionary of `{type}`: it can hold {", ".intercalate (typeNames.map (·.1))}"
      let grow (p type : String) (n : Nat) : SStmt := .growing type (part x p) (.int n) l
      return [grow "keys" "WYVByte" 64, grow "ends" "WYVUInt64" 8, grow "values" type 8, grow "slots" "WYVUInt64" 16] ++ emptied x t l ++
        [.loop ".j" 0 0 (.int 16) [.expr (.call (part x "slots") "addObject:" [.int 0]) l] l]
    | ["WYVString"] => return noStrings x l
    | ["frozen"] => return []
    | _ => return [.growing type x (← room.tables ds l) l]
  | .pointer "WYVString" x e l | .pointer "mutable WYVString" x e l => do
    let some (text, by_) := splitting e | err l s!"an array of strings is made by `[{growingName}<WYVString> array]` or `[text componentsSeparatedByString:@\",\"]`"
    return noStrings x l ++ [.expr (.call "WYVTable" "split:by:to:ends:" [← text.tables ds l, ← by_.tables ds l, .var (part x "keys"), .var (part x "ends")]) l]
  | .assign a i add e l => do
    let (i, e) := (← i.tables ds l, ← e.tables ds l)
    match ds.lookup a with
    | some (.values t changes) => do
      unless changes do err l s!"`{a}` does not change; make it a `{dictionaryName}`"
      return [putKey a t i add e l]
    | some (.strings _) => err l s!"a string in an array does not change; {stringsOps}"
    | none => return [.assign a i add e l]
  | .setVar x add e l => return [.setVar x add (← e.tables ds l) l]
  | .decl t x e l => return [.decl t x (← e.tables ds l) l]
  | .ite c a b l => return [.ite (← c.tables ds l) (← tablesIn ds a) (← tablesIn ds b) l]
  | .while c b s l => return [.while (← c.tables ds l) (← tablesIn ds b) (← tablesIn ds s) l]
  | .ret e l => return [.ret (← e.mapM (·.tables ds l)) l]
  | .expr (.call d "removeAllObjects" []) l => match ds.lookup d with
    | none => return [.expr (.call d "removeAllObjects" []) l]
    | some (.strings changes) => do
      unless changes do err l s!"`{d}` does not change; make it a `{growingName}<WYVString>`"
      return ["keys", "ends"].map (fun p => SStmt.expr (.call (part d p) "removeAllObjects" []) l) ++ [.expr (.call (part d "ends") "addObject:" [.int 0]) l]
    | some (.values t changes) => do
      unless changes do err l s!"`{d}` does not change; make it a `{dictionaryName}`"
      return ["keys", "ends", "values"].map (fun p => SStmt.expr (.call (part d p) "removeAllObjects" []) l) ++ emptied d t l ++
        [.loop ".j" 0 0 (.var (countName (part d "slots"))) [.assign (part d "slots") (.var ".j") false (.int 0) l] l]
  | .expr (.call d s as) l => do
    let some (.strings changes) := ds.lookup d | return [.expr (← (SExpr.call d s as).tables ds l) l]
    let (keys, ends) := (part d "keys", part d "ends")
    if ["addObject:", "removeLastObject", "sort"].contains s && !changes then err l s!"`{d}` does not change; make it a `{growingName}<WYVString>`"
    match s, as with
    | "addObject:", [e] => return [addString d (← e.tables ds l) l]
    | "removeLastObject", [] =>
      let last : SExpr := .index ends (.bin .sub (.var (countName ends)) (.int 1))
      return [.expr (.call ends "removeLastObject" []) l,
        block [.decl .u64 ".to" last l, .while (.cmp .gt (.var (countName keys)) (.var ".to")) [.expr (.call keys "removeLastObject" []) l] [] l] l]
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
        | ["dictionary", type] => (x, .values ((typeNames.lookup type).getD .i32) true) :: ds
        | ["frozen"] => (x, match ds.lookup x with | some (.values t _) => .values t false | _ => .strings false) :: ds
        | ["WYVString"] => (x, .strings true) :: ds
        | _ => ds
      | .pointer "WYVString" x _ _ => (x, .strings false) :: ds
      | .pointer "mutable WYVString" x _ _ => (x, .strings true) :: ds
      | _ => ds
    return first ++ (← tablesIn ds rest)
end

/-- A dictionary as a parameter is four arrays that can grow; an array of strings is two, that can or cannot. -/
def Sig.tables (s : Sig) : E (Sig × Dictionaries) := do
  let kind (p : Param) : Option String := match p.ty with
    | .record t _ _ => match t.splitOn " " with | ["dictionary", t] => some t | ["growing", "WYVString"] | ["reading", "WYVString"] => some "WYVString" | _ => none
    | _ => none
  let ds ← s.params.filterMapM fun p => match kind p with
    | none => return none
    | some "WYVString" => return some (p.name, .strings !p.ty.isConst)
    | some t => match typeNames.lookup t with
      | some ty => return some (p.name, .values ty true)
      | none => err s.line (unsupported := true) s!"a dictionary of `{t}`"
  let params := s.params.flatMap fun p => match kind p with
    | none => [p]
    | some t => ([("keys", "WYVByte"), ("ends", "WYVUInt64")] ++ if t == "WYVString" then [] else [("values", t), ("slots", "WYVUInt64")]).map fun (q, t) =>
        ⟨part p.name q, .record ((if p.ty.isConst then "reading " else "growing ") ++ t) true p.ty.isConst, p.noalias⟩
  let effect := s.contracts.effect.map fun e =>
    { e with reads := e.reads.flatMap fun x => if ds.any (·.1 == x) then [part x "keys", part x "ends"] else [x] }
  return ({ s with params, contracts := { s.contracts with effect } }, ds)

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
