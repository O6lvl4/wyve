import Wyve.Dictionary
import Wyve.Prelude
import Wyve.Constants
import Wyve.Sorting
/-
  Blocks. One can only be written where it is passed, and only be called or passed on by what it
  is passed to, so it is always known which one a call runs. Before anything else looks at a
  function, blocks are rewritten to functions:

    [Table each:xs do:^(int x) { if (x > low) { … } }];

  is, with `low` from around the block, which as in Objective-C is a copy,

    + (void)f$block1:(int)x low:(int)low { if (x > low) { … } }        what the block does
    + (void)each$…:(int *)xs … low$1:(int)low$1                        `each:do:`, for this block
      { … body(xs[i]); … }    →    { … [T f$block1:xs[i] low:low$1]; … }

  The call then needs no pointer to a function, and LLVM can put it all into one loop.
-/
namespace Wyve

/-- What a name stands for, as far as passing it on goes. -/
inductive Held
  | value (type : Ty)
  /-- an array: what it holds -/
  | array (type : String) (isConst : Bool)
  | growing (type : String)
  /-- the function that a block has become: its interface and selector, how many arguments the
      program passes, and what else it gets -/
  | block (iface selector : String) (arity : Nat) (more : List SExpr)

abbrev Scope := List (String × Held)

/-- `^int|Ball|Ball`, taken apart. -/
def blockType (t : Ty) : Option (String × List String) := match t with
  | .record n _ _ => if n.startsWith "^" then match (n.drop 1).toString.splitOn "|" with | r :: ts => some (r, ts) | [] => none else none
  | _ => none

def Sig.takesBlock (s : Sig) : Bool := s.params.any fun p => (blockType p.ty).isSome

/-- The type of a parameter called `type` in the source. -/
def namedType (type : String) : Ty := match typeNames.lookup type with
  | some t => .value t
  | none => .record type false false

def nameOf (t : GTy) : String := ((typeNames.find? (·.2 == t)).map (·.1)).getD "int"

/-- What a parameter is. -/
def heldBy (p : Param) : Option Held := match p.ty with
  | .record n pointer isConst =>
    if n.startsWith "growing " then some (.growing (n.drop 8).toString)
    else if n.startsWith "reading " then some (.array (n.drop 8).toString true)
    else if n.startsWith "dictionary " || !pointer then some (.value p.ty) else some (.array n isConst)
  | t => match t.elem with
    | some e => some (.array (nameOf e) t.isConst)
    | none => some (.value t)

def headOf (x : String) : String := (x.splitOn ".").headD x

mutual
/-- Every name in it that may be a variable. -/
partial def SExpr.uses : SExpr → List String
  | .var x => [headOf x]
  | .index a i => headOf a :: i.uses
  | .bin _ a b | .bit _ a b | .logic _ a b | .cmp _ a b | .rem a b => a.uses ++ b.uses
  | .neg a | .not a | .cast _ a => a.uses
  | .fma a b c | .cond a b c => a.uses ++ b.uses ++ c.uses
  | .call x _ as => (if x.startsWith "^" then (x.drop 1).toString else headOf x) :: as.flatMap (·.uses)
  | .send x _ as => x.uses ++ as.flatMap (·.uses)
  | .block _ body _ => body.filterMap fun t => match t.kind with | .ident x => some x | _ => none
  | _ => []
partial def SStmt.uses : SStmt → List String
  | .log ps _ => ps.flatMap (·.2.uses)
  | .assign a i _ e _ => headOf a :: (i.uses ++ e.uses)
  | .setVar x _ e _ => headOf x :: e.uses
  | .decl _ _ e _ | .expr e _ | .records _ _ e _ | .buffer _ _ e _ | .growing _ _ e _ | .pointer _ _ e _ => e.uses
  | .ite c a b _ => c.uses ++ a.flatMap (·.uses) ++ b.flatMap (·.uses)
  | .while c b s _ => c.uses ++ b.flatMap (·.uses) ++ s.flatMap (·.uses)
  | .ret e _ => (e.map (·.uses)).getD []
  | .record _ _ es _ _ => es.flatMap (·.uses)
  | .pool b _ => b.flatMap (·.uses)
  | .loop _ _ _ hi b _ => hi.uses ++ b.flatMap (·.uses)
  | .leave .. => []
end

/-- The names it declares. -/
partial def SStmt.declares : SStmt → List String
  | .decl _ x _ _ | .record _ x _ _ _ | .records _ x _ _ | .buffer _ x _ _ | .growing _ x _ _ | .pointer _ x _ _ => [x]
  | .ite _ a b _ => a.flatMap (·.declares) ++ b.flatMap (·.declares)
  | .while _ b s _ => b.flatMap (·.declares) ++ s.flatMap (·.declares)
  | .pool b _ => b.flatMap (·.declares)
  | .loop i _ _ _ b _ => i :: b.flatMap (·.declares)
  | _ => []

/-- The variables it gives another value to. -/
partial def SStmt.sets : SStmt → List String
  | .setVar x _ _ _ => [headOf x]
  | .ite _ a b _ => a.flatMap (·.sets) ++ b.flatMap (·.sets)
  | .while _ b s _ => b.flatMap (·.sets) ++ s.flatMap (·.sets)
  | .pool b _ | .loop _ _ _ _ b _ => b.flatMap (·.sets)
  | _ => []

/-- Does it change how much is in `x`, or may it, by passing `x` on? -/
partial def SExpr.grows (x : String) : SExpr → Bool
  | .call y s as => (y == x && ["addObject:", "addObjectsFromArray:", "removeLastObject", "removeAllObjects"].contains s) ||
      as.any fun a => (a matches .var _ && a.uses == [x]) || a.grows x
  | .send y _ as => y.grows x || as.any fun a => (a matches .var _ && a.uses == [x]) || a.grows x
  | .index _ a | .neg a | .not a | .cast _ a => a.grows x
  | .bin _ a b | .bit _ a b | .logic _ a b | .cmp _ a b | .rem a b => a.grows x || b.grows x
  | .fma a b c | .cond a b c => a.grows x || b.grows x || c.grows x
  | e@(.block ..) => e.uses.contains x
  | _ => false
partial def SStmt.growsIt (x : String) : SStmt → Bool
  | .log ps _ => ps.any (·.2.grows x)
  | .assign _ i _ e _ => i.grows x || e.grows x
  | .setVar _ _ e _ | .decl _ _ e _ | .expr e _ | .records _ _ e _ | .buffer _ _ e _ | .growing _ _ e _ | .pointer _ _ e _ => e.grows x
  | .ite c a b _ => c.grows x || a.any (·.growsIt x) || b.any (·.growsIt x)
  | .while c b s _ => c.grows x || b.any (·.growsIt x) || s.any (·.growsIt x)
  | .ret e _ => e.any (·.grows x)
  | .record _ _ es _ _ => es.any (·.grows x)
  | .pool b _ => b.any (·.growsIt x)
  | .loop _ _ _ hi b _ => hi.grows x || b.any (·.growsIt x)
  | .leave .. => false

/-- One thing from around a block: the parameters that bring it along under the name `x`, with the
    @bounds of those, and what is passed for them where it is called `x`. -/
structure Capture where
  name : String
  held : Held

def Capture.params (k : Capture) (x : String) : List Param := match k.held with
  | .value t => [⟨x, t, false⟩]
  | .array type isConst => [⟨x, match typeNames.lookup type with | some t => .pointer t isConst | none => .record type true isConst, false⟩, ⟨x ++ "$n", .usize, false⟩]
  | .growing type => [⟨x, .record ("growing " ++ type) true false, false⟩]
  | .block .. => []
def Capture.bounds (k : Capture) (x : String) : Lengths := match k.held with | .array .. => [(x, x ++ "$n")] | _ => []
def Capture.args (k : Capture) (x : String) : List SExpr := match k.held with
  | .array .. => [.var x, .var (manyOf x)]
  | .block .. => []
  | _ => [.var x]

/-- A definition that a block has led to, and the @implementation it goes to, by its place. -/
structure Made where
  place : Nat
  iface : String
  sig : Sig
  body : List SStmt

structure Rewriting where
  ifaces : List (String × List Sig × Nat)
  impls : List (String × List (Sig × List SStmt) × Nat)
  made : List Made := []
  /-- the versions there are: for which function and which blocks -/
  versions : List (String × String) := []
  /-- the types to sort by a block, and those that `[xs sort]` is for -/
  orders : List String := []
  sorts : List String := []
  structs : List (String × Fields)
  /-- how many blocks the function at hand has had -/
  count : Nat := 0

/-- About how many bytes one is. -/
def sizeOf_ (structs : List (String × Fields)) (type : String) : Nat :=
  let one (t : GTy) : Nat := match t with | .i32 | .f32 => 4 | .u8 | .bool => 1 | _ => 8
  match typeNames.lookup type with
  | some t => one t
  | none => (((structs.lookup type).getD []).map fun (_, t) => one t).sum

/-- What an expression comes to if `a` is less than, equal to or greater than `b`, as far as only that
    decides it. -/
partial def SExpr.given (a b : String) (o : Ordering) : SExpr → Option Int
  | .int n => some n
  | .bool b => some (if b then 1 else 0)
  | .neg e => (e.given a b o).map (- ·)
  | .not e => (e.given a b o).map (1 - ·)
  | .cond c x y => do if (← c.given a b o) != 0 then x.given a b o else y.given a b o
  | .logic both x y => do
    let l ← x.given a b o
    if both then (if l == 0 then some 0 else y.given a b o) else if l != 0 then some 1 else y.given a b o
  | .cmp k (.var x) (.var y) => do
    let o ← if x == a && y == b then some o else if x == b && y == a then some o.swap else none
    let holds : Bool := match k with | .lt => o == .lt | .le => o != .gt | .gt => o == .gt | .ge => o != .lt | .eq => o == .eq | .ne => o != .eq
    some (if holds then 1 else 0)
  | _ => none
/-- The same for statements; `some none` if they are passed through. -/
partial def givenBy (a b : String) (o : Ordering) : List SStmt → Option (Option Int)
  | [] => some none
  | .ret (some e) _ :: _ => (e.given a b o).map some
  | .ite c x y _ :: rest => do
    match ← givenBy a b o (if (← c.given a b o) != 0 then x else y) with
    | some v => some (some v)
    | none => givenBy a b o rest
  | _ => none

/-- Whether a block puts whole numbers in order, upwards or downwards. Those that it calls equal are
    then the same number, so any sort will do. -/
def plainOrder (ps : List (String × String)) (body : List Tok) : Option Bool := do
  let [(t, a), (_, b)] := ps | none
  guard (["int", "WYVInt64", "WYVUInt64", "WYVByte"].contains t && a != b)
  let .ok (stmts, _) := parseStmts.run body | none
  let on (o : Ordering) : Option Int := (givenBy a b o stmts).join
  let (l, e, g) := (← on .lt, ← on .eq, ← on .gt)
  if l < 0 && e == 0 && g > 0 then some true else if l > 0 && e == 0 && g < 0 then some false else none

/-- Tokens for an `int` that depends on `a` and on nothing else, without calls: `var` says what type
    the variables have. -/
partial def SExpr.asInt (var : String → Option GTy) (line : Nat) (e : SExpr) : Option (List Tok) :=
  let sym (s : String) : Tok := ⟨.sym s, line⟩
  let two (op : String) (a b : SExpr) : Option (List Tok) := do
    some ([sym "("] ++ (← a.asInt var line) ++ [sym op] ++ (← b.asInt var line) ++ [sym ")"])
  let name (x : String) : List Tok := ((x.splitOn ".").map fun n => [(⟨.ident n, line⟩ : Tok)]).intersperse [sym "."] |>.flatten
  match e with
  | .int n => if n < 2 ^ 31 then some [⟨.int n, line⟩] else none
  | .var x => if var x = some .i32 then some (name x) else none
  | .cast .i32 (.var x) => if var x = some .u8 then some ([sym "(", ⟨.ident "int", line⟩, sym ")"] ++ name x) else if var x = some .i32 then some (name x) else none
  | .cast .i32 a => a.asInt var line
  | .neg a => do some ([sym "(", sym "-"] ++ (← a.asInt var line) ++ [sym ")"])
  | .rem a b => two "%" a b
  | .bin op a b => two (match op with | .add => "+" | .sub => "-" | .mul => "*" | .div => "/") a b
  | .bit op a b => match op with
    | .and => two "&" a b | .or => two "|" a b | .xor => two "^" a b | .shl => two "<<" a b | .shr => two ">>" a b
    | _ => none
  | _ => none

/-- The variables and fields in what `asInt` takes. -/
partial def SExpr.names : SExpr → List String
  | .var x => [x]
  | .neg a | .cast _ a => a.names
  | .bin _ a b | .bit _ a b | .rem a b => a.names ++ b.names
  | _ => []

/-- The first two things that are compared. -/
partial def SExpr.compared : SExpr → Option (SExpr × SExpr)
  | .cmp _ x y => some (x, y)
  | .cond c a b => c.compared <|> a.compared <|> b.compared
  | .logic _ a b => a.compared <|> b.compared
  | .not a | .neg a => a.compared
  | _ => none

/-- With `a` and `b` for what they are the keys of. -/
partial def SExpr.keysNamed (a b : String) (ka kb : String) (e : SExpr) : SExpr :=
  let go := SExpr.keysNamed a b ka kb
  let one (x : SExpr) : SExpr := let r := reprStr x; if r == ka then .var a else if r == kb then .var b else .int 0
  match e with
  | .cmp k x y => .cmp k (one x) (one y)
  | .cond c x y => .cond (go c) (go x) (go y)
  | .logic both x y => .logic both (go x) (go y)
  | .not x => .not (go x)
  | .neg x => .neg (go x)
  | e => e
partial def SStmt.keysNamed (a b : String) (ka kb : String) : SStmt → SStmt
  | .ret (some e) l => .ret (some (e.keysNamed a b ka kb)) l
  | .ite c x y l => .ite (c.keysNamed a b ka kb) (x.map (·.keysNamed a b ka kb)) (y.map (·.keysNamed a b ka kb)) l
  | s => s

/-- What is compared, if a block compares only one `int` that it works out from each of the two in the same
    way. The key is a block for one of them, and what it says goes up in the order that is asked for. -/
partial def keyOrder (structs : List (String × Fields)) (ps : List (String × String)) (body : List Tok) (line : Nat) : Option SExpr := do
  let [(t, a), (_, b)] := ps | none
  guard (a != b)
  let .ok (stmts, _) := parseStmts.run body | none
  let var (p : String) (x : String) : Option GTy :=
    if x == p then typeNames.lookup t
    else if x.startsWith (p ++ ".") then ((structs.lookup t).getD []).lookup (x.drop (p.length + 1)).toString else none
  -- a variable for each of the two is only another name
  let rec named : Nat → List SStmt → List SStmt
    | n + 1, .decl .i32 x e _ :: rest =>
      if ((e.asInt (var a) line) <|> (e.asInt (var b) line)).isSome && !rest.any (·.sets.contains x) then named n (rest.map (·.subst [(x, e)])) else []
    | _, ss => ss
  let stmts := named 8 stmts
  let first (s : SStmt) : Option (SExpr × SExpr) := match s with | .ret (some e) _ => e.compared | .ite c _ _ _ => c.compared | _ => none
  let (x, y) ← stmts.findSome? first
  let mine (e : SExpr) := e.names.any fun v => v == a || v.startsWith (a ++ ".")
  let k := if mine x then x else y
  -- the same of `b`
  let there := k.subst (k.names.map fun v => (v, .var (b ++ (v.drop a.length).toString)))
  guard (mine k && k.names.all fun v => (var a v).isSome)
  let toks ← match k with
    | .var v => if var a v = some .u8 then (SExpr.cast .i32 k).asInt (var a) line else k.asInt (var a) line
    | _ => k.asInt (var a) line
  let stmts := stmts.map (·.keysNamed a b (reprStr k) (reprStr there))
  let on (o : Ordering) : Option Int := (givenBy a b o stmts).join
  let (l, e, g) := (← on .lt, ← on .eq, ← on .gt)
  let sym (s : String) : Tok := ⟨.sym s, line⟩
  let up ← if l < 0 && e == 0 && g > 0 then some true else if l > 0 && e == 0 && g < 0 then some false else none
  let toks := if up then toks else [sym "("] ++ toks ++ [sym ")", sym "^", sym "-", ⟨.int 1, line⟩]
  some (.block [(t, a)] ([⟨.ident "return", line⟩] ++ toks ++ [sym ";", sym "}"]) line)

/-- If a block compares one string of each of the two, `return [a.name compare:b.name];`, blocks for eight bytes
    of it from a place on, for how much two have in common at the start, and for its length. -/
def textOrder (structs : List (String × Fields)) (ps : List (String × String)) (body : List Tok) (line : Nat) : Option (List SExpr) := do
  let [(t, a), (_, b)] := ps | none
  let .ok ([.ret (some (.call x "compare:" [.var y])) _], _) := parseStmts.run body | none
  guard (a != b && x.startsWith (a ++ "."))
  let f := (x.drop (a.length + 1)).toString
  guard (y == s!"{b}.{f}" && (((structs.lookup t).getD []).lookup f).isSome)
  let sym (s : String) : Tok := ⟨.sym s, line⟩
  let name (s : String) : Tok := ⟨.ident s, line⟩
  let path := (x.splitOn ".").flatMap fun p => [sym ".", name p]
  let ask (ps : List (String × String)) (what : List Tok) : SExpr :=
    .block ps ([name "return", sym "["] ++ path.drop 1 ++ what ++ [sym "]", sym ";", sym "}"]) line
  let other := ((s!"{b}.{f}".splitOn ".").flatMap fun p => [sym ".", name p]).drop 1
  some [ask [(t, a), ("WYVUInt64", a ++ "$from")] [name "firstEightFrom", sym ":", name (a ++ "$from")],
    ask [(t, a), (t, b)] ([name "commonStart", sym ":"] ++ other), ask [(t, a)] [name "length"]]

abbrev B := StateT Rewriting (Except (List Diag))

def refuse {α} (line : Nat) (msg : String) (unsupported := false) : B α := throw [{ msg, line, unsupported }]

mutual
/-- The function that a block becomes, in the interface and the @implementation around it. -/
partial def blockAs (place : Nat) (iface first : String) (env : Scope) (ret : String) (types : List String)
    (ps : List (String × String)) (toks : List Tok) (line : Nat) : B (Held × List Capture) := do
  let s ← get
  let n := s.count + 1
  set { s with count := n }
  unless ps.map (·.1) == types do
    let shown (ts : List String) := s!"^({", ".intercalate ts})"
    refuse line s!"this block is a `{shown (ps.map (·.1))}`, and is passed where a `{shown types}` is expected"
  let body ← match parseStmts.run toks with
    | .ok (b, _) => pure b
    | .error d => throw [d]
  let own := ps.map (·.2) ++ body.flatMap (·.declares)
  let used := body.flatMap (·.uses)
  if used.contains "self" then refuse line "`self` in a block: put what it needs of it in a variable first" (unsupported := true)
  let around := env.filter fun (x, _) => used.contains x && !own.contains x
  if let some x := (body.flatMap (·.sets)).find? fun x => around.any (·.1 == x) then
    refuse line s!"a block gets a copy of `{x}`, so it cannot change it; what it finds can go in an array that grows"
  let captures ← around.filterMapM fun (x, h) => match h with
    | .block .. => pure none
    | .growing type => pure (some ⟨x, if body.any (·.growsIt x) then h else .array type false⟩)
    | h => pure (some (⟨x, h⟩ : Capture))
  -- a block that is called in this one brings along what it needs
  let more := around.flatMap fun (_, h) => match h with
    | .block _ _ _ more => more.filterMap fun e => match e with | .var x => env.find? (·.1 == x) | _ => none
    | _ => []
  let captures := captures ++ (more.filter fun (x, _) => !captures.any (·.name == x)).map fun (x, h) => ⟨x, h⟩
  let first := s!"{first}$block{n}"
  let ret' ← if ret == "void" then pure none else match typeNames.lookup ret with
    | some t => pure (some t)
    | none => refuse line s!"a block that returns a `{ret}`" (unsupported := true)
  let sig : Sig := { selector := first, first, ret := ret', line
                     params := ps.map (fun (t, x) => ⟨x, namedType t, false⟩) ++ captures.flatMap fun k => k.params k.name
                     contracts := { bounds := captures.flatMap fun k => k.bounds k.name } }
  let inside : Scope := ps.map (fun (t, x) => (x, .value (namedType t))) ++ captures.map (fun k => (k.name, k.held)) ++ env.filter (·.2 matches .block ..)
  let body ← stmtsB place iface first inside body
  -- an array that comes along has the length it is passed with, whatever it is where it is from
  let lengths := captures.flatMap fun k => match k.held with
    | .array .. => [(countName k.name, SExpr.var (manyOf k.name)), (lengthName k.name, .var (manyOf k.name))]
    | _ => []
  modify fun s => { s with made := s.made ++ [⟨place, iface, sig, body.map (·.subst lengths)⟩] }
  return (.block iface first ps.length [], captures)

/-- The call `[x s as]` with a block among its arguments, to a version of what it calls for just
    that block. -/
partial def versionFor (place : Nat) (iface first : String) (env : Scope) (line : Nat) (x s : String) (as : List SExpr) : B SExpr := do
  let st ← get
  let some callee := (st.ifaces.lookup x).bind fun (sigs, _) => (sigs.find? fun d => d.selector == s && d.takesBlock)
    | refuse line s!"`{s}` of `{x}` takes no block"
  if callee.method then refuse line "a `-` method that takes a block" (unsupported := true)
  unless callee.params.length == as.length do refuse line s!"`{s}` takes {callee.params.length} arguments"
  -- the arguments that stay, the blocks, and what those bring along
  let mut args : List SExpr := []
  let mut kept : List Param := []
  let mut blocks : List (String × Held × List (Capture × String)) := []
  let mut brought : List SExpr := []
  for (p, a) in callee.params.zip as do
    match blockType p.ty with
    | none =>
      if a matches .block .. then refuse line s!"`{p.name}` of `{s}` is no block"
      args := args ++ [← exprB place iface first env line a]
      kept := kept ++ [p]
    | some (ret, types) =>
      let k := blocks.length + 1
      match a with
      | .block ps toks l =>
        let (h, captures) ← blockAs place iface first env ret types ps toks l
        blocks := blocks ++ [(p.name, h, captures.map fun c => (c, s!"{c.name}${k}"))]
        brought := brought ++ captures.flatMap fun c => c.args c.name
      | .var f =>
        let some (.block fi fs n more) := env.lookup f | refuse line s!"`{p.name}` of `{s}` needs a block, `^(…) \{ … }`"
        -- passed on: what it brings has names here already
        let captures := more.filterMap fun e => match e with | .var y => (env.lookup y).map fun h => (⟨y, h⟩ : Capture) | _ => none
        blocks := blocks ++ [(p.name, .block fi fs n [], captures.map fun c => (c, s!"{(c.name.splitOn "$").headD c.name}${k}"))]
        brought := brought ++ captures.flatMap fun c => c.args c.name
      | _ => refuse line s!"`{p.name}` of `{s}` needs a block, `^(…) \{ … }`"
  let which := "_".intercalate (blocks.map fun (_, h, _) => match h with | .block i f _ _ => s!"{i}_{f}" | _ => "")
  let newFirst := s!"{callee.stem}${which}"
  let call : SExpr := .call x newFirst (args ++ brought)
  if (← get).versions.contains (x, newFirst) then return call
  modify fun s => { s with versions := (x, newFirst) :: s.versions }
  let some (((_, defs, _), at_)) := st.impls.zipIdx.find? fun ((n, defs, _), _) => n == x && defs.any (·.1.isSame callee)
    | refuse callee.line s!"`{s}` is declared in @interface {x} but never implemented"
  let some (_, body) := defs.find? (·.1.isSame callee) | refuse line "no such definition"
  let all := blocks.flatMap (·.2.2)
  let sig : Sig := { callee with
    selector := newFirst, first := newFirst
    params := kept ++ all.flatMap fun (c, x) => c.params x
    contracts := { callee.contracts with bounds := callee.contracts.bounds ++ all.flatMap fun (c, x) => c.bounds x } }
  let inside : Scope := blocks.map (fun (f, h, cs) => match h with
      | .block i s n _ => (f, .block i s n (cs.flatMap fun (c, x) => c.args x))
      | h => (f, h)) ++ kept.filterMap (fun p => (heldBy p).map (p.name, ·)) ++ all.map fun (c, x) => (x, c.held)
  let saved := (← get).count
  modify fun s => { s with count := 0 }
  let body ← stmtsB at_ x newFirst inside body
  modify fun s => { s with count := saved, made := s.made ++ [⟨at_, x, sig, body⟩] }
  return call

partial def exprB (place : Nat) (iface first : String) (env : Scope) (line : Nat) (e : SExpr) : B SExpr := do
  let go := exprB place iface first env line
  match e with
  | .index a i => return .index a (← go i)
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
  | .block .. => refuse line "a block can only be written where it is passed: it cannot be kept or returned"
  | .send x s as =>
    if as.any (· matches .block ..) then refuse line "a `-` method that takes a block" (unsupported := true)
    return .send (← go x) s (← as.mapM go)
  | .call x s as =>
    if x.startsWith "^" then
      let f := (x.drop 1).toString
      if (env.lookup f).isNone && f == "exp" then
        let [a] := as | refuse line s!"`exp` takes one number, not {as.length}"
        return .send (← go a) "^exp" []
      if (env.lookup f).isNone && ["max", "min", "abs", "log", "sqrt", "sin", "cos", "tanh", "pow", "floor", "ceil"].contains f then
        refuse line s!"calling `{f}` is not implemented in the Lean core yet" (unsupported := true)
      let some (.block i sel n more) := env.lookup f | refuse line s!"`{f}` is not a block, and there are no functions but in an @interface: `[Name {f}:…]`"
      unless as.length == n do refuse line s!"the block `{f}` takes {n} arguments, not {as.length}"
      return .call i sel ((← as.mapM go) ++ more)
    if s == "sortUsingComparator:" then if let [b] := as then
      let type ← match env.lookup x with
        | some (.array t c) => if c then refuse line s!"`{x}` is `const`, so it cannot be sorted" else pure t
        | some (.growing t) => pure t
        | _ => refuse line s!"`{x}` is not an array"
      if let .block ps body _ := b then if ps.map (·.1) == [type, type] then if let some up := plainOrder ps body then
        modify fun st => { st with sorts := (type :: st.sorts).eraseDups }
        return .call "WYVSort" s!"{type}{if up then "" else "Down"}:count:" [.var x, .var (manyOf x)]
      if type == "WYVString" then refuse line "sorting strings by a block; `[names sort]` puts them in order by bytes" (unsupported := true)
      let add (name text : String) : B Unit := do
        if (← get).orders.contains name then return
        let m ← match parse text with
          | .ok m => pure m
          | .error d => throw [{ d with msg := s!"in the prelude: {d.msg}" }]
        modify fun st => { st with orders := name :: st.orders
                                   ifaces := match st.ifaces.lookup "WYVOrder" with
                                     | none => st.ifaces ++ m.ifaces
                                     | some _ => st.ifaces.map fun ((n, sigs, l) : String × List Sig × Nat) => (n, if n == "WYVOrder" then sigs ++ m.ifaces.flatMap (·.2.1) else sigs, l)
                                   impls := st.impls ++ m.impls }
      add type (Sorting.orderFor type (sizeOf_ (← get).structs type))
      -- by a number that each has: that is worked out once
      if let .block ps body bline := b then if ps.map (·.1) == [type, type] then if let some key := keyOrder (← get).structs ps body bline then
        add (type ++ " by number") (Sorting.keyed type (sizeOf_ (← get).structs type))
        modify fun st => { st with sorts := ("WYVUInt64" :: st.sorts).eraseDups }
        return ← versionFor place iface first env line "WYVOrder" s!"{type}Keyed:count:by:key:" [.var x, .var (manyOf x), b, key]
      if let .block ps body bline := b then if ps.map (·.1) == [type, type] then if let some asked := textOrder (← get).structs ps body bline then
        add "WYVStart" (Sorting.orderFor "WYVStart" 16)
        add (type ++ " by text") (Sorting.byText type)
        return ← versionFor place iface first env line "WYVOrder" s!"{type}ByText:count:by:start:common:size:" ([.var x, .var (manyOf x), b] ++ asked)
      return ← versionFor place iface first env line "WYVOrder" s!"{type}:count:by:" [.var x, .var (manyOf x), b]
    if s == "sort" && as.isEmpty then
      let of_ := match env.lookup x with | some (.array t _) | some (.growing t) => some t | _ => none
      if let some t := of_ then if (typeNames.lookup t).isSome then modify fun st => { st with sorts := (t :: st.sorts).eraseDups }
    let takes := ((← get).ifaces.lookup x).any fun (sigs, _) => sigs.any fun d => d.selector == s && d.takesBlock
    if takes || as.any (· matches .block ..) then versionFor place iface first env line x s as
    else return .call x s (← as.mapM go)
  | e => return e

partial def stmtsB (place : Nat) (iface first : String) (env : Scope) : List SStmt → B (List SStmt)
  | [] => return []
  | s :: rest => do
    let go (l : Nat) := exprB place iface first env l
    let sub (more : Scope) := stmtsB place iface first (more ++ env)
    let s' ← match s with
      | .log ps l => return .log (← ps.mapM fun (p, e) => return (p, ← go l e)) l :: (← sub [] rest)
      | .assign a i add e l => pure (SStmt.assign a (← go l i) add (← go l e) l)
      | .setVar x add e l => pure (.setVar x add (← go l e) l)
      | .decl t x e l => pure (.decl t x (← go l e) l)
      | .ite c a b l => pure (.ite (← go l c) (← sub [] a) (← sub [] b) l)
      | .while c b u l => pure (.while (← go l c) (← sub [] b) (← sub [] u) l)
      | .ret e l => pure (.ret (← e.mapM (go l)) l)
      | .expr e l => pure (.expr (← go l e) l)
      | .leave s l => pure (.leave s l)
      | .record t x es k l => pure (.record t x (← es.mapM (go l)) k l)
      | .records t x n l => pure (.records t x (← go l n) l)
      | .pointer t x e l => pure (.pointer t x (← go l e) l)
      | .growing t x e l => pure (.growing t x (← go l e) l)
      | .pool b l => pure (.pool (← sub [] b) l)
      | .buffer t x n l => pure (.buffer t x (← go l n) l)
      | .loop i lo k hi b l => pure (.loop i lo k (← go l hi) (← sub [(i, .value .usize)] b) l)
    let here : Scope := match s with
      | .decl t x _ _ => [(x, .value (.value t))]
      | .record t x _ _ _ => if t == "#same" then [] else [(x, .value (.record t false false))]
      | .records t x _ _ => [(x, .array t false)]
      | .buffer t x _ _ => [(x, .array (nameOf t) false)]
      | .pointer t x _ _ => if t == "mutable WYVString" || t == "WYVString" then [(x, .growing "WYVString")] else [(x, .array t false)]
      | .growing t x _ _ => if t == "frozen" || t == "fixed" then [] else if t.startsWith "dictionary " then [(x, .value (.record t true false))] else [(x, .growing t)]
      | _ => []
    return s' :: (← sub here rest)
end

/-- Is there a block, or something that takes one, anywhere in it? -/
partial def SExpr.hasBlock : SExpr → Bool
  | .block .. => true
  | .index _ a | .neg a | .not a | .cast _ a => a.hasBlock
  | .bin _ a b | .bit _ a b | .logic _ a b | .cmp _ a b | .rem a b => a.hasBlock || b.hasBlock
  | .fma a b c | .cond a b c => a.hasBlock || b.hasBlock || c.hasBlock
  | .call x _ as => x.startsWith "^" || as.any (·.hasBlock)
  | .send x _ as => x.hasBlock || as.any (·.hasBlock)
  | _ => false
partial def SStmt.hasBlock : SStmt → Bool
  | .log ps _ => ps.any (·.2.hasBlock)
  | .assign _ i _ e _ => i.hasBlock || e.hasBlock
  | .setVar _ _ e _ | .decl _ _ e _ | .expr e _ | .records _ _ e _ | .buffer _ _ e _ | .growing _ _ e _ | .pointer _ _ e _ => e.hasBlock
  | .ite c a b _ => c.hasBlock || a.any (·.hasBlock) || b.any (·.hasBlock)
  | .while c b s _ => c.hasBlock || b.any (·.hasBlock) || s.any (·.hasBlock)
  | .ret e _ => e.any (·.hasBlock)
  | .record _ _ es _ _ => es.any (·.hasBlock)
  | .pool b _ => b.any (·.hasBlock)
  | .loop _ _ _ hi b _ => hi.hasBlock || b.any (·.hasBlock)
  | .leave .. => false

/-- The module without blocks. A function that takes one is there once for each it is passed. And the
    types that it sorts by `<`. -/
def Module.unblock (m : Module) : Except (List Diag) (Module × List String) := do
  let takes := m.ifaces.any (·.2.1.any Sig.takesBlock)
  unless takes || m.impls.any (fun i => i.2.1.any fun d => d.2.any fun s => s.hasBlock || s.hasSort) do return (m, [])
  let work : B (List (String × List (Sig × List SStmt) × Nat)) :=
    m.impls.zipIdx.mapM fun ((n, defs, l), at_) => do
      let defs ← (defs.filter fun d => !d.1.takesBlock).mapM fun ((d, b) : Sig × List SStmt) => do
        unless takes || b.any (fun s => s.hasBlock || s.hasSort) do return (d, b)
        modify fun s => { s with count := 0 }
        return (d, ← stmtsB at_ n d.stem (d.params.filterMap fun p => (heldBy p).map (p.name, ·)) b)
      -- a function that is passed no block here is still to be checked: with one that does nothing
      return (n, defs, l)
  let work : B (List (String × List (Sig × List SStmt) × Nat)) := do
    let impls ← work
    for ((n, defs, _), at_) in m.impls.zipIdx do
      for (d, _) in defs do
        if !d.takesBlock || (← get).versions.any fun (x, f) => x == n && f.startsWith (d.stem ++ "$") then continue
        unless (m.ifaces.lookup n).any fun (sigs, _) => sigs.any (·.isSame d) do
          refuse d.line s!"`{d.selector}` is not declared in @interface {n}"
        let env := d.params.filterMap fun p => (heldBy p).map (p.name, ·)
        let args ← d.params.mapM fun p => match blockType p.ty with
          | none => pure (SExpr.var p.name)
          | some (ret, types) => match tokensOf (if ret == "void" then "}" else if ret == "BOOL" then "return NO; }" else s!"return ({ret})0; }") d.line with
            | .ok ts => pure (.block (types.zipIdx.map fun (t, i) => (t, s!"x{i}")) (ts.toList.filter (·.kind != .eof)) d.line)
            | .error e => throw [e]
        modify fun s => { s with count := 0 }
        discard <| versionFor at_ n (d.stem ++ "$unused") env d.line n d.selector args
    return impls
  let (impls, s) ← work.run { ifaces := m.ifaces, impls := m.impls, structs := m.structs }
  -- the versions of what is in the prelude have an @implementation of their own
  let impls := impls ++ (s.impls.drop impls.length).map fun ((n, defs, l) : String × List (Sig × List SStmt) × Nat) => (n, defs.filter fun d => !d.1.takesBlock, l)
  let impls := impls.zipIdx.map fun ((n, defs, l), at_) => (n, defs ++ (s.made.filter (·.place == at_)).map fun d => (d.sig, d.body), l)
  let ifaces := s.ifaces.map fun ((n, sigs, l) : String × List Sig × Nat) =>
    (n, sigs.filter (!·.takesBlock) ++ (s.made.filter (·.iface == n)).map (·.sig), l)
  return ({ m with ifaces, impls }, s.sorts)

end Wyve
