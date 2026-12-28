import Wyve.Blocks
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

def callerText : String := ".chars"
def levelText (n : Nat) : String := if n == 0 then callerText else s!".chars{n}"
def paramText (x : String) : String := s!".chars.{x}"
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
inductive Got | struct (type : String) | text | length | other
  deriving Inhabited

partial def Texts.walk (t : Texts) (type : String) : List String → Got
  | [] => .struct type
  | f :: fs =>
    if t.texts.contains (type, f) then match fs with | [] => .text | ["length"] | ["#"] => .length | _ => .other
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
  if Texts.oneText m.1 then paramText "all" else if t.grows.contains m && h.param == some true then callerText else paramText x

/-- The texts a method takes in addition. -/
def Texts.extra (t : Texts) (m : Method) (s : Sig) : List String :=
  (((t.params m s).filter fun (_, h) => t.has h.type).map fun (x, h) => t.homeOf m x h).eraseDups.filter (· != callerText) ++
    if t.grows.contains m then [callerText] else []

/-! ## Which text a variable is with -/

/-- Something that gets into a holder: what another one has, or a new string, and how deep in pools. -/
inductive Flow | from_ (to x : String) | fresh (to : String) (level : Nat)

mutual
/-- Where the strings of a struct come from; `none`: they are new. -/
partial def Texts.origins (t : Texts) (e : SExpr) : List (Option String) := match e with
  | .var x | .index x _ => match t.at? x with
    | some (h, _, .struct _) | some (h, _, .text) => [some h]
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
      | [o] => if fresh.isEmpty || (o == callerText && fresh.all (· == 0)) then o else levelText h.level
      | [] => if fresh.all (· == least) then levelText least else levelText h.level
      | _ => levelText h.level
    some (x, home)

/-! ## Rewriting -/

def useText (h : String) : X Unit := modify fun u => if u.contains h then u else h :: u

/-- The text `h`, to put a string into. -/
def Texts.longer (t : Texts) (h : String) : X SExpr := do
  if h == levelText t.level then
    if h == callerText && Texts.oneText t.own.1 then refuseX t.line "a sort that makes strings (a bug in wyvec)"
    useText h; return .var h
  -- a parameter that turns out to get new strings: the function takes a `.chars`, and is looked at again
  if t.level == 0 && !t.grows.contains t.own then useText callerText; return .var callerText
  refuseX t.line "a new string for a struct or a dictionary from outside this @autoreleasepool" (unsupported := true)
    (notes := ["its characters would have to outlive this pool: do it outside, or keep the strings in arrays of their own until then"])

def Texts.home (t : Texts) (x : String) : String := (t.homes.lookup x).getD (levelText t.level)

def stringIn (h : String) (v : SExpr) : X SExpr := do
  useText h
  return .call "WYVTable" "text:of:count:" [v, .var h, .var (countName h)]
def lengthOfText (v : SExpr) : SExpr := .bit .and v (.int (2 ^ 28 - 1))

mutual
/-- An expression that is no struct. -/
partial def Texts.expr (t : Texts) (e : SExpr) : X SExpr := do
  let inBox := "." ++ boxField
  if t.boxed e then return ← t.expr (.send e inBox [])
  match e with
  | .var x => match t.at? x with
    | some (h, _, .text) => stringIn (t.home h) e
    | some (_, _, .length) => return lengthOfText (.var (noLength x))
    | _ => return e
  | .index a i =>
    let i ← t.expr i
    match t.at? a with
    | some (h, d, .text) =>
      if d.kind == .value then
        let home := t.home h
        useText home
        return .call "WYVTable" "byte:in:of:count:" [i, .var a, .var home, .var (countName home)]
      stringIn (t.home h) (.index a i)
    | some (_, _, .length) => return lengthOfText (.index (noLength a) i)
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
    if (t.target e).isSome || s == "#make" then return (← t.made e (levelText t.level)).1
    return .call i s (← as.mapM t.expr)
  | .send to s as =>
    if t.boxed to && !s.startsWith inBox then
      return ← t.expr (if s.startsWith "." then .send to (inBox ++ s) as else .send (.send to inBox []) s as)
    match to with
    | .index a _ => if let some (_, _, .text) := t.at? a then return ← t.message to s as
    | _ => pure ()
    if let some n := t.typeOf to then
      if s.startsWith "." then
        let (to, h) ← t.made to (levelText t.level)
        match t.walk n ((s.drop 1).toString.splitOn ".") with
        | .text => return ← stringIn h (.send to s [])
        | .length => return lengthOfText (.send to (noLength s) [])
        | _ => return .send to s []
      if (t.target e).isSome then return (← t.made e (levelText t.level)).1
      return .send (← t.made to (levelText t.level)).1 s (← as.mapM t.expr)
    return .send (← t.expr to) s (← as.mapM t.expr)
  | e => return e

/-- A message to a string in a struct. -/
partial def Texts.message (t : Texts) (to : SExpr) (s : String) (as : List SExpr) : X SExpr := do
  if s == "#character:" then if let (.index a i, [k]) := (to, as) then if let some (h, _, _) := t.at? a then
    let home := t.home h
    useText home
    return .call "WYVTable" "byte:in:of:count:" [← t.expr k, .index a (← t.expr i), .var home, .var (countName home)]
  if s == "length" && as.isEmpty then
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
      if h != want && t.has s then
        refuseX t.line s!"the `{s}` in this has its characters elsewhere: put it in a variable first, and give that its strings" (unsupported := true)
      return e'
    | _ => t.expr e

/-- The number for a string, in the text `want`. -/
partial def Texts.put (t : Texts) (e : SExpr) (want : String) : X SExpr := do
  let raw : Option (String × SExpr) := match e with
    | .var x => match t.at? x with | some (h, d, .text) => if d.kind == .value then some (t.home h, e) else none | _ => none
    | .index a _ => match t.at? a with | some (h, d, .text) => if d.kind == .value then none else some (t.home h, e) | _ => none
    | _ => none
  if let some (h, v) := raw then if h == want then
    return ← match v with | .index a i => return .index a (← t.expr i) | v => pure v
  if e matches .int _ | .neg _ | .float _ | .double _ | .bool _ | .cmp .. | .logic .. | .not _ | .bin .. | .cast .. then refuseX t.line "a string is needed here"
  if e matches .string [] then return .int 0
  if t.boxed e then
    let (e, h) ← t.made e want
    let v : SExpr := .send e ("." ++ boxField) []
    return ← if h == want then pure v else return .call "WYVTable" "put:into:" [← stringIn h v, ← t.longer want]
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
    if x == callerText then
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

/-- The strings of the variable `x` from the text `h`, in the text `want`. -/
def Texts.move (t : Texts) (x type h want : String) (line : Nat) : X (List SStmt) := do
  if h == want || !t.has type then return []
  (t.within type).mapM fun f => do
    let v := s!"{x}.{f}"
    return .setVar v false (.call "WYVTable" "put:into:" [← stringIn h (.var v), ← t.longer want]) line

/-- `use` with the struct `e`, whose strings are then in the text `want`. -/
def Texts.with (t : Texts) (type : String) (e : SExpr) (want : String) (line : Nat) (use : SExpr → SStmt) : X (List SStmt) := do
  let (e, h) ← t.made e want
  if h == want || !t.has type then return [use e]
  return [block (.record type ".m" [e] false line :: (← t.move ".m" type h want line) ++ [use (.var ".m")]) line]

mutual
partial def Texts.stmt (t : Texts) (s : SStmt) : X (List SStmt) := do
  let t := { t with line := s.line }
  match s with
  | .record type x es list l =>
    if (t.structs.lookup type).isNone then return [.record type x (← es.mapM t.expr) list l]
    let want := t.home x
    if list then return [.record type x (← t.fields type es want) true l]
    let [e] := es | return [s]
    let (e, h) ← t.made e want
    return .record type x [e] false l :: (← t.move x type h want l)
  | .setVar x add e l => match t.at? x with
    | some (h, _, .struct type) => if add then return [s] else t.with type e (t.home h) l (.setVar x false · l)
    | some (h, _, .text) =>
      if add then refuseX l "a string has no `+`; join them with `stringByAppendingString:`"
      return [.setVar x false (← t.put e (t.home h)) l]
    | some (_, _, .length) => refuseX l "the length of a string does not change"
    | _ => return [.setVar x add (← t.expr e) l]
  | .assign a i add e l =>
    let i ← t.expr i
    match t.at? a with
    | some (h, d, .struct type) => if add || d.kind == .value then return [s] else t.with type e (t.home h) l (.assign a i false · l)
    | some (h, d, .text) =>
      if d.kind == .value then refuseX l "a string does not change; write to an array of `WYVByte`"
      if add then refuseX l "a string has no `+`; join them with `stringByAppendingString:`"
      return [.assign a i false (← t.put e (t.home h)) l]
    | some (_, _, .length) => refuseX l "the length of a string does not change"
    | _ => return [.assign a i add (← t.expr e) l]
  | .expr (.call x "addObject:" [e]) l => match t.at? x with
    | some (h, _, .struct type) => t.with type e (t.home h) l fun e => .expr (.call x "addObject:" [e]) l
    | _ => return [.expr (.call x "addObject:" [← t.expr e]) l]
  | .expr (.call x "addObjectsFromArray:" [.var y]) l => match t.at? x, t.at? y with
    | some (h, _, .struct type), some (g, _, .struct _) =>
      if t.home h == t.home g || !t.has type then return [s]
      return [.loop ".j" 0 0 (.var (manyOf y)) (← t.with type (.index y (.var ".j")) (t.home h) l fun e => .expr (.call x "addObject:" [e]) l) l]
    | _, _ => return [.expr (.call x "addObjectsFromArray:" [← t.expr (.var y)]) l]
  | .ret (some e) l =>
    let boxes := t.boxes t.own
    let e : SExpr := if boxes && !t.boxed e then .call boxName "#make" [e] else e
    if !boxes && t.boxed e then return [.ret (some (← t.expr e)) l]
    match t.typeOf e with
    | some type => t.with type e callerText l fun e => .ret (some e) l
    | none => return [.ret (some (← t.expr e)) l]
  | .decl ty x e l => return [.decl ty x (← t.expr e) l]
  | .ite c a b l => return [.ite (← t.expr c) (← t.stmts a) (← t.stmts b) l]
  | .while c b u l => return [.while (← t.expr c) (← t.stmts b) (← t.stmts u) l]
  | .loop iv lo sub hi b l => return [.loop iv lo sub (← t.expr hi) (← t.stmts b) l]
  | .expr e l => return [.expr (← if t.boxed e then return (← t.made e (levelText t.level)).1 else t.expr e) l]
  | .log ps l => return [.log (← ps.mapM fun (p, e) => return (p, ← t.expr e)) l]
  | .buffer ty x n l => return [.buffer ty x (← t.expr n) l]
  | .records ty x n l => return [.records ty x (← t.expr n) l]
  | .growing ty x n l => return [.growing ty x (← t.expr n) l]
  | .pointer ty x e l => return [.pointer ty x (← t.expr e) l]
  | .pool b l =>
    let inner := { t with level := t.level + 1 }
    let b ← inner.stmts b
    let h := levelText inner.level
    if !(← get).contains h then return [.pool b l]
    modify (·.filter (· != h))
    return [.pool (.growing "WYVByte" h (.int 64) l :: b) l]
  | .ret none _ | .leave .. => return [s]
partial def Texts.stmts (t : Texts) (b : List SStmt) : X (List SStmt) := return (← b.mapM t.stmt).flatten
end

/-- One function, and whether it needs a `.chars`. -/
def Texts.function (t : Texts) (m : Method) (s : Sig) (body : List SStmt) : E (List SStmt × Bool) := do
  let t := { t with own := m, line := s.line }
  let params := t.params m s
  let t := { t with holders := params ++ body.flatMap (t.declared 0) }
  let t := { t with homes := params.map fun (x, h) => (x, t.homeOf m x h) }
  let t := { t with homes := t.settleHomes body }
  let (body, used) ← (t.stmts body).run []
  let needs := used.contains callerText
  -- `main` has no caller to get one from: it makes its own, after the buffers, which come first
  if needs && m.2.2 == "main" then
    let (first, rest) := body.span (· matches .buffer .. | .records ..)
    return (first ++ .growing "WYVByte" callerText (.int 64) s.line :: rest, false)
  return (body, needs)

def Texts.sig (t : Texts) (m : Method) (s : Sig) : E Sig := do
  let extra := t.extra m s
  if extra.isEmpty then return s
  if s.contracts.effect.isSome then err s.line "an @effect on a function with strings in structs" (unsupported := true)
  return { s with params := s.params ++ extra.map fun x =>
    ⟨x, if x == callerText then .record "growing WYVByte" true false else .record "reading WYVByte" true true, false⟩ }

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
    | .length => .none
    | .other => match ((m.structs.lookup type).getD []).lookup f with | some t => .number t | none => .none
  let rec zero : Nat → String → SExpr
    | 0, _ => .int 0
    | n + 1, type => .call type "#make" ((t.written type).map fun f => match field type f with
      | .struct s => zero n s
      | .text => .string []
      | .number t => noneOf t
      | .none => .int 0)
  some { type, zero := zero (m.structs.length + 1) type, field := field type, changing := fun n s => changing.contains (n, s) }

/-- The module without strings in structs. -/
def Module.texted (m : Module) : E Module := do
  if m.texts.isEmpty then return m
  let changing := m.changing
  let growing (s : Sig) : Bool := s.params.any fun p => match p.ty with | .record t _ _ => t.startsWith "growing " | _ => false
  -- those that make a text longer are only known in the end
  let box (grows : List Method) (n : String) (s : Sig) : Sig :=
    if s.givesString && (growing s || grows.contains (n, s.method, s.selector)) then { s with givesString := false, gives := none, givesStruct := some boxName } else s
  let sigs (grows : List Method) := m.ifaces.flatMap fun ((n, sigs, _) : String × List Sig × Nat) => sigs.map fun s => ((n, s.method, s.selector), box grows n s)
  let t : Texts := { structs := m.structs, parts := m.parts, texts := m.texts, sigs := sigs [], changing, grows := [] }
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

end Wyve
