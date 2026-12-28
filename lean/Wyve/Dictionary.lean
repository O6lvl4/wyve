import Wyve.ElabFn
/-
  `WYVMutableDictionary<double> *sums`, from strings to numbers. It is rewritten to arrays
  that grow before anything else looks at a function, so that the checks and the theorems
  about those are all there is to it:

    sums.keys    the bytes of all keys, one after the other
    sums.ends    where key `i` ends in there; key 0 is none, and ends at 0
    sums.values  the value of key `i`; that of none is 0
    sums.slots   the hash table: for each slot, a key's number, or 0
-/
namespace Wyve

/-- The dictionaries in scope, and what they hold. -/
abbrev Dictionaries := List (String × GTy)

def dictionaryOps : String := "a dictionary has `d[key]`, `d.count`, `containsKey:`, `keyAtIndex:`, `valueAtIndex:`, `removeAllObjects`, `indexesSortedByKey` and `indexesSortedByValue`"

/-- `sums.keys` and the others. -/
def part (d p : String) : String := s!"{d}.{p}"

def u64Of (n : Nat) : SExpr := .int n

/-- `[WYVTable find:key …]`: its number, or 0. -/
def findKey (d : String) (key : SExpr) : SExpr :=
  .call "WYVTable" "find:keys:used:ends:count:slots:room:"
    [key, .var (part d "keys"), .var (countName (part d "keys")), .var (part d "ends"), .var (countName (part d "ends")),
     .var (part d "slots"), .var (countName (part d "slots"))]

/-- What the program sees as `sums.count`. -/
def sizeOf (d : String) : SExpr := .bin .sub (.var (countName (part d "ends"))) (.int 1)

mutual
/-- A dictionary is passed as the arrays it is made of. -/
partial def passTables (ds : Dictionaries) (line : Nat) (a : SExpr) : E (List SExpr) := match a with
  | .var x => if (ds.lookup x).isSome then return ["keys", "ends", "values", "slots"].map (.var <| part x ·) else return [← a.tables ds line]
  | _ => return [← a.tables ds line]

partial def SExpr.tables (ds : Dictionaries) (line : Nat) : SExpr → E SExpr
  | .var x => match ds.find? (countName ·.1 == x) with
    | some (d, _) => return sizeOf d
    | none => if (ds.lookup x).isSome then err line s!"`{x}` is a dictionary; {dictionaryOps}" else return .var x
  | .index a i => do
    let i ← i.tables ds line
    match ds.lookup a with
    | none => return .index a i
    | some t => return .call "WYVTable" s!"{t.word}At:in:count:" [findKey a i, .var (part a "values"), .var (countName (part a "values"))]
  | .bin op a b => return .bin op (← a.tables ds line) (← b.tables ds line)
  | .bit op a b => return .bit op (← a.tables ds line) (← b.tables ds line)
  | .logic k a b => return .logic k (← a.tables ds line) (← b.tables ds line)
  | .cmp k a b => return .cmp k (← a.tables ds line) (← b.tables ds line)
  | .rem a b => return .rem (← a.tables ds line) (← b.tables ds line)
  | .neg a => return .neg (← a.tables ds line)
  | .not a => return .not (← a.tables ds line)
  | .cast t a => return .cast t (← a.tables ds line)
  | .fma a b c => return .fma (← a.tables ds line) (← b.tables ds line) (← c.tables ds line)
  | .send x s as => return .send (← x.tables ds line) s (← as.flatMapM fun a => passTables ds line a)
  | .call d s as => do
    let as ← as.flatMapM fun a => passTables ds line a
    let some t := ds.lookup d | return .call d s as
    let (keys, ends, values) := (part d "keys", part d "ends", part d "values")
    match s, as with
    | "containsKey:", [k] => return .cmp .ne (findKey d k) (.int 0)
    | "keyAtIndex:", [i] => return .call "WYVTable" "keyAt:keys:used:ends:count:" [i, .var keys, .var (countName keys), .var ends, .var (countName ends)]
    | "valueAtIndex:", [i] => return .call "WYVTable" s!"{t.word}At:in:count:" [.bin .add i (.int 1), .var values, .var (countName values)]
    | "indexesSortedByKey", [] => return .call "WYVTable" "sortKeys:used:ends:count:" [.var keys, .var (countName keys), .var ends, .var (countName ends)]
    | "indexesSortedByValue", [] => return .call "WYVTable" s!"{t.word}Order:count:" [.var values, .var (countName values)]
    | _, _ => err line s!"{dictionaryOps}; there is no `{s}`"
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
      .loop ".j" 0 0 (.var ".k.length") [push keys (.index ".k" (.var ".j"))] line,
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

mutual
partial def SStmt.tables (ds : Dictionaries) : SStmt → E (List SStmt)
  | .growing type x room l => do
    match (type.splitOn " ") with
    | ["dictionary", type] =>
      let some t := typeNames.lookup type | err l (unsupported := true) s!"a dictionary of `{type}`: it can hold {", ".intercalate (typeNames.map (·.1))}"
      let grow (p type : String) (n : Nat) : SStmt := .growing type (part x p) (.int n) l
      return [grow "keys" "WYVByte" 64, grow "ends" "WYVUInt64" 8, grow "values" type 8, grow "slots" "WYVUInt64" 16] ++ emptied x t l ++
        [.loop ".j" 0 0 (.int 16) [.expr (.call (part x "slots") "addObject:" [.int 0]) l] l]
    | _ => return [.growing type x (← room.tables ds l) l]
  | .assign a i add e l => do
    let (i, e) := (← i.tables ds l, ← e.tables ds l)
    match ds.lookup a with
    | some t => return [putKey a t i add e l]
    | none => return [.assign a i add e l]
  | .setVar x add e l => return [.setVar x add (← e.tables ds l) l]
  | .decl t x e l => return [.decl t x (← e.tables ds l) l]
  | .ite c a b l => return [.ite (← c.tables ds l) (← tablesIn ds a) (← tablesIn ds b) l]
  | .while c b l => return [.while (← c.tables ds l) (← tablesIn ds b) l]
  | .ret e l => return [.ret (← e.mapM (·.tables ds l)) l]
  | .expr (.call d "removeAllObjects" []) l => match ds.lookup d with
    | none => return [.expr (.call d "removeAllObjects" []) l]
    | some t => return ["keys", "ends", "values"].map (fun p => SStmt.expr (.call (part d p) "removeAllObjects" []) l) ++ emptied d t l ++
        [.loop ".j" 0 0 (.var (countName (part d "slots"))) [.assign (part d "slots") (.var ".j") false (.int 0) l] l]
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
        | ["dictionary", type] => (x, (typeNames.lookup type).getD .i32) :: ds
        | _ => ds
      | _ => ds
    return first ++ (← tablesIn ds rest)
end

/-- A dictionary as a parameter is four arrays that can grow. -/
def Sig.tables (s : Sig) : E (Sig × Dictionaries) := do
  let kind (p : Param) : Option String := match p.ty with
    | .record t _ _ => match t.splitOn " " with | ["dictionary", t] => some t | _ => none
    | _ => none
  let ds ← s.params.filterMapM fun p => match kind p with
    | none => return none
    | some t => match typeNames.lookup t with
      | some ty => return some (p.name, ty)
      | none => err s.line (unsupported := true) s!"a dictionary of `{t}`"
  return ({ s with params := s.params.flatMap fun p => match kind p with
    | none => [p]
    | some t => [("keys", "WYVByte"), ("ends", "WYVUInt64"), ("values", t), ("slots", "WYVUInt64")].map fun (q, t) =>
        ⟨part p.name q, .record ("growing " ++ t) true false, p.noalias⟩ }, ds)

def Sig.hasTable (s : Sig) : Bool := s.params.any fun p => match p.ty with | .record t _ _ => t.startsWith "dictionary " | _ => false

/-- Is there one anywhere in it? Then the module needs the part of the prelude they use. -/
partial def SStmt.hasTable : SStmt → Bool
  | .growing type .. => type.startsWith "dictionary "
  | .ite _ a b _ => a.any (·.hasTable) || b.any (·.hasTable)
  | .while _ b _ | .pool b _ | .loop _ _ _ _ b _ => b.any (·.hasTable)
  | _ => false

/-- Is `[xs sort]` anywhere in it? -/
partial def SStmt.hasSort : SStmt → Bool
  | .expr (.call _ "sort" []) _ => true
  | .ite _ a b _ => a.any (·.hasSort) || b.any (·.hasSort)
  | .while _ b _ | .pool b _ | .loop _ _ _ _ b _ => b.any (·.hasSort)
  | _ => false

end Wyve
