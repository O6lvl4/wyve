import Wyve.Own
import Wyve.Exp
/-! What Objective-C lets one leave out where a value is written: a struct gets a value for every field. -/
namespace Wyve

/-- One value for each field of a `type`: those that are given, in their order or by name, and zero for the others. -/
partial def Module.filled (m : Module) (type : String) (es : List SExpr) : List SExpr :=
  match m.structs.lookup type with
  | none => es
  | some fields =>
    let inside (f : String) := (m.parts.find? fun (n, g, _) => n == type && g == f).map (·.2.2)
    let value (f : String) (e : SExpr) : SExpr := match e, inside f with
      | .call n "#make" es, some inner => if n == bracesName then .call inner "#make" (m.filled inner es) else e
      | e, _ => e
    let zero (f : String) (t : GTy) : SExpr := match inside f with
      | some "WYVString" => .string []
      | some inner => if inner.startsWith "[" then .int 0 else .call inner "#make" (m.filled inner [])
      | none => blankOf t
    let names := fields.map (·.1)
    let rec place (at_ : Nat) (known : List (String × SExpr)) : List SExpr → Option (List (String × SExpr))
      | [] => some known
      | .call n "#make" [e] :: es =>
        if !n.startsWith namedField then names[at_]?.bind fun f => place (at_ + 1) ((f, .call n "#make" [e]) :: known) es
        else (names.findIdx? (· == (n.drop namedField.length).toString)).bind fun k => place (k + 1) ((names[k]!, e) :: known) es
      | e :: es => names[at_]?.bind fun f => place (at_ + 1) ((f, e) :: known) es
    -- `{0}` is C's way to say that all of it is zero, whatever comes first
    match place 0 [] (if es matches [.int 0] then [] else es) with
    -- too many, or a name that is not there: it is told where the struct is made
    | none => es
    | some known => fields.map fun (f, t) => ((known.lookup f).map (value f)).getD (zero f t)

def Module.filling (m : Module) (b : List SStmt) : List SStmt :=
  let make (e : SExpr) : SExpr := match e with
    | .call type "#make" es => .call type "#make" (m.filled type es)
    | e => e
  -- first from the outside, as only there it is known what the braces inside are for
  let rec stmts (n : Nat) (b : List SStmt) : List SStmt := match n with
    | 0 => b
    | n + 1 => b.map fun s => match s with
      | .record t x es true l => .record t x (m.filled t es) true l
      | .ite c x y l => .ite c (stmts n x) (stmts n y) l
      | .while c x y l => .while c (stmts n x) (stmts n y) l
      | .pool x l => .pool (stmts n x) l
      | .loop i lo k hi x l => .loop i lo k hi (stmts n x) l
      | s => s
  (stmts 64 b).map (·.mapped make)

/-- `[WYVArray<int> arrayWithLength:n]` and `@[1, 2]` have a `count` like any array. -/
partial def SStmt.pointers : SStmt → List String
  -- one of strings has only a `count`
  | .pointer t x _ _ => if t.endsWith "WYVString" then [] else [x]
  | .ite _ a b _ => (a ++ b).flatMap (·.pointers)
  | .while _ a b _ => (a ++ b).flatMap (·.pointers)
  | .pool b _ | .loop _ _ _ _ b _ => b.flatMap (·.pointers)
  | _ => []

/-- What the names in reach hold: the name of a struct, or `WYVString`. An array goes by what is in it. -/
abbrev Holds := List (String × String)

/-- `[b x]` is `b.x`, and `b.twice` is `[b twice]`, whichever of the two `b` has. -/
def Module.either (m : Module) (env : Holds) (e : SExpr) : SExpr :=
  let field (type f : String) := ((m.structs.lookup type).getD []).any (·.1 == f)
  let method (type f : String) := (m.ifaces.any fun (n, sigs, _) => n == type && sigs.any fun s => s.method && s.selector == f) ||
    m.extensions.any fun (n, sigs, _) => n == type && sigs.any fun s => s.method && s.selector == f
  -- those that are only in an @implementation, too
  let method (type f : String) := method type f || m.impls.any fun (n, defs, _) => n == type && defs.any fun (s, _) => s.method && s.selector == f
  let has (type f : String) := (m.ifaces ++ m.extensions).any fun (n, sigs, _) => n == type && sigs.any (·.selector == f)
  match e with
  | .call x f [] => 
    if f == "new" && (m.structs.lookup x).isSome && (env.lookup x).isNone && !has x "new" then
      let zeros := SExpr.call x "#make" (m.filled x [])
      if method x "init" then .send zeros "init" [] else zeros
    else match env.lookup x with
    | some type => if field type f && !method type f then .var s!"{x}.{f}" else e
    | none => e
  -- `[[Ball alloc] init]` and `[Ball new]`, without an `init` of its own, are a struct of zeros
  | .send (.call t "#make" es) "init" [] => if (m.structs.lookup t).isSome && !method t "init" then .call t "#make" es else e
  | .send (.index a i) f [] => match env.lookup a with
    | some type => if field type f && !method type f then .index s!"{a}.{f}" i else e
    | none => e
  | .var p => match p.splitOn "." with
    | [x, f] => match env.lookup x with
      | some type => if !field type f && method type f then .call x f [] else e
      | none => e
    | _ => e
  | e => e

/-- What `__auto_type` stands for if `e` is a string or a struct. The types of numbers are only known later. -/
def Module.typeOfMade (m : Module) (env : Holds) (e : SExpr) : Option String :=
  let given (t s : String) : Option String :=
    let sigs : List Sig := (m.ifaces ++ m.extensions).flatMap fun (n, sigs, _) => if n == t || env.lookup t == some n then sigs else []
    (sigs.find? (·.selector == s)).bind fun s => if s.givesString then some "WYVString" else s.givesStruct
  let known : Option String := match e with
    | .string _ => some "WYVString"
    | .var y => env.lookup y
    | .index a _ => env.lookup a
    | .send (.call t "#make" _) s _ => if s.startsWith "init" then some t else none
    | .call t "#make" _ | .call t "new" [] => some t
    | .call t s _ => given t s
    | _ => none
  known.filter fun t => t == "WYVString" || (m.structs.lookup t).isSome

/-- The statements of a method. `gives`: it returns a string or a struct, which are no values that a machine chooses between, so
    that `c ? a : b` of them is an `if`. -/
partial def Module.plainly (m : Module) (gives : Bool) (env : Holds) : List SStmt → List SStmt
  | [] => []
  | s :: ss =>
    let holds (x : String) : Bool := (env.lookup x).any fun t => t == "WYVString" || (m.structs.lookup t).isSome
    let go := m.plainly gives env
    let setter (type sel : String) : Option String := do
      if !sel.startsWith "set" || !sel.endsWith ":" then none
      let f := ((sel.drop 3).dropEnd 1).toString
      let f := f.decapitalize
      if (m.ifaces.any fun (n, sigs, _) => n == type && sigs.any (·.selector == sel)) then none
      if ((m.structs.lookup type).getD []).any (·.1 == f) then some f else none
    -- does `xs[i]`, or `xs[i].name`, hold a string or a struct?
    let elementHolds (a : String) : Bool := match a.splitOn "." with
      | x :: fs => (env.lookup x).any fun t => (fs.foldl (fun t f => t.bind fun t => (m.parts.find? fun (n, g, _) => n == t && g == f).map (·.2.2)) (some t)).any fun t =>
        t == "WYVString" || (m.structs.lookup t).isSome
      | [] => false
    let set (x : String) (c a b : SExpr) (l : Nat) := go [.ite c [.setVar x false a l] [.setVar x false b l] l]
    let s := match s with
      | .record "#auto" x [e] k l => match m.typeOfMade env e with | some t => SStmt.record t x [e] k l | none => s
      | s => s
    let s' : List SStmt := match s.mappedHere (m.either env) with
      | .record t x [.cond c a b] false l =>
        (if t == "WYVString" then .record t x [.string []] false l else .record t x (m.filled t []) true l) ::
          m.plainly gives ((x, t) :: env) [.ite c [.setVar x false a l] [.setVar x false b l] l]
      | .setVar x false (.cond c a b) l => if holds x then set x c a b l else [.setVar x false (.cond c a b) l]
      | .assign x i false (.cond c a b) l => if elementHolds x then go [.ite c [.assign x i false a l] [.assign x i false b l] l] else [.assign x i false (.cond c a b) l]
      | .ret (some (.cond c a b)) l => if gives then go [.ite c [.ret (some a) l] [.ret (some b) l] l] else [.ret (some (.cond c a b)) l]
      | .expr (.call x sel [e]) l => match (env.lookup x).bind (setter · sel) with
        | some f => [.setVar s!"{x}.{f}" false e l]
        | none => [.expr (.call x sel [e]) l]
      | .expr (.send (.index a i) sel [e]) l => match (env.lookup a).bind (setter · sel) with
        | some f => [.assign s!"{a}.{f}" i false e l]
        | none => [.expr (.send (.index a i) sel [e]) l]
      | .log ps l =>
        let chosen := ps.zipIdx.filterMap fun ((p, e), k) => if p.plain == .string && e matches .cond .. then some (s!".said{k}", e, k) else none
        if chosen.isEmpty then [.log ps l] else
        [.ite (.bool true) (m.plainly gives env (chosen.map fun (x, e, _) => .record "WYVString" x [e] false l) ++
          [.log (ps.zipIdx.map fun ((p, e), k) => (p, ((chosen.find? (·.2.2 == k)).map fun (x, _, _) => SExpr.var x).getD e)) l]) [] l]
      | .ite c a b l => [.ite c (go a) (go b) l]
      | .while c b u l => [.while c (go b) (go u) l]
      | .pool b l => [.pool (go b) l]
      | .loop i lo k hi b l => [.loop i lo k hi (go b) l]
      | s => [s]
    let here := match s with
      | .record t x _ _ _ | .records t x _ _ | .pointer t x _ _ | .growing t x _ _ => if t == "frozen" || t == "fixed" || t == "#same" then [] else [(x, structIn t)]
      | .decl _ x _ _ | .buffer _ x _ _ => [(x, "")]
      | _ => []
    s' ++ m.plainly gives (here ++ env) ss

/-- In an `init` there always is a `self`, made of zeros by `alloc`: `self = [super init]` does nothing, and `if (self)` is so. -/
partial def startingSelf : List SStmt → List SStmt
  | [] => []
  | s :: ss =>
    let nil : SExpr → Bool | .var "nil" => true | _ => false
    let here := match s with
      | .setVar "self" false (.call "super" "init" []) _ | .expr (.call "super" "init" []) _ => []
      | .ite c a b l =>
        let there : Option Bool := match c with
          | .var "self" => some true
          | .not (.var "self") => some false
          | .cmp .ne (.var "self") e => if nil e then some true else none
          | .cmp .eq (.var "self") e => if nil e then some false else none
          | _ => none
        match there with
        | some yes => [.ite (.bool true) (startingSelf (if yes then a else b)) [] l]
        | none => [.ite c (startingSelf a) (startingSelf b) l]
      | s => [s]
    here ++ startingSelf ss

def Module.surfaced (m names : Module) : Module :=
  { m with impls := m.impls.map fun ((n, defs, l) : String × List (Sig × List SStmt) × Nat) => (n, defs.map fun ((d, b) : Sig × List SStmt) =>
    let b := if d.method && d.selector.startsWith "init" && d.givesStruct == some n then startingSelf b else b
    let arrays := b.flatMap (·.pointers)
    let b := if arrays.isEmpty then b else b.map (·.renamed fun x => match x.splitOn "." with | [a, "count"] => if arrays.contains a then a ++ ".length" else x | _ => x)
    let env := d.params.filterMap fun p => match p.ty with | .record t _ _ => some (p.name, structIn t) | _ => none
    let env := if d.method then ("self", n) :: env else env
    (d, names.plainly (d.givesString || d.givesStruct.isSome) env (names.filling b)), l) }

end Wyve
