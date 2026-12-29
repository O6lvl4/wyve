import Wyve.Blocks
import Wyve.Rows
/-
  Strings in structs. A field `WYVString name` is one number: where its characters are in an array
  of characters, the *text*, times 2^28, plus how many there are. So 0 is the empty string, and a
  copy of a struct that stays with the same text is a copy of numbers. A text only gets longer,
  which keeps every such number good for as long as the text is there.

  This rewrites a module so that nothing after it knows about such fields:

    p.name              [WYVTable text:p.name of:text count:text.count]
    p.name = s;         p.name = [WYVTable put:s into:text];
    Player q = p;       the same, or if `q` is with another text, its strings are put into that

  Which text a variable or an array is with is worked out here, by name:

    .chars1, .chars2    made by the pool at that depth, for what is made in it
    .chars.x            comes along with the parameter `x`, which is only read, or keeps to its strings
    .chars              made by `main`, or comes from the caller, for a function that puts new strings in what it was
                        passed or in what it returns; it can make the text longer
-/
namespace Wyve

/-- A struct with nothing but an array of `type`. -/
def listName (type : String) (changes : Bool := false) : String := if changes then s!"$room-{type}" else s!"$list-{type}"

/-- What a statement can do to an array that is a property. -/
def mutators : List String := ["addObject:", "addObjectsFromArray:", "removeLastObject", "removeAllObjects"]
/-- `[p.xs addObject:e]` as `p.xs = #change e`, so that all who look for what changes `p` see it. -/
def changeName : String := "#change"
/-- A struct that is only read while the copy of it is there, so that both can have one array. -/
def lentName : String := "#lent"
/-- And one that needs its own, whatever it looks like. -/
def ownName : String := "#own"

/-- What a function has under a name that is a struct or an array of them. -/
inductive Kind | value | array | growing
  deriving DecidableEq

structure Holder where
  type : String
  kind : Kind
  /-- how many pools were open -/
  level : Nat
  /-- a parameter, and whether what it holds can be changed -/
  param : Option Bool := none

/-- A method: the interface, whether it is a `-` one, the selector. -/
abbrev Method := String × Bool × String

structure Texts where
  structs : List (String × Fields)
  /-- fields that are structs, and fields that are strings -/
  parts : List (String × String × String)
  texts : List (String × String)
  /-- the fields at hand are no strings but arrays of this -/
  elem : Option String := none
  /-- and these arrays can change: each has a place of its own in the text, with room for more -/
  changes : Bool := false
  sigs : List (Method × Sig)
  /-- the methods that write to `self`, and those that take a `.chars` -/
  changing : List (String × String)
  grows : List Method
  /-- the function at hand -/
  own : Method := ("", false, "")
  holders : List (String × Holder) := []
  homes : List (String × String) := []
  level : Nat := 0
  line : Nat := 0

/-- With the texts that were used. -/
abbrev X := StateT (List String) E

/-- What the names of the texts begin with. -/
def Texts.base (t : Texts) : String := match t.elem with | none => ".chars" | some e => (if t.changes then ".rooms_" else ".items_") ++ e
def Texts.callerText (t : Texts) : String := t.base
def Texts.levelText (t : Texts) (n : Nat) : String := if n == 0 then t.callerText else s!"{t.base}{n}"
def Texts.paramText (t : Texts) (x : String) : String := s!"{t.base}.{x}"
/-- What lies in a text. -/
def Texts.holding (t : Texts) : String := t.elem.getD "WYVByte"
/-- A sort moves elements between arrays that are all with one text. -/
def Texts.oneText (iface : String) : Bool := iface == "WYVOrder"

def refuseX {α} (line : Nat) (msg : String) (unsupported := false) (notes : List String := []) : X α :=
  throw [{ line, msg, unsupported, notes }]

/-- The strings in a struct, with the way to each. -/
partial def Texts.within (t : Texts) (type : String) : List String :=
  (t.texts.filter (·.1 == type)).map (·.2) ++
    (t.parts.filter (·.1 == type)).flatMap fun (_, f, s) => (t.within s).map fun g => s!"{f}.{g}"
def Texts.has (t : Texts) (type : String) : Bool := !(t.within type).isEmpty

/-- What a name with its fields leads to. -/
inductive Got | struct (type : String) | text | length | item (field : String) | other
  deriving Inhabited

partial def Texts.walk (t : Texts) (type : String) : List String → Got
  | [] => .struct type
  | f :: fs =>
    if t.texts.contains (type, f) then match fs with
      | [] => .text | ["length"] | ["#"] => .length
      | fs => if t.elem.isNone then .other else if fs == ["count"] then .length else .item (".".intercalate fs)
    else match t.parts.find? fun p => p.1 == type && p.2.1 == f with
      | some (_, _, s) => t.walk s fs
      | none => .other

def Texts.at? (t : Texts) (x : String) : Option (String × Holder × Got) :=
  match x.splitOn "." with
  | h :: fs => (t.holders.lookup h).map fun d => (h, d, t.walk d.type fs)
  | [] => none

/-- `p.name.length` without the end. -/
def noLength (x : String) : String := ".".intercalate (x.splitOn ".").dropLast

def Texts.sigOf (t : Texts) (m : Method) : Option Sig := t.sigs.lookup m

/-- The struct that an expression is, if it is one. -/
partial def Texts.typeOf (t : Texts) : SExpr → Option String
  | .var x => match t.at? x with | some (_, d, .struct s) => if d.kind == .value then some s else none | _ => none
  | .index a _ => match t.at? a with | some (_, d, .struct s) => if d.kind == .value then none else some s | _ => none
  | .call n "#make" _ => some n
  | .call i s _ => match t.at? i with
    | some (_, _, .struct n) => (t.sigOf (n, true, s)).bind (·.givesStruct)
    | some (_, _, .text) => added s
    | some _ => none
    | none => ((t.sigOf (i, false, s)) <|> t.sigOf (addedToStrings, true, s)).bind (·.givesStruct)
  | .send to s _ => do
    let some n := t.typeOf to | added s
    if s.startsWith "." then match t.walk n ((s.drop 1).toString.splitOn ".") with | .struct n => some n | _ => none
    else (← t.sigOf (n, true, s)).givesStruct
  | _ => none
where
  /-- one that the program has added to strings -/
  added (s : String) : Option String := (t.sigOf (addedToStrings, true, s)).bind (·.givesStruct)

/-- A method that the program has added to strings, as sent to `to`. -/
def Texts.added (t : Texts) (s : String) (to : SExpr) : Option (Method × Sig × Option SExpr) :=
  (t.sigOf (addedToStrings, true, s)).map fun g => ((addedToStrings, true, s), g, some to)

/-- The method that a call or a message is to, and what `self` is there. -/
def Texts.target (t : Texts) : SExpr → Option (Method × Sig × Option SExpr)
  | .call i s _ => match t.at? i with
    | some (_, _, .struct n) => (t.sigOf (n, true, s)).map fun g => ((n, true, s), g, some (.var i))
    | some (_, _, .text) => t.added s (.var i)
    | some _ => none
    | none => ((t.sigOf (i, false, s)).map fun g => ((i, false, s), g, none)) <|> t.added s (.var i)
  | .send to s _ => match t.typeOf to with
    | some n => (t.sigOf (n, true, s)).map fun g => ((n, true, s), g, some to)
    | none => t.added s to
  | _ => none

/-- Does the method return its string in a struct of its own? One that can make an array longer hands that back, and a
    string cannot come along as such. The number that a struct has for it can. -/
def Texts.boxes (t : Texts) (m : Method) : Bool := (t.sigOf m).any (·.givesStruct == some boxName)

/-- Is it a call whose string comes in a struct? -/
def Texts.boxed (t : Texts) (e : SExpr) : Bool := (t.target e).any fun (_, s, _) => s.givesStruct == some boxName

/-- What a parameter is, if it is a struct with strings in it, or an array of those. -/
def Texts.holds (t : Texts) (ty : Ty) : Option Holder := match ty with
  | .record n pointer isConst =>
    let (kind, type, changes) := match n.splitOn " " with
      | ["growing", n] => (Kind.growing, n, true)
      | ["reading", n] => (.array, n, false)
      | _ => if pointer then (.array, n, !isConst) else (.value, n, false)
    if (t.structs.lookup type).isSome then some { type, kind, level := 0, param := some changes } else none
  | _ => none

/-- The parameters of a method that are structs, `self` first. -/
def Texts.params (t : Texts) (m : Method) (s : Sig) : List (String × Holder) :=
  (if m.2.1 && (t.structs.lookup m.1).isSome then [("self", { type := m.1, kind := .value, level := 0, param := some (t.changing.contains (m.1, m.2.2)) })] else []) ++
    s.params.filterMap fun p => (t.holds p.ty).map (p.name, ·)

/-- The text that a parameter is with. -/
def Texts.homeOf (t : Texts) (m : Method) (x : String) (h : Holder) : String :=
  if Texts.oneText m.1 then t.paramText "all" else
    -- a struct that is only read may be one of those that are changed, and then its arrays get to where theirs do
    if t.grows.contains m && (h.param == some true || t.elem.isSome && (h.kind != .value || x == "self")) then t.callerText else t.paramText x

/-- The texts a method takes in addition. -/
def Texts.extra (t : Texts) (m : Method) (s : Sig) : List String :=
  (((t.params m s).filter fun (_, h) => t.has h.type).map fun (x, h) => t.homeOf m x h).eraseDups.filter (· != t.callerText) ++
    if t.grows.contains m then [t.callerText] else []

/-! ## Which text a variable is with -/

/-- Something that gets into a holder: what another one has, or a new string, and how deep in pools. -/
inductive Flow | from_ (to x : String) | fresh (to : String) (level : Nat)

mutual
/-- Where the strings of a struct come from; `none`: they are new. -/
partial def Texts.origins (t : Texts) (e : SExpr) : List (Option String) := match e with
  | .call "#lent" _ [e] => { t with changes := false }.origins e
  | .call "#own" _ _ => [none]
  | .var x | .index x _ => match t.at? x with
    -- of arrays that change there is a copy, wherever they come from
    | some (h, _, .struct _) | some (h, _, .text) => [if t.changes then none else some h]
    | _ => [none]
  | .call n "#make" es => t.originsMade n es
  | .send to s _ => if s.startsWith "." then t.origins to else [none]
  | .string [] => []
  | _ => [none]
partial def Texts.originsMade (t : Texts) (type : String) (es : List SExpr) : List (Option String) :=
  ((t.written type).zip es).flatMap fun (f, e) => match t.walk type [f] with
    | .text => t.origins e
    | .struct s => if t.has s then t.origins e else []
    | _ => []
/-- The fields as they are written. -/
partial def Texts.written (t : Texts) (type : String) : List String :=
  (((t.structs.lookup type).getD []).map fun (f, _) => (f.splitOn ".").headD f).eraseDups
end

/-- What calls in it put into what they are passed. -/
partial def Texts.calls (t : Texts) (e : SExpr) : List String :=
  let sub (es : List SExpr) := es.flatMap t.calls
  let here (as : List SExpr) : List String := match t.target e with
    | some (m, s, self) => if !t.grows.contains m then [] else
      let given := (match self with | some x => [("self", x)] | none => []) ++ (s.params.map (·.name)).zip as
      (t.params m s).filterMap fun (x, h) => if h.param != some true || !t.has h.type then none else do
        let a ← given.lookup x
        let y ← match a with | .index y _ | .var y => some y | a => a.pointer.map (·.1)
        (t.at? y).map (·.1)
    | none => []
  match e with
  | .call _ _ as => here as ++ sub as
  | .send x _ as => here as ++ sub (x :: as)
  | .index _ a | .neg a | .not a | .cast _ a => t.calls a
  | .bin _ a b | .bit _ a b | .logic _ a b | .cmp _ a b | .rem a b => sub [a, b]
  | .fma a b c | .cond a b c => sub [a, b, c]
  | _ => []

/-- The structs and arrays of them that a function declares. -/
partial def Texts.declared (t : Texts) (level : Nat) (s : SStmt) : List (String × Holder) :=
  let one (type x : String) (kind : Kind) : List (String × Holder) := if (t.structs.lookup type).isSome then [(x, { type, kind, level })] else []
  let all (b : List SStmt) := b.flatMap (t.declared level)
  match s with
  | .record type x _ _ _ => one type x .value
  | .records type x _ _ | .pointer type x _ _ => one type x .array
  | .growing type x _ _ => one type x .growing
  | .ite _ a b _ => all a ++ all b
  | .while _ b s _ => all b ++ all s
  | .loop _ _ _ _ b _ => all b
  | .pool b _ => b.flatMap (t.declared (level + 1))
  | _ => []

partial def Texts.flows (t : Texts) (level : Nat) (s : SStmt) : List Flow :=
  let all (b : List SStmt) := b.flatMap (t.flows level)
  let new (e : SExpr) : List Flow := (t.calls e).map (.fresh · level)
  let into (x : String) (from_ : List (Option String)) : List Flow := from_.map fun o => match o with | some y => .from_ x y | none => .fresh x level
  let store (x : String) (e : SExpr) : List Flow := match t.at? x with
    | some (h, _, .struct s) => if t.has s then into h (t.origins e) else []
    | some (h, _, .text) => into h (t.origins e)
    | _ => []
  match s with
  | .record type x es list _ => es.flatMap new ++ if !t.has type then [] else into x (if list then t.originsMade type es else es.flatMap t.origins)
  | .setVar x _ e _ => new e ++ store x e
  | .assign a i _ e _ => new i ++ new e ++ store a e
  | .expr (.call x "addObject:" [e]) _ => new e ++ store x e
  | .expr (.call x "addObjectsFromArray:" [e]) _ => store x e
  | .decl _ _ e _ | .expr e _ | .ret (some e) _ | .records _ _ e _ | .buffer _ _ e _ | .growing _ _ e _ | .pointer _ _ e _ => new e
  | .log ps _ => ps.flatMap (new ·.2)
  | .ite c a b _ => new c ++ all a ++ all b
  | .while c b s _ => new c ++ all b ++ all s
  | .loop _ _ _ hi b _ => new hi ++ all b
  | .pool b _ => b.flatMap (t.flows (level + 1))
  | _ => []

/-- Those that pass strings to each other, starting from `xs`. -/
def together (edges : List (String × String)) : Nat → List String → List String
  | 0, xs => xs
  | n + 1, xs =>
    let more := (xs ++ edges.filterMap fun (a, b) => if xs.contains a then some b else if xs.contains b then some a else none).eraseDups
    if more.length == xs.length then xs else together edges n more

def Texts.settleHomes (t : Texts) (body : List SStmt) : List (String × String) :=
  let isLocal (x : String) := ((t.holders.lookup x).bind (·.param)).isNone
  let flows := body.flatMap (t.flows 0)
  let edges := flows.filterMap fun | .from_ a b => if isLocal a && isLocal b then some (a, b) else none | _ => none
  t.holders.filterMap fun (x, h) => if !t.has h.type then none else if h.param.isSome || Texts.oneText t.own.1 then some (x, t.homeOf t.own x h) else
    let us := together edges t.holders.length [x]
    let outside := (flows.filterMap fun
      | .from_ a b => if us.contains a && !isLocal b then t.homes.lookup b else if us.contains b && !isLocal a then t.homes.lookup a else none
      | _ => none).eraseDups
    let fresh := flows.filterMap fun | .fresh a n => if us.contains a then some n else none | _ => none
    let least := (us.filterMap fun y => (t.holders.lookup y).map (·.level)).foldl min h.level
    let home := match outside with
      | [o] => if fresh.isEmpty || (o == t.callerText && fresh.all (· == 0)) then o else t.levelText h.level
      | [] => if fresh.all (· == least) then t.levelText least else t.levelText h.level
      | _ => t.levelText h.level
    some (x, home)

/-! ## Rewriting -/

def useText (h : String) : X Unit := modify fun u => if u.contains h then u else h :: u

/-- The text `h`, to put a string into. -/
def Texts.longer (t : Texts) (h : String) : X SExpr := do
  if h == t.levelText t.level then
    if h == t.callerText && Texts.oneText t.own.1 then refuseX t.line "a sort that makes strings (a bug in wyvec)"
    useText h; return .var h
  -- a parameter that turns out to get new strings: the function takes a `.chars`, and is looked at again
  if t.level == 0 && !t.grows.contains t.own then useText t.callerText; return .var t.callerText
  refuseX t.line "a new string for a struct or a dictionary from outside this @autoreleasepool" (unsupported := true)
    (notes := ["its characters would have to outlive this pool: do it outside, or keep the strings in arrays of their own until then"])

/-- The text `h`, to write to something in it. A method that was passed it takes one that can be changed. -/
def Texts.written! (t : Texts) (h : String) : X Unit := if h.startsWith (t.base ++ ".") then useText t.callerText else useText h

def Texts.home (t : Texts) (x : String) : String := (t.homes.lookup x).getD (t.levelText t.level)

/-- Where the array with the number `v` begins, and how much is in it. -/
def startOf (v : SExpr) (changes : Bool := false) : SExpr := if changes then .bit .shl (.bit .shr v (.int 33)) (.int 2) else .bit .shr v (.int 28)
def lengthOfText (v : SExpr) : SExpr := .bit .and v (.int (2 ^ 28 - 1))

/-- Where the array with the number `v` begins, and how much is in it. One with a name of its own has both in variables, so that a
    loop over it is as fast as over any other. -/
def Texts.view (t : Texts) (v : SExpr) : SExpr × SExpr := match v with
  | .var y =>
    let own := (y.splitOn ".").headD y
    match t.elem, t.holders.lookup own with
    | some e, some h => if h.type == listName e t.changes && h.param.isNone then (.var (own ++ "$from"), .var (own ++ "$many")) else (startOf v t.changes, lengthOfText v)
    | _, _ => (startOf v t.changes, lengthOfText v)
  | _ => (startOf v t.changes, lengthOfText v)

def Texts.stringIn (t : Texts) (h : String) (v : SExpr) : X SExpr := do
  useText h
  if t.elem.isSome then
    unless v.isPure do refuseX t.line "an array in a struct that has no name: put the struct in a variable first" (unsupported := true)
    return partOf h (t.view v).1 (t.view v).2
  return .call "WYVTable" "text:of:count:" [v, .var h, .var (countName h)]

/-- Element `i` of the array with the number `v` in the text `h`, or a field of it. -/
def Texts.item (t : Texts) (h field : String) (v i : SExpr) : X SExpr := do
  useText h
  unless v.isPure do refuseX t.line "an array in a struct that has no name: put the struct in a variable first" (unsupported := true)
  let (start, many) := t.view v
  -- the counter of a `for (… in xs)` goes no further than there are some, and `xs` stays what it is
  let known : Bool := match v, i with
    | .var y, .var k => (walkedBy k).any fun own => y == own ++ "." ++ boxField
    | _, _ => false
  return .index (if field.isEmpty then h else s!"{h}.{field}") (.bin .add start (← if known then pure i else Wyve.within t.line many i))

/-- What puts all of the array `e` in a struct into the array `x`. -/
def Texts.filling (t : Texts) (x : String) (e : SExpr) (line : Nat) : SStmt :=
  if (typeNames.lookup t.holding).isSome && t.holding != "BOOL" then .expr (.call x "addObjectsFromArray:" [e]) line else
  let (many, one) : SExpr × SExpr := match e with
    | .var y => (.var (manyOf y), .index y (.var ".fill"))
    | e => (.send e "count" [], .send e "#character:" [.var ".fill"])
  .loop ".fill" 0 0 many [.expr (.call x "addObject:" [one]) line] line

def Texts.isAlias (t : Texts) (x : String) : Bool := t.elem.any fun e => (t.holders.lookup (headOf x)).any (·.type == listName e t.changes)

/-- Is it an array in a struct? -/
def Texts.isList (t : Texts) (e : SExpr) : Bool := t.elem.isSome && match e with
  | .var y => (t.at? y).any fun (_, d, g) => g matches .text && d.kind == .value
  | .index a i => !(i matches .call "#at" ..) && (t.at? a).any fun (_, d, g) => g matches .text && d.kind != .value
  | .send to s [] => s.startsWith "." && (t.typeOf to).any (fun n => t.walk n ((s.drop 1).toString.splitOn ".") matches .text)
  | _ => false

/-- Why the array `x`, or something in it, is not changed. -/
def Texts.fixed (_ : Texts) (x : String) : String := s!"`{((x.splitOn "$").headD x)}` is an `{arrayName}`, which does not change: give the property a new one"

/-- An array with nothing in it. -/
def SExpr.isNewArray : SExpr → Bool
  | .call "WYVMutableArray" f _ => f == "array" || f == "new" || f == "arrayWithCapacity:"
  | .send (.call "WYVMutableArray" "#make" _) f _ => f == "init" || f == "initWithCapacity:"
  | _ => false

/-- What `[p.xs mutableCopy]` is a copy of: to put it anywhere makes one. -/
def Texts.uncopied (t : Texts) (e : SExpr) : SExpr := match e with
  | .call x f [] => if (f == "mutableCopy" || f == "copy") && t.isList (.var x) then .var x else e
  | .send x f [] => if (f == "mutableCopy" || f == "copy") && t.isList x then x else e
  | e => e

/-- What puts something into the text. -/
def Texts.lists (t : Texts) : String := if t.changes then "WYVRooms" else "WYVLists"

/-- Is it a struct that stays where it is, so that a copy of it needs arrays of its own? -/
partial def Texts.kept (t : Texts) (e : SExpr) : Bool := t.changes && !Texts.oneText t.own.1 && match e with
  | .var x => !x.startsWith "m$"
  | .index .. => true
  | .send to s [] => s.startsWith "." && t.kept to
  | _ => false

/-- `p.xs` of `p.xs.speed`. -/
def pathTo (x field : String) : String := (x.dropEnd (field.length + 1)).toString

mutual
/-- An expression that is no struct. -/
partial def Texts.expr (t : Texts) (e : SExpr) : X SExpr := do
  let inBox := "." ++ boxField
  if t.boxed e then return ← t.expr (.send e inBox [])
  match e with
  | .var x => match t.at? x with
    | some (h, _, .text) => t.stringIn (t.home h) e
    | some (_, _, .length) => return (t.view (.var (noLength x))).2
    | _ => return e
  | .index a i =>
    let i ← t.expr i
    match t.at? a with
    | some (h, d, .text) =>
      if d.kind == .value then
        let home := t.home h
        if t.elem.isSome then return ← t.item home "" (.var a) i
        useText home
        return .call "WYVTable" "byte:in:of:count:" [i, .var a, .var home, .var (countName home)]
      t.stringIn (t.home h) (.index a i)
    | some (_, _, .length) => return lengthOfText (.index (noLength a) i)
    | some (h, d, .item f) =>
      if d.kind != .value then refuseX t.line s!"`{h}` is an array: say which one, `{h}[i]…`"
      t.item (t.home h) f (.var (pathTo a f)) i
    | _ => return .index a i
  | .bin op a b => return .bin op (← t.expr a) (← t.expr b)
  | .bit op a b => return .bit op (← t.expr a) (← t.expr b)
  | .logic k a b => return .logic k (← t.expr a) (← t.expr b)
  | .cmp k a b => return .cmp k (← t.expr a) (← t.expr b)
  | .rem a b => return .rem (← t.expr a) (← t.expr b)
  | .neg a => return .neg (← t.expr a)
  | .not a => return .not (← t.expr a)
  | .cast ty a => return .cast ty (← t.expr a)
  | .fma a b c => return .fma (← t.expr a) (← t.expr b) (← t.expr c)
  | .cond a b c => return .cond (← t.expr a) (← t.expr b) (← t.expr c)
  | .call i s as =>
    if let some (h, d, .text) := t.at? i then
      if d.kind != .value then refuseX t.line s!"`{h}` is an array: say which one, `[{h}[i]… {s}]`"
      return ← t.message (.var i) s as
    if (t.target e).isSome || s == "#make" then return (← t.made e (t.levelText t.level)).1
    return .call i s (← as.mapM t.expr)
  | .send to s as =>
    if t.boxed to && !s.startsWith inBox then
      return ← t.expr (if s.startsWith "." then .send to (inBox ++ s) as else .send (.send to inBox []) s as)
    -- `balls[i].xs[j].speed`
    if let .send (.index a i) "#character:" [k] := to then if s.startsWith "." && t.elem.isSome then if let some (h, _, .text) := t.at? a then
      return ← t.item (t.home h) (s.drop 1).toString (.index a (← t.expr i)) (← t.expr k)
    match to with
    | .index a _ => if let some (_, _, .text) := t.at? a then return ← t.message to s as
    | _ => pure ()
    if let some n := t.typeOf to then
      if s.startsWith "." then
        let (to, h) ← t.made to (t.levelText t.level)
        match t.walk n ((s.drop 1).toString.splitOn ".") with
        | .text => return ← t.stringIn h (.send to s [])
        | .length => return lengthOfText (.send to (noLength s) [])
        | _ => return .send to s []
      if (t.target e).isSome then return (← t.made e (t.levelText t.level)).1
      return .send (← t.made to (t.levelText t.level)).1 s (← as.mapM t.expr)
    return .send (← t.expr to) s (← as.mapM t.expr)
  | e => return e

/-- A message to a string in a struct. -/
partial def Texts.message (t : Texts) (to : SExpr) (s : String) (as : List SExpr) : X SExpr := do
  if s == "#character:" then if let (.index a i, [k]) := (to, as) then if let some (h, _, _) := t.at? a then
    let home := t.home h
    if t.elem.isSome then return ← t.item home "" (.index a (← t.expr i)) (← t.expr k)
    useText home
    return .call "WYVTable" "byte:in:of:count:" [← t.expr k, .index a (← t.expr i), .var home, .var (countName home)]
  if (s == "length" || s == "count" && t.elem.isSome) && as.isEmpty then
    match to with
    | .index a i => return lengthOfText (.index a (← t.expr i))
    | e => return lengthOfText e
  return .send (← t.expr to) s (← as.mapM t.expr)

/-- A struct, or a call: with the text the result is with. New strings go to `want`. -/
partial def Texts.made (t : Texts) (e : SExpr) (want : String) : X (SExpr × String) := do
  match e with
  | .var x => match t.at? x with
    | some (h, _, .struct _) => return (e, t.home h)
    | _ => return (← t.expr e, want)
  | .index a i => match t.at? a with
    | some (h, _, .struct _) => return (.index a (← t.expr i), t.home h)
    | _ => return (← t.expr e, want)
  | .call n "#make" es => return (.call n "#make" (← t.fields n es want), want)
  -- a struct in an array in a struct in an array
  | .send (.index a _) "#character:" _ => if t.elem.isSome && (t.at? a).any (·.2.2 matches .text) then return (← t.expr e, want) else t.sent e want
  | .send to s [] =>
    if s.startsWith "." then
      let (to, h) ← t.made to want
      return (.send to s [], h)
    t.sent e want
  | _ => t.sent e want

/-- What a struct is made of, with strings in the text `want`. -/
partial def Texts.fields (t : Texts) (type : String) (es : List SExpr) (want : String) : X (List SExpr) := do
  let fs := t.written type
  if fs.length != es.length then return es
  (fs.zip es).mapM fun (f, e) => match t.walk type [f] with
    | .text => t.put e want
    | .struct s => do
      let (e', h) ← t.made e want
      if (h != want || t.kept e) && t.has s then
        refuseX t.line s!"the `{s}` in this has its characters elsewhere: put it in a variable first, and give that its strings" (unsupported := true)
      return e'
    | _ => t.expr e

/-- The number for a string, in the text `want`. -/
partial def Texts.put (t : Texts) (e : SExpr) (want : String) : X SExpr := do
  let (e, shared) : SExpr × Bool := match e with | .call "#lent" _ [e] => (e, true) | e => (t.uncopied e, !t.changes)
  let raw : Option (String × SExpr) := match e with
    | .var x => match t.at? x with | some (h, d, .text) => if d.kind == .value then some (t.home h, e) else none | _ => none
    | .index a _ => match t.at? a with | some (h, d, .text) => if d.kind == .value then none else some (t.home h, e) | _ => none
    | _ => none
  if let some (h, v) := raw then if h == want && shared then
    return ← match v with | .index a i => return .index a (← t.expr i) | v => pure v
  if let some of_ := t.elem then
    if e matches .int 0 | .cast _ (.int 0) | .call "#list" _ [] then return .int 0
    if e.isNewArray then return .int 0
    if e matches .var "nil" then refuseX t.line "there is no `nil`: an array that is a property is always there, and `@[]` empties it"
    if e matches .call "#list" _ _ then refuseX t.line s!"give this array a name first: `{arrayName}<{of_}> *xs = @[…];`"
    -- a part of the text for another kind of array
    let isPart : Bool := e matches .bin .add (.var _) (.bit .wadd _ _)
    if !isPart && (e matches .call _ "#make" _ | .int _ | .neg _ | .float _ | .double _ | .bool _ | .string _ | .cmp .. | .logic .. | .not _ | .bin .. | .cast ..) then refuseX t.line s!"an `{arrayName}<{of_}> *` is needed here"
    return .call t.lists s!"put{of_}:into:" [← t.expr e, ← t.longer want]
  if e matches .int _ | .neg _ | .float _ | .double _ | .bool _ | .cmp .. | .logic .. | .not _ | .bin .. | .cast .. then refuseX t.line "a string is needed here"
  if e matches .string [] then return .int 0
  if t.boxed e then
    let (e, h) ← t.made e want
    let v : SExpr := .send e ("." ++ boxField) []
    return ← if h == want then pure v else return .call "WYVTable" "put:into:" [← t.stringIn h v, ← t.longer want]
  return .call "WYVTable" "put:into:" [← t.expr e, ← t.longer want]

/-- A call, with the texts that go along. -/
partial def Texts.sent (t : Texts) (e : SExpr) (want : String) : X (SExpr × String) := do
  let some (m, sig, self) := t.target e | match e with
    | .call i s as => return (.call i s (← as.mapM t.expr), want)
    | .send to s as => return (.send (← t.expr to) s (← as.mapM t.expr), want)
    | e => return (e, want)
  let as := match e with | .call _ _ as | .send _ _ as => as | _ => []
  if as.length != sig.params.length then return (e, want)
  let holders := t.params m sig
  let mut homes : List (String × String) := []
  let mut out : List SExpr := []
  let mut me : Option SExpr := none
  for (x, a) in (match self with | some a => [("self", a)] | none => []) ++ (sig.params.map (·.name)).zip as do
    if let some ty := if t.isList a then (sig.params.find? (·.name == x)).map (·.ty) else none then
      -- where only a pointer is taken, how many there are comes as a number, if at all
      let taken : Option Bool := match ty with
        | .record n p c => if n.contains ' ' || !p then none else some c
        | ty => if ty.elem.isSome then some ty.isConst else none
      if let some isConst := taken then
        unless isConst do refuseX t.line s!"this is an `{arrayName}`, which does not change, and `{m.2.2}` may write through `{x}`"
        let part ← t.expr a
        out := out ++ [match part with | .bin .add h (.bit .wadd start _) => .bin .add h start | e => e]
        continue
    let (a', h) ← match holders.lookup x with
      | none => pure (← t.expr a, none)
      | some d =>
        if d.kind == .value then let (a, h) ← t.made a want; pure (a, some (d, h)) else match a.pointer with
          | some (y, off) => match t.at? y with
            | some (g, _, _) => do
              let a ← match off with | none => pure (SExpr.var y) | some o => pure (.bin .add (.var y) (← t.expr o))
              pure (a, some (d, t.home g))
            | none => pure (a, none)
          | none => pure (a, none)
    if let some (d, h) := h then if t.has d.type then homes := homes ++ [(t.homeOf m x d, h)]
    if x == "self" && self.isSome then me := some a' else out := out ++ [a']
  -- each text the callee takes is one of ours
  let mut more : List SExpr := []
  let mut result := want
  for x in t.extra m sig do
    let ours := (homes.filter (·.1 == x)).map (·.2) |>.eraseDups
    if ours.length > 1 then
      refuseX t.line s!"what `{m.2.2}` puts strings into comes from different places here" (unsupported := true)
        (notes := ["make them in the same @autoreleasepool"])
    if x == t.callerText then
      result := ours.headD want
      more := more ++ [← t.longer result]
    else if let [h] := ours then
      useText h
      more := more ++ [.bin .add (.var h) (.int 0)]
    else refuseX t.line s!"the arguments of `{m.2.2}` do not fit"
  let args := out ++ more
  return (match e, me with
    | .send .., some to => .send to m.2.2 args
    -- to a string in a struct, which is an expression by now
    | .call i s _, some to => if t.at? i matches some (_, _, .text) then .send to s args else .call i s args
    | .call i s _, _ => .call i s args
    | e, _ => e, result)
end

/-- The string `v` of the text `h`, in the text `want`. -/
def Texts.moved (t : Texts) (h : String) (v : SExpr) (want : String) : X SExpr := do
  let to := match t.elem with | none => ("WYVTable", "put:into:") | some e => (t.lists, s!"put{e}:into:")
  return .call to.1 to.2 [← t.stringIn h v, ← t.longer want]

/-- The strings of the variable `x` from the text `h`, in the text `want`. -/
def Texts.move (t : Texts) (x type h want : String) (line : Nat) (own : Bool := false) : X (List SStmt) := do
  if (h == want && !own) || !t.has type then return []
  (t.within type).mapM fun f => do
    let v := s!"{x}.{f}"
    return .setVar v false ((← t.moved h (.var v) want)) line

/-- A struct on its way into another place. It is there once, so that its arrays can go along. -/
def Texts.onItsWay (t : Texts) : String := match t.elem with | none => ".m" | some e => s!"m${if t.changes then "rooms" else "items"}_{e}"

/-- `use` with the struct `e`, whose strings are then in the text `want`. -/
def Texts.with (t : Texts) (type : String) (e : SExpr) (want : String) (line : Nat) (use : SExpr → SStmt) : X (List SStmt) := do
  let own := t.kept e
  let (e, h) ← t.made e want
  if (h == want && !own) || !t.has type then return [use e]
  let m := t.onItsWay
  return [block (.record type m [e] false line :: (← t.move m type h want line own) ++ [use (.var m)]) line]

def Texts.cannot (t : Texts) (x f : String) : String :=
  if !t.changes then t.fixed x else s!"an array that is a property has `addObject:`, `addObjectsFromArray:`, `removeLastObject` and `removeAllObjects`, and `{x}[i] = …`; there is no `{f}`: take a copy, `[… mutableCopy]`, change that, and put it back"

/-- The number of the array with the number `v` after `[xs f as]`. -/
def Texts.changed (t : Texts) (v text : SExpr) (f : String) (as : List SExpr) : X SExpr := do
  let of_ := t.holding
  match f, as with
  | "addObject:", [e] => return .call "WYVRooms" s!"add{of_}:to:into:" [← t.expr e, v, text]
  | "addObjectsFromArray:", [xs] =>
    if xs matches .call "#list" .. then refuseX t.line s!"give this array a name first: `{arrayName}<{of_}> *xs = @[…];`"
    return .call "WYVRooms" s!"all{of_}:to:into:" [← t.expr xs, v, text]
  | "removeLastObject", [] => return .call "WYVRooms" "less:" [v]
  | "removeAllObjects", [] => return .bit .shl (.bit .shr v (.int 28)) (.int 28)
  | _, _ => refuseX t.line (t.cannot "xs" f)

def Texts.madeName (t : Texts) : String := s!".made{t.level}-{t.holding}"

/-- An array without a name gets one, `.made`, before it is put into a struct. -/
def Texts.unnamed (t : Texts) (e : SExpr) (line : Nat) : X (Option (List SStmt)) := do
  let some of_ := t.elem | return none
  let e := t.uncopied e
  if e.isNewArray || t.isList e then return none
  match e with
  | .call "#list" _ [] => return none
  | .call "#list" _ es =>
    return some (.pointer of_ t.madeName (.call of_ "alloc:" [.int es.length]) line :: es.zipIdx.map fun (e, i) => .assign t.madeName (.int i) false e line)
  | .call _ "#make" _ => return none
  | .call i _ _ => return if (t.at? i).isSome && (t.target e).isNone then none else some [.pointer of_ t.madeName e line]
  | .send _ s _ => return if s.startsWith "." then none else some [.pointer of_ t.madeName e line]
  | _ => return none

mutual
partial def Texts.stmt (t : Texts) (s : SStmt) : X (List SStmt) := do
  let t := { t with line := s.line }
  match s with
  | .record type x es list l =>
    if (t.structs.lookup type).isNone then return [.record type x (← es.mapM t.expr) list l]
    let want := t.home x
    if t.elem.any (type == listName · t.changes) then
      let [e] := es | return [s]
      let number : SExpr := match e with | .call _ "#make" [e] => e | .var y => .var s!"{y}.{boxField}" | e => .send e ("." ++ boxField) []
      let whole ← t.put number want
      let v := s!"{x}.{boxField}"
      return [.record type x [.call type "#make" [whole]] false l, .decl .u64 (x ++ "$from") (startOf (.var v) t.changes) l, .decl .u64 (x ++ "$many") (lengthOfText (.var v)) l]
    if list then return [.record type x (← t.fields type es want) true l]
    let [e] := es | return [s]
    let (e, own) : SExpr × Bool := match e with | .call "#lent" _ [e] => (e, false) | .call "#own" _ [e] => (e, true) | e => (e, t.kept e)
    let (e, h) ← t.made e want
    return .record type x [e] false l :: (← t.move x type h want l own)
  | .setVar x _ (.call "#change" f as) l => do
    if !t.isList (.var x) then return [s]
    if (t.holders.lookup (headOf x)).any fun h => h.param == some false then refuseX l s!"`{headOf x}` was passed by its value, and does not change: use a variable of your own"
    return [.setVar x false (← t.changed (.var x) (← t.longer (t.home (headOf x))) f as) l]
  | .assign a i _ (.call "#change" f as) l => do
    if !t.isList (.index a i) then return [s]
    let i ← t.expr i
    let at_ : SExpr := if i.isPure then i else .var ".place"
    let set : SStmt := .assign a at_ false (← t.changed (.index a at_) (← t.longer (t.home (headOf a))) f as) l
    return if i.isPure then [set] else [block [.decl .u64 ".place" (wide i) l, set] l]
  | .assign a (.call "#inside" _ [i, j]) add e l => do
    let (h, field) ← match t.at? a with
      | some (h, _, .text) => pure (h, "")
      | some (h, _, .item f) => pure (h, f)
      | _ => return [s]
    if t.elem.isNone then refuseX l "a string does not change"
    if !t.changes then refuseX l (t.fixed a)
    let whole := if field.isEmpty then a else pathTo a field
    let i ← t.expr i
    unless i.isPure do refuseX l "a call in the first subscript: put its result in a variable first" (unsupported := true)
    t.written! (t.home h)
    let .index a j ← t.item (t.home h) field (.index whole i) (← t.expr j) | refuseX l "no such element"
    return [.assign a j add (← t.expr e) l]
  | .setVar x add e l => match t.at? x with
    | some (h, _, .struct type) => if add then return [s] else t.with type e (t.home h) l (.setVar x false · l)
    | some (h, _, .text) =>
      if let some first ← t.unnamed e l then return ← t.stmt (block (first ++ [.setVar x add (.var t.madeName) l]) l)
      if add then refuseX l (if t.elem.isSome then "an array has no `+`" else "a string has no `+`; join them with `stringByAppendingString:`")
      return [.setVar x false (← t.put e (t.home h)) l]
    | some (_, _, .length) => refuseX l (if t.elem.isSome then t.fixed x else "the length of a string does not change")
    | some (_, _, .item _) => refuseX l (t.fixed x)
    | _ => return [.setVar x add (← t.expr e) l]
  | .assign a i add e l =>
    if t.elem.isSome then if let some (_, d, .text) := t.at? a then
      if d.kind == .value then
        if !t.changes then refuseX l (t.fixed a)
        if t.isAlias a then refuseX l s!"`{(a.splitOn "$").headD a}` is an `{arrayName}`, which does not change: make it a `{growingName}<…>`"
        if d.param == some false then refuseX l s!"`{headOf a}` was passed by its value, and does not change: use a variable of your own"
        t.written! (t.home (headOf a))
        let .index a i ← t.item (t.home (headOf a)) "" (.var a) (← t.expr i) | refuseX l "no such element"
        return [.assign a i add (← t.expr e) l]
      if let some first ← t.unnamed e l then return ← t.stmt (block (first ++ [.assign a i add (.var t.madeName) l]) l)
      if add then refuseX l "an array has no `+`"
    if t.changes then if let some (h, d, .item f) := t.at? a then if d.kind == .value then
      if d.param == some false then refuseX l s!"`{h}` was passed by its value, and does not change: use a variable of your own"
      t.written! (t.home h)
      let .index a i ← t.item (t.home h) f (.var (pathTo a f)) (← t.expr i) | refuseX l "no such element"
      return [.assign a i add (← t.expr e) l]
    let i ← t.expr i
    match t.at? a with
    | some (h, d, .struct type) => if add || d.kind == .value then return [s] else t.with type e (t.home h) l (.assign a i false · l)
    | some (h, d, .text) =>
      if d.kind == .value then refuseX l "a string does not change; write to an array of `WYVByte`"
      if add then refuseX l "a string has no `+`; join them with `stringByAppendingString:`"
      return [.assign a i false (← t.put e (t.home h)) l]
    | some (_, _, .length) => refuseX l (if t.elem.isSome then t.fixed a else "the length of a string does not change")
    | some (_, _, .item _) => refuseX l (t.fixed a)
    | _ => return [.assign a i add (← t.expr e) l]
  | .expr (.call x "addObject:" [e]) l => match t.at? x with
    | some (_, _, .text) => if t.elem.isSome then refuseX l (t.fixed x) else return [.expr (.call x "addObject:" [← t.expr e]) l]
    | some (h, _, .struct type) => t.with type e (t.home h) l fun e => .expr (.call x "addObject:" [e]) l
    | _ => return [.expr (.call x "addObject:" [← t.expr e]) l]
  | .expr (.call x "addObjectsFromArray:" [.var y]) l => match t.at? x, t.at? y with
    | some (h, _, .struct type), some (g, _, .struct _) =>
      if (t.home h == t.home g && !t.changes) || !t.has type then return [s]
      return [.loop ".j" 0 0 (.var (manyOf y)) (← t.with type (.index y (.var ".j")) (t.home h) l fun e => .expr (.call x "addObject:" [e]) l) l]
    | _, _ => return [.expr (.call x "addObjectsFromArray:" [← t.expr (.var y)]) l]
  | .ret (some e) l =>
    let boxes := t.boxes t.own
    let e : SExpr := if boxes && !t.boxed e then .call boxName "#make" [e] else e
    if !boxes && t.boxed e then return [.ret (some (← t.expr e)) l]
    if t.isList e then
      -- the caller gets one of its own: a part of a text is for reading
      let out := s!".out{t.level}-{t.holding}"
      let all ← t.expr e
      let copy : SStmt := match all with
        | .bin .add (.var h) (.bit .wadd start many) => if t.holding != "BOOL" then .expr (.call out "addObjectsFromArray:" [all]) l
            else .loop ".j" 0 0 many [.expr (.call out "addObject:" [.index h (.bin .add start (.var ".j"))]) l] l
        | _ => .expr (.call out "addObjectsFromArray:" [all]) l
      return [block [.growing t.holding out (.int 8) l, copy, .ret (some (.var out)) l] l]
    match t.typeOf e with
    | some type =>
      -- a variable is gone after this, and leaves its arrays to the caller
      if let .var x := e then if t.changes && !x.contains '.' && (t.holders.lookup x).any fun h => h.param.isNone && h.kind == .value then
        let (e, h) ← t.made e t.callerText
        if h == t.callerText then return [.ret (some e) l]
      t.with type e t.callerText l fun e => .ret (some e) l
    | none => return [.ret (some (← t.expr e)) l]
  | .decl ty x e l => return [.decl ty x (← t.expr e) l]
  | .ite c a b l => return [.ite (← t.expr c) (← t.stmts a) (← t.stmts b) l]
  | .while c b u l => return [.while (← t.expr c) (← t.stmts b) (← t.stmts u) l]
  | .loop iv lo sub hi b l => return [.loop iv lo sub (← t.expr hi) (← t.stmts b) l]
  | .expr (.call x s as) l =>
    if t.isList (.var x) then refuseX l (t.cannot x s)
    let e : SExpr := .call x s as
    return [.expr (← if t.boxed e then return (← t.made e (t.levelText t.level)).1 else t.expr e) l]
  | .expr (.send to s as) l =>
    if t.isList to then refuseX l (t.cannot (match to with | .index a _ => a | _ => "it") s)
    let e : SExpr := .send to s as
    return [.expr (← if t.boxed e then return (← t.made e (t.levelText t.level)).1 else t.expr e) l]
  | .expr e l => return [.expr (← if t.boxed e then return (← t.made e (t.levelText t.level)).1 else t.expr e) l]
  | .log ps l => return [.log (← ps.mapM fun (p, e) => return (p, ← t.expr e)) l]
  | .buffer ty x n l => return [.buffer ty x (← t.expr n) l]
  | .records ty x n l => return [.records ty x (← t.expr n) l]
  | .growing ty x n l => return [.growing ty x (← t.expr n) l]
  | .pointer ty x e l => return [.pointer ty x (← t.expr e) l]
  | .pool b l =>
    let inner := { t with level := t.level + 1 }
    let b ← inner.stmts b
    let h := t.levelText inner.level
    if !(← get).contains h then return [.pool b l]
    modify (·.filter (· != h))
    return [.pool (.growing t.holding h (.int 64) l :: b) l]
  | .ret none _ | .leave .. => return [s]
partial def Texts.stmts (t : Texts) (b : List SStmt) : X (List SStmt) := return (← b.mapM t.stmt).flatten
end

/-- Does it return `x`, or a part of it? -/
partial def SStmt.returns (x : String) : SStmt → Bool
  | .ret (some (.var y)) _ => headOf y == x
  | .ite _ a b _ => a.any (·.returns x) || b.any (·.returns x)
  | .while _ b u _ => b.any (·.returns x) || u.any (·.returns x)
  | .pool b _ | .loop _ _ _ _ b _ => b.any (·.returns x)
  | _ => false

/-- Is `path` in the struct `p` given another array, or `p` another struct? To change what is in it is neither. -/
partial def SStmt.replaces' (p path : String) : SStmt → Bool
  | .setVar y _ (.call "#change" _ _) _ => y == p
  | .setVar y _ _ _ => y == path || path.startsWith (y ++ ".")
  | .record _ y _ _ _ | .decl _ y _ _ => y == p
  | .ite _ a b _ => a.any (·.replaces' p path) || b.any (·.replaces' p path)
  | .while _ b u _ => b.any (·.replaces' p path) || u.any (·.replaces' p path)
  | .pool b _ | .loop _ _ _ _ b _ => b.any (·.replaces' p path)
  | _ => false

/-- Are the arrays in `p`, a struct or an array of them, neither changed nor passed to what may change them in `b`? -/
def Texts.quiet (t : Texts) (p : String) (b : List SStmt) : Bool :=
  let me (x : String) : String := if headOf x == p then "self" ++ (x.drop p.length).toString else x
  let sent : SExpr → SExpr
    | .call x f as => if headOf x == "self" then .send (.index "self" (.int 0)) f as else .call x f as
    | .send (.index a i) f as => if headOf a == "self" then .send (.index "self" i) f as else .send (.index a i) f as
    | e => e
  let rec touches : Nat → SStmt → Bool
    | 0, _ => true
    | n + 1, s => match s with
      | .setVar x _ (.call "#change" _ _) _ | .setVar x _ _ _ => headOf x == p && !(match t.at? x with | some (_, _, .other) => true | _ => false)
      | .assign a _ _ _ _ => headOf a == p && !(match t.at? a with | some (_, _, .other) => true | _ => false)
      | .ite _ a b _ => a.any (touches n) || b.any (touches n)
      | .while _ b u _ => b.any (touches n) || u.any (touches n)
      | .pool b _ | .loop _ _ _ _ b _ => b.any (touches n)
      | .expr (.call x f _) _ => x == p && f.contains ':' || x == p && mutators.contains f
      | _ => false
  -- numbers in it may change, which the look for methods below would take for more
  let rec calls : Nat → SStmt → SStmt
    | 0, s => s
    | n + 1, s => match s with
      | .setVar _ add e l => .expr (if add then e else e) l
      | .assign _ i _ e l => .log [(.text, i), (.text, e)] l
      | .ite c a b l => .ite c (a.map (calls n)) (b.map (calls n)) l
      | .while c b u l => .while c (b.map (calls n)) (u.map (calls n)) l
      | .pool b l => .pool (b.map (calls n)) l
      | .loop i lo k hi b l => .loop i lo k hi (b.map (calls n)) l
      | s => s
  !b.any fun s => touches 64 s || s.hasBlock || s.declares.contains p || s.growsIt p ||
    ((calls 64 (s.renamed me)).mapped sent).changesSelf fun f => t.changing.any (·.2 == f)

/-- Is the struct `p` the same all the time in `b`? -/
def Texts.stays (t : Texts) (p : String) (b : List SStmt) : Bool :=
  let me (x : String) : String := if headOf x == p then "self" ++ (x.drop p.length).toString else x
  -- a message to `p`, or to a struct in it, as one to `self`
  let sent : SExpr → SExpr | .call x f as => if headOf x == "self" then .send (.index "self" (.int 0)) f as else .call x f as | e => e
  !b.any fun s => s.hasBlock || s.sets.contains p || s.declares.contains p || s.growsIt p ||
    ((s.renamed me).mapped sent).changesSelf fun f => t.changing.any (·.2 == f)

/-- The same, where `p` may have another name: what a method is passed may be in something else that it is passed. -/
def Texts.unchanged (t : Texts) (p : String) (b : List SStmt) : Bool :=
  let mine (x : String) : Bool := ((t.holders.lookup x).bind (·.param)).isSome
  t.quiet p b && (!mine p || t.holders.all fun (x, h) => x == p || !mine x || !t.has h.type || t.quiet x b)
def Texts.sameIn (t : Texts) (p : String) (b : List SStmt) : Bool :=
  let mine (x : String) : Bool := ((t.holders.lookup x).bind (·.param)).isSome
  t.stays p b && (!mine p || t.holders.all fun (x, h) => x == p || !mine x || !t.has h.type || t.stays x b && !b.any (·.replaces x))

/-- The arrays in structs whose length is asked for whenever `e` is worked out. -/
partial def Texts.asked (t : Texts) : SExpr → List String
  | .var x => match t.at? x with
    | some (_, d, .length) => if d.kind == .value && !t.isAlias x then [noLength x] else []
    | _ => []
  | .bin _ a b | .cmp _ a b => t.asked a ++ t.asked b
  | .cast _ a => t.asked a
  | _ => []

/-- A name for the array `x` in a struct: what declares it, and `x` as that. -/
def Texts.naming (t : Texts) (x : String) (line : Nat) : Texts × SStmt × (String → String) :=
  let own := x.replace "." "$" ++ "$list" ++ toString t.holders.length
  let type := listName t.holding t.changes
  ({ t with holders := (own, { type, kind := .value, level := 0 }) :: t.holders }, .record type own [.call type "#make" [.call lentName "" [.var x]]] false line,
    fun y => if y == x || y.startsWith (x ++ ".") then own ++ "." ++ boxField ++ (y.drop x.length).toString else y)

/-- `WYVArray<int> *xs = p.xs;` copies nothing: `xs` is a struct with that one field, and its number the same. -/
partial def Texts.aliased (t : Texts) (depth : Nat) : List SStmt → Texts × List SStmt
  | [] => (t, [])
  | s :: ss =>
    let sub (b : List SStmt) := (t.aliased depth b).2
    let next (s : SStmt) := let (t', ss) := t.aliased depth ss; (t', s :: ss)
    -- a loop up to `p.xs.count`: while `p` stays what it is in there, `p.xs` can have a name
    let counted (s : SStmt) (test : SExpr) (b : List SStmt) :=
      let inside (t : Texts) (s : SStmt) : SStmt := match s with
        | .loop i lo k hi b l => .loop i lo k hi (t.aliased depth b).2 l
        | .while c b u l => .while c (t.aliased depth b).2 (t.aliased depth u).2 l
        | s => s
      match (t.asked test).find? fun x => t.sameIn (headOf x) b with
      | none => next (inside t s)
      | some x =>
        let (t', named, rename) := t.naming x s.line
        let (t'', ss) := t'.aliased depth ss
        (t'', block [named, inside t' (s.renamed rename)] s.line :: ss)
    match s with
    -- two structs with one array, as long as neither is changed
    -- (not one on its way into another place, from the pass for another kind of array: see `onItsWay`)
    | .record type x [e] false l =>
      let from_ : Option String := match e with | .var y => some (headOf y) | .index a i => if i.isPure then some (headOf a) else none | _ => none
      if t.changes && t.has type && !x.startsWith "m$" && from_.any (fun y => t.unchanged y ss) && t.unchanged x ss && !ss.any (·.returns x) then
        next (.record type x [.call lentName "" [e]] false l)
      else next s
    | .pointer type x e l =>
      if some type != t.elem || !t.isList e then next s
      else if t.changes && !(match e with | .var y => t.unchanged (headOf y) ss | .index a i => i.isPure && t.unchanged (headOf a) ss | _ => false) then
        -- it may change while `xs` is there, which does not
        let kept (s : SStmt) : Bool := match s with | .growing "fixed" y _ _ => y != x | _ => true
        -- it is one that grows, until it has everything, and those have a `count`
        let counted (y : String) : String := if y == lengthName x then countName x else y
        let (t', ss) := t.aliased depth ((ss.filter kept).map (·.renamed counted))
        (t', .growing type x (.int 8) l :: t.filling x e l :: .growing "fixed" x (.int 0) l :: ss)
      else
      let own := x.replace "." "$" ++ "$list" ++ toString t.holders.length
      let rename (y : String) : String := if y == x then own ++ "." ++ boxField else if y.startsWith (x ++ ".") then own ++ "." ++ boxField ++ (y.drop x.length).toString else y
      let kept (s : SStmt) : Bool := match s with | .growing "fixed" y _ _ => y != x | _ => true
      let ss := (ss.filter kept).map (·.renamed rename)
      let t := { t with holders := (own, { type := listName type t.changes, kind := .value, level := 0 }) :: t.holders }
      let (t', ss) := t.aliased depth ss
      (t', .record (listName type t.changes) own [.call (listName type t.changes) "#make" [.call lentName "" [e]]] false l :: ss)
    | .ite c a b l => next (.ite c (sub a) (sub b) l)
    | .loop i 0 0 hi (first :: b) l =>
      let whole : Option String := match walkedBy i, hi with | some _, .var h => some (noLength h) | _, _ => none
      match whole.filter fun x => t.isList (.var x) with
      | none => counted s hi (first :: b)
      | some x =>
        let last := ((i.splitOn ".").getLast?).getD ""
        -- the counter says by its name that it goes no further than there are some
        let round (own : String) (rename : String → String) (inner : Texts) : SStmt :=
          let i' := s!".each.{own}.{last}"
          let known (s : SStmt) : SStmt := s.subst [(i, .var i')]
          .loop i' 0 0 (hi.renamed rename) (known (first.renamed rename) :: (inner.aliased depth b).2.map known) l
        if t.isAlias x then next (round (headOf x) id t) else
        if t.changes && !t.unchanged (headOf x) (first :: b) then
          -- what it goes through is what was there when it began
          let own := x.replace "." "$" ++ "$now" ++ toString t.holders.length
          let rename (y : String) : String := if y == x || y.startsWith (x ++ ".") then own ++ (y.drop x.length).toString else y
          next (block [.growing t.holding own (.int 8) l, t.filling own (.var x) l,
            .loop s!".each.{own}.{last}" 0 0 (hi.renamed rename) ((first.renamed rename :: (t.aliased depth b).2).map (·.subst [(i, .var s!".each.{own}.{last}")])) l] l) else
        -- as in Objective-C, `for (… in p.xs)` asks for `p.xs` once
        let (t', named, rename) := t.naming x l
        let (t'', ss) := t'.aliased depth ss
        (t'', block [named, round (headOf (rename x)) rename t'] l :: ss)
    | .loop _ _ _ hi b _ => counted s hi b
    | .while c b u _ => counted s c (b ++ u)
    | .pool b l => next (.pool (sub b) l)
    | s => next s

/-- One function, and whether it needs a `.chars`. -/
def Texts.function (t : Texts) (m : Method) (s : Sig) (body : List SStmt) : E (List SStmt × Bool) := do
  let t := { t with own := m, line := s.line }
  let params := t.params m s
  -- what was passed by its value stays what it was, also if the one it came from is changed in here
  let body := if !t.changes || !(t.changing.contains (m.1, m.2.2) && m.2.1 || params.any fun (_, h) => h.kind != .value && h.param == some true && t.has h.type) then body else
    let mine := if Texts.oneText m.1 then [] else params.filter fun (x, h) => h.kind == .value && x != "self" && t.has h.type
    let mark := "$own_" ++ t.holding
    let name (x : String) : String := match mine.find? fun (y, _) => headOf x == y with | some (y, _) => y ++ mark ++ (x.drop y.length).toString | none => x
    mine.map (fun (x, h) => SStmt.record h.type (x ++ mark) [.call ownName "" [.var x]] false s.line) ++ body.map (·.renamed name)
  let body := if t.elem.isNone then body else (({ t with holders := params ++ body.flatMap (t.declared 0) } : Texts).aliased 64 body).2
  let t := { t with holders := params ++ body.flatMap (t.declared 0) }
  let t := { t with homes := params.map fun (x, h) => (x, t.homeOf m x h) }
  let t := { t with homes := t.settleHomes body }
  let (body, used) ← (t.stmts body).run []
  let needs := used.contains t.callerText
  -- `main` has no caller to get one from: it makes its own, after the buffers, which come first
  if needs && m.2.2 == "main" then
    let (first, rest) := body.span (· matches .buffer .. | .records ..)
    return (first ++ .growing t.holding t.callerText (.int 64) s.line :: rest, false)
  return (body, needs)

def Texts.sig (t : Texts) (m : Method) (s : Sig) : E Sig := do
  let extra := t.extra m s
  if extra.isEmpty then return s
  if s.contracts.effect.isSome then err s.line "an @effect on a function with strings in structs" (unsupported := true)
  return { s with params := s.params ++ extra.map fun x =>
    ⟨x, if x == t.callerText then .record s!"growing {t.holding}" true false else .record s!"reading {t.holding}" true true, false⟩ }

/-- The methods that write to `self`: those that do so themselves, then those that call these. -/
def changingIn (impls : List (String × List (Sig × List SStmt) × Nat)) : List (String × String) := Id.run do
  let methods := impls.flatMap fun ((n, defs, _) : String × List (Sig × List SStmt) × Nat) =>
    defs.filterMap fun ((d, b) : Sig × List SStmt) => if d.method then some (n, d.selector, b) else none
  let mut changing : List (String × String) := []
  for _ in methods do
    changing := methods.filterMap fun (n, s, b) =>
      if b.any (·.changesSelf fun s' => changing.contains (n, s')) then some (n, s) else none
  return changing

def Module.changing (m : Module) : List (String × String) :=
  changingIn (m.impls.map fun ((n, defs, l) : String × List (Sig × List SStmt) × Nat) =>
    (n, defs.map fun ((d, b) : Sig × List SStmt) => (d, if d.method && !onStrings n then b.map SStmt.selves else b), l))

/-- What a dictionary has to know of a struct. -/
def Module.shape (m : Module) (changing : List (String × String)) (type : String) : Option Shape :=
  if (m.structs.lookup type).isNone then none else
  let t : Texts := { structs := m.structs, parts := m.parts, texts := m.texts, sigs := [], changing, grows := [] }
  let field (type : String) (f : String) : Field := match t.walk type (f.splitOn ".") with
    | .struct s => .struct s
    | .text => .text
    | .length | .item _ => .none
    | .other => match ((m.structs.lookup type).getD []).lookup f with | some t => .number t | none => .none
  let rec zero : Nat → String → SExpr
    | 0, _ => .int 0
    | n + 1, type => .call type "#make" ((t.written type).map fun f => match field type f with
      | .struct s => zero n s
      | .text => .string []
      | .number t => noneOf t
      | .none => .int 0)
  let lists : Texts := { t with texts := m.lists.map fun (n, f, _) => (n, f) }
  some { type, zero := zero (m.structs.length + 1) type, field := field type, isList := fun f => lists.walk type (f.splitOn ".") matches .text, changing := fun n s => changing.contains (n, s) }

/-- The module without strings in structs, or without the arrays of `elem` in them. -/
def Module.texted (m : Module) (elem : Option String := none) : E Module := do
  let fields := match elem with | none => m.texts | some e => (m.lists.filter (·.2.2 == e)).map fun (n, f, _) => (n, f)
  let changes := elem.any (·.startsWith "+")
  let elem := elem.map fun e => (e.dropPrefix "+").toString
  if fields.isEmpty then return m
  let changing := m.changing
  let growing (s : Sig) : Bool := s.params.any fun p => match p.ty with | .record t _ _ => t.startsWith "growing " | _ => false
  -- those that make a text longer are only known in the end
  let box (grows : List Method) (n : String) (s : Sig) : Sig :=
    -- only once: what the arrays do to a method is seen when the strings are at hand
    if elem.isNone && s.givesString && (growing s || grows.contains (n, s.method, s.selector)) then { s with givesString := false, gives := none, givesStruct := some boxName } else s
  let sigs (grows : List Method) := m.ifaces.flatMap fun ((n, sigs, _) : String × List Sig × Nat) => sigs.map fun s => ((n, s.method, s.selector), box grows n s)
  let t : Texts := { structs := m.structs, parts := m.parts, texts := fields, elem, changes, sigs := sigs [], changing, grows := [] }
  let mut grows : List Method := []
  for _ in List.range ((sigs []).length + 1) do
    let mut more := grows
    for (n, defs, _) in m.impls do
      for (d, b) in defs do
        let own : Method := (n, d.method, d.selector)
        if (← { t with grows, sigs := sigs grows }.function own d b).2 && !more.contains own then more := own :: more
    if more.length == grows.length then break
    grows := more
  let t := { t with grows, sigs := sigs grows }
  let impls ← m.impls.mapM fun ((n, defs, l) : String × List (Sig × List SStmt) × Nat) => do
    return (n, ← defs.mapM fun ((d, b) : Sig × List SStmt) => do
      let own : Method := (n, d.method, d.selector)
      return (← t.sig own (box grows n d), (← t.function own d b).1), l)
  let ifaces ← m.ifaces.mapM fun ((n, sigs, l) : String × List Sig × Nat) => return (n, ← sigs.mapM fun s => t.sig (n, s.method, s.selector) (box grows n s), l)
  return { m with impls, ifaces }

/-- The module without arrays in structs. A field `WYVArray<int> *xs` is a number as that of a string is, and what lies in the text is `int`. -/
def Module.listed (m : Module) : E Module := do
  let types := (m.lists.map (·.2.2)).eraseDups
  let name (t : String) : String := listName (t.dropPrefix "+").toString (t.startsWith "+")
  let m := { m with structs := m.structs ++ types.map fun t => (name t, [(boxField, .u64)])
                    lists := m.lists ++ types.map fun t => (name t, boxField, t)
                    ifaces := m.ifaces ++ types.map fun t => (name t, [], 1) }
  types.foldlM (fun m t => m.texted (some t)) m

/-- With `[p.xs addObject:e]` and the like as something that gives `p.xs` a value, and `WYVMutableArray<int> *xs = p.xs;` as `p.xs` by
    another name, before anyone asks which methods change `self`. -/
partial def SStmt.mutated (fields : List String) : List SStmt → E (List SStmt)
  | [] => return []
  | s :: ss => do
    let go := SStmt.mutated fields
    let isField (x : String) : Bool := x.contains '.' && fields.contains (((x.splitOn ".").getLast?).getD "")
    let next (s : SStmt) : E (List SStmt) := return s :: (← go ss)
    match s with
    | .pointer type x e l =>
      if !type.startsWith "mutable " then next s else
      match e with
      | .var y =>
        if !isField y then next s else
        let p := headOf y
        if ss.any (·.replaces' p y) then err l s!"`{x}` is `{y}` by another name, and that is given another array further down: write `{y}`, or take a copy, `[{y} mutableCopy]`"
        let rename (z : String) : String := if z == x || z.startsWith (x ++ ".") then y ++ (z.drop x.length).toString else z
        go (ss.map (·.renamed rename))
      | .index y _ => if isField y then err l s!"another name for an array in an element of `{headOf y}`: write it out, or take a copy with `mutableCopy`" (unsupported := true) else next s
      | _ => next s
    | .expr (.call x f as) l => next (if isField x && mutators.contains f then .setVar x false (.call changeName f as) l else s)
    | .expr (.send (.index a i) f as) l => next (if isField a && mutators.contains f then .assign a i false (.call changeName f as) l else s)
    | .ite c a b l => next (.ite c (← go a) (← go b) l)
    | .while c b u l => next (.while c (← go b) (← go u) l)
    | .pool b l => next (.pool (← go b) l)
    | .loop i lo k hi b l => next (.loop i lo k hi (← go b) l)
    | s => next s

def Module.mutated (m : Module) : E Module := do
  let fields := (m.lists.filter (·.2.2.startsWith "+")).map (·.2.1)
  if fields.isEmpty then return m
  return { m with impls := ← m.impls.mapM fun ((n, defs, l) : String × List (Sig × List SStmt) × Nat) => do
    return (n, ← defs.mapM fun ((d, b) : Sig × List SStmt) => do return (d, ← SStmt.mutated fields b), l) }

/-- The same for arrays that change. The number of one is where its place begins, by fours, in 31 bits; how much room it has, `2 << k`, as
    `k` in 5, where 0 is none; and how much is in it, up to 2^27, in 28. One without room left gets a place with twice as much at the end of the text. -/
def roomsSource (types : List String) : String :=
  let add (t : String) := s!"+ (WYVUInteger)add{t}:({t})one to:(WYVUInteger)v into:(WYVMutableArray<{t}> *)text"
  let more (t : String) := s!"+ (WYVUInteger)more{t}:({t})one to:(WYVUInteger)v into:(WYVMutableArray<{t}> *)text"
  let all (t : String) := s!"+ (WYVUInteger)all{t}:(WYVArray<{t}> *)xs to:(WYVUInteger)v into:(WYVMutableArray<{t}> *)text"
  let put (t : String) := s!"+ (WYVUInteger)put{t}:(WYVArray<{t}> *)xs into:(WYVMutableArray<{t}> *)text"
  "\n@interface WYVRooms\n+ (WYVUInteger)less:(WYVUInteger)v;\n" ++ String.join (types.map fun t => add t ++ ";\n" ++ more t ++ ";\n" ++ all t ++ ";\n" ++ put t ++ ";\n") ++ "@end
@implementation WYVRooms
+ (WYVUInteger)less:(WYVUInteger)v
{
    // stops a program that takes something out of an empty one
    WYVUInteger left = (v & 268435455) - 1;
    return ((v >> 28) << 28) | left;
}
" ++ String.join (types.map fun t => add t ++ "
{
    WYVUInteger n = v & 268435455;
    WYVUInteger k = (v >> 28) & 31;
    // with no room at all this is 2, and the place that begins at 0 may be another's
    if (k > 0 && n < ((WYVUInteger)2 << k)) { text[((v >> 33) << 2) + n] = one; return v + 1; }
    return [WYVRooms more" ++ t ++ ":one to:v into:text];
}
" ++ more t ++ "
{
    WYVUInteger n = v & 268435455;
    WYVUInteger k = (v >> 28) & 31;
    WYVUInteger start = (v >> 33) << 2;
    WYVUInteger wanted = (WYVUInteger)2 << (k + 1);
    // these stop a program with an array, or a text, that is too long
    WYVUInteger a = 134217728 - wanted;
    WYVUInteger b = 8589934588 - text.count;
    // the last one can stay where it is
    if (k == 0 || start + n != text.count) {
        WYVUInteger to = text.count;
        for (WYVUInteger i = 0; i < n; i++) { " ++ t ++ " moved = text[start + i]; [text addObject:moved]; }
        start = to;
    }
    for (WYVUInteger i = n; i < wanted; i++) { [text addObject:one]; }
    return ((start >> 2) << 33) | ((k + 1) << 28) | (n + 1);
}
" ++ all t ++ "
{
    WYVUInteger now = v;
    for (" ++ t ++ " one in xs) { now = [WYVRooms add" ++ t ++ ":one to:now into:text]; }
    return now;
}
" ++ put t ++ "
{
    WYVUInteger n = xs.count;
    if (n == 0) { return 0; }
    WYVUInteger a = 134217728 - n;
    WYVUInteger k = 1;
    while (((WYVUInteger)2 << k) < n) { k += 1; }
    WYVUInteger to = text.count;
    WYVUInteger b = 8589934588 - to;
    " ++ t ++ " last = xs[n - 1];
    for (" ++ t ++ " one in xs) { [text addObject:one]; }
    WYVUInteger wanted = (WYVUInteger)2 << k;
    for (WYVUInteger i = n; i < wanted; i++) { [text addObject:last]; }
    return ((to >> 2) << 33) | (k << 28) | n;
}
") ++ "@end\n"

/-- What puts an array into such a text. As for a string, the program stops if there is too much. -/
def listsSource (all : List String) : String :=
  let rooms := (all.filter (·.startsWith "+")).map fun t => (t.dropPrefix "+").toString
  let types := all.filter (!·.startsWith "+")
  (if rooms.isEmpty then "" else roomsSource rooms) ++
  if types.isEmpty then "" else
  let sig (t : String) := s!"+ (WYVUInteger)put{t}:(WYVArray<{t}> *)xs into:(WYVMutableArray<{t}> *)text"
  "\n@interface WYVLists\n" ++ String.join (types.map (sig · ++ ";\n")) ++ "@end\n@implementation WYVLists\n" ++ String.join (types.map fun t => sig t ++ "
{
    WYVUInteger n = xs.count;
    if (n == 0) { return 0; }
    WYVUInteger at = text.count;
    WYVUInteger a = 268435455 - n;
    WYVUInteger b = 68719476735 - at;
    " ++ (if (typeNames.lookup t).isSome && t != "BOOL" then "[text addObjectsFromArray:xs];" else s!"for ({t} one in xs) \{ [text addObject:one]; }") ++ "
    return (at << 28) | n;
}
") ++ "@end\n"

end Wyve
