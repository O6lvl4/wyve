import Wyve.ElabFn
import Wyve.Dictionary
import Wyve.Prelude
import Wyve.Constants
import Wyve.Blocks
import Wyve.Conform
import Wyve.Own
import Wyve.Surface
import Wyve.Grid
import Wyve.Rows
import Wyve.Boxed
import Wyve.Reassoc
import Wyve.Exp
import Wyve.Format
import Wyve.Texts
import Wyve.Available
/-
  From surface syntax to verified kernels. The diagnostics here explain a
  refusal; they do not decide it. `verify` decides, and a kernel it rejects
  is refused even if no diagnostic was found to say why.
-/
namespace Wyve

structure Ctx where
  params : List Param
  iv : Option String

def Ctx.ty (c : Ctx) (x : String) : Option Ty := (c.params.find? (·.name == x)).map (·.ty)

def elabIdx (c : Ctx) (line : Nat) : SExpr → E Idx
  | .int n => .ok ⟨false, n⟩
  | .var x => if c.iv == some x then .ok ⟨true, 0⟩ else bad
  | .bin .add (.var x) (.int n) | .bin .add (.int n) (.var x) =>
    if c.iv == some x then .ok ⟨true, n⟩ else bad
  | .bin .sub (.var x) (.int n) => if c.iv == some x then .ok ⟨true, -n⟩ else bad
  | _ => bad
where
  bad := err line (unsupported := true)
    "a subscript other than `i`, `i ± c` or a constant is not implemented in the Lean core yet"

def checkPtr (c : Ctx) (line : Nat) (a : String) : E Bool :=
  match c.ty a with
  | some (.ptr isConst) => .ok isConst
  | some _ => err line s!"`{a}` is not a pointer"
  | none => err line s!"`{a}` is not defined"

def elabExpr (c : Ctx) (line : Nat) : SExpr → E Expr
  | .float b => .ok (.lit b)
  | .string _ => err line "expected a float, found a string"
  | .double _ => err line "this literal is a `double`; write `1.0f` for a `float`"
  | .int n => err line s!"expected a float, found integer literal `{n}`"
  | .var x =>
    if c.iv == some x then err line s!"expected a float, but `{x}` is `WYVUInteger`"
    else match c.ty x with
      | some .float => .ok (.var x)
      | some _ => err line s!"`{x}` is not a float"
      | none => err line s!"`{x}` is not defined"
  | .index a e => do discard <| checkPtr c line a; return .load a (← elabIdx c line e)
  | .bin op a b => return .bin op (← elabExpr c line a) (← elabExpr c line b)
  | .neg a => return .neg (← elabExpr c line a)
  | .send a "^exp" _ => return .exp (← elabExpr c line a)
  | .fma a b d => return .fma (← elabExpr c line a) (← elabExpr c line b) (← elabExpr c line d)
  | .rem _ _ | .cmp _ _ _ | .call _ _ _ | .send _ _ _ | .bit _ _ _ | .logic _ _ _ | .not _ | .cast _ _ | .cond _ _ _ | .bool _ | .block _ _ _ => err line "expected a float expression"

def elabAssign (c : Ctx) : SStmt → E Assign
  | .assign a ix add rhs line => do
    if ← checkPtr c line a then err line s!"cannot write through `const` pointer `{a}`"
    let idx ← elabIdx c line ix
    let e ← elabExpr c line rhs
    return ⟨a, idx, if add then .bin .add (.load a idx) e else e, line⟩
  | .setVar x _ _ line =>
    if c.iv == some x then
      err line s!"cannot assign to loop variable `{x}`: induction variables are immutable" "WVN072"
    else if (c.ty x).isSome then err line s!"cannot assign to parameter `{x}`"
    else err line s!"`{x}` is not defined"
  | .pointer _ _ _ line | .growing _ _ _ line | .pool _ line | .log _ line | .decl _ _ _ line | .ite _ _ _ line | .while _ _ _ line | .ret _ line | .expr _ line | .leave _ line | .record _ _ _ _ line | .records _ _ _ line | .buffer _ _ _ line | .loop _ _ _ _ _ line => err line (unsupported := true) "this statement is not implemented in kernels yet"

def elabStmt (params : List Param) : SStmt → E Stmt
  | .loop iv lo sub hi body line => do
    let c : Ctx := ⟨params, some iv⟩
    if (c.ty iv).isSome then err line s!"loop variable `{iv}` shadows a parameter"
    let hi ← match hi with
      | .int n => pure (Bound.lit (n - sub))
      | .var x => match c.ty x with
        | some .usize => pure (Bound.param x sub)
        | some _ => err line s!"loop bound `{x}` is not `WYVUInteger`"
        | none => err line s!"`{x}` is not defined"
      | _ => err line "a computed loop bound is not implemented in the Lean core yet" (unsupported := true)
    return .loop iv lo hi (← body.mapM (elabAssign c)) line
  | s => return .assign (← elabAssign ⟨params, none⟩ s)

/-! ## Explaining a refusal -/

def Assign.accesses (a : Assign) : List (String × Idx × Bool) :=
  a.rhs.loads.map (fun l => (l.1, l.2, false)) ++ [(a.arr, a.idx, true)]

def showIdx (iv : String) (x : Idx) : String :=
  if !x.iv then toString x.off
  else if x.off == 0 then iv
  else if x.off > 0 then s!"{iv} + {x.off}" else s!"{iv} - {-x.off}"

def effectDiags (k : Kernel) (e : Effect) : List Diag := Id.run do
  let notes := [s!"contract declared in @interface {k.iface}"]
  let mut seen : List (String × Bool) := []
  let mut out := []
  for a in k.assigns do
    for (p, _, w) in a.accesses do
      if (if w then e.writes else e.reads).contains p || seen.contains (p, w) then continue
      seen := (p, w) :: seen
      let (verb, want, other) := if w then ("written", "writes", "reads") else ("read", "reads", "writes")
      let msg := if (if w then e.reads else e.writes).contains p
        then s!"effect violation: `{p}` is {verb}, but the contract declares only {other}({p})"
        else s!"effect violation: `{p}` is {verb}, but the contract does not declare {want}({p})"
      out := out ++ [{ code := "WVN003", msg, line := a.line, notes }]
  return out

def loopDiags (iv : String) (body : List Assign) : List Diag := Id.run do
  let notes := ["remove @vectorize(require) or restructure the recurrence"]
  let mut out : List Diag := []
  for a in body do
    if !a.idx.iv then
      out := out ++ [{ code := "WVN014", line := a.line, notes, msg := s!"vectorization required, but `{a.arr}` is written at a loop-invariant subscript (every iteration writes the same location)" }]
      continue
    for b in body do
      for (p, x, w) in b.accesses do
        if p != a.arr || x == a.idx || (w && b.line < a.line) then continue
        let here := s!"{p}[{showIdx iv a.idx}]"
        let there := s!"{p}[{showIdx iv x}]"
        let msg := if w then s!"vectorization required, but the loop carries an output dependence: `{p}` is written at {here} and {there}"
          else if x.iv && x.off == a.idx.off - 1 then s!"vectorization required, but the loop carries a dependence: {here} reads {there} written in the previous iteration"
          else s!"vectorization required, but the loop carries a dependence: `{p}` is written at {here} and read at {there}"
        out := out ++ [{ code := "WVN014", msg, line := max a.line b.line, notes }]
  return out

def aliasDiags (k : Kernel) (body : List Assign) : List Diag := Id.run do
  let mut seen : List (String × String) := []
  let mut out := []
  for a in body do
    for b in body do
      for (q, _) in b.touches do
        if q == a.arr || k.isNoalias q || k.isNoalias a.arr then continue
        if seen.contains (q, a.arr) || seen.contains (a.arr, q) then continue
        seen := (a.arr, q) :: seen
        out := out ++ [{ code := "WVN012", line := a.line, msg := s!"vectorization required, but cannot prove `{a.arr}` and `{q}` do not alias", notes := ["add `restrict` to the parameter declarations"] }]
  return out

def divDiags (k : Kernel) : List Diag :=
  (k.assigns.filter (!·.rhs.divOk)).map fun a =>
    { code := "WVN071", line := a.line, msg := "division by a literal zero" }

def boundsDiags (k : Kernel) : List Diag := Id.run do
  let mut out : List Diag := []
  for s in k.body do
    for a in s.assigns do
      for (p, x) in a.touches do
        let (iv, ok) := match s with
          | .assign _ => ("i", (k.bounds.lookup p).isNone && !k.airborne)
          | .loop iv lo hi _ _ => (iv, accessOk k.bounds k.airborne lo hi (p, x))
        if ok then continue
        let msg := match k.bounds.lookup p with
          | some n => s!"cannot prove `{p}[{showIdx iv x}]` is within @bounds({p}: {n})"
          | none => s!"@profile(airborne) requires a length for `{p}`"
        if out.any (·.msg == msg) then continue
        let notes := match k.bounds.lookup p with
          | some n => [s!"provable: `{p}[{iv} + c]` in a loop `{iv} + s < {n}` with 0 <= start + c and c <= s"]
          | none => [s!"add @bounds({p}: <length parameter>)"]
        out := out ++ [{ code := if (k.bounds.lookup p).isSome then "WVN070" else "WVN080", msg, line := a.line, notes }]
  return out

def smallDiags (k : Kernel) : List Diag :=
  (k.body.filter (!·.smallOk)).map fun s =>
    let line := match s with | .assign a => a.line | .loop _ _ _ _ l => l
    { line, msg := "a constant of 2^61 or more in a subscript or loop bound" }

def airborneDiags (k : Kernel) : List Diag :=
  if !k.airborne then [] else
    (if k.effect.isNone then
      [{ code := "WVN080", line := k.line, msg := "@profile(airborne) requires @effect" }] else []) ++
    k.body.filterMap fun
      | .loop iv lo hi@(.param n _) _ line => if (k.maxIters lo hi).isSome then none else
          some { code := "WVN080", line, msg := s!"@profile(airborne) requires a ceiling for the loop over `{iv}`", notes := [s!"add @limit({n}: <maximum>)"] }
      | _ => none

def explain (k : Kernel) : List Diag :=
  smallDiags k ++ divDiags k ++ boundsDiags k ++ airborneDiags k ++
  (k.effect.map (effectDiags k)).getD [] ++
  match k.vectorize with
  | none => []
  | some _ =>
    if !k.body.any Stmt.isLoop then
      [{ code := "WVN010", msg := "vectorization required, but the kernel has no loop", line := k.line }]
    else k.body.flatMap fun
      | .loop iv _ _ b _ => loopDiags iv b ++ aliasDiags k b
      | _ => []

def gate (k : Kernel) : E Verified :=
  if h : verify k = true then .ok ⟨k, h⟩
  else match explain k with
    | [] => err k.line "refused by `verify`, with no explanation found (a wyvec bug)"
    | ds => .error ds

def Def.symbol : Def → String
  | .kernel k => k.1.symbol
  | .fn f => f.symbol
  | .sys op => op.symbol

def Def.line : Def → Nat
  | .kernel k => k.1.line
  | .fn f => f.line
  | .sys _ => 1

def SExpr.isString : SExpr → Bool | .string _ => true | _ => false

/-- What `f` calls, and what that calls. -/
def Prog.reach (p : Prog) : Nat → List String → List String
  | 0, seen => seen
  | n + 1, seen =>
    let more := seen.flatMap fun f => match p.lookup f with
      | some (.fn fn) => fn.body.calls.map (·.fn)
      | _ => []
    let all := (seen ++ more).eraseDups
    if all.length == seen.length then seen else p.reach n all

/-- A struct with the fields of those inside it: their names and types, where each starts, the size and
    the alignment, all as in C. -/
partial def Module.spread (m : Module) (seen : List String) (n : String) : E (Fields × List Nat × Nat × Nat) := do
  let line := ((m.ifaces.lookup n).map (·.2)).getD 1
  let some fs := m.structs.lookup n | err line s!"`{n}` is not a struct"
  let up (n k : Nat) := (n + k - 1) / k * k
  let mut out : Fields := []
  let mut offs : List Nat := []
  let mut (at', align) := (0, 1)
  for (f, t) in fs do
    match m.parts.find? fun p => p.1 == n && p.2.1 == f with
    | none =>
      let k : Nat := match t with | .u8 | .bool => 1 | .i32 | .f32 => 4 | _ => 8
      at' := up at' k
      out := out ++ [(f, t)]; offs := offs ++ [at']
      at' := at' + k; align := max align k
    | some (_, _, s) =>
      if (m.structs.lookup s).isNone then err line (unsupported := true) s!"a field of type `{s}`"
      if s == n || seen.contains s then err line s!"a `{s}` cannot be inside itself: `{n}` has one as `{f}`"
      let (gs, os, size, k) ← m.spread (n :: seen) s
      at' := up at' k
      out := out ++ gs.map fun (g, t) => (s!"{f}.{g}", t)
      offs := offs ++ os.map (at' + ·)
      at' := at' + size; align := max align k
  return (out, offs, up at' align, align)

/-- Puts the fields of the structs inside others in their place. -/
def Module.settle (m : Module) : E Module := do
  let (texts, parts) := m.parts.partition (·.2.2 == "WYVString")
  let (lists, parts) := parts.partition (·.2.2.startsWith "[")
  let lists := lists.map fun (n, f, t) => (n, f, ((t.drop 1).dropEnd 1).toString)
  for (n, f, t) in lists do
    let line := ((m.ifaces.lookup n).map (·.2)).getD 1
    let t := (t.dropPrefix "+").toString
    if (typeNames.lookup t).isNone then
      if (m.structs.lookup t).isNone then err line s!"`{t}` is not a type"
      -- the elements would have a text, or an array, of their own
      let rec plain : Nat → String → Bool
        | 0, _ => false
        | k + 1, t => !(texts.any (·.1 == t) || lists.any (·.1 == t)) && (parts.filter (·.1 == t)).all fun (_, _, s) => plain k s
      unless plain (m.structs.length + 1) t do err line (unsupported := true) s!"`{f}`, an array in a struct, of structs that have strings or arrays themselves"
  let m := { m with parts, lists, texts := texts.map fun (n, f, _) => (n, f),
                    -- see `Sorting.byText`
                    structs := if texts.isEmpty then m.structs else m.structs ++ [("WYVStart", [("key", .u64), ("place", .u64)])] }
  if m.parts.isEmpty then return m
  let all ← m.structs.mapM fun (n, _) => return (n, ← m.spread [] n)
  return { m with structs := all.map fun (n, fs, _) => (n, fs)
                  layouts := (all.filter fun (n, _) => m.parts.any (·.1 == n)).map fun (n, _, os, size, _) => (n, os, size) }

/-- What an element is at first. -/
def zeroOf : GTy → SExpr
  | .f32 => .float 0 | .f64 => .double 0 | .bool => .bool false | _ => .int 0

/-- `int xs[4];` may be declared anywhere, and its place is made when the function starts: all come
    to stand first. Where one is declared again, or in a loop, it is filled with zeros there. -/
partial def placed (structs : List (String × Fields)) (known here : List String) (loop : Bool) : List SStmt → StateT (List (SStmt × String × Nat)) E (List SStmt)
  | [] => return []
  | s :: ss => do
    let rest (loop : Bool) (b : List SStmt) (more : List String := []) := placed structs known (more ++ here) loop b
    let array (x : String) (len : SExpr) (line : Nat) (parts : List (String × GTy)) : StateT (List (SStmt × String × Nat)) E (List SStmt) := do
      if len.hasCall || len.readsArray || !len.uses.all known.contains then
        throw [{ msg := s!"the length of `{x}` has to be known when the function starts: a number, a constant, or parameters that do not change", line, unsupported := true }]
      if here.contains x then throw [{ msg := s!"`{x}` is already defined", line }]
      let same (a : SStmt) : Bool := match a, s with
        | .buffer t _ n _, .buffer t' _ n' _ => t == t' && reprStr n == reprStr n'
        | .records t _ n _, .records t' _ n' _ => t == t' && reprStr n == reprStr n'
        | _, _ => false
      let others := (← get).filter (·.2.1 == x)
      if others.any (!same ·.1) then throw [{ msg := s!"there is another array `{x}` in this function, of another type or length: give one of them a name of its own", line, unsupported := true }]
      modify ((s, x, (ss.flatMap (·.uses)).count x) :: ·)
      let zeros := if others.isEmpty && !loop then [] else
        [SStmt.loop ".zero" 0 0 len (parts.map fun (y, t) => .assign y (.var ".zero") false (zeroOf t) line) line]
      return zeros ++ (← rest loop ss [x])
    match s with
    | .buffer t x len l => array x len l [(x, t)]
    | .records t x len l => array x len l (((structs.lookup t).getD []).map fun (f, t) => (s!"{x}.{f}", t))
    | .ite c a b l => return .ite c (← rest loop a) (← rest loop b) l :: (← rest loop ss)
    | .while c b e l => return .while c (← rest true b) e l :: (← rest loop ss)
    | .loop i lo sub hi b l => return .loop i lo sub hi (← rest true b) l :: (← rest loop ss)
    | .pool b l => return .pool (← rest loop b) l :: (← rest loop ss)
    | s => return s :: (← rest loop ss)

def placedFirst (structs : List (String × Fields)) (consts : List String) (s : Sig) (body : List SStmt) : E (List SStmt) := do
  let (first, rest) := body.span fun | .buffer .. | .records .. => true | _ => false
  let set := rest.flatMap (·.sets)
  let known := consts ++ (s.params.map fun p => headOf p.name).filter (!set.contains ·)
  let (rest', arrays) ← (placed structs known (first.flatMap (·.declares)) false rest).run []
  if arrays.isEmpty then return body
  for (a, x, _) in arrays do
    if (rest.flatMap (·.uses)).count x > ((arrays.filter (·.2.1 == x)).map (·.2.2)).sum then
      err a.line s!"`{x}` is also used where it is not declared"
  let all := arrays.reverse.map (·.1)
  return first ++ (all.zipIdx.filter fun (a, i) => !(all.take i).any fun b => a.declares == b.declares).map (·.1) ++ rest'

/-- The program of a module, before the check. With `marks`, a copy for `why` that would not pass it. -/
def elabProg (m : Module) (marks : Bool := false) : E Prog := do
  let m := m.on m.here
  for (n, _, line) in m.ifaces do
    if preludeNames.contains n || (n == programName && !m.impls.any fun (n', defs, _) => n' == n && defs.any (·.1.selector == "main")) then
      err line s!"`{n}` is the language's own"
  let m := (← m.rowed).boxed
  let written := m
  let m ← (← (← (← ((← m.gridded).surfaced m).owned).conform).reassociated).settle
  let (m, sorts) ← m.unblock
  -- the bodies of blocks are read only now
  let m := (← (← m.rowed).boxed.gridded).surfaced written
  let m ← m.mutated
  let names := m.ifaces.map (·.1)
  let impls := m.impls.map fun ((n, defs, l) : String × List (Sig × List SStmt) × Nat) =>
    (n, defs.map fun ((d, b) : Sig × List SStmt) =>
      let not := names ++ b.flatMap SStmt.ofStruct
      (d, b.map (SStmt.lengths not)), l)
  let m : Module := { m with impls }
  let has (f : SStmt → Bool) := m.impls.any fun ((_, defs, _) : String × List (Sig × List SStmt) × Nat) => defs.any fun d => d.2.any f
  let tables := !m.texts.isEmpty || has (·.hasTable) || m.ifaces.any (·.2.1.any Sig.hasTable)
  let shapes := m.shape (if tables then m.changing else [])
  let impls ← if !tables then pure m.impls else m.impls.mapM fun ((n, defs, l) : String × List (Sig × List SStmt) × Nat) => do
    return (n, ← defs.mapM fun ((d, b) : Sig × List SStmt) => do
      let (d, ds) ← d.tables shapes
      return (d, ← tablesIn ds b), l)
  let ifaces ← if !tables then pure m.ifaces else m.ifaces.mapM fun ((n, sigs, l) : String × List Sig × Nat) => return (n, ← sigs.mapM fun s => return (← s.tables shapes).1, l)
  let m ← { m with impls, ifaces }.listed
  let m ← m.texted
  -- as in Objective-C, a string made of bytes is not changed when they are
  let copied (e : SExpr) : SExpr := match e with | .call "WYVString" "stringWithBytes:length:" _ => .send e "stringByAppendingString:" [.string []] | e => e
  let impls := m.impls.map fun ((n, defs, l) : String × List (Sig × List SStmt) × Nat) => (n, defs.map fun ((d, b) : Sig × List SStmt) => (d, b.map (SStmt.mapped copied)), l)
  let m : Module := { m with impls }
  let formats := (m.impls.flatMap fun ((_, defs, _) : String × List (Sig × List SStmt) × Nat) => defs.flatMap fun d => d.2.flatMap (·.formats)).eraseDups
  let mine := m.impls.length
  let m ← match parse (prelude ++ formatSource formats ++ (if tables then preludeTables else "") ++ (if tables || !m.lists.isEmpty || has (·.hasCopy) then preludeCopy else "") ++ listsSource (m.lists.map (·.2.2)).eraseDups) with
    | .ok q =>
      let own := (q.ifaces.lookup "WYVString").map (·.1) |>.getD []
      for s in (m.ifaces.lookup addedToStrings).map (·.1) |>.getD [] do
        if own.any (·.isSame s) then err s.line s!"`{s.shown}` is a method that every `WYVString` has already"
      pure { m with ifaces := m.ifaces ++ q.ifaces, impls := m.impls ++ q.impls }
    | .error d => .error [{ d with msg := s!"in the prelude: {d.msg}" }]
  let m ← sorts.foldlM (init := m) fun (m : Module) (t : String) => do
    let .ok q := parse (Sorting.sortFor t) | err 1 s!"in the prelude: sorting `{t}`"
    let (q, _) ← q.unblock
    -- one interface, whatever the types
    let ifaces := match m.ifaces.lookup "WYVSort" with
      | none => m.ifaces ++ q.ifaces
      | some _ => m.ifaces.map fun ((n, sigs, l) : String × List Sig × Nat) => (n, if n == "WYVSort" then sigs ++ q.ifaces.flatMap (·.2.1) else sigs, l)
    return { m with ifaces, impls := m.impls ++ q.impls }
  for (n, _) in m.structs do
    if (m.structs.filter (·.1 == n)).length > 1 then err 1 s!"duplicate struct `{n}`"
  let impls := m.impls.map fun ((n, defs, l) : String × List (Sig × List SStmt) × Nat) =>
    (n, defs.map fun ((d, b) : Sig × List SStmt) => (d, if d.method && !onStrings n then b.map SStmt.selves else b), l)
  let changing := changingIn impls
  let flat (n : String) (s : Sig) := s.flatten m.structs n (s.method && changing.contains (n, s.selector))
  let m := { m with
    ifaces := ← m.ifaces.mapM fun (n, sigs, l) => return (n, ← sigs.mapM (flat n), l)
    impls := ← impls.mapM fun (n, defs, l) => return (n, ← defs.mapM fun (d, b) => return (← flat n d, b), l) }
  let callees : List Callee := m.ifaces.flatMap fun (iface, sigs, _) =>
    sigs.map fun s => ⟨iface, symbolOf iface s.method s.selector, s⟩
  let mut out : Prog := []
  for (iface, sigs, _) in m.ifaces do
    for (s, i) in sigs.zipIdx do
      if let some s' := (sigs.take i).find? (·.isSame s) then
        err s.line s!"`{s.shown}` is declared twice in @interface {iface}"
          none [s!"the first is at {lineText s'.line}", "types are not part of a method's name: another method needs other labels"]
      if let some e := s.contracts.effect then
        for p in e.reads ++ e.writes do
          unless s.params.any (fun q => q.name == p && q.ty.elem.isSome) do
            err s.line s!"@effect names `{p}`, which is not a pointer parameter"
      let isUsize (n : String) := s.params.any fun q => q.name == n && q.ty == .usize
      for (p, n) in s.contracts.bounds do
        unless s.params.any (fun q => q.name == p && q.ty.elem.isSome) do
          err s.line s!"@bounds names `{p}`, which is not a pointer parameter" "WVN070"
        unless (match factors n with | none => isUsize n || (n == "1" && p.startsWith "self.") | some (a, b) => isUsize a && isUsize b) do
          err s.line s!"@bounds length `{n}` must be a WYVUInteger parameter" "WVN070"
      for (n, _) in s.contracts.limits do
        unless isUsize n do err s.line s!"@limit names `{n}`, which is not a WYVUInteger parameter"
      if let some op := Sys.all.find? (·.home == (iface, s.selector)) then
        out := out ++ [(op.symbol, .sys op)]
        continue
      unless m.impls.any (fun i => i.1 == iface && i.2.1.any (·.1.isSame s)) do
        err s.line s!"kernel `{s.selector}` is declared in @interface {iface} but never implemented"
  let define (iface : String) (line : Nat) (d : Sig) (body : List SStmt) : E (String × Def) := do
    let some (sigs, _) := m.ifaces.lookup iface
      | err line s!"@implementation {iface} has no @interface" "WVN001"
    -- the prelude does not see the program's constants
    -- and a file sees its own and those of what it imports
    let consts := if preludeNames.contains iface then [] else (m.constsOf[line / fileLines]?).getD m.consts
    let body := body.map (·.subst consts)
    for p in d.params do
      if (consts.lookup p.name).isSome then err d.line s!"`{p.name}` is already defined as a constant"
    let some s := (sigs.find? (·.isSame d)).or (sigs.find? (·.selector == d.selector))
      | err d.line s!"kernel `{d.selector}` has no contract surface: no matching declaration in @interface {iface}" "WVN001"
    unless s.params == d.params && s.ret == d.ret && s.gives == d.gives && s.givesString == d.givesString && s.givesStruct == d.givesStruct && s.method == d.method do
      err d.line s!"signature of `{d.selector}` does not match its declaration in @interface {iface}" "WVN002"
        [s!"declared at {lineText s.line}"]
    let symbol := symbolOf iface s.method s.selector
    let body := if s.contracts.vectorize.isSome || s.contracts.airborne || !s.contracts.limits.isEmpty then body.map (·.withoutLocals) else body
    if needsFn m.columnar s body || s.contracts.accel.isSome then
      let body := body.map (·.mathCalled)
      return (symbol, .fn (← elabFn m.columnar m.structs m.parts m.layouts consts callees iface symbol s (← placedFirst m.structs (consts.map (·.1)) s body) d.line marks))
    if s.contracts.bounds.any fun b => (factors b.2).isSome then
      err s.line (unsupported := true) "a kernel's @bounds takes a single parameter, not a product"
    let k ← gate
      { iface, selector := s.selector, symbol, params := s.params,
        effect := s.contracts.effect, vectorize := s.contracts.vectorize, bounds := s.contracts.bounds,
        limits := s.contracts.limits, airborne := s.contracts.airborne, body := ← body.mapM (elabStmt s.params), line := d.line, peak := s.contracts.peak, aligns := s.contracts.aligns }
    if let some g := s.contracts.peak then
      let [.loop _ _ (.param n _) _ _] := k.1.body
        | err g.line (unsupported := true) "@peak is for a kernel that is one loop over a parameter, and for a function with @product"
      if let (some size, some most) := (g.size, k.1.limits.lookup n) then
        if size > most then err g.line s!"@peak is to be measured with {size} elements, and @limit allows {most}"
    return (symbol, .kernel k)
  for (iface, defs, line) in m.impls.take mine do
    if defs.isEmpty && (m.ifaces.lookup iface).isNone then err line s!"@implementation {iface} has no @interface" "WVN001"
    for (d, body) in defs do
      let (symbol, x) ← define iface line d body
      if out.any (·.1 == symbol) then err d.line s!"`{d.shown}` of {iface} is implemented twice"
      out := out ++ [(symbol, x)]
  -- The rest is the prelude's. Of that, only what is called is worked out: it is most of the work for a small file.
  let theirs := (m.impls.drop mine).flatMap fun ((iface, defs, line) : String × List (Sig × List SStmt) × Nat) =>
    defs.map fun (d, body) => (symbolOf iface d.method d.selector, iface, line, d, body)
  let known := Std.HashMap.ofList theirs
  let mut done : Std.HashMap String Def := {}
  let mut todo := out.flatMap (·.2.calls)
  while !todo.isEmpty do
    let f := todo.head!
    todo := todo.tail
    if done.contains f then continue
    let some (iface, line, d, body) := known[f]? | continue
    let (_, x) ← define iface line d body
    done := done.insert f x
    todo := x.calls ++ todo
  -- in the order in which they stand there
  out := out ++ theirs.filterMap fun (symbol, _) => (done[symbol]?).map fun x => (symbol, x)
  let own := (out.map (·.1)).filter fun x => !x.contains '$' && !preludeNames.any fun n => x.startsWith (n ++ "_") && !x.startsWith (n ++ "_1")
  if own.isEmpty then err 1 "no kernels"
  -- of the prelude and of other packages, what is used
  let used := out.reach out.length own
  return out.filter fun d => used.contains d.1

def elabOne (m : Module) : E VerifiedProg := do
  let kept ← elabProg m
  if h : kept.verify = true then return ⟨kept, h⟩
  let bad := kept.filter fun d => match d.2 with | .fn f => !f.verify kept | .kernel _ | .sys _ => false
  if bad.isEmpty then
    .error <| kept.filterMap fun d => match d.2 with
      | .fn f => if f.typed kept && f.together kept then none else
          some { line := f.line, msg := s!"`{f.selector}` was refused, and wyvec cannot say why (a bug in wyvec)" }
      | _ => none
  else .error <| bad.map fun (_, d) =>
    { line := d.line, unsupported := true, msg := "a call here is to a kernel that cannot be called yet",
      notes := ["a callable kernel has @bounds on every array, and takes no other `WYVUInteger`"] }

/-- The program for the CPU that `m.here` says, after a look at those for all others. -/
def elabModule (m : Module) : E VerifiedProg := do
  let asking := m.asking
  if asking.isEmpty then return ← elabOne m
  let base ← elabOne { m.on [] with here := [] }
  for (cpu, has) in m.cpus m.here do
    let other ← match elabOne { m.on has with here := [] } with
      | .ok p => pure p
      | .error ds => .error (ds.map fun d => { d with notes := d.notes ++ [s!"this is so where the CPU is {cpu}"] })
    let bad := asking.filterMap fun ((n, d, qs) : String × Sig × List Query) =>
      match qs.find? fun q => !q.tested && q.holds has with
      | none => none
      | some q =>
        let symbol := symbolOf n d.method d.selector
        match base.1.lookup symbol, other.1.lookup symbol with
        | some a, some b => if a.alike b then none else some q
        | _, _ => some q
    if let q :: _ := bad then
      .error [{ code := "WVN091", line := q.line, msg := s!"wyvec cannot show that this does the same on {cpu} as on other CPUs",
                notes := ["a program may not mean something else on another CPU",
                          s!"`{({ q with tested := true } : Query).shown}` lets it through, and `wyvec oracle` then compares the results"] }]
  elabOne { m.on m.here with here := [] }

def compile (src : String) : E VerifiedProg :=
  match parse src with
  | .error d => .error [d]
  | .ok m => elabModule m

end Wyve
