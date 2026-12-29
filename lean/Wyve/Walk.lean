import Wyve.Parse
/-! What statements and expressions name, set and hold, and the same with every expression in them changed. -/
namespace Wyve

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
  | .record t _ es _ _ => t.startsWith "^" || es.any (·.hasBlock)
  | .pool b _ => b.any (·.hasBlock)
  | .loop _ _ _ hi b _ => hi.hasBlock || b.any (·.hasBlock)
  | .leave .. => false

/-- With `f` for every expression in it, the inner ones first. -/
partial def SExpr.mapped (f : SExpr → SExpr) (e : SExpr) : SExpr :=
  let go := SExpr.mapped f
  f <| match e with
  | .index a i => .index a (go i)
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
  | e => e

partial def SStmt.mapped (f : SExpr → SExpr) (s : SStmt) : SStmt :=
  let e := SExpr.mapped f
  let b (ss : List SStmt) := ss.map (SStmt.mapped f)
  match s with
  | .log ps l => .log (ps.map fun (p, x) => (p, e x)) l
  | .assign a i add x l => .assign a (e i) add (e x) l
  | .setVar x add v l => .setVar x add (e v) l
  | .decl t x v l => .decl t x (e v) l
  | .ite c x y l => .ite (e c) (b x) (b y) l
  | .while c x y l => .while (e c) (b x) (b y) l
  | .ret v l => .ret (v.map e) l
  | .expr v l => .expr (e v) l
  | .leave s l => .leave s l
  | .record t x es k l => .record t x (es.map e) k l
  | .records t x n l => .records t x (e n) l
  | .pointer t x v l => .pointer t x (e v) l
  | .growing t x v l => .growing t x (e v) l
  | .pool x l => .pool (b x) l
  | .buffer t x n l => .buffer t x (e n) l
  | .loop i lo k hi x l => .loop i lo k (e hi) (b x) l

/-- The same for the expressions of the statement itself, and not those of the statements in it. -/
def SStmt.mappedHere (f : SExpr → SExpr) : SStmt → SStmt
  | .ite c a b l => .ite (c.mapped f) a b l
  | .while c b u l => .while (c.mapped f) b u l
  | .pool b l => .pool b l
  | .loop i lo k hi b l => .loop i lo k (hi.mapped f) b l
  | s => s.mapped f

end Wyve
