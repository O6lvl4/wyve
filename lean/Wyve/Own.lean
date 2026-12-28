import Wyve.Blocks
/-! The two ways in which Objective-C keeps a property for the methods of its type: `_x` in a method
    is the `x` of `self`, and what is `readonly` can only be changed by that name. -/
namespace Wyve

/-- With `f` for every name of a variable, also in front of its fields. -/
partial def SExpr.renamed (f : String → String) (e : SExpr) : SExpr :=
  let go := SExpr.renamed f
  match e with
  | .var x => .var (f x)
  | .index a i => .index (f a) (go i)
  | .bin op a b => .bin op (go a) (go b)
  | .bit op a b => .bit op (go a) (go b)
  | .logic k a b => .logic k (go a) (go b)
  | .cmp k a b => .cmp k (go a) (go b)
  | .rem a b => .rem (go a) (go b)
  | .neg a => .neg (go a)
  | .not a => .not (go a)
  | .cast t a => .cast t (go a)
  | .fma a b c => .fma (go a) (go b) (go c)
  | .cond a b c => .cond (go a) (go b) (go c)
  | .call i s as => .call (f i) s (as.map go)
  | .send x s as => .send (go x) s (as.map go)
  | .block ps body l => .block ps (body.flatMap fun t => match t.kind with
      | .ident x => match (f x).splitOn "." with
        | [y, z] => [{ t with kind := .ident y }, { t with kind := .sym "." }, { t with kind := .ident z }]
        | _ => [t]
      | _ => [t]) l
  | .int _ | .float _ | .double _ | .string _ | .bool _ => e

partial def SStmt.renamed (f : String → String) : SStmt → SStmt
  | .log ps l => .log (ps.map fun (p, e) => (p, e.renamed f)) l
  | .assign a i add e l => .assign (f a) (i.renamed f) add (e.renamed f) l
  | .setVar x add e l => .setVar (f x) add (e.renamed f) l
  | .decl t x e l => .decl t x (e.renamed f) l
  | .ite c a b l => .ite (c.renamed f) (a.map (·.renamed f)) (b.map (·.renamed f)) l
  | .while c b s l => .while (c.renamed f) (b.map (·.renamed f)) (s.map (·.renamed f)) l
  | .ret e l => .ret (e.map (·.renamed f)) l
  | .expr e l => .expr (e.renamed f) l
  | .leave s l => .leave s l
  | .record t x es k l => .record t x (es.map (·.renamed f)) k l
  | .records t x n l => .records t x (n.renamed f) l
  | .pointer t x e l => .pointer t x (e.renamed f) l
  | .growing t x e l => .growing t x (e.renamed f) l
  | .pool b l => .pool (b.map (·.renamed f)) l
  | .buffer t x n l => .buffer t x (n.renamed f) l
  | .loop i lo k hi b l => .loop i lo k (hi.renamed f) (b.map (·.renamed f)) l

/-- The struct in `growing Ball`, `reading Ball` or `Ball`. -/
def structIn (type : String) : String := (type.splitOn " ").getLast?.getD type

/-- The blocks in an expression, with their parameters. -/
partial def SExpr.blocksIn : SExpr → List (List (String × String) × List Tok)
  | .block ps body _ => [(ps, body)]
  | .index _ a | .neg a | .not a | .cast _ a => a.blocksIn
  | .bin _ a b | .bit _ a b | .logic _ a b | .cmp _ a b | .rem a b => a.blocksIn ++ b.blocksIn
  | .fma a b c | .cond a b c => a.blocksIn ++ b.blocksIn ++ c.blocksIn
  | .call _ _ as => as.flatMap (·.blocksIn)
  | .send x _ as => x.blocksIn ++ as.flatMap (·.blocksIn)
  | _ => []

/-- The property that may only be read on the way of `p.a.b`, whose first name is a variable. -/
def Module.lockedOn (m : Module) (env : List (String × String)) (path : String) : Option (String × String) :=
  match path.splitOn "." with
  | x :: fields =>
    let rec walk (type : String) : List String → Option (String × String)
      | [] => none
      | f :: fs => if m.readonly.contains (type, f) then some (type, f) else
        match m.parts.find? fun (n, g, _) => n == type && g == f with
        | some (_, _, inner) => walk inner fs
        | none => none
    (env.lookup x).bind (walk · fields)
  | [] => none

/-- Nothing in here gives a value to a property that is `readonly`. `env` has the variables that hold structs. -/
partial def Module.keeps (m : Module) (env : List (String × String)) : List SStmt → E Unit
  | [] => return ()
  | s :: ss => do
    let set (x : String) (line : Nat) : E Unit := do
      if let some (type, f) := m.lockedOn env x then
        throw [{ msg := s!"`{f}` of `{type}` is `readonly`", line, notes := [s!"a method of `{type}` changes it as `_{f}`"] }]
    let es (es : List SExpr) : E Unit := do
      for (ps, body) in es.flatMap (·.blocksIn) do
        -- a mistake in the block itself is told where blocks are turned to functions
        if let .ok (b, _) := parseStmts.run body then m.keeps (ps.map (fun (t, x) => (x, structIn t)) ++ env) b
    match s with
    | .log ps _ => es (ps.map (·.2))
    | .assign a i _ e l => set a l; es [i, e]
    | .setVar x _ e l => set x l; es [e]
    | .decl _ _ e _ | .expr e _ | .records _ _ e _ | .pointer _ _ e _ | .growing _ _ e _ | .buffer _ _ e _ => es [e]
    | .ret e _ => es e.toList
    | .record _ _ vs _ _ => es vs
    | .ite c a b _ => es [c]; m.keeps env a; m.keeps env b
    | .while c b u _ => es [c]; m.keeps env b; m.keeps env u
    | .pool b _ => m.keeps env b
    | .loop _ _ _ hi b _ => es [hi]; m.keeps env b
    | .leave .. => pure ()
    let here := match s with
      | .record t x _ _ _ | .records t x _ _ | .pointer t x _ _ | .growing t x _ _ =>
        if t == "frozen" || t == "fixed" then [] else [(x, structIn t)]
      | .decl _ x _ _ | .buffer _ x _ _ => [(x, "")]
      | _ => []
    m.keeps (here ++ env) ss

/-- After this, no name begins with the `_` of a property, and `readonly` has been seen to. -/
def Module.owned (m : Module) : E Module := do
  for (n, _) in m.readonly do
    if m.columnar.contains n then
      let line := ((m.ifaces.lookup n).map (·.2)).getD 1
      throw [{ msg := "`readonly` in a struct with `@layout(columns)`", line, unsupported := true }]
  let impls ← m.impls.mapM fun ((n, defs, l) : String × List (Sig × List SStmt) × Nat) => do
    let fields := ((m.structs.lookup n).getD []).map (·.1)
    let defs ← defs.mapM fun ((d, b) : Sig × List SStmt) => do
      unless m.readonly.isEmpty do
        let env := d.params.filterMap fun p => match p.ty with | .record t _ _ => some (p.name, structIn t) | _ => none
        m.keeps (if d.method then ("self", n) :: env else env) b
      let mine := d.params.map (·.name) ++ b.flatMap (·.declares)
      let own (x : String) : String := match x.splitOn "." with
        | y :: rest => if y.startsWith "_" && !mine.contains y && fields.contains (y.drop 1).toString then ".".intercalate ("self" :: (y.drop 1).toString :: rest) else x
        | [] => x
      return (d, if d.method && !fields.isEmpty then b.map (·.renamed own) else b)
    return (n, defs, l)
  return { m with impls }

end Wyve
