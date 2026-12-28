import Wyve.Blocks
/-! What Objective-C lets one leave out or write another way between an `@interface` and its
    `@implementation`, put as the rest of the compiler wants it. -/
namespace Wyve

/-- With other names for its parameters, `to`, in its contracts as well. -/
def Sig.renamed (s : Sig) (to : List String) : Sig :=
  let names := (s.params.map (·.name)).zip to
  let new (x : String) := (names.lookup x).getD x
  let length (n : String) := "*".intercalate ((n.splitOn "*").map new)
  { s with
    params := (s.params.zip to).map fun (p, n) => { p with name := n }
    contracts := { s.contracts with
      effect := s.contracts.effect.map fun e => ⟨e.reads.map new, e.writes.map new⟩
      bounds := s.contracts.bounds.map fun (x, n) => (new x, length n)
      limits := s.contracts.limits.map fun (x, n) => (new x, n)
      aligns := s.contracts.aligns.map fun (x, n) => (new x, n) } }

/-- A method that is only in an `@implementation`, or in an `@interface Ball ()`, joins the others of its
    type, as one that only its own file can call. Where the two call a parameter by different names,
    that of the `@implementation` counts. A constant string is declared where it is used. -/
def Module.conform (m : Module) : E Module := do
  let mut ifaces := m.ifaces
  -- strings are the language's own, so what is added to them stays apart: see `FCtx.callee`
  let added := m.extensions.filter (·.1 == "WYVString")
  let home (n : String) := if n == "WYVString" && !added.isEmpty then addedToStrings else n
  if let (_, _, line) :: _ := added then ifaces := ifaces ++ [(addedToStrings, [], line)]
  let m := { m with extensions := m.extensions.map (fun (n, x) => (home n, x)), impls := m.impls.map fun (n, x) => (home n, x) }
  for (n, sigs, line) in m.extensions do
    if preludeNames.contains n || [arrayName, growingName, dictionaryName, constantName].contains n then
      throw [{ msg := s!"methods for `{n}`: of the language's own types, only `WYVString` can be given more", line, unsupported := true }]
    if (ifaces.lookup n).isNone then throw [{ msg := s!"there is no @interface {n} that this could extend", line }]
    ifaces := ifaces.map fun (n', ss, l) => (n', if n' == n then ss ++ sigs else ss, l)
  for (n, defs, _) in m.impls do
    let some (sigs, _) := ifaces.lookup n | continue
    let sigs := sigs.map fun s => match defs.find? (·.1.isSame s) with
      | some (d, _) => if s.params.length == d.params.length then s.renamed (d.params.map (·.name)) else s
      | none => s
    let more := (defs.map (·.1)).filter fun d => !sigs.any (·.isSame d)
    let more := more.foldl (fun out d => if out.any (·.isSame d) then out else out ++ [{ d with isPrivate := true }]) []
    ifaces := ifaces.map fun (n', ss, l) => (n', if n' == n then sigs ++ more else ss, l)
  let impls := m.impls.map fun (n, defs, l) =>
    let texts := (((m.constsOf[l / fileLines]?).getD m.consts).filter (·.2 matches .string _)).reverse
    (n, defs.map fun (d, b) =>
      let sets := b.flatMap (·.sets)
      let fixed := (d.fixed.filter sets.contains).map fun x => SStmt.growing "fixed" x (.int 0) d.line
      let uses := if texts.isEmpty then [] else b.flatMap (·.uses)
      let first := texts.filter fun (x, _) => uses.contains x && !d.params.any (·.name == x)
      (d, first.flatMap (fun (x, e) => [SStmt.record "WYVString" x [e] false d.line, .growing "fixed" x (.int 0) d.line]) ++ fixed ++ b), l)
  let numbers := List.filter fun (c : String × SExpr) => !(c.2 matches .string _)
  return { m with ifaces, impls, extensions := [], consts := numbers m.consts, constsOf := m.constsOf.map numbers }

end Wyve
