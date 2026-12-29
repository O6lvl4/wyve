import Wyve.Walk
import Wyve.Tell
import Wyve.Parse
import Wyve.Constants
import Wyve.Transpose
import Wyve.Outer
import Wyve.Scan
/-
  From surface syntax to functions: types, scopes, calls, and the length each access
  is checked against. As with kernels, `verify` has the last word.
-/
namespace Wyve

abbrev E := Except (List Diag)

def err {α} (line : Nat) (msg : String) (code : Option String := none) (notes : List String := [])
    (unsupported := false) : E α :=
  .error [{ code, msg, line, notes, unsupported }]

/-! ## Which definitions are functions -/

def SExpr.plain : SExpr → Bool
  | .int _ | .float _ | .var _ => true
  | .double _ | .string _ | .bool _ => false
  | .index _ i => match i with
    | .int _ | .var _ | .bin .add (.var _) (.int _) | .bin .add (.int _) (.var _)
    | .bin .sub (.var _) (.int _) => true
    | _ => false
  | .bin _ a b => a.plain && b.plain
  | .neg a => a.plain
  | .fma a b c => a.plain && b.plain && c.plain
  | .send a "^exp" [] => a.plain
  | .rem _ _ | .cmp _ _ _ | .call _ _ _ | .send _ _ _ | .bit _ _ _ | .logic _ _ _ | .not _ | .cast _ _ | .cond _ _ _ | .block _ _ _ => false

def SStmt.plain (inLoop : Bool) : SStmt → Bool
  | .assign a i _ e _ => (SExpr.index a i).plain && e.plain
  | .setVar _ _ e _ => e.plain
  | .loop _ _ _ hi b _ => !inLoop && (hi matches .int _ | .var _) && b.attach.all fun ⟨s, _⟩ => s.plain true
  | .decl .. | .ite .. | .while .. | .ret .. | .expr .. | .buffer .. | .leave .. | .record .. | .records .. | .log .. | .pointer .. | .growing .. | .pool .. => false

/-- Every array an expression or a statement names. -/
partial def SExpr.arrays : SExpr → List String
  | .index a i => a :: i.arrays
  | .bin _ a b | .bit _ a b | .logic _ a b | .cmp _ a b | .rem a b => a.arrays ++ b.arrays
  | .neg a | .not a | .cast _ a => a.arrays
  | .fma a b c | .cond a b c => a.arrays ++ b.arrays ++ c.arrays
  | _ => []

partial def SStmt.arrays : SStmt → List String
  | .assign a i _ e _ => a :: (i.arrays ++ e.arrays)
  | .setVar _ _ e _ => e.arrays
  | .loop _ _ _ hi b _ => hi.arrays ++ b.flatMap (·.arrays)
  | _ => []

/-- Does it use anything a kernel cannot? Structs it can take in columns, and of
    those the `float` fields. -/
def needsFn (columnar : List String) (s : Sig) (body : List SStmt) : Bool :=
  let fields := s.shape.flatMap fun (_, r) => (r.map Record.names).getD []
  let used := body.flatMap (·.arrays)
  s.ret.isSome || s.givesStruct.isSome || !s.values.isEmpty || s.gives.isSome || !s.strings.isEmpty || !s.grows.isEmpty || !s.reads.isEmpty || s.shape.any (fun (x, r) => r.any fun r => !columnar.contains r.type || used.contains x) ||
    s.params.any (fun p => match p.ty with
      | .val _ => true
      | .arr _ _ => !fields.contains p.name || used.contains p.name
      | _ => false) || !body.all (·.plain false)

/-! ## Constants

Their literals replace them before anything else looks at the source. No local
name may repeat one, so there is no scope to mind. -/

partial def SExpr.subst (cs : List (String × SExpr)) : SExpr → SExpr
  | .var x => (cs.lookup x).getD (.var x)
  | .index a i => .index a (i.subst cs)
  | .bin op a b => .bin op (a.subst cs) (b.subst cs)
  | .bit op a b => .bit op (a.subst cs) (b.subst cs)
  | .logic k a b => .logic k (a.subst cs) (b.subst cs)
  | .cmp k a b => .cmp k (a.subst cs) (b.subst cs)
  | .rem a b => .rem (a.subst cs) (b.subst cs)
  | .neg a => .neg (a.subst cs)
  | .not a => .not (a.subst cs)
  | .cast t a => .cast t (a.subst cs)
  | .fma a b c => .fma (a.subst cs) (b.subst cs) (c.subst cs)
  | .cond a b c => .cond (a.subst cs) (b.subst cs) (c.subst cs)
  | .call i s as => .call i s (as.map (·.subst cs))
  | .send x s as => .send (x.subst cs) s (as.map (·.subst cs))
  | e => e

partial def SStmt.subst (cs : List (String × SExpr)) : SStmt → SStmt
  | .assign a i add e l => .assign a (i.subst cs) add (e.subst cs) l
  | .setVar x add e l => .setVar x add (e.subst cs) l
  | .decl t x e l => .decl t x (e.subst cs) l
  | .ite c a b l => .ite (c.subst cs) (a.map (·.subst cs)) (b.map (·.subst cs)) l
  | .while c b s l => .while (c.subst cs) (b.map (·.subst cs)) (s.map (·.subst cs)) l
  | .ret e l => .ret (e.map (·.subst cs)) l
  | .expr e l => .expr (e.subst cs) l
  | .buffer t x n l => .buffer t x (n.subst cs) l
  | .records t x n l => .records t x (n.subst cs) l
  | .record t x es k l => .record t x (es.map (·.subst cs)) k l
  | .loop iv lo sub hi b l => .loop iv lo sub (hi.subst cs) (b.map (·.subst cs)) l
  | .log ps l => .log (ps.map fun (p, e) => (p, e.subst cs)) l
  | .pointer t x e l => .pointer t x (e.subst cs) l
  | .growing t x e l => .growing t x (e.subst cs) l
  | .pool b l => .pool (b.map (·.subst cs)) l
  | s@(.leave ..) => s

/-- `[text length]` and `[xs count]`, as `text.length`, unless what they are sent to is a struct or
    an interface, which may have methods of that name. -/
partial def SExpr.lengths (not : List String) : SExpr → SExpr
  | .send (.string b) "length" [] => .int b.length
  | .call x s [] => if (s == "length" || s == "count") && x != "self" && !not.contains x then .var (manyOf x) else .call x s []
  | .index a i => .index a (i.lengths not)
  | .bin op a b => .bin op (a.lengths not) (b.lengths not)
  | .bit op a b => .bit op (a.lengths not) (b.lengths not)
  | .logic k a b => .logic k (a.lengths not) (b.lengths not)
  | .cmp k a b => .cmp k (a.lengths not) (b.lengths not)
  | .rem a b => .rem (a.lengths not) (b.lengths not)
  | .neg a => .neg (a.lengths not)
  | .not a => .not (a.lengths not)
  | .cast t a => .cast t (a.lengths not)
  | .fma a b c => .fma (a.lengths not) (b.lengths not) (c.lengths not)
  | .cond a b c => .cond (a.lengths not) (b.lengths not) (c.lengths not)
  | .call i s as => .call i s (as.map (·.lengths not))
  | .send x s as => .send (x.lengths not) s (as.map (·.lengths not))
  | e => e

partial def SStmt.lengths (not : List String) : SStmt → SStmt
  | .assign a i add e l => .assign a (i.lengths not) add (e.lengths not) l
  | .setVar x add e l => .setVar x add (e.lengths not) l
  | .decl t x e l => .decl t x (e.lengths not) l
  | .ite c a b l => .ite (c.lengths not) (a.map (·.lengths not)) (b.map (·.lengths not)) l
  | .while c b s l => .while (c.lengths not) (b.map (·.lengths not)) (s.map (·.lengths not)) l
  | .ret e l => .ret (e.map (·.lengths not)) l
  | .expr e l => .expr (e.lengths not) l
  | .buffer t x n l => .buffer t x (n.lengths not) l
  | .records t x n l => .records t x (n.lengths not) l
  | .record t x es k l => .record t x (es.map (·.lengths not)) k l
  | .loop iv lo sub hi b l => .loop iv lo sub (hi.lengths not) (b.map (·.lengths not)) l
  | .log ps l => .log (ps.map fun (p, e) => (p, e.lengths not)) l
  | .pointer t x e l => .pointer t x (e.lengths not) l
  | .growing t x e l => .growing t x (e.lengths not) l
  | .pool b l => .pool (b.map (·.lengths not)) l
  | s@(.leave ..) => s

/-- The variables that are a struct. -/
partial def SStmt.ofStruct : SStmt → List String
  | .record type x _ _ _ => if type == "WYVString" || type == "#same" || type == "#auto" then [] else [x]
  | .ite _ a b _ => a.flatMap (·.ofStruct) ++ b.flatMap (·.ofStruct)
  | .while _ b _ _ | .pool b _ | .loop _ _ _ _ b _ => b.flatMap (·.ofStruct)
  | _ => []

/-! ## Structs

A parameter `balls` of `Ball *` becomes one array per field, `balls.x` and so on,
and its contracts speak of each. -/

/-- The struct a type names. `none`: it is not a struct. -/
def recordOf (structs : List (String × Fields)) (line : Nat) (base : String) (ty : Ty) : E (Option Record) :=
  match ty with
  | .record "WYVString" pointer _ =>
    if pointer then err line "a pointer to a `WYVString *` is not there; an array of them is a `WYVArray<WYVString *> *`" else .ok none
  | .record n pointer _ => match structs.lookup n with
    | none => err line (unsupported := true) s!"type `{n}` is not implemented in the Lean core yet"
    | some fs => if pointer then .ok (some { base, type := n, fields := fs })
        else .ok (some { base, type := n, fields := fs })
  | _ => .ok none

/-! ### Methods

`- (void)moveBy:(float)dt` is a function whose first parameter is `self`, an array
of one. Which one a message goes to follows from the type, so there is nothing to
look up at run time. -/

/-- The arrays of structs that get their memory along the way: type and name. -/
partial def SStmt.allocated : SStmt → List (String × String)
  | .pointer type x _ _ => [(type, x)]
  | .growing type x _ _ => if type == "fixed" then [] else [(type, x)]
  | .ite _ a b _ => a.flatMap (·.allocated) ++ b.flatMap (·.allocated)
  | .while _ b _ _ | .pool b _ | .loop _ _ _ _ b _ => b.flatMap (·.allocated)
  | _ => []

/-- The string literals of an expression or a statement. -/
partial def SExpr.literals : SExpr → List (List (BitVec 8))
  | .string b => [b]
  | .index _ a | .neg a | .not a | .cast _ a => a.literals
  | .bin _ a b | .bit _ a b | .logic _ a b | .cmp _ a b | .rem a b => a.literals ++ b.literals
  | .fma a b c | .cond a b c => a.literals ++ b.literals ++ c.literals
  | .call _ _ as => as.flatMap (·.literals)
  | .send x _ as => x.literals ++ as.flatMap (·.literals)
  | _ => []

partial def SStmt.literals : SStmt → List (List (BitVec 8))
  | .assign _ i _ e _ => i.literals ++ e.literals
  | .setVar _ _ e _ | .decl _ _ e _ | .ret (some e) _ | .expr e _ => e.literals
  | .ite c a b _ => c.literals ++ a.flatMap (·.literals) ++ b.flatMap (·.literals)
  | .while c b s _ => c.literals ++ b.flatMap (·.literals) ++ s.flatMap (·.literals)
  | .record _ _ es _ _ => es.flatMap (·.literals)
  | .log ps _ => ps.flatMap (·.2.literals)
  | .pointer _ _ e _ => e.literals
  | .growing _ _ e _ => e.literals
  | .pool b _ => b.flatMap (·.literals)
  | .loop _ _ _ hi b _ => hi.literals ++ b.flatMap (·.literals)
  | _ => []

/-- In a method, `self.x` is `self[0].x`. -/
partial def SExpr.selves (e : SExpr) : SExpr :=
  match e with
  | .var x => if x == "self" || x.startsWith "self." then .index x (.int 0) else e
  | .index a i => .index a i.selves
  | .bin op a b => .bin op a.selves b.selves
  | .bit op a b => .bit op a.selves b.selves
  | .logic k a b => .logic k a.selves b.selves
  | .cmp k a b => .cmp k a.selves b.selves
  | .rem a b => .rem a.selves b.selves
  | .neg a => .neg a.selves
  | .not a => .not a.selves
  | .cast t a => .cast t a.selves
  | .fma a b c => .fma a.selves b.selves c.selves
  | .cond a b c => .cond a.selves b.selves c.selves
  | .call i s as =>
    -- as an argument, `self` is the pointer
    let as := as.map fun a => match a with | .var "self" => a | a => a.selves
    if i == "self" then .send (.index "self" (.int 0)) s as else .call i s as
  | .send x s as => .send x.selves s (as.map fun a => match a with | .var "self" => a | a => a.selves)
  | e => e

partial def SStmt.selves : SStmt → SStmt
  | .assign a i add e l => .assign a i.selves add e.selves l
  | .setVar x add e l =>
    if x == "self" || x.startsWith "self." then .assign x (.int 0) add e.selves l else .setVar x add e.selves l
  | .decl t x e l => .decl t x e.selves l
  | .ite c a b l => .ite c.selves (a.map (·.selves)) (b.map (·.selves)) l
  | .while c b s l => .while c.selves (b.map (·.selves)) (s.map (·.selves)) l
  | .ret e l => .ret (e.map (·.selves)) l
  | .expr e l => .expr e.selves l
  | .buffer t x n l => .buffer t x n.selves l
  | .records t x n l => .records t x n.selves l
  | .record t x es k l => .record t x (es.map (·.selves)) k l
  | .loop iv lo sub hi b l => .loop iv lo sub hi.selves (b.map (·.selves)) l
  | .log ps l => .log (ps.map fun (p, e) => (p, e.selves)) l
  | .pointer t x e l => .pointer t x e.selves l
  | .growing t x e l => .growing t x e.selves l
  | .pool b l => .pool (b.map (·.selves)) l
  | s@(.leave ..) => s

/-- The messages in an expression, and whether `self` is passed on as a pointer. -/
partial def SExpr.sends : SExpr → List (SExpr × String) × Bool
  | .send x s as => join ((([(x, s)], false)) :: as.map arg)
  | .call _ _ as => join (as.map arg)
  | .index _ a | .neg a | .not a | .cast _ a => a.sends
  | .bin _ a b | .bit _ a b | .logic _ a b | .cmp _ a b | .rem a b => join [a.sends, b.sends]
  | .fma a b c | .cond a b c => join [a.sends, b.sends, c.sends]
  | _ => ([], false)
where
  join (l : List (List (SExpr × String) × Bool)) := (l.flatMap (·.1), l.any (·.2))
  arg (a : SExpr) := match a with | .var "self" => ([], true) | a => a.sends

/-- Does the method write to `self`, given which selectors of its struct do? -/
partial def SStmt.changesSelf (changes : String → Bool) (st : SStmt) : Bool :=
  let bad (e : SExpr) := let (ms, passed) := e.sends
    passed || ms.any fun (x, s) => (match x with | .index "self" _ => true | _ => false) && changes s
  let body (b : List SStmt) := b.any (·.changesSelf changes)
  match st with
  | .assign a i _ e _ => a == "self" || a.startsWith "self." || bad i || bad e
  | .setVar _ _ e _ | .decl _ _ e _ | .expr e _ | .ret (some e) _ => bad e
  | .ite c a b _ => bad c || body a || body b
  | .while c b s _ => bad c || body b || body s
  | .loop _ _ _ hi b _ => bad hi || body b
  | .record _ _ es _ _ => es.any bad
  | .log ps _ => ps.any fun (_, e) => bad e
  | .pointer _ _ e _ => bad e
  | .growing _ _ e _ => bad e
  | .pool b _ => body b
  | _ => false

/-- The parameters that an array `x` arrives in that the function can grow. -/
def placeOf (x : String) : String := ".in." ++ x
def roomOf (x : String) : String := ".room." ++ x
def filledOf (x : String) : String := ".had." ++ x

def Sig.flatten (structs : List (String × Fields)) (iface : String) (changes : Bool) (s : Sig) : E Sig := do
  if s.params.any (·.name == "self") then err s.line "`self` is the struct a method is called on, and no other parameter"
  let onString := onStrings iface
  if s.method && (structs.lookup iface).isNone && !onString then
    err s.line s!"a `-` method belongs to a struct: `@interface {iface} : WYVStruct`, or use `+`"
  let s := if !s.method then s else
    if onString then { s with params := ⟨"self", .record "WYVString" false false, false⟩ :: s.params } else
    { s with params := ⟨"self", .record iface true (!changes), false⟩ :: s.params
             contracts := { s.contracts with bounds := ("self", "1") :: s.contracts.bounds } }
  -- an array the function can grow: where it is, how much there is room for, how much is in it
  let held (p : Param) : Option String := match p.ty with
    | .record t _ _ => match t.splitOn " " with | ["growing", t] => some t | _ => none
    | _ => none
  let grows := s.params.filterMap fun p => (held p).map (p.name, ·)
  let s ← if grows.isEmpty then pure s else do
    if s.contracts.effect.isSome then err s.line (unsupported := true) "a function with an @effect cannot grow arrays yet"
    if s.gives.isSome then err s.line (unsupported := true) "a method that can grow an array cannot return one yet: let it take another to put it in"
    if s.params.any fun p => p.noalias && (held p).isSome then err s.line "nothing else leads to an array that can grow: leave out the `restrict`"
    pure { s with
      grows
      params := s.params.flatMap fun p => match held p with
        | some t => [⟨placeOf p.name, match typeNames.lookup t with | some t => .pointer t false | none => .record t true false, false⟩,
            ⟨roomOf p.name, .usize, false⟩, ⟨filledOf p.name, .usize, false⟩]
        | none => [p]
      contracts := { s.contracts with bounds := s.contracts.bounds ++ grows.map fun (x, _) => (placeOf x, roomOf x) } }
  -- one it only reads: where it is, and how much is in it
  let read (p : Param) : Option String := match p.ty with
    | .record t _ _ => match t.splitOn " " with | ["reading", t] => some t | _ => none
    | _ => none
  let reads := (s.params.filter fun p => (read p).isSome).map (·.name)
  if let some x := reads.find? fun x => (s.contracts.bounds.lookup x).isSome then
    err s.line s!"`{x}` brings its own length, `{countName x}`: leave it out of @bounds"
  let s := { s with
    reads
    params := s.params.flatMap fun p => match read p with
      | some t => [⟨p.name, match typeNames.lookup t with | some t => .pointer t true | none => .record t true true, p.noalias⟩, ⟨countName p.name, .usize, false⟩]
      | none => [p]
    contracts := { s.contracts with bounds := s.contracts.bounds ++ reads.map fun x => (x, countName x) } }
  let shape ← s.params.mapM fun p => return (p.name, ← recordOf structs s.line p.name p.ty)
  let byValue (p : Param) : Bool := p.ty matches .record _ false _
  let strings := (s.params.filter fun p => p.ty matches .record "WYVString" _ _).map (·.name)
  let wide (x : String) : List String := match (shape.lookup x).join with
    | some r => r.names
    | none => if strings.contains x then [x ++ ".bytes"] else [x]
  let params := s.params.flatMap fun p => match (shape.lookup p.name).join with
    | some r => r.fields.map fun (f, t) => if byValue p then ⟨r.field f, .value t, false⟩ else ⟨r.field f, .pointer t p.ty.isConst, p.noalias⟩
    | none => if strings.contains p.name then
        [⟨p.name ++ ".bytes", .pointer .u8 true, false⟩, ⟨p.name ++ ".length", .usize, false⟩] else [p]
  let (ret, also) ← match s.givesStruct with
    | none => pure (s.ret, [])
    | some n => match structs.lookup n with
      | some ((_, t) :: fs) => pure (some t, fs.map (·.2))
      | _ => err s.line s!"`{n}` is not a type: what `{s.selector}` returns is `void`, a number, `WYVString`, `{arrayName}<…> *`, or a struct"
  let k := s.contracts
  -- a string brings its length along, and as nothing can write to one, reading it is no news
  let bytes := strings.map (· ++ ".bytes")
  return { s with ret, also, params, shape, strings, values := (s.params.filter fun p => byValue p && !strings.contains p.name).map (·.name), contracts := { k with
    effect := k.effect.map fun e => ⟨(e.reads.flatMap wide ++ bytes).eraseDups, e.writes.flatMap wide⟩
    bounds := (k.bounds.flatMap fun (x, n) => (wide x).map (·, n)) ++ strings.map fun x => (x ++ ".bytes", x ++ ".length") } }

/-! ## Expressions -/

structure Callee where
  iface : String
  symbol : String
  sig : Sig

/-- A string: `length` bytes of the array `bytes`, from `start` on. -/
structure View where
  bytes : String
  start : Option SExpr
  length : SExpr

/-- The variables it gives another value. -/
partial def SStmt.resets : SStmt → List String
  | .setVar x _ _ _ => [x]
  | .ite _ a b _ => a.flatMap (·.resets) ++ b.flatMap (·.resets)
  | .while _ b s _ => b.flatMap (·.resets) ++ s.flatMap (·.resets)
  | .pool b _ | .loop _ _ _ _ b _ => b.flatMap (·.resets)
  | _ => []

structure FCtx where
  /-- everything the module declares, itself included -/
  callees : List Callee
  sig : Sig
  /-- the arrays in reach, each `restrict` if nothing else can lead to it -/
  arrays : List Param
  /-- the length each is checked against -/
  lens : Lengths
  /-- visible variables, their types, and whether they may be assigned -/
  vars : List (String × GTy × Bool)
  line : Nat
  consts : List (String × SExpr) := []
  /-- what the variables that hold pulled-out results are called -/
  temp : String := ".c"
  /-- how many loops this is in -/
  depth : Nat := 0
  /-- set to 1 by `break` and to 2 by `continue`, in a loop that has either -/
  jump : Option String := none
  structs : List (String × Fields) := []
  parts : List (String × String × String) := []
  columnar : List String := []
  /-- arrays of structs, and variables that are one -/
  records : List Record := []
  values : List Record := []
  /-- strings by name: parameters, and names for literals and parts of others -/
  strings : List (String × View) := []
  /-- the literals of this function, and the constants that hold them -/
  literals : List (List (BitVec 8) × String) := []
  /-- how many pools are open here -/
  pools : Nat := 0
  /-- the arrays bound along the way, and how many were open then -/
  levels : List (String × Nat) := []
  /-- the arrays that grow, what they hold, and how many pools were open -/
  growing : List (String × String × Nat) := []
  /-- should every statement carry its line, for `wyvec why`? -/
  marks : Bool := false
  /-- the array that is to receive what the next call returns -/
  into : Option (String × GTy × Nat) := none
  /-- the variable that is to receive the struct which the next call returns -/
  base : Option String := none
  /-- the variables that get another value somewhere -/
  resets : List String := []
  /-- what the `for (… in …)`s around this walk through -/
  walked : List String := []
  /-- the `const` variables -/
  fixed : List String := []

/-- What the loop with this counter walks through, if it is a `for (… in …)`. -/
def walkedBy (counter : String) : Option String :=
  if counter.startsWith ".each." then some (".".intercalate ((counter.splitOn ".").drop 2).dropLast) else none

/-- May `x` get another length, or another order, here? Not while a `for (… in …)` walks through it,
    or through something it is a part of: the loop might not end. -/
def FCtx.still (c : FCtx) (x : String) : E Unit :=
  match c.walked.find? fun w => w == x || w.startsWith (x ++ ".") || x.startsWith (w ++ ".") with
  | some w => let w := (w.splitOn "$").headD w; err c.line s!"`{w}` cannot change while `for (… in {w})` goes through it" (notes := ["collect the changes, and make them after the loop"])
  | none => .ok ()

/-- How many elements the growing array `x` has room for. -/
def FCtx.room (c : FCtx) (x : String) : GE .u64 :=
  -- the fields of a struct have the same length
  let first := ((c.records.find? (·.base == x)).bind fun r => r.names.head?).getD x
  .size first (sizeName first)

/-- The growing array that `x` is, or is a field of. -/
def FCtx.grown (c : FCtx) (x : String) : Option String :=
  (c.growing.find? fun (g, _) => g == x || c.records.any fun r => r.base == g && r.names.contains x).map (·.1)

/-- Is the variable `x` in it? -/
partial def SExpr.mentions (x : String) : SExpr → Bool
  | .var y => x == y
  | .index _ i => i.mentions x
  | .bin _ a b | .bit _ a b | .logic _ a b | .cmp _ a b | .rem a b => a.mentions x || b.mentions x
  | .neg a | .not a | .cast _ a => a.mentions x
  | _ => false

/-- The index `i` of `x`. An array that grows may have memory past its last element, but nothing in
    it: `last - (last - i)` is `i`, and traps there. So does `i + 0 * (count - i - 1)`, which names
    `i` twice, but which LLVM sees through after `i < count`. -/
def FCtx.inside (c : FCtx) (x : String) (i : SExpr) : SExpr :=
  match c.grown x with
  | none => i
  | some g =>
    if i matches .var _ | .int _ then
      .bin .add i (.bin .mul (.int 0) (.bin .sub (.bin .sub (.var (countName g)) i) (.int 1))) else
    let last : SExpr := .bin .sub (.var (countName g)) (.int 1)
    .bin .sub last (.bin .sub last i)

def GTy.show : GTy → String
  | .i32 => "int" | .u64 => "WYVUInteger" | .f32 => "float" | .bool => "BOOL"
  | .u8 => "WYVByte" | .i64 => "WYVInt64" | .f64 => "double"

/-- The number that a call returns by itself. -/
def Sig.number (s : Sig) : Option GTy := if s.givesStruct.isSome then none else s.ret

/-- The method `selector` of an interface: the `-` one, or the `+` one. -/
def FCtx.callee (c : FCtx) (iface : String) (method : Bool) (selector : String) : E Callee :=
  let find (iface : String) := c.callees.find? fun d => d.iface == iface && d.sig.method == method && d.sig.selector == selector
  match find iface <|> if iface == "WYVString" then find addedToStrings else none with
  | some d =>
    if d.sig.isPrivate && d.sig.line / fileLines != c.line / fileLines then
      err c.line s!"`{selector}` is not in the @interface of {iface}, so only its own file can call it"
    else .ok d
  | none =>
    if selector == "#character:" then err c.line s!"`{iface}` is no string, so it has no `[…]` of its own" else
    if iface == "WYVBits" then err c.line s!"what `{selector}` of WYVBits gives goes unused here" else
    if c.sig.reads.contains iface then err c.line s!"`{iface}` is only read here: to change it, take a `{growingName}`" else
    let first := (selector.splitOn ":").headD ""
    if c.callees.any fun d => d.iface == iface && d.sig.selector == selector then
      if method then err c.line s!"`{selector}` is a `+` method: it is called on the type, `[{iface} …]`"
      else err c.line s!"`{selector}` is a `-` method: it needs a `{iface}` in front, not the type" else
    let near := c.callees.filter fun d => d.iface == iface && d.sig.first == first
    err c.line s!"no kernel or function `{selector}` in @interface {iface}"
      (notes := near.map fun d => s!"the labels of `{first}` are `{d.sig.selector}`")

/-- The struct that `path` leads to from one of type `t`. -/
def FCtx.inside? (c : FCtx) : String → List String → Option String
  | t, [] => some t
  | t, f :: fs => (c.parts.find? fun p => p.1 == t && p.2.1 == f).bind fun p => c.inside? p.2.2 fs

/-- `x` is one of these, or a struct inside one: `p.ball`. -/
def FCtx.among (c : FCtx) (rs : List Record) (x : String) : Option Record :=
  rs.find? (·.base == x) <|> rs.findSome? fun r => if !x.startsWith (r.base ++ ".") then none else do
    let t ← c.inside? r.type ((x.drop (r.base.length + 1)).toString.splitOn ".")
    some { base := x, type := t, fields := (c.structs.lookup t).getD [] }
def headName (x : String) : String := (x.splitOn ".").headD x

def FCtx.record? (c : FCtx) (x : String) : Option Record := c.among c.records x
def FCtx.value? (c : FCtx) (x : String) : Option Record := c.among c.values x

/-- The struct in the variable or array `x`, or `x` itself: the interface it names. -/
def FCtx.typeOf (c : FCtx) (x : String) : String :=
  if (c.strings.lookup x).isSome then "WYVString" else
  ((c.value? x <|> c.record? x).map (·.type)).getD x

/-- Does `x` name a struct or a string, rather than an interface? -/
def FCtx.isValue (c : FCtx) (x : String) : Bool :=
  (c.strings.lookup x).isSome || (c.value? x).isSome || (c.record? x).isSome

/-- `[WYVBits ofDouble:x]` and the others: what they are given and what they give. They are no calls,
    but part of the expression they are in. -/
def bitsOps : List (String × GTy × GTy) := [("ofDouble:", .f64, .u64), ("ofFloat:", .f32, .u64), ("toDouble:", .u64, .f64), ("toFloat:", .u64, .f32)]

/-- The struct that a call returns, or that is made in place. -/
def FCtx.structOf (c : FCtx) : SExpr → Option String
  | .call n "#make" _ => some n
  | .call i s _ => (c.callee (c.typeOf i) (c.isValue i) s).toOption.bind (·.sig.givesStruct)
  | .send (.index a _) s _ => (c.callee (c.typeOf a) true s).toOption.bind (·.sig.givesStruct)
  | .send to s _ => do
    if s.startsWith "." then c.inside? (← c.structOf to) ((s.drop 1).toString.splitOn ".") else (← (c.callee (← c.structOf to) true s).toOption).sig.givesStruct
  | _ => none

/-- The number that a message to this returns. -/
def FCtx.sentTo (c : FCtx) (to : SExpr) (s : String) : Option GTy := match to with
  | .index a _ => (c.callee (c.typeOf a) true s).toOption.bind (·.sig.number)
  | .string _ => (c.callee "WYVString" true s).toOption.bind (·.sig.number)
  | _ => do (← (c.callee (← c.structOf to) true s).toOption).sig.number

/-- The type an expression has by itself; an integer literal has none. -/
def FCtx.tyOf (c : FCtx) : SExpr → Option GTy
  | .int _ | .block .. => none
  | .float _ => some .f32
  | .double _ => some .f64
  | .string _ => none
  | .bool _ => some .bool
  | .var x => if x.endsWith ".#" then some .u64 else (c.vars.lookup x).map (·.1)
  | .index a _ => if (c.strings.lookup a).isSome then some .u8 else (c.arrays.find? (·.name == a)).bind (·.ty.elem)
  | .bin _ a b | .rem a b => GTy.worked (c.tyOf a) (c.tyOf b)
  | .neg a => c.tyOf a
  | .cmp _ _ _ | .logic _ _ _ | .not _ => some .bool
  | .bit .wadd a _ => c.tyOf a
  -- as in C, how far it is shifted does not matter
  | .bit .shl a b | .bit .shr a b => GTy.worked (c.tyOf a <|> c.tyOf b) none
  | .bit _ a b => GTy.worked (c.tyOf a) (c.tyOf b)
  | .cast t _ => some t
  | .fma _ _ _ => some .f32
  | .cond q a b => GTy.common (if a matches .var "#same" then c.tyOf q else c.tyOf a) (c.tyOf b) <|> some .i32
  | .call "WYVBits" s _ => (bitsOps.lookup s).map (·.2)
  | .call "#mixed" _ _ => some .bool
  | .call i s _ => (c.callee (c.typeOf i) (c.isValue i) s).toOption.bind (·.sig.number)
  | .send to s [] => if s.startsWith "." then do
      let n ← c.structOf to
      (← c.structs.lookup n).lookup (s.drop 1).toString else c.sentTo to s
  | .send x s _ => c.sentTo x s

/-- An array that this function made or got from a call, and that does not change. -/
def FCtx.isOwnArray (c : FCtx) (x : String) : Bool :=
  c.fixed.contains x && !c.sig.params.any (·.name == x) && c.arrays.any fun p => (p.name == x || p.name.startsWith (x ++ ".")) && (c.levels.lookup p.name).isSome

/-- The length `arr` is checked against, once its use is allowed. -/
def FCtx.array (c : FCtx) (arr : String) (t : GTy) (write : Bool) : E String := do
  let some p := c.arrays.find? (·.name == arr) | err c.line (match c.record? arr with
    | some r => s!"this is a `{r.type}`, and {t.show} is needed here"
    | none => s!"`{arr}` is not defined")
  let some e := p.ty.elem | err c.line s!"`{arr}` is not a pointer"
  unless e = t do err c.line s!"`{arr}` holds {e.show}, not {t.show}"
  let whole := (arr.splitOn ".").head!
  if write && p.ty.isConst && c.isOwnArray whole then
    err c.line s!"`{(whole.splitOn "$").head!}` is an `{arrayName}`, which does not change: make it a `{growingName}<…>`"
  if write && p.ty.isConst then
    err c.line s!"cannot write through `const` pointer `{arr}`"
  let own := !c.sig.params.any (·.name == arr)
  if let (some e, false) := (c.sig.contracts.effect, own) then
    let (names, verb, kind) := if write then (e.writes, "written", "writes") else (e.reads, "read", "reads")
    unless names.contains arr do
      err c.line s!"effect violation: `{arr}` is {verb}, but the contract does not declare {kind}({arr})" "WVN003"
  match c.lens.lookup arr with
  | some n => return n
  | none =>
    err c.line (notes := [s!"add @bounds({arr}: <length parameter>)"]) (unsupported := true)
      s!"a function needs the length of `{arr}` to check its accesses"

def BinOp.toI : BinOp → IOp
  | .add => .add | .sub => .sub | .mul => .mul | .div => .div

/-- The types with `+ - * /`, and those that have `%` and bits as well. -/
def GTy.hasArith (t : GTy) : Bool := t matches .i32 | .i64 | .u64 | .f32 | .f64
def GTy.hasBits (t : GTy) : Bool := t matches .i32 | .i64 | .u64

def GE.yes : GE .bool := .ucmp .eq (.u64 0) (.u64 0)
def GE.no : GE .bool := .ucmp .ne (.u64 0) (.u64 0)

/-- The variable `x`, as a value of the type `t`. -/
def FCtx.named (c : FCtx) (t : GTy) (x : String) : E (GE t) :=
  if let some (g, _) := c.growing.find? (lengthName ·.1 == x) then err c.line s!"write `{countName g}`: how much `{g}` holds" else
  if let some g := c.sig.reads.find? (lengthName · == x) then err c.line s!"write `{countName g}`: how much `{g}` holds" else
  match c.vars.lookup x with
  | some (t', _) => if t' = t then .ok (.var t x)
      else err c.line s!"`{x}` is {t'.show}, but {t.show} is needed here"
  | none => match c.value? x with
    | some r => err c.line s!"this is a `{r.type}`, and {t.show} is needed here"
    | none =>
      if x == "nil" then err c.line "there is no `nil`: a name always leads to something" else
      if (c.strings.lookup x).isSome then err c.line s!"`{x}` is a string, and {t.show} is needed here; two strings are compared by `[a isEqualToString:b]`" else
      if x.startsWith ".c" then err c.line s!"this is a string or an array, and {t.show} is needed here; two strings are compared by `[a isEqualToString:b]`" else
      err c.line s!"`{x}` is not defined"

/-- A whole number that is written where a `float` or a `double` is needed. -/
def FCtx.exact32 (c : FCtx) (n : Int) : E (GE .f32) :=
  match exactFloat n with | some x => .ok (.f32 x.toBits) | none => err c.line s!"no `float` is exactly {n}"
def FCtx.exact64 (c : FCtx) (n : Int) : E (GE .f64) :=
  match exactDouble n with | some x => .ok (.f64 (BitVec.ofNat 64 x.toBits.toNat)) | none => err c.line s!"no `double` is exactly {n}"

/-- What the counter of a loop that `FCtx.counted` has rewritten is called, before its own name. -/
def counterName := ".at."

/-- A subscript: an `int` can be one, and stops the program if it is negative. -/
def FCtx.place (c : FCtx) (i : SExpr) : SExpr :=
  -- see `FCtx.counted`
  if let .cast .i32 (.var x) := i then if x.startsWith counterName then .var x else .cast .u64 i else
  if (c.tyOf i).any (· matches .i32 | .i64 | .u8) then .cast .u64 i else i

mutual
/-- `e` as a `t`. As in C it is worked out in its own type, and then made wider: `double d = a / b;` with two
    `int`s has no fraction. -/
partial def FCtx.expr (c : FCtx) (t : GTy) (e : SExpr) : E (GE t) := do
  let own := match c.tyOf e with
    | some s => if s.widens t then some s else none
    | none => if t.isFloatType then e.written else none
  match own with
  | some s => return .conv s t (← c.typed s e)
  | none => c.typed t e

/-- `e`, which is worked out as a `t`. -/
partial def FCtx.typed (c : FCtx) : (t : GTy) → SExpr → E (GE t)
  | .i32, .int n =>
    if n < 2 ^ 31 then .ok (.i32 (BitVec.ofNat 32 n)) else err c.line s!"`{n}` does not fit `int`"
  | .i32, .neg (.int n) =>
    if n ≤ 2 ^ 31 then .ok (.i32 (BitVec.ofInt 32 (-n))) else err c.line s!"`-{n}` does not fit `int`"
  | .i64, .int n =>
    if n < 2 ^ 63 then .ok (.i64 (BitVec.ofNat 64 n)) else err c.line s!"`{n}` does not fit `WYVInt64`"
  | .i64, .neg (.int n) =>
    if n ≤ 2 ^ 63 then .ok (.i64 (BitVec.ofInt 64 (-n))) else err c.line s!"`-{n}` does not fit `WYVInt64`"
  | .u8, .int n =>
    if n < 2 ^ 8 then .ok (.u8 (BitVec.ofNat 8 n)) else err c.line s!"`{n}` does not fit `WYVByte`"
  | .u64, .int n => .ok (.u64 (BitVec.ofNat 64 n))
  | .u64, .neg (.int n) => err c.line s!"`-{n}` does not fit `WYVUInteger`, which is never below 0"
  | .f32, .int n => c.exact32 n
  | .f32, .neg (.int n) => c.exact32 (-n)
  | .f64, .int n => c.exact64 n
  | .f64, .neg (.int n) => c.exact64 (-n)
  | .f32, .float b => .ok (.f32 b)
  | .f64, .double b => .ok (.f64 (BitVec.ofNat 64 b.toNat))
  | .f32, .double _ => err c.line "this literal is a `double`; write `1.0f` for a `float`"
  | .f64, .float _ => err c.line "this literal is a `float`; write `1.0` for a `double`"
  | .u64, .var x =>
    if x.endsWith ".#" then
      let x := (x.dropEnd 2).toString
      if let some v := c.strings.lookup x then c.expr .u64 v.length else
      if (c.growing.find? (·.1 == x)).isSome then .ok (.var .u64 (countName x)) else
      let first := ((c.records.find? (·.base == x)).bind (·.names.head?)).getD x
      if (c.levels.lookup first).isSome then .ok (.var .u64 (lengthName (if first == x then x else x))) else
      match c.lens.lookup first with
      | none => err c.line s!"how long `{x}` is, is not known: it needs @bounds({x}: <length parameter>), or it is no array"
      | some n => match factors n with
        | some (a, b) => .ok (.ubin .mul (.var .u64 a) (.var .u64 b))
        | none => if (c.vars.lookup n).isSome then .ok (.var .u64 n) else .ok (.size first n)
    else c.named .u64 x
  -- see `FCtx.call`
  | .u64, .bit .wadd (.var x) (.int 0) => .ok (c.room x)
  | t, .var x => c.named t x
  | t, .index a i => do
    let i := c.place i
    if let some v := c.strings.lookup a then
      unless t = .u8 do err c.line s!"`{a}` holds {GTy.u8.show}, not {t.show}{if t = .i32 then "; cast it, `(int)" ++ a ++ "[…]`" else ""}"
      let some start := v.start | return ← c.expr t (.index v.bytes i)
      -- `last - (last - i)` is `i`, and traps when that is past the end of this part
      let last : SExpr := .bin .sub v.length (.int 1)
      return ← c.expr t (.index v.bytes (.bin .add start (.bin .sub last (.bin .sub last i))))
    let len ← c.array a t false
    return .load t a len (← c.expr .u64 (c.inside a i))
  | .i32, .neg a => return .bin .i32 .sub (.i32 0) (← c.expr .i32 a)
  | .i64, .neg a => return .bin .i64 .sub (.i64 0) (← c.expr .i64 a)
  | .f32, .neg a => return .neg .f32 (← c.expr .f32 a)
  | .f64, .neg a => return .neg .f64 (← c.expr .f64 a)
  | .u64, .bit .xor a (.neg (.int 1)) => return .ubin .xor (← c.expr .u64 a) (.u64 (BitVec.allOnes 64))
  | t, .bin op a b => do
    unless t.hasArith do err c.line s!"{t.show} has no arithmetic{if t = .u8 then ": this is an `int`, and `(WYVByte)(…)` around it makes a byte of it" else ""}"
    return .bin t op.toI (← c.expr t a) (← c.expr t b)
  | t, .rem a b => do
    unless t.hasBits do err c.line s!"{t.show} has no `%`"
    return .bin t .rem (← c.expr t a) (← c.expr t b)
  | t, .bit op a b => do
    unless t.hasBits do err c.line s!"{t.show} has no bit operations{if t = .u8 then ": this is an `int`, and `(WYVByte)(…)` around it makes a byte of it" else ""}"
    return .bin t op (← c.expr t a) (← c.expr t b)
  | t, .cast t' a => do
    unless t' = t do err c.line s!"this is {t'.show}, but {t.show} is needed here"
    -- see `FCtx.counted`
    if t = .u64 then if let .cast .i32 (.var x) := a then if x.startsWith counterName then return .var t x
    match c.tyOf a with
    | some .bool => err c.line "a `BOOL` cannot be cast; use `if`"
    | some from' => if from' = t then c.expr t a else return .conv from' t (← c.expr from' a)
    | none => if t = .f32 || t = .f64 then return .conv .i64 t (← c.expr .i64 a) else c.expr t a
  | t, .call "WYVBits" s args => do
    let (some (from', to), [a]) := (bitsOps.lookup s, args) | err c.line s!"no `{s}` in WYVBits, which has `ofDouble:`, `ofFloat:`, `toDouble:` and `toFloat:`"
    unless to = t do err c.line s!"`{s}` gives {to.show}, but {t.show} is needed here"
    return .bits from' t (← c.expr from' a)
  | .f32, .fma a b d => return .fma (← c.expr .f32 a) (← c.expr .f32 b) (← c.expr .f32 d)
  | .bool, .bool yes => .ok (if yes then .yes else .no)
  | .bool, .int _ => err c.line "a `BOOL` is `YES` or `NO`, not a number"
  | .bool, .cmp op a b => do
    let t := (GTy.common (c.tyOf a) (c.tyOf b)).getD .i32
    if t = .bool && !(op matches .eq | .ne) then err c.line "`YES` and `NO` have no order; there is `==` and `!=`"
    return .cmp t op (← c.expr t a) (← c.expr t b)
  | _, .string _ => err c.line "a string cannot be used here"
  | t, _ => err c.line s!"this expression is not {t.show}"
end

/-- `e` as what an `if` or a loop asks. As in C, a number says yes unless it is 0. -/
def FCtx.asked (c : FCtx) (e : SExpr) : E (GE .bool) := do
  match c.tyOf e, e with
  | some .bool, _ => c.expr .bool e
  | some t, _ => return .cmp t .ne (← c.expr t e) (← c.expr t (.int 0))
  | none, .int n => return if n = 0 then .no else .yes
  | none, .neg _ | none, .bin .. | none, .bit .. | none, .rem .. => return .cmp .i32 .ne (← c.expr .i32 e) (.i32 0)
  | none, _ => c.expr .bool e

/-- Of two types, the one that has a sign, if the other has none and no type holds the numbers of both. -/
def GTy.signedBeside : GTy → GTy → Option GTy
  | .i32, .u64 => some .i32
  | .i64, .u64 => some .i64
  | _, _ => none

/-- Is a number below 0 `op` one that is not? -/
def Cmp.below : Cmp → Bool | .lt | .le | .ne => true | .gt | .ge | .eq => false

def Cmp.tag : Cmp → String | .lt => "lt" | .le => "le" | .gt => "gt" | .ge => "ge" | .eq => "eq" | .ne => "ne"
def Cmp.named (s : String) : Option Cmp := [Cmp.lt, .le, .gt, .ge, .eq, .ne].find? (·.tag == s)

def Cmp.turned : Cmp → Cmp | .lt => .gt | .le => .ge | .gt => .lt | .ge => .le | c => c

/-! ## Calls

A call is a statement of its own. One inside a larger expression runs first and
leaves its result in a variable no source name can clash with. -/

/-- In a `? :` of plain numbers these are of the type that is needed. -/
partial def SExpr.fit (t : GTy) (e : SExpr) : SExpr :=
  let arm (a : SExpr) : SExpr := match a with
    | .int _ | .neg (.int _) => .cast t a
    | a => a.fit t
  if t.isFloatType || t = .bool then e else match e with
  | .cond c a b => .cond c (arm a) (arm b)
  | .bin op a b => .bin op (a.fit t) (b.fit t)
  | e => e

partial def SExpr.hasCall : SExpr → Bool
  | .call "WYVBits" _ as => as.any (·.hasCall)
  | .call .. | .send .. => true
  | .index _ a | .neg a | .not a | .cast _ a => a.hasCall
  | .bin _ a b | .bit _ a b | .logic _ a b | .rem a b | .cmp _ a b => a.hasCall || b.hasCall
  | .fma a b c | .cond a b c => a.hasCall || b.hasCall || c.hasCall
  | .int _ | .float _ | .double _ | .string _ | .bool _ | .var _ | .block .. => false

partial def SExpr.readsArray : SExpr → Bool
  | .index _ _ => true
  | .neg a | .not a | .cast _ a => a.readsArray
  | .bin _ a b | .bit _ a b | .logic _ a b | .rem a b | .cmp _ a b => a.readsArray || b.readsArray
  | .fma a b c | .cond a b c => a.readsArray || b.readsArray || c.readsArray
  | .call _ _ as | .send _ _ as => as.any SExpr.readsArray
  | _ => false

/-- What a call may change is read out of `e`, in which no calls are left, and gets names of its own:
    elements of arrays, and how many there are. -/
partial def SExpr.readFirst (x : String) (e : SExpr) (n : Nat) : List (String × SExpr) × SExpr × Nat :=
  let two (make : SExpr → SExpr → SExpr) (a b : SExpr) :=
    let (ca, a, n) := a.readFirst x n; let (cb, b, n) := b.readFirst x n; (ca ++ cb, make a b, n)
  match e with
  | .index .. => ([(s!"{x}{n}", e)], .var s!"{x}{n}", n + 1)
  | .var y => if y.endsWith ".#" || y.endsWith ".count" then ([(s!"{x}{n}", e)], .var s!"{x}{n}", n + 1) else ([], e, n)
  | .neg a => let (cs, a, n) := a.readFirst x n; (cs, .neg a, n)
  | .cast t a => let (cs, a, n) := a.readFirst x n; (cs, .cast t a, n)
  | .bin op a b => two (.bin op) a b
  | .bit op a b => two (.bit op) a b
  | .rem a b => two .rem a b
  | .cmp c a b => two (.cmp c) a b
  | .fma a b c =>
    let (ca, a, n) := a.readFirst x n; let (cb, b, n) := b.readFirst x n; let (cc, c, n) := c.readFirst x n
    (ca ++ cb ++ cc, .fma a b c, n)
  | .call "WYVBits" s [a] => let (cs, a, n) := a.readFirst x n; (cs, .call "WYVBits" s [a], n)
  | e => ([], e, n)

mutual
/-- Pull the calls out of `e`, innermost first and left to right, and with them
    `&&`, `||` and `!`, which decide what runs. The results are named `x0`, `x1`, … What is read
    before a call is read before it here, too. -/
partial def SExpr.pull (x : String) (e : SExpr) (n : Nat) : List (String × SExpr) × SExpr × Nat :=
  let two (make : SExpr → SExpr → SExpr) (a b : SExpr) :=
    match pullAll x [a, b] n with
    | (cs, [a, b], n) => (cs, make a b, n)
    | (cs, _, n) => (cs, e, n)
  match e with
  | .call "WYVBits" s args => let (cs, args, n) := pullAll x args n; (cs, .call "WYVBits" s args, n)
  | .call i s args =>
    let (cs, args, n) := pullAll x args n
    (cs ++ [(s!"{x}{n}", .call i s args)], .var s!"{x}{n}", n + 1)
  | .send to s args =>
    let (ct, to, n) := to.pull x n
    let (cs, args, n) := pullAll x args n
    (ct ++ cs ++ [(s!"{x}{n}", .send to s args)], .var s!"{x}{n}", n + 1)
  | .logic .. | .not _ | .cond .. => ([(s!"{x}{n}", e)], .var s!"{x}{n}", n + 1)
  | .index a i => let (cs, i, n) := (i.fit .u64).pull x n; (cs, .index a i, n)
  | .neg a => let (cs, a, n) := a.pull x n; (cs, .neg a, n)
  | .cast t a => let (cs, a, n) := a.pull x n; (cs, .cast t a, n)
  | .bin op a b => two (.bin op) a b
  | .bit op a b => two (.bit op) a b
  | .rem a b => two .rem a b
  | .cmp c a b => two (.cmp c) a b
  | .fma a b c =>
    match pullAll x [a, b, c] n with
    | (cs, [a, b, c], n) => (cs, .fma a b c, n)
    | (cs, _, n) => (cs, e, n)
  | e => ([], e, n)
partial def pullAll (x : String) (es : List SExpr) (n : Nat) : List (String × SExpr) × List SExpr × Nat :=
  match es with
  | [] => ([], [], n)
  | e :: es =>
    let (cs, e, n) := e.pull x n
    let (cs', es, n) := pullAll x es n
    if !cs'.any (·.2.hasCall) then (cs ++ cs', e :: es, n) else
    let (first, e, n) := e.readFirst x n
    (cs ++ first ++ cs', e :: es, n)
end

/-- The string an expression stands for, if it is a name or a literal. -/
def FCtx.view (c : FCtx) : SExpr → Option View
  | .var x => c.strings.lookup x
  | .string b => (c.literals.lookup b).map fun x => ⟨x, none, .int b.length⟩
  | _ => none

/-- Refuses `e` where a format has `p`, if it is not one. -/
def FCtx.wants (c : FCtx) (shown : Piece) (e : SExpr) : E Unit := do
  let has := c.tyOf e
  let p := shown.plain
  let (ts, needs) : List GTy × String := match p with
    | .string | .text => ([], "a string: a name, or `@\"…\"`")
    | .integer => ([.i32, .i64, .bool], "an `int` or a `WYVInt64`")
    | .size => ([.u64], "a `WYVUInteger`")
    | .byte => ([.u8], "a `WYVByte`")
    | .real _ => ([.f32, .f64], "a `float` or a `double`")
    | .hex _ => ([.i32, .i64, .u64, .u8], "a whole number")
    | .wide .. => ([], "")
  -- what has no type of its own is made of literals alone, or is a string
  let known : Bool := match p, e, has with
    | .string, _, _ | .text, _, _ => (c.view e).isSome
    | _, _, some t => ts.contains t
    | _, .string _, _ | _, .var _, _ => false
    | .real _, _, none => false
    | _, _, none => true
  unless known do err c.line (match e, has with
    | .string _, _ => s!"`{shown.show}` needs {needs}, not a string"
    | .var y, none => if (c.strings.lookup y).isSome then s!"`{shown.show}` needs {needs}, but `{y}` is a string; for that there is `%@`"
        else s!"`{shown.show}` needs {needs}, and `{y}` is not one"
    | _, some t => s!"`{shown.show}` needs {needs}, not {t.show}"
    | _, none => s!"`{shown.show}` needs {needs}")

/-- `e`, for `p` in a format, in the variable `x`. A `BOOL` is 1 or 0, as in C. -/
def FCtx.spelled (c : FCtx) (p : Piece) (e : SExpr) (x : String) : E (GS × FCtx) := do
  c.wants p e
  let p := p.plain
  if p matches .hex _ then
    -- its bits: 32 of an `int`
    let whole := { c with vars := (x, .u64, false) :: (x ++ ".b", .i64, false) :: c.vars }
    let v : SExpr := .var (x ++ ".b")
    let low (mask : Nat) : SExpr := .cast .u64 (.bit .and v (.int mask))
    let bits : SExpr ← match c.tyOf e with
      | some .u64 | some .u8 => return (.set .u64 x (← c.expr .u64 (.cast .u64 e)), whole)
      | some .i64 => pure (SExpr.bit .or (low 0x7fffffffffffffff) (.bit .shl (.cast .u64 (.bit .and (.bit .shr v (.int 63)) (.int 1))) (.int 63)))
      | _ => pure (low 0xffffffff)
    return (.seq (.set .i64 (x ++ ".b") (← c.expr .i64 (.cast .i64 e))) (.set .u64 x (← whole.expr .u64 bits)), whole)
  let t : GTy := match p with | .size => .u64 | .byte => .u8 | .real _ => .f64 | _ => .i64
  let inner := { c with vars := (x, t, false) :: c.vars }
  if c.tyOf e = some .bool then
    let one (v : BitVec 64) : GS := .set .i64 x (.i64 v)
    return (.seq (.set .bool (x ++ ".b") (← c.expr .bool e)) (.ite (.var .bool (x ++ ".b")) (one 1) (one 0)), inner)
  return (.set t x (← c.expr t (.cast t e)), inner)

/-- `x`, or `x + e`: a pointer moved on by `e` elements. -/
def SExpr.pointer : SExpr → Option (String × Option SExpr)
  | .var x => some (x, none)
  | .bin .add a e => a.pointer.map fun (x, off) => (x, some (match off with | none => e | some o => .bin .add o e))
  | _ => none

def FCtx.call (c : FCtx) (dst : Option (GTy × String)) (iface selector : String) (args : List SExpr) (method : Bool := false) :
    E GS := do
  let d ← c.callee iface method selector
  if iface == "WYVOrder" || iface == "WYVSort" then if let some (.var x) := args.head? then c.still x
  -- an array that the callee can grow goes along with its size, and comes back
  let mut whole : List SExpr := []
  let mut takes : List ((String × GTy × Nat) × String) := []
  let mut left := args
  let mut shape := d.sig.shape
  while !shape.isEmpty do
    let (p, _) := shape.head!
    let a :: more := left | err c.line s!"the arguments of `{selector}` do not fit: there is none for `{p}`"
    left := more
    match d.sig.grows.find? fun (x, _) => placeOf x == p with
    | none =>
      if d.sig.reads.contains p then
        -- one that is only read: with how much is in it
        -- a row of an array of arrays
        if let .bin .add (.var y) (.bit .wadd start many) := a then
          whole := whole ++ [.bin .add (.var y) start, many]
          shape := shape.drop 2
          continue
        let some y := (match a with | .var y | .bin .add (.var y) (.int 0) => some y | _ => none)
          | err c.line s!"`{(p.splitOn ".").head!}` of `{selector}` needs an array, by its name"
        whole := whole ++ [.var y, .var (manyOf y)]
        shape := shape.drop 2
      else
        if a matches .bin .add (.var _) (.bit .wadd _ _) then
          err c.line s!"`{(p.splitOn ".").head!}` of `{selector}` takes no row of an array of arrays: make it a `{arrayName}<…> *`, which knows its `count`"
        whole := whole ++ [a]
        shape := shape.tail
    | some (x, type) =>
      let shown := s!"`{(x.splitOn ".").head!}` of `{selector}`"
      let .var y := a | err c.line s!"{shown} needs an array that can grow, by its name"
      let some (_, own, level) := c.growing.find? (·.1 == y) | err c.line s!"{shown} needs a `{growingName}<{type}>`, and `{y}` is none"
      c.still y
      -- by the names that the program has for them
      let said (t : String) := if t == boxName then "WYVString *" else t
      unless own == type do err c.line s!"`{(y.splitOn "$").head!}` holds `{said own}`, and {shown} is of `{said type}`"
      if c.pools != level then
        err c.line s!"`{(((y.splitOn ".").head!).splitOn "$").head!}` can only grow in the pool it is from, and another is open here" (unsupported := true)
          (notes := ["`{selector}` could make it grow"])
      if takes.any fun t => t.2 == countName y then err c.line s!"`{(y.splitOn ".").head!}` is passed twice, and `{selector}` could grow either"
      whole := whole ++ [a, .bit .wadd a (.int 0), .var (countName y)]
      takes := takes ++ match c.records.find? (·.base == y) with
        | some r => r.fields.map fun (f, t) => ((r.field f, t, level), countName y)
        | none => match typeNames.lookup type with | some t => [((y, t, level), countName y)] | none => []
      shape := shape.drop 3
  unless left.isEmpty do err c.line s!"the arguments of `{selector}` do not fit: there are {left.length} too many"
  -- the block of a sort gets what is around it, and that may be the array itself
  if iface == "WYVOrder" then if let some (.var x) := args.head? then if takes.any (·.2 == countName x) then
    err c.line s!"`{x}` cannot change while it is sorted"
  if !takes.isEmpty && c.sig.contracts.effect.isSome then
    err c.line s!"`{selector}` can grow an array, which no @effect can say yet" (unsupported := true)
  let args ← (d.sig.shape.zip whole).flatMapM fun ((p, r), a) => match r with
    | none => do
      if !d.sig.strings.contains p then return [a]
      let some v := c.view a | err c.line s!"the argument for `{p}` must be a string: a name, or `@\"…\"`"
      return [match v.start with | none => .var v.bytes | some e => .bin .add (.var v.bytes) e, v.length]
    | some r => if d.sig.values.contains p then
        -- a struct by value is its fields
        match a with
        | .var x => do
          let some own := c.value? x | err c.line s!"the argument for `{p}` must be a `{r.type}`, and `{x}` is none"
          unless own.type == r.type do err c.line s!"`{x}` is a `{own.type}`, but `{p}` expects a `{r.type}`"
          return r.fields.map fun (f, _) => .var (own.field f)
        | .index x i => do
          let some own := c.record? x | err c.line s!"`{x}` is not an array of `{r.type}`"
          unless own.type == r.type do err c.line s!"`{x}` holds `{own.type}`, but `{p}` expects a `{r.type}`"
          return r.fields.map fun (f, _) => .index (own.field f) i
        | _ => err c.line s!"the argument for `{p}` must be a `{r.type}`: a variable, or an element of an array"
      else do
      let some (x, off) := a.pointer | err c.line s!"the argument for `{p}` must be a pointer, or a pointer plus an offset"
      if !c.records.any (·.base == x) && (c.record? x).isSome then
        err c.line (unsupported := true) s!"`{x}` lies inside other structs, and `{p}` needs an array: copy it to a variable first"
      let some own := c.records.find? (·.base == x) | err c.line (if (c.value? x).isSome then
        s!"`{x}` is a copy in a variable, and `{p}` needs an array" else s!"`{x}` is not an array of `{r.type}`")
      unless own.type == r.type do err c.line s!"`{x}` holds `{own.type}`, but `{p}` expects `{r.type}`"
      pure <| r.fields.map fun (f, _) => match off with
        | none => .var (own.field f)
        | some e => .bin .add (.var (own.field f)) e
  let pairs := d.sig.params.zip args
  -- a pointer argument names one of our own pointers
  let mut passed : List (Param × String) := []
  let mut out : List GArg := []
  for (p, a) in pairs do
    match p.ty.scalar, p.ty.elem with
    | some t, _ => out := out ++ [.val t (← c.expr t a)]
    | none, elem =>
      let some (x, off) := a.pointer | err c.line s!"the argument for `{p.name}` must be a pointer, or a pointer plus an offset"
      let some q := c.arrays.find? (·.name == x) | err c.line s!"`{x}` is not defined"
      if !(d.sig.shape.any fun (_, r) => r.any (·.names.contains p.name)) && (c.records.any fun r => !c.columnar.contains r.type && r.names.contains x) then
        err c.line s!"`{x}` is not an array of its own: its values lie between the other fields" (notes := ["@layout(columns) on the struct would make it one"])
      unless q.ty.elem == elem do err c.line s!"`{x}` does not point at what `{p.name}` expects"
      if q.ty.isConst && !p.ty.isConst then
        err c.line (if c.isOwnArray (x.splitOn ".").head! then
          s!"`{(x.splitOn ".").head!}` is an `{arrayName}`, which does not change, and `{selector}` may write through `{p.name}`: make it a `{growingName}<…>`"
          else s!"`{x}` is `const`, but `{selector}` may write through `{p.name}`")
      if let some n := d.sig.contracts.aligns.lookup p.name then
        err c.line s!"`{p.name}` of `{selector}` is @align({n}), but `{x}` carries no @align" "WVN051"
      if p.noalias && !q.noalias then
        err c.line s!"`{p.name}` of `{selector}` is `restrict`, but `{x}` is not" "WVN050"
      if let some (p', _) := passed.find? fun (p', y) => y == x && (p.noalias || p'.noalias) then
        err c.line s!"`{x}` is passed both as `{p'.name}` and as `{p.name}`, and one is `restrict`" "WVN050"
      passed := passed ++ [(p, x)]
      out := out ++ [.ptr x (← match off with | none => pure (.u64 0) | some e => c.expr .u64 (c.place e))]
  -- of an array that grows, only what is in it
  let mut fits : List GS := []
  for (p, x) in passed do
    if let some g := if d.sig.grows.any (fun (x, _) => p.name == placeOf x || p.name.startsWith (placeOf x ++ ".")) then none else c.grown x then
      let value (n : String) : SExpr := if n == "1" then .int 1 else ((pairs.find? (·.1.name == n)).map (·.2)).getD (.int 0)
      if let some n := d.sig.contracts.bounds.lookup p.name then
        let n : SExpr := match factors n with | some (a, b) => .bin .mul (value a) (value b) | none => value n
        let off := ((pairs.find? (·.1.name == p.name)).bind fun (_, a) => a.pointer.bind (·.2)).getD (.int 0)
        fits := fits ++ [.set .u64 ".fits" (← c.expr .u64 (.bin .sub (.bin .sub (.var (countName g)) off) n))]
  let source (x : String) := (passed.find? (·.1.name == x)).map (·.2)
  if let some e := c.sig.contracts.effect then
    let some e' := d.sig.contracts.effect
      | err c.line s!"`{selector}` has no @effect, so this one cannot be shown" "WVN003"
    for (names, own, verb, kind) in [(e'.reads, e.reads, "read", "reads"), (e'.writes, e.writes, "written", "writes")] do
      for x in names do
        let some a := source x | continue
        unless own.contains a || !c.sig.params.any (·.name == a) do
          err c.line s!"effect violation: `{a}` is {verb} by `{selector}`, but the contract does not declare {kind}({a})" "WVN003"
  let mut checks : List (String × String × String) := []
  for (p, x) in passed do
    let some n := d.sig.contracts.bounds.lookup p.name
      | err c.line (unsupported := true) s!"calling `{selector}` needs @bounds on its parameter `{p.name}`"
    let some len := c.lens.lookup x
      | err c.line (unsupported := true) s!"passing `{x}` on needs its length: add @bounds({x}: <length parameter>)"
    checks := checks ++ [(p.name, n, len)]
  if d.sig.gives.isSome && c.sig.contracts.effect.isSome then
    err c.line s!"`{selector}` returns an array, and what may then be written through it no @effect can say yet" (unsupported := true)
  -- a returned struct goes to one variable for each field, whether it is wanted or not
  let (dst, also) ← match d.sig.givesStruct.bind fun n => (c.structs.lookup n).map (n, ·) with
    | none => pure (dst, [])
    | some (n, fs) =>
      if dst.isSome then err c.line s!"`{selector}` returns a `{n}`, and a number is needed here"
      let x := c.base.getD (".gone." ++ n)
      match fs.map fun (f, t) => (t, s!"{x}.{f}") with
      | y :: ys => pure (some y, ys)
      | [] => pure (none, [])
  let bind := d.sig.gives.map fun t => c.into.getD (s!".drop.{t.show}.{c.pools}", t, c.pools)
  -- what is returned may be a part of what was passed, and a literal of this function ends with it:
  -- one that belongs to the pool, which costs nothing, does not
  let mut own : List GS := []
  if d.sig.gives.isSome then
    for (text, l) in c.literals do
      let y := s!"{l}.{c.pools}"
      if out.any fun | .ptr x _ => x == l | _ => false then
        own := own ++ [.lit c.pools y text]
        out := out.map fun | .ptr x e => .ptr (if x == l then y else x) e | a => a
        checks := checks.map fun (p, n, len) => (p, n, if some len == c.lens.lookup l then sizeName y else len)
  return own.foldr .seq (.call { dst, fn := d.symbol, ret := d.sig.ret, names := d.sig.params.map (·.name), args := out, checks, bind, takes, also })


/-- The type in the names of the prelude's functions that there are one of for each type. -/
def GTy.word : GTy → String
  | .i32 => "int" | .i64 => "int64" | .u64 => "uint64" | .f32 => "float" | .f64 => "double" | .u8 => "byte" | .bool => "bool"

/-- Where a struct in variables waits while a method works on it. -/
def oneOf (type : String) : String := ".one." ++ type

/-- A message to a struct inside another, `[ps[i].ball hit]`: its fields do not lie by themselves, so
    the method works on a copy, which is copied back if it may have changed it. -/
def FCtx.invokeInside (c : FCtx) (dst : Option (GTy × String)) (r : Record) (i : SExpr) (s : String) (args : List SExpr) : E GS := do
  let there := oneOf r.type
  let d ← c.callee r.type true s
  let self := d.sig.params.any fun p => p.ty.isConst && p.name.startsWith "self."
  let at' := GS.set .u64 ".of" (← c.expr .u64 (c.place i))
  let c' := { c with vars := (".of", .u64, false) :: c.vars }
  let i : SExpr := .var ".of"
  let bring ← r.fields.mapM fun (f, t) => return GS.store t s!"{there}.{f}" s!".n.{there}.{f}" (.u64 0) (← c'.expr t (.index (r.field f) i))
  let call ← c.call dst r.type s (.var there :: args) true
  let back ← if self then pure [] else r.fields.mapM fun (f, t) => do
    let len ← c.array (r.field f) t true
    return GS.store t (r.field f) len (← c'.expr .u64 (c.inside (r.field f) i)) (.load t s!"{there}.{f}" s!".n.{there}.{f}" (.u64 0))
  return ((at' :: bring) ++ call :: back).foldr .seq .skip

/-- A call or a message. One to a struct in a variable goes to a copy in memory,
    which is copied back if the method may have changed it. -/
partial def FCtx.invoke (c : FCtx) (dst : Option (GTy × String)) (e : SExpr) : E GS := do
  match e with
  | .call "WYVFormat" s args =>
    let pieces := (formatOf ((s.splitOn ":").headD "")).filterMap fun | .inr p => some p | _ => none
    let mut c := c
    let mut sets : List GS := []
    let mut given : List SExpr := []
    for ((p, e), i) in (pieces.zip args).zipIdx do
      if p == .string then c.wants p e; given := given ++ [e]; continue
      let (set, c') ← c.spelled p e s!".v{i}"
      c := c'
      sets := sets ++ [set]
      given := given ++ [.var s!".v{i}"]
    return (sets ++ [← c.call dst formatName s given]).foldr .seq .skip
  | .send (.index a i) s args =>
    let some r := c.record? a | err c.line s!"`{a}` is not an array of structs"
    if !c.records.any (·.base == a) then return ← c.invokeInside dst r i s args
    c.call dst r.type s (.bin .add (.var a) i :: args) true
  | .send to@(.string _) s args => c.call dst "WYVString" s (to :: args) true
  -- the result of a call, by now in a variable
  | .send (.var x) s args =>
    if (c.value? x).isSome then return ← c.invoke dst (.call x s args)
    unless (c.strings.lookup x).isSome do err c.line s!"`{s}` is sent to something that is neither a struct nor a string"
    c.call dst "WYVString" s (.var x :: args) true
  | .call x s args =>
    if (c.strings.lookup x).isSome then return ← c.call dst "WYVString" s (.var x :: args) true
    match c.value? x with
    | none =>
      if (c.record? x).isSome then
        err c.line s!"`{x}` is an array of structs; say which one, `[{x}[i] …]`"
      c.call dst x s args
    | some r =>
      let there := oneOf r.type
      let d ← c.callee r.type true s
      let self := d.sig.params.any fun p => p.ty.isConst && p.name.startsWith "self."
      let call ← c.call dst r.type s (.var there :: args) true
      let out := r.fields.foldr (fun (f, t) rest =>
        GS.seq (.store t s!"{there}.{f}" s!".n.{there}.{f}" (.u64 0) (.var t (r.field f))) rest) call
      if self then return out
      if r.names.any fun x => (c.vars.find? (·.1 == x)).any (!·.2.2) then
        err c.line s!"`{s}` may change `{x}`, which is {if c.fixed.contains x then "`const`" else "a parameter"}: make a copy first, `{r.type} copy = {x};`"
      return .seq out (r.fields.foldr (fun (f, t) rest =>
        GS.seq (.set t (r.field f) (.load t s!"{there}.{f}" s!".n.{there}.{f}" (.u64 0))) rest) .skip)
  | _ => err c.line "expected a call"

/-- The function a call or a message goes to. -/
def FCtx.target (c : FCtx) : SExpr → E Callee
  | .call x s _ => c.callee (c.typeOf x) (c.isValue x) s
  | .send (.index x _) s _ | .send (.var x) s _ => c.callee (c.typeOf x) true s
  | .send (.string _) s _ => c.callee "WYVString" true s
  | _ => err c.line "expected a call"

/-- `c` with the array `x` of `t` bound, in the pools that are open. -/
def FCtx.bound (c : FCtx) (x : String) (t : GTy) (isConst noalias : Bool) : FCtx :=
  { c with arrays := ⟨x, .pointer t isConst, noalias⟩ :: c.arrays
           lens := (x, sizeName x) :: c.lens
           vars := (lengthName x, .u64, false) :: c.vars
           levels := (x, c.pools) :: c.levels }

/-- `c` with a struct in the variable `x`. -/
def FCtx.holding (c : FCtx) (x type : String) (fs : Fields) : FCtx :=
  { c with values := { base := x, type, fields := fs } :: c.values, vars := (fs.map fun (f, t) => (s!"{x}.{f}", t, true)) ++ c.vars }

/-- What was passed to a call that returned an array may now be reached through that. -/
def FCtx.shared (c : FCtx) (g : GS) : FCtx :=
  let passed := g.calls.flatMap fun k => if k.bind.isNone then [] else k.args.filterMap fun | .ptr a _ => some a | _ => none
  { c with arrays := c.arrays.map fun p => if passed.contains p.name then { p with noalias := false } else p }

/-- The array behind the string `x`, bound here. -/
def FCtx.bytesOf (c : FCtx) (x : String) : String := s!"{x}.{c.pools}.bytes"

/-- `c` with a name for the string in the array `b`. -/
def FCtx.naming (c : FCtx) (x b : String) : FCtx :=
  { (c.bound b .u8 true false) with strings := (x, ⟨b, none, .var (lengthName b)⟩) :: c.strings }

/-- The array that a string variable leads to, if the program gives it other strings later. -/
def FCtx.ownBytes (c : FCtx) (x : String) : String := s!"{x}.{c.pools}.own"

/-- Point the string variable `x` at `v`. The characters stay where they are; but what a function that
    returns a string calls so may be returned, and then a literal has to be in the caller's pool. -/
def FCtx.point (c : FCtx) (x : String) (v : View) : E (GS × FCtx) := do
  let own := c.ownBytes x
  let set := GS.seq (.set .u64 (x ++ ".start") (← c.expr .u64 (v.start.getD (.int 0)))) (.set .u64 (x ++ ".length") (← c.expr .u64 v.length))
  if v.bytes == own then return (set, c)
  let c' := { c with arrays := c.arrays.map fun p => if p.name == v.bytes then { p with noalias := false } else p }
  if let (true, some (text, _)) := (c.sig.givesString, c.literals.find? (·.2 == v.bytes)) then return (.seq set (.lit c.pools own text), c)
  let some len := c.lens.lookup v.bytes | err c.line "this string has no known length"
  if (factors len).isSome then err c.line (unsupported := true) "a string from an array whose length is a product"
  return (.seq set (.name c.pools .u8 own v.bytes len), c')

/-- One call, whose own calls have run. What it returns gets the name `x`. -/
def FCtx.runCall (c : FCtx) (x : String) (e : SExpr) : E (GS × FCtx) := do
  let d ← c.target e
  if let some n := d.sig.givesStruct then
    return (← { c with base := some x }.invoke none e, c.holding x n ((c.structs.lookup n).getD []))
  if d.sig.givesString then
    let b := c.bytesOf x
    let g ← { c with into := some (b, .u8, c.pools) }.invoke none e
    return (g, (c.shared g).naming x b)
  let some t := d.sig.ret | err c.line s!"`{d.sig.selector}` returns no value"
  return (← c.invoke (some (t, x)) e, { c with vars := (x, t, false) :: c.vars })

/-- The fields of a struct: `balls[i]`, or a variable that holds one. An index is
    worked out once, ahead of the copy, which may change what it depends on. -/
def FCtx.plainFields (c : FCtx) (type : String) (e : SExpr) : E (GS × FCtx × List SExpr) := do
  let wrong {α} : E α := if e matches .var "nil" then err c.line s!"there is no `nil`: a `{type}` is always there" else err c.line s!"a `{type}` is needed here: a variable, or an element of an array"
  match e with
  | .var x =>
    let some r := c.value? x | wrong
    if r.type != type then wrong
    return (.skip, c, r.fields.map fun (f, _) => .var (r.field f))
  | .index a i =>
    let some r := c.record? a | wrong
    if r.type != type then wrong
    if i.hasCall then err c.line (unsupported := true) "a call in the index of a struct: put its result in a variable first"
    if i matches .cond .. | .bin _ (.cond ..) _ | .bin _ _ (.cond ..) then err c.line (unsupported := true) "a `? :` in the index of a struct: put it in a variable first"
    let first := GS.set .u64 ".from" (← c.expr .u64 (c.place i))
    -- `.from` is checked by each field's own read
    return (first, { c with vars := (".from", .u64, false) :: c.vars },
      r.fields.map fun (f, _) => .index (r.field f) (.var ".from"))
  | _ => wrong

/-- The fields as written: a number, or a struct of its own. -/
def FCtx.written (c : FCtx) (type : String) : List (String × GTy × Option String) :=
  let fs := (c.structs.lookup type).getD []
  (fs.map fun (f, _) => headName f).eraseDups.map fun f =>
    match c.parts.find? fun p => p.1 == type && p.2.1 == f with
    | some p => (f, .u8, some p.2.2)
    | none => (f, (fs.lookup f).getD .i32, none)

/-- With each `? :` that is an argument as a value of the type of its parameter: `[T add:big ? 1 : 0]`. -/
partial def FCtx.fitted (c : FCtx) (e : SExpr) : SExpr :=
  let args (s : Sig) (as : List SExpr) : List SExpr :=
    -- an array that brings its length, or can grow, has more than one place in `shape`
    let rec names : List String → List String
      | [] => []
      | x :: xs => x :: names (xs.drop (if s.reads.contains x then 1 else if s.grows.any (placeOf ·.1 == x) then 2 else 0))
    let names := (names (s.shape.map (·.1))).filter (· != "self")
    if names.length != as.length then as else (as.zip names).map fun (a, x) =>
      match (s.params.find? (·.name == x)).bind (·.ty.scalar) with
      | some t => a.fit t
      | none => a
  let known (iface : String) (method : Bool) (s : String) (as : List SExpr) : List SExpr :=
    match c.callee iface method s with
    | .ok d => args d.sig as
    | .error _ => as
  match e with
  | .call i "#make" as => .call i "#make" (((as.map c.fitted).zip ((c.written i).map (·.2.1))).map fun (a, t) => a.fit t)
  | .call i s as => .call i s (known (c.typeOf i) (c.isValue i) s (as.map c.fitted))
  | .send to s as => .send (c.fitted to) s (match c.structOf to with | some n => known n true s (as.map c.fitted) | none => as.map c.fitted)
  | .index a i => .index a (c.fitted i)
  | .bin op a b => .bin op (c.fitted a) (c.fitted b)
  | .bit op a b => .bit op (c.fitted a) (c.fitted b)
  | .logic k a b => .logic k (c.fitted a) (c.fitted b)
  | .cmp k a b =>
    let (a, b) := (c.fitted a, c.fitted b)
    -- an `int` and a `WYVUInteger`: two steps, see `runPulled`
    if let (some s, some t) := (c.tyOf a, c.tyOf b) then
      if (s.signedBeside t).isSome || (t.signedBeside s).isSome then .call "#mixed" k.tag [a, b] else .cmp k a b
    else .cmp k a b
  | .rem a b => .rem (c.fitted a) (c.fitted b)
  | .fma a b d => .fma (c.fitted a) (c.fitted b) (c.fitted d)
  | .cond q a b => .cond (c.fitted q) (c.fitted a) (c.fitted b)
  | .neg a => .neg (c.fitted a)
  | .not a => .not (c.fitted a)
  | .cast t a => .cast t (c.fitted a)
  | e => e

/-- `x` as a name for another string, for a part of one, or for what is in an array. No characters are copied. -/
def FCtx.part (c : FCtx) (x : String) (e : SExpr) : E (Option (GS × FCtx)) := do
  let (start, length) := (x ++ ".start", x ++ ".length")
  let named (bytes : String) (set : GS) (from' : Option SExpr) : E (Option (GS × FCtx)) :=
    return some (set, { c with strings := (x, ⟨bytes, from', .var length⟩) :: c.strings
                               vars := (start, .u64, false) :: (length, .u64, false) :: c.vars })
  if let some v := c.view e then
    let set ← c.expr .u64 v.length
    let some s := v.start | return ← named v.bytes (.set .u64 length set) none
    return ← named v.bytes (.seq (.set .u64 length set) (.set .u64 start (← c.expr .u64 s))) (some (.var start))
  match e with
  | .call "WYVString" "stringWithBytes:length:" [a, n] =>
    let some (bytes, off) := a.pointer | err c.line "what `stringWithBytes:length:` needs is an array of `WYVByte`"
    let some p := c.arrays.find? (·.name == bytes) | err c.line s!"`{bytes}` is not an array of `WYVByte`"
    unless p.ty.elem = some .u8 do err c.line s!"`{bytes}` is not an array of `WYVByte`"
    if n.hasCall || (off.map SExpr.hasCall).getD false then err c.line (unsupported := true) "a call in the bounds of a string: put its result in a variable first"
    let fits ← if (c.grown bytes).isNone then pure GS.skip else
      pure <| GS.set .u64 ".fits" (← c.expr .u64 (.bin .sub (.bin .sub (.var (countName bytes)) (off.getD (.int 0))) n))
    named bytes (.seq fits <| .seq (.set .u64 length (← c.expr .u64 n)) (.set .u64 start (← c.expr .u64 (off.getD (.int 0))))) (some (.var start))
  | .call _ "substringFrom:length:" [i, n] | .send _ "substringFrom:length:" [i, n] =>
    let some v := c.view (match e with | .call y _ _ => .var y | .send to _ _ => to | e => e) | return none
    if n.hasCall || i.hasCall then err c.line (unsupported := true) "a call in the bounds of a string: put its result in a variable first"
    -- `length - i - n` traps when the part does not fit
    let rest : SExpr := .bin .sub (.bin .sub v.length i) n
    let start' := match v.start with | none => i | some s => .bin .add s i
    named v.bytes (.seq (.set .u64 ".rest" (← c.expr .u64 rest))
      (.seq (.set .u64 length (← c.expr .u64 n)) (.set .u64 start (← c.expr .u64 start')))) (some (.var start))
  | _ => return none

mutual
/-- Run the calls and the conditions in `e`, then hand the rest to `k`. -/
partial def FCtx.withCalls (c : FCtx) (e : SExpr) (k : FCtx → SExpr → E GS) : E GS :=
  let (calls, e, _) := (c.fitted e).pull c.temp 0
  c.withPulled calls e k

partial def FCtx.withPulled (c : FCtx) (calls : List (String × SExpr)) (e : SExpr) (k : FCtx → SExpr → E GS) : E GS := do
  let (pre, inner) ← c.runPulled calls
  return pre.foldr .seq (← k inner e)

/-- The calls and conditions one after the other, and the context that knows their results. -/
partial def FCtx.runPulled (c : FCtx) (calls : List (String × SExpr)) : E (List GS × FCtx) := do
  let mut inner := c
  let mut pre : List GS := []
  for (x, e) in calls do
    -- a condition's own parts are named after it
    let part (c : FCtx) (a : SExpr) : E GS :=
      { c with temp := x ++ "." }.withCalls a fun c a => return .set .bool x (← c.asked a)
    let test : GE .bool := .var .bool x
    match e with
    | .call "#mixed" op [a, b] =>
      -- both are worked out, the left one first. Then they are compared as the numbers they are: what is below 0
      -- is less than all that a `WYVUInteger` can be, and what is not can be made one
      let some op := Cmp.named op | err c.line "no such comparison"
      let (some s, some t) := (inner.tyOf a, inner.tyOf b) | err c.line "the types of this comparison are not clear"
      let (l, r) := (x ++ ".l", x ++ ".r")
      pre := pre ++ [.set s l (← inner.expr s a), .set t r (← inner.expr t b)]
      let (signed, n, m, op) := if t = .u64 then (s, l, r, op) else (t, r, l, op.turned)
      let zero ← inner.expr signed (.int 0)
      pre := pre ++ [.ite (.cmp signed .lt (.var signed n) zero) (.set .bool x (if op.below then .yes else .no))
        (.set .bool x (.ucmp op (.conv signed .u64 (.var signed n)) (.var .u64 m)))]
      inner := { inner with vars := (x, .bool, false) :: inner.vars }
    | .call type "#make" es =>
      let some fs := c.structs.lookup type | err c.line s!"`{type}` is not a struct"
      let tops := c.written type
      unless es.length == tops.length do err c.line s!"`{type}` has {tops.length} fields, and this gives {es.length}"
      for ((f, t, inside), e) in tops.zip es do
        match inside with
        | none => pre := pre ++ [.set t s!"{x}.{f}" (← inner.expr t e)]
        | some n =>
          let (first, c', vs) ← inner.plainFields n e
          pre := pre ++ [first] ++ (← (((c.structs.lookup n).getD []).zip vs).mapM fun ((g, t), v) => return GS.set t s!"{x}.{f}.{g}" (← c'.expr t v))
      inner := inner.holding x type fs
    | .send (.var y) s [] =>
      if s.startsWith "." then
        -- `[text substringToIndex:n].length`
        if let (true, some v) := (s == ".length", inner.strings.lookup y) then
          pre := pre ++ [.set .u64 x (← inner.expr .u64 v.length)]
          inner := { inner with vars := (x, .u64, false) :: inner.vars }
          continue
        let some r := inner.values.find? (·.base == y) | err c.line s!"only a struct has fields; put the result in a variable first"
        if let some n := c.inside? r.type ((s.drop 1).toString.splitOn ".") then
          let fs := (c.structs.lookup n).getD []
          pre := pre ++ fs.map fun (f, t) => .set t s!"{x}.{f}" (.var t s!"{y}{s}.{f}")
          inner := inner.holding x n fs
          continue
        let some (_, t) := r.fields.find? (·.1 == (s.drop 1).toString) | err c.line s!"`{r.type}` has no field `{s.drop 1}`"
        pre := pre ++ [.set t x (.var t (y ++ s))]
        inner := { inner with vars := (x, t, false) :: inner.vars }
        continue
      let (g, c') ← inner.runCall x e
      pre := pre ++ [g]
      inner := c'
    | .call .. | .send .. =>
      let (g, c') ← match ← inner.part x e with
        | some out => pure out
        | none => inner.runCall x e
      pre := pre ++ [g]
      inner := c'
    | .logic and a b =>
      let (a, b) := (← part inner a, ← part inner b)
      pre := pre ++ [a, if and then .ite test b .skip else .ite test .skip b]
      inner := { inner with vars := (x, .bool, false) :: inner.vars }
    | .cond q a b =>
      let some t := inner.tyOf e | err c.line "the type of this `? :` is not clear"
      let arm (c : FCtx) (tag : String) (a : SExpr) : E GS :=
        { c with temp := x ++ tag }.withCalls a fun c a => return .set t x (← c.expr t a)
      let y := x ++ ".if"
      if let .var "#same" := a then
        -- a number that is written out has no type; what is no condition is told by `asked`
        let s ← match inner.tyOf q with | some s => pure s | none => do discard <| inner.asked q; pure .i32
        let was := x ++ ".was"
        let ask ← { inner with temp := x ++ "." }.withCalls q fun c q => return .set s was (← c.expr s q)
        let known := { inner with vars := (was, s, false) :: inner.vars }
        pre := pre ++ [ask, .ite (← known.asked (.var was)) (.set t x (← known.expr t (.var was))) (← arm inner "b" b)]
        inner := { inner with vars := (x, t, false) :: inner.vars }
        continue
      let ask ← { inner with temp := x ++ "." }.withCalls q fun c q => return .set .bool y (← c.asked q)
      pre := pre ++ [ask, .ite (.var .bool y) (← arm inner "a" a) (← arm inner "b" b)]
      inner := { inner with vars := (x, t, false) :: inner.vars }
    | .not a =>
      pre := pre ++ [← part inner a, .ite test (.set .bool x .no) (.set .bool x .yes)]
      inner := { inner with vars := (x, .bool, false) :: inner.vars }
    | .index a i =>
      if let some r := inner.records.find? (·.base == a) then
        pre := pre ++ (← r.fields.mapM fun (f, t) => return .set t s!"{x}.{f}" (← inner.expr t (.index (r.field f) i)))
        inner := inner.holding x r.type (r.fields.map fun (f, t) => (f, t))
      else
        let some t := inner.tyOf e | err c.line s!"`{a}` is not an array"
        pre := pre ++ [.set t x (← inner.expr t e)]
        inner := { inner with vars := (x, t, false) :: inner.vars }
    | .var _ =>
      pre := pre ++ [.set .u64 x (← inner.expr .u64 e)]
      inner := { inner with vars := (x, .u64, false) :: inner.vars }
    | _ => continue
  return (pre, inner)
end

/-! ## Statements -/

/-- The same of what a call returns, too, or of a struct made in place. -/
partial def FCtx.fieldsOf (c : FCtx) (type : String) (e : SExpr) : E (GS × FCtx × List SExpr) := do
  let wrong {α} : E α := if e matches .var "nil" then err c.line s!"there is no `nil`: a `{type}` is always there" else err c.line s!"a `{type}` is needed here: a variable, or an element of an array"
  match e with
  | .call .. | .send .. =>
    let (calls, x, _) := (c.fitted e).pull c.temp 0
    let (pre, inner) ← c.runPulled calls
    let .var y := x | wrong
    let some r := inner.values.find? (·.base == y) | err c.line s!"a `{type}` is needed here, and this call returns none"
    if r.type != type then err c.line s!"this is a `{r.type}`, and a `{type}` is needed here"
    return (pre.foldr .seq .skip, inner, r.fields.map fun (f, _) => .var (r.field f))
  | _ => c.plainFields type e

def FCtx.fresh (c : FCtx) (x : String) : E Unit :=
  if (c.strings.lookup x).isSome || c.records.any (·.base == x) || c.values.any (·.base == x) || (c.vars.lookup x).isSome || (c.consts.lookup x).isSome || c.arrays.any (·.name == x) || c.sig.params.any (·.name == x) then
    err c.line s!"`{x}` is already defined"
  else .ok ()

def closing (pools : Nat) : List GS := (List.range pools).reverse.map .close

/-- A statement with a call where its parts are used more than once, as in `Ball b = balls[[T f]];`: the
    call goes first, into a variable of its own. An assignment works out its right side first, as
    clang does, unless it is a struct. -/
def FCtx.takenApart (c : FCtx) (s : SStmt) : Option (List SStmt) :=
  let runs (e : SExpr) : Bool := !(e.pull c.temp 0).1.isEmpty
  let isRecord (a : String) : Bool := (c.record? a).isSome
  let (x, y) := (s!".one{c.vars.length}", s!".two{c.vars.length}")
  match s with
  | .assign a i add e l =>
    if isRecord a then if runs i then some [.decl .u64 x i l, .assign a (.var x) add e l] else none
    else if !(runs i || add && e.hasCall) then none
    else match (c.arrays.find? (·.name == a)).bind (·.ty.elem) with
      | some t => some [.decl t x (e.fit t) l, .decl .u64 y i l, .assign a (.var y) add (.var x) l]
      | none => none
  | .record type b [.index a i] list l => if isRecord a && runs i then some [.decl .u64 x i l, .record type b [.index a (.var x)] list l] else none
  | .setVar b add (.index a i) l => if isRecord a && runs i then some [.decl .u64 x i l, .setVar b add (.index a (.var x)) l] else none
  | .ret (some (.index a i)) l => if isRecord a && runs i then some [.decl .u64 x i l, .ret (some (.index a (.var x))) l] else none
  | .record "WYVString" b [.call z s [i, n]] list l =>
    if (s == "substringFrom:length:" || s == "stringWithBytes:length:") && (i.hasCall || n.hasCall) then
      if s == "substringFrom:length:" then some [.decl .u64 x i l, .decl .u64 y n l, .record "WYVString" b [.call z s [.var x, .var y]] list l]
      else if i.hasCall then none else some [.decl .u64 y n l, .record "WYVString" b [.call z s [i, .var y]] list l]
    else none
  | .loop iv lo sub hi b l =>
    -- worked out again for each round, as it says
    if !hi.hasCall then none else
    let left : SExpr := if sub = 0 then .var iv else .bin .add (.var iv) (.int sub)
    some [.ite (.bool true) [.decl .u64 iv (.int lo) l, .while (.cmp .lt left hi) b [.setVar iv false (.bin .add (.var iv) (.int 1)) l] l] [] l]
  | _ => none

/-- Does something happen to `x` in these, other than that its elements are read or written? -/
def isCalled (x : String) (b : List SStmt) : Bool :=
  b.any (·.growsIt x) || (b.map (·.mapped fun | .call y _ _ => .var (if headOf y == x then "#called" else "#other") | e => e)).any (·.uses.contains "#called")

/-- `for (int i = 0; i < n; i++)` with a `WYVUInteger` that counts in the place of `i`. An `int` that counts is asked in each round
    if it still fits, which keeps the loop off vectors. Here that is known before the loop: it ends at 2^31 at the latest,
    and where the `int` would have grown past what it can be, the program stops as it would have.
    Not if `i` changes inside, or if what it runs to may. -/
def FCtx.counted (c : FCtx) : SStmt → Option (List SStmt)
  | .ite (.bool true) [.decl .i32 i (.int lo) l, .while (.cmp .lt (.var i') hi) b [.setVar i'' false (.bin .add (.var j) (.int 1)) _] _] [] _ => do
    if i != i' || i != i'' || i != j || lo ≥ 2 ^ 31 then none
    if b.any (·.hasBlock) || b.any (·.sets.contains i) || b.any (·.declares.contains i) then none
    let (at_, to) := (counterName ++ i, ".to." ++ i)
    let b := b.map (·.subst [(i, .cast .i32 (.var at_))])
    let round (to : SExpr) : SStmt := .loop at_ lo 0 to b l
    -- `(int)xs.count` as well: it stops the program at the first test, or never
    match (match hi with | .cast .i32 (.var x) => SExpr.var x | e => e) with
    | .int n => if n < 2 ^ 31 then some [round hi] else none
    | .var x =>
      let array := headOf x
      let ofArray := x == countName array || x == manyOf array || x == lengthName array
      if x.contains '.' && !ofArray then none
      if b.any (·.sets.contains array) || (ofArray && isCalled array b) then none
      match c.tyOf hi with
      | some .i32 => some [.decl .u64 to (.int 0) l, .ite (.cmp .gt hi (.int 0)) [.setVar to false (.cast .u64 hi) l] [] l, round (.var to)]
      | some .u64 =>
        let most : SExpr := .int (2 ^ 31)
        some [.decl .u64 to hi l, .ite (.cmp .gt (.var to) most) [.setVar to false most l] [] l, .decl .u64 at_ (.int lo) l,
          .while (.cmp .lt (.var at_) (.var to)) b [.setVar at_ false (.bin .add (.var at_) (.int 1)) l] l,
          -- there it was `i++` that did not fit
          .ite (.cmp .ge (.var at_) most) [.decl .i32 (".over." ++ i) (.cast .i32 (.var at_)) l] [] l]
      | _ => none
    | _ => none
  | _ => none

/-- The arguments' own calls first, then the call itself. -/
def pulledCall (temp : String) : SExpr → List (String × SExpr) × SExpr
  | .call i s args => let (cs, args, _) := pullAll temp args 0; (cs, .call i s args)
  | .send to s args =>
    let (ct, to, n) := to.pull temp 0
    let (cs, args, _) := pullAll temp args n
    (ct ++ cs, .send to s args)
  | e => ([], e)

def SExpr.isCall : SExpr → Bool | .call .. | .send .. => true | _ => false

def GS.andThen (a : GS) : GS → GS
  | .skip => a
  | b => .seq a b

def SStmt.line : SStmt → Nat
  | .log _ l | .assign _ _ _ _ l | .setVar _ _ _ l | .decl _ _ _ l | .ite _ _ _ l | .while _ _ _ l | .ret _ l | .expr _ l
  | .leave _ l | .record _ _ _ _ l | .records _ _ _ l | .pointer _ _ _ l | .growing _ _ _ l | .pool _ l | .buffer _ _ _ l
  | .loop _ _ _ _ _ l => l

/-- Can it jump out of the block it is in? -/
partial def SStmt.leaves : SStmt → Bool
  | .leave .. => true
  | .ite _ a b _ => a.any (·.leaves) || b.any (·.leaves)
  | .pool b _ => b.any (·.leaves)
  | _ => false

mutual
/-- A loop: while `test`, run `b` and then `step`. The condition is worked out
    into a variable ahead of each round, unless it is a plain expression. -/
partial def FCtx.rounds (c : FCtx) (test : SExpr) (b : List SStmt) (step : GS) : E GS := do
  -- an array never holds more than there is room for: said once here, so that LLVM need not ask
  -- again in each round
  let room := (c.growing.filter fun (g, _) => test.mentions (countName g)).map fun (g, _) =>
    GS.set .u64 ".fits" (.ubin .sub (c.room g) (.var .u64 (countName g)))
  return room.foldr .seq (← c.turns test b step)

partial def FCtx.turns (c : FCtx) (test : SExpr) (b : List SStmt) (step : GS) : E GS := do
  let jumps := b.any (·.leaves)
  let (j, x) := (s!".j{c.depth}", s!".w{c.depth}")
  let inner := { c with depth := c.depth + 1, jump := if jumps then some j else none }
  let plain := ((c.fitted test).pull c.temp 0).1.isEmpty
  if plain && !jumps then
    return .while (← c.asked test) ((← inner.stmts b).andThen step)
  let setJump (v : BitVec 32) : GS := .set .i32 j (.i32 v)
  let ask ← c.withCalls test fun c e => return .set .bool x (← c.asked e)
  -- after a `break` neither the step nor the condition is run
  let next := match step with | .skip => ask | step => .seq step ask
  let next := if jumps then .ite (.icmp .eq (.var .i32 j) (.i32 1)) (.set .bool x .no) next else next
  let round := (← inner.stmts b).andThen next
  let loop := .seq ask (.while (.var .bool x) (if jumps then .seq (setJump 0) round else round))
  return if jumps then .seq (setJump 0) loop else loop

partial def FCtx.stmt (c : FCtx) : SStmt → E (GS × FCtx)
  | .decl t x e line => do
    let c := { c with line }
    c.fresh x
    return (← c.withCalls (e.fit t) fun c e => return .set t x (← c.expr t e), { c with vars := (x, t, true) :: c.vars })
  -- of the type that the value has
  -- what a `switch` is about
  -- strings and structs have their type by now: see `Module.plainly`
  | .record "#auto" x es _ line => do
    let e := es.headD (.int 0)
    let some t := ({ c with line }.tyOf e <|> e.written <|> (SExpr.bin .add e (.int 0)).written) | err line s!"the type of `{x}` is not clear here: write it"
    c.stmt (.decl t x e line)
  | .record "#same" x es _ line => do
    if (({ c with line }.tyOf (es.headD (.int 0))).any GTy.isFloatType) then err line "a `switch` takes a whole number"
    c.stmt (.decl (({ c with line }.tyOf (es.headD (.int 0))).getD .i32) x (es.headD (.int 0)) line)
  | .record type@"WYVString" x es list line => do
    let c := { c with line }
    c.fresh x
    -- a name for (a part of) a variable that may move on stays with what that has now
    let ofOther ← if x.startsWith "." || x.endsWith ".new" then pure false else match es with
      | [e] => pure (((← c.part x e).bind fun (_, c') => c'.strings.lookup x).any (·.bytes.endsWith ".own"))
      | _ => pure false
    if c.resets.contains x || ofOther then
      let new := x ++ ".new"
      let (g, c') ← c.stmt (.record type new es list line)
      let some v := c'.strings.lookup new | err line "a string is needed here"
      let (g', c') ← c'.point x v
      let own := c.ownBytes x
      let c := { c.bound own .u8 true false with arrays := ⟨own, .pointer .u8 true, false⟩ :: c'.arrays.filter fun p => c.arrays.any (·.name == p.name) }
      return (.seq g g', { c with strings := (x, ⟨own, some (.var (x ++ ".start")), .var (x ++ ".length")⟩) :: c.strings
                                  vars := (x ++ ".start", .u64, false) :: (x ++ ".length", .u64, false) :: c.vars })
    let wrong {α} : E α := err line "a string here is a name, `@\"…\"`, `[name substringFrom:i length:n]` or `[WYVString stringWithBytes:array length:n]`"
    let [e] := es | wrong
    let length := x ++ ".length"
    if let some out ← c.part x e then return out
    match e with
      -- a part of something without a name: that gets one
      | .send to "substringFrom:length:" [i, n] =>
        let whole := x ++ ".whole"
        let (g, c) ← c.stmt (.record "WYVString" whole [to] false line)
        let (g', c) ← c.stmt (.record type x [.call whole "substringFrom:length:" [i, n]] list line)
        return (.seq g g', c)
      | _ =>
        unless e.isCall do wrong
        let (calls, e) := pulledCall c.temp (c.fitted e)
        let b := c.bytesOf x
        let g ← c.withPulled calls e fun c e => do
          let d ← c.target e
          unless d.sig.givesString do err line s!"`{d.sig.selector}` does not return a string"
          { c with into := some (b, .u8, c.pools) }.invoke none e
        let c := (c.shared g).naming x b
        return (.seq g (.set .u64 length (.var .u64 (lengthName b))),
          { c with strings := (x, ⟨b, none, .var length⟩) :: c.strings, vars := (length, .u64, false) :: c.vars })
  | .pointer type x e line => do
    let c := { c with line }
    c.fresh x
    if c.sig.contracts.effect.isSome then
      err line (unsupported := true) "a function with an @effect cannot name new arrays yet"
    let length := lengthName x
    let fields := c.structs.lookup type
    let elem := typeNames.lookup type
    if elem.isNone && fields.isNone then err line s!"`{type}` is not a type"
    match e with
    | .call t "alloc:" [n] =>
      unless t == type do err line s!"`{x}` is an array of `{type}`, and this allocates `{t}`"
      let size ← c.withCalls n fun c n => return .set .u64 length (← c.expr .u64 n)
      match elem, fields with
      | some ty, _ => return (.seq size (.alloc c.pools ty x (.var .u64 length)), c.bound x ty false true)
      | none, some fs =>
        let r : Record := { base := x, type, fields := fs }
        let c' := fs.foldl (fun c (f, t) => c.bound (r.field f) t false true) c
        return (.seq size ((fs.map fun (f, t) => GS.alloc c.pools t (r.field f) (.var .u64 length)).foldr .seq .skip),
          { c' with records := r :: c'.records, vars := (length, .u64, false) :: c'.vars })
      | _, _ => err line "no such type"
    | .call t "join:and:" [.var p, .var q] =>
      unless t == type && t == "WYVByte" do err line "only strings can be joined, to an array of `WYVByte`"
      let part (p : String) : E (String × String) := do
        let some v := c.strings.lookup p | err line s!"`{p}` is not a string"
        match v.start, v.length with
        | none, .var n => if c.sig.strings.contains p then return (v.bytes, n) else err line (unsupported := true) "joining strings that were not passed"
        | _, _ => err line (unsupported := true) "joining a part of a string"
      let ((a, an), (b, bn)) := (← part p, ← part q)
      return (.seq (.set .u64 length (.ubin .add (.var .u64 an) (.var .u64 bn))) (.join c.pools x a an b bn), c.bound x .u8 false true)
    | _ =>
      unless e.isCall do err line s!"an array gets its name from `[{growingName}<{type}> arrayWithLength:n]` or from a call that returns one"
      let some ty := elem | err line (unsupported := true) "a returned array of structs"
      let (calls, e) := pulledCall c.temp (c.fitted e)
      let g ← c.withPulled calls e fun c e => do
        let d ← c.target e
        unless d.sig.gives = some ty && !d.sig.givesString do err line s!"`{d.sig.selector}` does not return a `{type} *`"
        { c with into := some (x, ty, c.pools) }.invoke none e
      return (g, (c.shared g).bound x ty false false)
  -- a `const` variable, once it has its value
  | .growing "fixed" x _ _ =>
    let its (y : String) : Bool := y == x || y.startsWith (x ++ ".")
    return (.skip, { c with vars := c.vars.map fun (y, t, set) => (y, t, set && !its y), fixed := x :: c.fixed
                            arrays := c.arrays.map fun p => if its p.name then { p with ty := (p.ty.elem.map (Ty.pointer · true)).getD p.ty } else p })
  | .growing type x room line => do
    let c := { c with line }
    let (room, full) := match room with | .call "#zeros" _ [n] => (n, true) | _ => (room, false)
    let (g, c') ← c.stmt (.pointer type x (.call type "alloc:" [room]) line)
    return (.seq g (.set .u64 (countName x) (if full then .var .u64 (lengthName x) else .u64 0)),
      { c' with growing := (x, type, c.pools) :: c'.growing, vars := (countName x, .u64, false) :: c'.vars })
  | .pool b line => do
    let inner ← { c with line, pools := c.pools + 1 }.stmts b
    return (.seq (.open c.pools) (.seq inner (.close c.pools)), c)
  | .record type x es list line => do
    let c := { c with line }
    c.fresh x
    let some fs := c.structs.lookup type | err line s!"`{type}` is not a struct"
    let r : Record := { base := x, type, fields := fs }
    let vars := (fs.map fun (f, t) => (r.field f, t, true)) ++ c.vars
    if list then
      let tops := c.written type
      unless es.length == tops.length do err line s!"`{type}` has {tops.length} fields, and this gives {es.length}"
      let sets ← (tops.zip es).mapM fun ((f, t, inside), e) => match inside with
        | none => c.withCalls (e.fit t) fun c e => return .set t (r.field f) (← c.expr t e)
        | some n => do
          let (first, inner, vs) ← c.fieldsOf n e
          return .seq first ((← (((c.structs.lookup n).getD []).zip vs).mapM fun ((g, t), v) => return GS.set t (r.field s!"{f}.{g}") (← inner.expr t v)).foldr .seq .skip)
      return (sets.foldr .seq .skip, { c with values := r :: c.values, vars })
    let (first, inner, es) ← match es with
        | [e] => c.fieldsOf type e
        | _ => err line "expected one value"
    let sets ← (fs.zip es).mapM fun ((f, t), e) => inner.withCalls (e.fit t) fun c e => return .set t (r.field f) (← c.expr t e)
    return (.seq first (sets.foldr .seq .skip), { c with values := r :: c.values, vars })
  | .records _ x _ line => err line s!"buffer `{x}` must be declared before the other statements of its function"
  | .setVar x add e line => do
    let c := { c with line }
    if c.fixed.contains ((x.splitOn ".").headD x) then err line s!"`{(x.splitOn ".").headD x}` is `const`"
    if let some old := c.strings.lookup x then
      if add then err line "a string has no `+`; join them with `stringByAppendingString:`"
      if c.sig.strings.contains x then err line s!"cannot assign to parameter `{x}`"
      unless old.bytes == c.ownBytes x do
        err line (unsupported := true) s!"another string for `{x}` from inside this @autoreleasepool" (notes := ["what it is given here could be gone when the pool closes"])
      let new := x ++ ".new"
      let (g, c') ← c.stmt (.record "WYVString" new [e] false line)
      let some v := c'.strings.lookup new | err line "a string is needed here"
      let (g', c') ← c'.point x v
      return (.seq g g', { c with arrays := c'.arrays.filter fun p => c.arrays.any (·.name == p.name) })
    if let some r := c.value? x then
      if add then err line s!"a `{r.type}` has no `+`"
      let (first, inner, es) ← c.fieldsOf r.type e
      let sets ← (r.fields.zip es).mapM fun ((f, t), e) => return .set t (r.field f) (← inner.expr t e)
      return (.seq first (sets.foldr .seq .skip), c)
    match c.vars.lookup x with
    | none => err line s!"`{x}` is not defined"
    | some (_, false) =>
      if c.sig.params.any (·.name == x) then err line s!"`{x}` is a length in @bounds, so it cannot change: use a variable of your own"
      else err line s!"cannot assign to loop variable `{x}`: induction variables are immutable" "WVN072"
    | some (t, true) =>
      return (← c.withCalls (e.fit t) fun c e => return .set t x (← c.expr t (if add then .bin .add (.var x) e else e)), c)
  | .assign a i add e line => do
    let c := { c with line }
    if (c.strings.lookup a).isSome then err line s!"a string does not change; write to an array of `WYVByte`"
    if let some r := c.record? a then
      if add then err line s!"a `{r.type}` has no `+`"
      if i.hasCall then err line (unsupported := true) "a call in the index of a struct: put its result in a variable first"
      let (first, inner, es) ← c.fieldsOf r.type e
      let sets ← (r.fields.zip es).mapM fun ((f, t), e) => do
        let len ← c.array (r.field f) t true
        return .store t (r.field f) len (.var .u64 ".to") (← inner.expr t e)
      return (.seq first (.seq (.set .u64 ".to" (← c.expr .u64 (c.inside a (c.place i)))) (sets.foldr .seq .skip)), c)
    let some t := (c.arrays.find? (·.name == a)).bind (·.ty.elem) | err line s!"`{a}` is not a pointer"
    let len ← c.array a t true
    if i.hasCall || (add && e.hasCall) then
      err line (unsupported := true) "a call beside an array access: put its result in a variable first"
    return (← c.withCalls (e.fit t) fun c e =>
      return .store t a len (← c.expr .u64 (c.inside a (c.place i))) (← c.expr t (if add then .bin .add (.index a i) e else e)), c)
  | .log parts line => do
    let c := { c with line }
    if c.sig.contracts.effect.isSome then
      err line "printing changes the world outside, so a function that prints has no @effect"
    let (calls, es, _) := pullAll c.temp (parts.map fun p => c.fitted p.2) 0
    -- every value is worked out before anything is printed
    let out ← c.withPulled calls (.call "" "" es) fun c _ => do
      let mut c := c
      let mut sets : List GS := []
      let mut prints : List GS := []
      for ((p, _), e, i) in parts.zip (es.zipIdx) do
        let x := s!".p{i}"
        let print (selector : String) (c : FCtx) (args : List SExpr) : E GS := c.call none outputName selector args
        match p with
        | .text => prints := prints ++ [← print "print:" c [e]]
        | .string =>
          c.wants p e
          prints := prints ++ [← print "print:" c [e]]
        | _ =>
          let (set, c') ← c.spelled p e x
          c := c'
          sets := sets ++ [set]
          let (more, wide) : String × List SExpr := match p with
            | .wide _ w _ => ("width:flags:", [.int w, .int p.flags])
            | _ => ("", [])
          prints := prints ++ [← match p.plain with
            | .size => print ("size:" ++ more) c (.var x :: wide)
            | .byte => print ("byte:" ++ more) c (.var x :: wide)
            | .real n => print ("number:places:" ++ more) c (.var x :: .int n :: wide)
            | .hex up => print ("hex:upper:" ++ more) c (.var x :: .bool up :: wide)
            | _ => print ("integer:" ++ more) c (.var x :: wide)]
      return (sets ++ prints).foldr .seq .skip
    return (out, c)
  | .leave stay line => do
    let some j := c.jump | err line s!"`{if stay then "continue" else "break"}` outside a loop"
    return (.set .i32 j (.i32 (if stay then 2 else 1)), c)
  | .buffer _ x _ line => err line s!"buffer `{x}` must be declared before the other statements of its function"
  | .expr (.call x s args) line => do
    let c := { c with line }
    if let some (_, type, level) := c.growing.find? (·.1 == x) then
      c.still x
      let count := countName x
      let set (e : GE .u64) : GS := .set .u64 count e
      match s, args with
      | "addObject:", [e] => return (← c.addTo x type level e, c)
      | "removeAllObjects", [] => return (set (.u64 0), c)
      | "addObjectsFromArray:", [y] => return (← c.addAll x type level y, c)
      | "sort", [] =>
        if (typeNames.lookup type).isNone then err line (unsupported := true) s!"sorting an array of `{type}` by itself; `sortUsingComparator:` takes a block that says how"
        return (← c.call none "WYVSort" s!"{type}:count:" [.var x, .var count], c)
      | "removeLastObject", [] => return (set (.ubin .sub (.var .u64 count) (.u64 1)), c)
      | _, _ => err line s!"an array has `addObject:`, `removeLastObject`, `removeAllObjects` and `sort`, and `{count}`, and `addObjectsFromArray:`; there is no `{s}`"
    if s == "sort" && args.isEmpty then if let some p := c.arrays.find? (·.name == x) then
      c.still x
      let some t := p.ty.elem | err line s!"`{x}` is not an array"
      if p.ty.isConst then err line (if c.isOwnArray x then s!"`{x}` is an `{arrayName}`, which does not change: make it a `{growingName}<…>`, or take a sorted copy" else s!"`{x}` is `const`, so it cannot be sorted")
      let some n := (if (c.levels.lookup x).isSome then some (lengthName x) else c.lens.lookup x) | err line s!"sorting `{x}` needs its length: add @bounds({x}: <length parameter>)"
      if (factors n).isSome then err line (unsupported := true) "sorting an array whose length is a product"
      return (← c.call none "WYVSort" s!"{((typeNames.find? (·.2 == t)).map (·.1)).getD ""}:count:" [.var x, .var (if n.startsWith ".n." then manyOf x else n)], c)
    let args := match c.fitted (.call x s args) with | .call _ _ as => as | _ => args
    let (cs, args, _) := pullAll c.temp args 0
    return (← c.withPulled cs (.call x s args) fun c e => c.invoke none e, c)
  | .expr e line => do
    let c := { c with line }
    let (calls, e, _) := match c.fitted e with
      | .call i s args => let (cs, args, n) := pullAll c.temp args 0; (cs, SExpr.call i s args, n)
      | .send to s args =>
        let (ct, to, n) := to.pull c.temp 0
        let (cs, args, n) := pullAll c.temp args n
        (ct ++ cs, .send to s args, n)
      | e => ([], e, 0)
    return (← c.withPulled calls e fun c e => c.invoke none e, c)
  -- a block, for the names in it
  | .ite (.bool true) a [] line => do
    let here := { c with line }
    match here.counted (.ite (.bool true) a [] line) with
    | some b =>
      if let .decl _ i _ _ :: _ := a then here.fresh i
      return (← here.stmts b, c)
    | none => return (← { c with line }.stmts a, c)
  -- with nothing else to do, one test inside the other says the same without a variable
  | .ite (.logic true p q) a [] line => c.stmt (.ite p [.ite q a [] line] [] line)
  | .ite q a b line => do
    let c := { c with line }
    return (← c.withCalls q fun c' q => return .ite (← c'.asked q) (← c.stmts a) (← c.stmts b), c)
  | .while q b step line => do
    let c := { c with line }
    return (← c.rounds q b (← c.stmts step), c)
  | .loop iv lo sub hi b line => do
    let c := { c with line }
    c.fresh iv
    if hi.hasCall then err line (unsupported := true) "a call in a loop bound: put its result in a variable"
    let inner := { c with vars := (iv, .u64, false) :: c.vars, walked := (walkedBy iv).toList ++ c.walked }
    let left : SExpr := if sub = 0 then .var iv else .bin .add (.var iv) (.int sub)
    let step := GS.set .u64 iv (.ubin .add (.var .u64 iv) (.u64 1))
    let step := if c.marks then marked line step else step
    return (.seq (.set .u64 iv (.u64 (BitVec.ofNat 64 lo))) (← inner.rounds (.cmp .lt left hi) b step), c)
  | .ret none line => do
    if c.sig.ret.isSome then err line s!"this function returns {match c.sig.givesStruct with | some n => if n == boxName then "a string" else s!"a `{n}`" | none => "a value"}"
    if c.sig.gives.isSome then err line s!"this function returns {if c.sig.givesString then "a string" else "an array"}"
    return ((closing c.pools).foldr .seq .ret, c)
  | .ret (some e) line => do
    let c := { c with line }
    let (off, n) := (".ret.off", ".ret.n")
    -- the array must outlive the call: it was passed in, or is from the caller's pool
    let lives (c : FCtx) (x : String) : E Unit := match c.levels.lookup x, c.sig.params.any (·.name == x) with
      | _, true | some 0, _ => .ok ()
      | some _, _ => err line "what a pool holds is gone when it closes: allocate outside it what is to be returned"
      | none, _ => err line s!"`{x}` is a buffer, which is freed on return; use `arrayWithLength:`"
    if c.sig.givesString then
      let (first, v, c) ← match c.view e with
        | some v => pure (GS.skip, v, c)
        | none => do
          let (g, c') ← c.stmt (.record "WYVString" ".out" [e] false line)
          let some v := c'.strings.lookup ".out" | err line "a string is needed here"
          pure (g, v, c')
      let ends := .seq (.set .u64 off (← c.expr .u64 (v.start.getD (.int 0)))) (.set .u64 n (← c.expr .u64 v.length))
      match c.literals.find? (·.2 == v.bytes) with
      | some (text, name) =>
        -- a literal is always there, and gets a name that says so
        let x := ".out" ++ name
        return ((first :: ends :: closing c.pools ++ [GS.lit 0 x text]).foldr .seq (.retp x (sizeName x) off n), c)
      | none =>
        match c.levels.lookup v.bytes with
        | some (_ + 1) => err line "what a pool holds is gone when it closes: make outside it the string that is to be returned"
        | _ => lives c v.bytes
        let some len := c.lens.lookup v.bytes | err line "this string has no known length"
        return ((first :: ends :: closing c.pools).foldr .seq (.retp v.bytes len off n), c)
    if let some t := c.sig.gives then
      if e.isCall then
        if c.pools > 0 then err line "what a pool holds is gone when it closes: allocate outside it what is to be returned"
        let some (type, _) := typeNames.find? (·.2 == t) | err line "no such type"
        let (g, c') ← c.stmt (.pointer type ".out" e line)
        return (.seq g (.seq (.set .u64 off (.u64 0)) (.seq (.set .u64 n (.var .u64 (lengthName ".out"))) (.retp ".out" (sizeName ".out") off n))), c')
      let some (x, start) := e.pointer | err line s!"an array is needed here: its name, that plus an offset, or `[{growingName}<…> arrayWithLength:n]`"
      let some p := c.arrays.find? (·.name == x) | err line s!"`{x}` is not an array"
      unless p.ty.elem = some t do err line s!"`{x}` does not hold {t.show}"
      -- one of its own has no other name once this returns
      if p.ty.isConst && !c.isOwnArray x then err line s!"`{x}` is `const`, and what is returned may be written to"
      if c.records.any fun r => r.names.contains x then err line (unsupported := true) "returning a field of an array of structs"
      lives c x
      let some len := c.lens.lookup x | err line s!"returning `{x}` needs its length: add @bounds({x}: <length parameter>)"
      if (factors len).isSome then err line (unsupported := true) "returning an array whose length is a product"
      let whole : SExpr := .var (if (c.grown x).isSome then countName x else if (c.levels.lookup x).isSome then lengthName x else len)
      let start := start.getD (.int 0)
      if start.hasCall then err line (unsupported := true) "a call in the offset: put its result in a variable first"
      return (.seq (.set .u64 off (← c.expr .u64 start)) (.seq (.set .u64 n (← c.expr .u64 (.bin .sub whole start)))
        ((closing c.pools).foldr .seq (.retp x len off n))), c)
    if let some n := c.sig.givesStruct then
      let fs := (c.structs.lookup n).getD []
      let (first, inner, es) ← c.fieldsOf n e
      let sets ← (fs.zip es).mapM fun ((f, t), e) => return GS.set t s!".value.{f}" (← inner.expr t e)
      let out := fs.map fun (f, t) => (t, s!".value.{f}")
      let last : GS := match out with
        | [(t, x)] => .retv t (.var t x)
        | _ => .hand out.head? [] out.tail
      return ((first :: sets ++ closing c.pools).foldr .seq last, c)
    let some t := c.sig.ret | err line "a `void` function returns no value"
    if c.pools = 0 then return (← c.withCalls e fun c e => return .retv t (← c.expr t e), c)
    -- the value first, as it may come from what the pools hold
    let value ← c.withCalls e fun c e => return .set t ".value" (← c.expr t e)
    return (.seq value ((closing c.pools).foldr .seq (.retv t (.var t ".value"))), c)

/-- `[x addObject:e]`. If there is no room, twice as much is taken from the pool, and what is
    in the array moves there. The room it had is free again when the pool closes. -/
partial def FCtx.addTo (c : FCtx) (x type : String) (level : Nat) (e : SExpr) : E GS := do
  if c.pools != level then
    -- of a dictionary, an array of its own is meant
    err c.line s!"`{(((x.splitOn ".").head!).splitOn "$").head!}` can only grow in the pool it is from, and another is open here" (unsupported := true)
      (notes := ["collect what is to be added, and add it after the inner @autoreleasepool"])
  let (count, room) := (GE.var .u64 (countName x), c.room x)
  -- the elements' parts: the array, a variable for the new value
  let (parts, value) ← match c.records.find? (·.base == x) with
    | some q => do
      let (first, inner, es) ← c.fieldsOf type e
      let parts := q.fields.map fun (f, t) => (q.field f, ".new." ++ f, t)
      let sets ← (parts.zip es).mapM fun ((_, v, t), e) => return GS.set t v (← inner.expr t e)
      pure (parts, GS.seq first (sets.foldr .seq .skip))
    | none => do
      let some t := typeNames.lookup type | err c.line s!"`{type}` is not a type"
      pure ([(x, ".new." ++ t.show, t)], ← c.withCalls e fun c e => return .set t (".new." ++ t.show) (← c.expr t e))
  let grow := GS.set .u64 (lengthName x) (.ubin .add (.ubin .mul room (.u64 2)) (.u64 8)) ::
    parts.map fun (a, _, t) => GS.grow c.pools t a (lengthName x)
  let put := (parts.map fun (a, v, t) => GS.store t a (sizeName a) count (.var t v)).foldr .seq .skip
  -- in each branch by itself: where there was room, it need not be checked again
  return [value, .ite (.ucmp .ge count room) (grow.foldr .seq put) put,
    .set .u64 (countName x) (.ubin .add count (.u64 1))].foldr .seq .skip

/-- `[x addObjectsFromArray:y]`: room for all of them at once, then a copy. `y` may be a string. -/
partial def FCtx.addAll (c : FCtx) (x type : String) (level : Nat) (y : SExpr) : E GS := do
  if c.pools != level then
    err c.line s!"`{(((x.splitOn ".").head!).splitOn "$").head!}` can only grow in the pool it is from, and another is open here" (unsupported := true)
  let some t := typeNames.lookup type | err c.line (unsupported := true) s!"adding many `{type}` at once"
  let (from', many) ← match c.view y, y with
    | some v, _ => pure (match v.start with | none => SExpr.var v.bytes | some s => .bin .add (.var v.bytes) s, v.length)
    | none, .var a => pure (.var a, .var (manyOf a))
    -- a part of another array: see `partOf`
    | none, .bin .add (.var a) (.bit .wadd start many) => pure (.bin .add (.var a) start, many)
    | none, _ => err c.line s!"the name of an array is needed here"
  let (count, room, all) := (GE.var .u64 (countName x), c.room x, GE.var .u64 ".all")
  let inner := { c with vars := (".was", .u64, false) :: (".many", .u64, false) :: c.vars }
  return [.set .u64 ".many" (← c.expr .u64 many), .set .u64 ".was" count, .set .u64 ".all" (.ubin .add count (.var .u64 ".many")),
    .ite (.ucmp .gt all room) (.seq (.set .u64 (lengthName x) (.ubin .add room all)) (.grow c.pools t x (lengthName x))) .skip,
    .set .u64 (countName x) all,
    ← inner.call none "WYVCopy" s!"{t.word}:to:count:" [from', .bin .add (.var x) (.var ".was"), .var ".many"]].foldr .seq .skip

partial def FCtx.stmts (c : FCtx) : List SStmt → E GS
  | [] => .ok .skip
  | s :: ss => do
    if let some first := c.takenApart s then return ← c.stmts (first ++ ss)
    let (a, c') ← c.stmt s
    let a := if c.marks then marked s.line a else a
    if ss.isEmpty then return a
    let rest ← c'.stmts ss
    match s.leaves, c.jump with
    | true, some j => return .seq a (.ite (.icmp .eq (.var .i32 j) (.i32 0)) rest .skip)
    | _, _ => return .seq a rest
end

/-- Does every path return? -/
def GS.ends : GS → Bool
  | .ret | .retv .. | .retp .. | .hand .. => true
  | .seq a b => a.ends || b.ends
  | .ite _ a b => a.ends && b.ends
  | _ => false

/-- The same, handing back these arrays wherever it returns. -/
def GS.handing (xs : List (String × String)) : GS → GS
  | .seq a b => .seq (a.handing xs) (b.handing xs)
  | .ite c a b => .ite c (a.handing xs) (b.handing xs)
  | .while c b => .while c (b.handing xs)
  | .ret => .hand none xs []
  | .retv t e => .seq (.set t ".value" e) (.hand (some (t, ".value")) xs [])
  | .hand v _ more => .hand v xs more
  | s => s

def elabFn (columnar : List String) (structs : List (String × Fields)) (parts : List (String × String × String)) (layouts : List (String × List Nat × Nat)) (consts : List (String × SExpr)) (callees : List Callee) (iface symbol : String) (s : Sig) (body : List SStmt) (line : Nat) (marks : Bool := false) : E Fn := do
  let k := s.contracts
  if k.vectorize.isSome || k.airborne || !k.limits.isEmpty then
    err line (unsupported := true)
      "@vectorize, @limit and @profile apply to kernels, and this uses more than a kernel may"
      (notes := if s.shape.any (fun (_, r) => r.any fun r => !columnar.contains r.type) then
        ["a kernel takes structs with @layout(columns), and works on their `float` fields"] else [])
  unless k.aligns.isEmpty do err line (unsupported := true) "@align is for kernels so far, and this uses more than a kernel may"
  -- a parameter is a variable like any other, but for a length, which the checks go by
  let isLength (x : String) : Bool := k.bounds.any fun (_, n) => n == x || (factors n).any fun (a, b) => a == x || b == x
  let vars := s.params.filterMap fun p => p.ty.scalar.map fun t => (p.name, t, !isLength p.name && !p.name.contains '.')
  let mut c : FCtx := { callees, sig := s, vars, line, consts, lens := k.bounds, structs, parts, columnar, marks := marks && k.accel.isNone,
                        records := s.shape.filterMap fun (x, r) => if s.values.contains x then none else r
                        values := s.shape.filterMap fun (x, r) => if s.values.contains x then r else none
                        strings := s.strings.map fun x => (x, ⟨x ++ ".bytes", none, .var (x ++ ".length")⟩)
                        arrays := s.params.filter (·.ty.elem.isSome) }
  -- buffers come first; their lengths may use the parameters
  let mut bufs : List Buf := []
  let mut rest := body
  while (match rest with | .buffer .. :: _ | .records .. :: _ => true | _ => false) do
    if let .records type x len bline :: tail := rest then
      c := { c with line := bline }
      c.fresh x
      let some fs := structs.lookup type | err bline s!"`{type}` is not a struct"
      if len.hasCall || len.readsArray then err bline "a buffer's length may use only the function's parameters"
      let r : Record := { base := x, type, fields := fs }
      for (f, t) in fs do
        let b : Buf := { name := r.field f, elem := t, len := ← c.expr .u64 len }
        bufs := bufs ++ [b]
        c := { c with arrays := c.arrays ++ [⟨b.name, .pointer t false, true⟩], lens := c.lens ++ [(b.name, b.size)] }
      c := { c with records := c.records ++ [r] }
      rest := tail
      continue
    let .buffer ty x len bline :: tail := rest | break
    c := { c with line := bline }
    c.fresh x
    if len.hasCall || len.readsArray then err bline "a buffer's length may use only the function's parameters"
    let b : Buf := { name := x, elem := ty, len := ← c.expr .u64 len }
    bufs := bufs ++ [b]
    let pty : Ty := .pointer ty false
    c := { c with arrays := c.arrays ++ [⟨x, pty, true⟩], lens := c.lens ++ [(x, b.size)] }
    rest := tail
  -- the literals: constants, each once
  for (text, i) in (rest.flatMap (·.literals)).eraseDups.zipIdx do
    let b : Buf := { name := s!".text{i}", elem := .u8, len := .u64 (BitVec.ofNat 64 text.length), data := text }
    bufs := bufs ++ [b]
    c := { c with arrays := c.arrays ++ [⟨b.name, .pointer .u8 true, false⟩], lens := c.lens ++ [(b.name, b.size)]
                  literals := c.literals ++ [(text, b.name)] }
  -- somewhere to put a struct from a variable, for the types that turn out to need it
  for (type, fs) in structs do
    let r : Record := { base := oneOf type, type, fields := fs }
    c := { c with records := c.records ++ [r]
                  arrays := c.arrays ++ fs.map fun (f, t) => ⟨r.field f, .pointer t false, true⟩
                  lens := c.lens ++ r.names.map fun x => (x, ".n." ++ x) }
  -- the arrays it can grow get a name that can move, and all but the callers' own checks see
  -- only that
  let mut first : List GS := []
  let mut hands : List (String × String) := []
  for (x, type) in s.grows do
    c.fresh x
    let own : List (String × GTy × String) := match typeNames.lookup type, structs.lookup type with
      | some t, _ => [(x, t, placeOf x)]
      | none, some fs => fs.map fun (f, t) => (s!"{x}.{f}", t, s!"{placeOf x}.{f}")
      | none, none => []
    for (y, t, from') in own do
      c := c.bound y t false false
      first := first ++ [.name 0 t y from' (roomOf x)]
      hands := hands ++ [(y, countName x)]
    if let some fs := structs.lookup type then c := { c with records := { base := x, type, fields := fs } :: c.records }
    first := first ++ [.set .u64 (countName x) (.var .u64 (filledOf x))]
    c := { c with growing := (x, type, 0) :: c.growing, vars := (countName x, .u64, false) :: c.vars }
  c := { c with resets := rest.flatMap (·.resets) }
  let b ← c.stmts rest
  let b := if hands.isEmpty then b else
    first.foldr .seq (if s.ret.isSome then b.handing hands else .seq (b.handing hands) (.hand none hands []))
  let used := b.calls.flatMap fun k => k.args.filterMap fun | .ptr x _ => some x | _ => none
  for (type, fs) in structs do
    let r : Record := { base := oneOf type, type, fields := fs }
    if used.any r.names.contains then
      bufs := bufs ++ fs.map fun (f, t) => { name := r.field f, elem := t, len := .u64 1 }
    else c := { c with records := c.records.filter (·.base != r.base) }
  for (type, x) in (rest.flatMap (·.allocated)).eraseDups do
    if let some fs := structs.lookup type then c := { c with records := c.records ++ [{ base := x, type, fields := fs }] }
  if (s.ret.isSome || s.gives.isSome) && !b.ends && !body.getLast?.any (·.goesOn) then err line "not every path returns a value"
  let fn : Fn := { iface, selector := s.selector, symbol, params := s.params, ret := s.ret, gives := s.gives, hands, also := s.also,
                   effect := k.effect.map fun e => (e.reads, e.writes), bounds := k.bounds, bufs, body := b,
                   accel := k.accel, threads := k.threads, peak := k.peak, records := c.records.map fun r => { r with columns := columnar.contains r.type, layout := layouts.lookup r.type }, line }
  unless fn.bindsOk do
    err line "two arrays here have one name, but another type or another pool; give one of them a name of its own"
  unless fn.returnsOk do
    err line "a returned array may lead into a buffer of this function, which is freed on return; use `arrayWithLength:` for it"
  if fn.accel.isSome && fn.toSme?.isNone && fn.toScan?.isNone then
    let (what, notes) := if fn.accel = some .outer then ("outer product", [
        "@bounds(a: depth * rows, b: depth * columns, c: rows * stride), with `c` `restrict`, and",
        "for p < depth, for i < rows, for j < columns:",
        "  c[i * stride + column + j] = fma(a[p * rows + i], b[p * columns + j], c[i * stride + column + j]);"])
      else if fn.accel = some .product then ("matrix product", [
        "@bounds(a: rows * inner, b: inner * columns, c: rows * columns), with `c` `restrict`, and",
        "for i < rows, for j < columns:",
        "  float sum = 0.0f;",
        "  for p < inner: sum = fma(a[i * inner + p], b[p * columns + j], sum);",
        "  c[i * columns + j] = sum;"])
      else if fn.accel = some .scan ∨ fn.accel = some .near ∨ fn.accel = some .order then ("scan", [
        "@bounds(a: n, b: n) on arrays of WYVByte, and no more than this, with one or more tests:",
        "  for (WYVUInteger i = 0; i < n; i++) { if (a[i] == c && a[i] != b[i]) { return i; } }", "  return n;"])
      else ("transposition", [
        "@bounds(a: rows * columns, out: columns * rows), with `out` `restrict`, and",
        "for p < columns, for i < rows:", "  out[p * rows + i] = a[i * columns + p];"])
    .error [{ code := "WVN081", line, msg := s!"{what} required, but these are not the loops of one", notes }]
  if let some g := fn.peak then
    if fn.toProduct?.isNone then
      err g.line (unsupported := true) "@peak is for a kernel that is one loop over a parameter, and for a function with @product"
    if g.size.any (· > 4096) then err g.line "@peak measures products of at most 4096 rows and columns"
  if fn.threads > 1 && !(fn.toProduct?.any (·.u.divides)) then
    .error [{ code := "WVN081", line, msg := "the rows cannot be shared out among threads here", notes := [
      "each thread gets fewer rows: their number needs a parameter to itself, which is not also that of the columns",
      "`a`, `b` and `c` have to be three parameters"] }]
  return fn

end Wyve
