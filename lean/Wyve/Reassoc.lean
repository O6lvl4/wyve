import Wyve.Own
/-! `@fp(reassoc)`: a loop that adds up numbers may do so in another order. Which one is not left to
    LLVM, or the result would depend on the machine. With `L` lanes, the width times the interleaving,

        for (i = 0; i < n; i++) { sum += e(i); }

    is, before anything else looks at the function,

        T lane[L];                                  // zeros
        at = 0;
        while (n - at >= L) { for (j = 0; j < L; j++) { lane[j] += e(at + j); } at += L; }
        for (h = L / 2; h > 0; h /= 2) { for (j = 0; j < h; j++) { lane[j] += lane[j + h]; } }
        sum += lane[0];
        for (i = at; i < n; i++) { sum += e(i); }

    In the inner loop no lane waits for another, so LLVM can put it on vectors as it stands, and keeps
    the lanes in registers. What this means is what the core says it means: nothing here is taken on trust
    but that it is written as above. -/
namespace Wyve

/-- As many lanes as `@vectorize` asks for, or 64: four vectors of 16. -/
def Contracts.lanes (k : Contracts) : Nat :=
  ((k.vectorize.bind (·.width)).getD 16) * ((k.vectorize.bind (·.interleave)).getD 4)

/-- `sum += e;` for some sums, none of which is used in what is added. -/
def sumsOf (iv : String) (body : List SStmt) : Option (List (String × SExpr × Nat)) := do
  let sums ← body.mapM fun | .setVar x true e l => some (x, e, l) | _ => none
  let names := sums.map (·.1)
  if names.isEmpty || names.eraseDups.length != names.length || names.contains iv then none
  if sums.any fun (_, e, _) => e.hasCall || e.hasBlock || e.uses.any names.contains then none
  return sums

/-- The loop in lanes. `k` numbers it, so that no name is there twice. -/
def inLanes (lanes k : Nat) (iv : String) (hi : SExpr) (sums : List (String × GTy × SExpr × Nat)) (line : Nat) : List SStmt :=
  let at_ := s!".at{k}"
  let j := s!".j{k}"
  let lane (x : String) := s!".lane{k}.{x}"
  let there (e : SExpr) := e.subst [(iv, .bin .add (.var at_) (.var j))]
  let halves := (List.range lanes.log2).map fun n => lanes / 2 ^ (n + 1)
  sums.map (fun (x, t, _, l) => .buffer t (lane x) (.int lanes) l) ++
  [.decl .u64 at_ (.int 0) line,
   .while (.cmp .ge (.bin .sub hi (.var at_)) (.int lanes))
     [.loop j 0 0 (.int lanes) (sums.map fun (x, _, e, l) => .assign (lane x) (.var j) true (there e) l) line,
      .setVar at_ true (.int lanes) line] [] line] ++
  (halves.flatMap fun h => sums.flatMap fun (x, _, _, l) =>
    if h ≤ 2 then (List.range h).map fun n => .assign (lane x) (.int n) true (.index (lane x) (.int (n + h))) l
    else [.loop j 0 0 (.int h) [.assign (lane x) (.var j) true (.index (lane x) (.bin .add (.var j) (.int h))) l] l]) ++
  sums.map (fun (x, _, _, l) => .setVar x true (.index (lane x) (.int 0)) l) ++
  [.while (.cmp .lt (.var at_) hi) (sums.map fun (x, _, e, l) => .setVar x true (e.subst [(iv, .var at_)]) l)
    [.setVar at_ true (.int 1) line] line]

/-- Every loop in it that only adds up. The state counts them. -/
partial def lanesIn (lanes : Nat) (env : List (String × GTy)) : List SStmt → StateT Nat E (List SStmt)
  | [] => return []
  | s :: ss => do
    let sub (b : List SStmt) := lanesIn lanes env b
    let s' ← match s with
      | .loop iv lo less hi body l => do
        match sumsOf iv body with
        | none => return .loop iv lo less hi (← sub body) l :: (← lanesIn lanes env ss)
        | some sums =>
          let typed := sums.filterMap fun (x, e, l) => match env.lookup x with
            | some t => if t == .f32 || t == .f64 then some (x, t, e, l) else none
            | none => none
          if typed.length != sums.length then pure [s] else
          unless lo == 0 && less == 0 do throw [{ msg := "with @fp(reassoc), a loop that does not go from 0 to `i < n`", line := l, unsupported := true }]
          let k ← get
          set (k + 1)
          pure (inLanes lanes k iv hi typed l)
      | .ite c a b l => return .ite c (← sub a) (← sub b) l :: (← lanesIn lanes env ss)
      | .while c b u l => return .while c (← sub b) u l :: (← lanesIn lanes env ss)
      | .pool b l => return .pool (← sub b) l :: (← lanesIn lanes env ss)
      | s => pure [s]
    let here := match s with | .decl t x _ _ => [(x, t)] | _ => []
    return s' ++ (← lanesIn lanes (here ++ env) ss)

/-- The module with its sums in lanes. -/
def Module.reassociated (m : Module) : E Module := do
  let asks (n : String) (d : Sig) : Option Sig := do
    let (sigs, _) ← m.ifaces.lookup n
    sigs.find? fun s => s.isSame d && s.contracts.reassoc
  if !m.ifaces.any fun (_, sigs, _) => sigs.any (·.contracts.reassoc) then return m
  let impls ← m.impls.mapM fun ((n, defs, l) : String × List (Sig × List SStmt) × Nat) => return (n, ← defs.mapM fun ((d, b) : Sig × List SStmt) => do
    let some s := asks n d | return (d, b)
    unless s.contracts.lanes ≤ 1024 do throw [{ msg := s!"@fp(reassoc) with {s.contracts.lanes} lanes, which is the width times the interleaving: at most 1024", line := s.line }]
    let env := d.params.filterMap fun p => p.ty.scalar.map (p.name, ·)
    let (b, k) ← (lanesIn s.contracts.lanes env b).run 0
    if k == 0 then
      throw [{ msg := s!"@fp(reassoc) is for a loop that only adds up, `for (…) \{ sum += …; }`, and `{d.selector}` has none", line := d.line }]
    return (d, b), l)
  -- `@vectorize` has said how many lanes, and that is all there is to it here
  let ifaces := m.ifaces.map fun ((n, sigs, l) : String × List Sig × Nat) =>
    (n, sigs.map fun s => if s.contracts.reassoc then { s with contracts := { s.contracts with vectorize := none } } else s, l)
  return { m with impls, ifaces }

end Wyve
