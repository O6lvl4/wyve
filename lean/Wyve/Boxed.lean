import Wyve.Exp
/-! A dictionary of strings is one of structs that have a string and nothing else: `d[key]` is `d[key].$is`. So what is
    known of strings in structs holds here as well, and nothing after this knows of such a dictionary. -/
namespace Wyve

/-- With `d[key]` as the string in there, for the dictionaries `ds`. What is so already stays as it is, as the bodies of
    blocks are read later than the rest. -/
partial def SExpr.boxed (ds : List String) (e : SExpr) : SExpr :=
  let go := SExpr.boxed ds
  match e with
  | .index a i => .index (boxedPath ds a) (go i)
  | .call d "valueAtIndex:" [i] => if ds.contains d then .send (.call d "valueAtIndex:" [go i]) ("." ++ boxField) [] else .call d "valueAtIndex:" [go i]
  | .send (.call d "valueAtIndex:" [i]) s as =>
    let there : SExpr := .call d "valueAtIndex:" [go i]
    if !ds.contains d then .send there s (as.map go)
    else if s == "." ++ boxField || s.startsWith s!".{boxField}." then .send there s (as.map go)
    else if s.startsWith "." then .send there s!".{boxField}{s}" (as.map go)
    else .send (.send there ("." ++ boxField) []) s (as.map go)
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
  | .call i s as => .call i s (as.map go)
  | .send x s as => .send (go x) s (as.map go)
  | .block .. | .int _ | .float _ | .double _ | .string _ | .bool _ | .var _ => e
where
  /-- `d` as `d.$is`, and `d.length` as `d.$is.length`. -/
  boxedPath (ds : List String) (a : String) : String := match a.splitOn "." with
    | d :: fs => if ds.contains d && fs.head? != some boxField then ".".intercalate (d :: boxField :: fs) else a
    | [] => a

/-- The type of a dictionary of strings, as one of structs. -/
def boxedType (t : String) : String := if t == "dictionary WYVString" then s!"dictionary {boxName}" else t

/-- Statements one after the other: a dictionary is there from where it is declared on. -/
partial def boxedIn (ds : List String) : List SStmt → List SStmt
  | [] => []
  | s :: ss =>
    let e := SExpr.boxed ds
    let s' : SStmt := match s with
      | .growing t x n l => .growing (boxedType t) x (e n) l
      | .assign a i add v l => .assign (SExpr.boxed.boxedPath ds a) (e i) add (e v) l
      | .ite c a b l => .ite (e c) (boxedIn ds a) (boxedIn ds b) l
      | .while c b u l => .while (e c) (boxedIn ds b) (boxedIn ds u) l
      | .pool b l => .pool (boxedIn ds b) l
      | .loop i lo k hi b l => .loop i lo k (e hi) (boxedIn (ds.filter (· != i)) b) l
      | .log ps l => .log (ps.map fun (p, v) => (p, e v)) l
      | .setVar x add v l => .setVar x add (e v) l
      | .decl t x v l => .decl t x (e v) l
      | .ret v l => .ret (v.map e) l
      | .expr v l => .expr (e v) l
      | .record t x vs k l => .record t x (vs.map e) k l
      | .records t x n l => .records t x (e n) l
      | .buffer t x n l => .buffer t x (e n) l
      | .pointer t x v l => .pointer t x (e v) l
      | .leave .. => s
    let ds := match s with
      -- said of one that is there already
      | .growing "frozen" .. | .growing "fixed" .. => ds
      | .growing t x _ _ => if boxedType t == s!"dictionary {boxName}" then x :: ds else ds.filter (· != x)
      | .decl _ x _ _ | .record _ x _ _ _ | .records _ x _ _ | .buffer _ x _ _ | .pointer _ x _ _ => ds.filter (· != x)
      | _ => ds
    s' :: boxedIn ds ss

/-- Is one made anywhere in it? -/
partial def SStmt.boxes : SStmt → Bool
  | .growing t _ _ _ => t == s!"dictionary {boxName}"
  | .ite _ a b _ => a.any (·.boxes) || b.any (·.boxes)
  | .while _ b u _ => b.any (·.boxes) || u.any (·.boxes)
  | .pool b _ | .loop _ _ _ _ b _ => b.any (·.boxes)
  | _ => false

def Sig.boxed (s : Sig) : Sig :=
  { s with params := s.params.map fun p => match p.ty with | .record t pointer isConst => { p with ty := .record (boxedType t) pointer isConst } | _ => p }

def Module.boxed (m : Module) : Module :=
  let ifaces := m.ifaces.map fun ((n, sigs, l) : String × List Sig × Nat) => (n, sigs.map Sig.boxed, l)
  let extensions := m.extensions.map fun ((n, sigs, l) : String × List Sig × Nat) => (n, sigs.map Sig.boxed, l)
  let impls := m.impls.map fun ((n, defs, l) : String × List (Sig × List SStmt) × Nat) => (n, defs.map fun ((d, b) : Sig × List SStmt) =>
    let d := d.boxed
    (d, boxedIn (d.params.filterMap fun p => match p.ty with | .record t _ _ => if t == s!"dictionary {boxName}" then some p.name else none | _ => none) b), l)
  let m := { m with ifaces, extensions, impls }
  let any : Bool := (ifaces ++ extensions).any (fun ((_, sigs, _) : String × List Sig × Nat) => sigs.any uses) || impls.any fun ((_, defs, _) : String × List (Sig × List SStmt) × Nat) => defs.any fun d => uses d.1 || d.2.any (·.boxes)
  -- a method that can make an array longer returns a string in one, too: see `Texts.boxes`
  let returned : Bool := impls.any fun ((_, defs, _) : String × List (Sig × List SStmt) × Nat) => defs.any fun d => d.1.givesString &&
    (d.1.takesBlock || (m.parts.any fun p => p.2.2 == "WYVString" || p.2.2.startsWith "[") || d.1.params.any fun p => match p.ty with | .record t _ _ => t.startsWith "growing " || t.startsWith "dictionary " | _ => false)
  if !(any || returned) || (m.structs.lookup boxName).isSome then m else
  { m with structs := m.structs ++ [(boxName, [(boxField, .u64)])], parts := m.parts ++ [(boxName, boxField, "WYVString")], ifaces := m.ifaces ++ [(boxName, [], 1)] }
where
  uses (s : Sig) : Bool := s.params.any fun p => match p.ty with | .record t _ _ => t == s!"dictionary {boxName}" | _ => false

end Wyve
