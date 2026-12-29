import Wyve.Walk
import Wyve.Cpu
import Wyve.Opt
import Wyve.Sme
/-
  `if (@available(znver4, avx512f)) { … } else { … }`: another way for some CPUs.

  Objective-C asks this way for the version of the system. There, what is done may differ with it. Here it
  may not: a program means what it does where no `@available` holds. A way for a CPU has to do the same, or it is refused. With `tested` among the names, `wyvec oracle` holds it to that
  meaning, for every CPU that is named, on any machine: nothing in Wyve needs a CPU to have something.

  For a CPU each question has one answer, so each CPU has a version of the program, and all of them are
  looked at each time: what is wrong on another CPU is found on this one.
-/
namespace Wyve

structure Query where
  names : List String
  tested : Bool
  line : Nat
  deriving Repr, DecidableEq, Inhabited

def Query.holds (q : Query) (present : List String) : Bool := q.names.any present.contains
def Query.shown (q : Query) : String := s!"@available({", ".intercalate (q.names ++ if q.tested then ["tested"] else [])})"

/-- The condition as the parser leaves it; no source has a name like this. -/
def Query.of (c : SExpr) (line : Nat) : Option Query := match c with
  | .call "#available" how names => some ⟨names.filterMap fun | .var x => some x | _ => none, how == "tested", line⟩
  | _ => none

partial def SStmt.queries : SStmt → List Query
  | .ite c a b l => (Query.of c l).toList ++ a.flatMap (·.queries) ++ b.flatMap (·.queries)
  | .while _ a b _ => a.flatMap (·.queries) ++ b.flatMap (·.queries)
  | .pool b _ | .loop _ _ _ _ b _ => b.flatMap (·.queries)
  | _ => []

/-- With each question answered. `others`: what is declared more than once in the method, so that it has to stay in
    a block of its own. -/
partial def SStmt.answered (present others : List String) : SStmt → List SStmt
  | .ite c a b l =>
    let go (s : List SStmt) := s.flatMap (·.answered present others)
    match Query.of c l with
    | none => [.ite c (go a) (go b) l]
    | some q =>
      let way := go (if q.holds present then a else b)
      if way.all fun s => s.declares.all fun x => !others.contains x then way
      else [.ite (.bool true) way (if way.getLast?.any (·.endsThere) then way else []) l]
  | .while c a b l => [.while c (a.flatMap (·.answered present others)) (b.flatMap (·.answered present others)) l]
  | .pool b l => [.pool (b.flatMap (·.answered present others)) l]
  | .loop i lo k hi b l => [.loop i lo k hi (b.flatMap (·.answered present others)) l]
  | s => [s]

/-- The methods that ask, by class. -/
def Module.asking (m : Module) : List (String × Sig × List Query) :=
  m.impls.flatMap fun ((n, defs, _) : String × List (Sig × List SStmt) × Nat) => defs.filterMap fun ((d, b) : Sig × List SStmt) =>
    match b.flatMap (·.queries) with | [] => none | qs => some (n, d, qs)

/-- The program as it is on a CPU that has those. -/
def Module.on (m : Module) (present : List String) : Module :=
  if m.asking.isEmpty then m else
  { m with impls := m.impls.map fun ((n, defs, l) : String × List (Sig × List SStmt) × Nat) => (n, defs.map fun ((d, b) : Sig × List SStmt) =>
      let all := b.flatMap (·.declares) ++ d.params.map (·.name)
      let others := all.eraseDups.filter fun x => (all.filter (· == x)).length > 1
      (d, b.flatMap (·.answered present others)), l) }

/-- The CPUs for which a program differs: for each, its name and what it has. One for each way to answer
    all the questions, and none for the way where no answer is yes. `here` is the one compiled for. -/
def Module.cpus (m : Module) (here : List String) : List (String × List String) :=
  let qs := m.asking.flatMap (·.2.2)
  let answers (p : List String) := qs.map (·.holds p)
  let all := cpuNames.map (fun c => (c.1, cpuHas c.1)) ++ [("this CPU", here)]
  -- first those that are named, as they say most
  let named := qs.flatMap (·.names)
  let all := all.filter (named.contains ·.1) ++ all.filter (!named.contains ·.1)
  (all.foldl (fun (seen, out) c => let a := answers c.2; if seen.contains a then (seen, out) else (a :: seen, out ++ [c])) ([answers []], [])).2

/-- Is it the same but for what the optimizer changes, which `opt_same` proves to be nothing? With buffers of its
    own it is not looked at. -/
def Def.alike : Def → Def → Bool
  | .fn f, .fn g => ((f.body.opt []).same (g.body.opt [])).isSome && f.bufs.isEmpty && g.bufs.isEmpty && f.accel == g.accel
  | _, _ => false

end Wyve
