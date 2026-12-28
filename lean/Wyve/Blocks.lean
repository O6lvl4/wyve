import Wyve.Dictionary
import Wyve.Prelude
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
  /-- the types to sort by a block -/
  orders : List String := []
  /-- how many blocks the function at hand has had -/
  count : Nat := 0

abbrev B := StateT Rewriting (Except (List Diag))

def refuse {α} (line : Nat) (msg : String) (unsupported := false) : B α := throw [{ msg, line, unsupported }]

def orderText : String := "
@interface WYVOrder
@bounds(xs: n)
+ (void)TYPE:(TYPE *)xs count:(WYVUInt64)n by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n)
+ (void)TYPEFew:(TYPE *)xs count:(WYVUInt64)n by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n)
+ (void)TYPEMany:(TYPE *)xs count:(WYVUInt64)n by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n, other: n)
+ (void)TYPEPart:(TYPE *)xs other:(TYPE *)other count:(WYVUInt64)n rounds:(int)rounds by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n, other: n)
+ (void)TYPELeaf:(TYPE *)xs other:(TYPE *)other count:(WYVUInt64)n by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n, other: n)
+ (void)TYPEEight:(TYPE *)xs other:(TYPE *)other count:(WYVUInt64)n by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n)
+ (void)TYPESmall:(TYPE *)xs count:(WYVUInt64)n done:(WYVUInt64)done by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n, other: n)
+ (void)TYPEFour:(const TYPE *)xs other:(TYPE *)other count:(WYVUInt64)n at:(WYVUInt64)at by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n, other: n)
+ (void)TYPEBoth:(const TYPE *)xs other:(TYPE *)other count:(WYVUInt64)n at:(WYVUInt64)at half:(WYVUInt64)h by:(int (^)(TYPE, TYPE))order;
@bounds(left: h, right: h, low: h, high: h)
+ (BOOL)TYPEEnds:(const TYPE *)left right:(const TYPE *)right low:(TYPE *)low high:(TYPE *)high count:(WYVUInt64)h by:(int (^)(TYPE, TYPE))order;
@bounds(from: n, to: n)
+ (void)TYPEMove:(const TYPE *)from to:(TYPE *)to count:(WYVUInt64)n;
@bounds(xs: n)
+ (WYVUInt64)TYPEMiddle:(const TYPE *)xs count:(WYVUInt64)n a:(WYVUInt64)a b:(WYVUInt64)b c:(WYVUInt64)c by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n)
+ (WYVUInt64)TYPERun:(TYPE *)xs count:(WYVUInt64)n by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n, other: n)
+ (void)TYPEMerge:(TYPE *)xs other:(TYPE *)other count:(WYVUInt64)n mid:(WYVUInt64)mid by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n, other: n)
+ (void)TYPEHalves:(TYPE *)xs other:(TYPE *)other count:(WYVUInt64)n by:(int (^)(TYPE, TYPE))order;
@bounds(xs: n, other: n)
+ (void)TYPELeast:(TYPE *)xs other:(TYPE *)other count:(WYVUInt64)n pivot:(TYPE)pivot rounds:(int)rounds by:(int (^)(TYPE, TYPE))order;
@end
@implementation WYVOrder

+ (void)TYPE:(TYPE *)xs count:(WYVUInt64)n by:(int (^)(TYPE, TYPE))order
{
    if (n < 2) { return; }
    WYVUInt64 run = [WYVOrder TYPERun:xs count:n by:order];
    if (run == n) { return; }
    if (n <= 32) { [WYVOrder TYPEFew:xs count:n by:order]; return; }
    [WYVOrder TYPEMany:xs count:n by:order];
}
// how many are in order from the start; if all are the other way round, they are turned
+ (WYVUInt64)TYPERun:(TYPE *)xs count:(WYVUInt64)n by:(int (^)(TYPE, TYPE))order
{
    TYPE a = xs[0];
    TYPE b = xs[1];
    int first = order(b, a);
    WYVUInt64 i = 2;
    TYPE last = b;
    if (first < 0) {
        while (i < n) { TYPE x = xs[i]; int which = order(x, last); if (which >= 0) { break; } last = x; i += 1; }
        if (i < n) { return 1; }
        for (WYVUInt64 k = 0; k < n / 2; k++) { TYPE x = xs[k]; TYPE y = xs[n - 1 - k]; xs[k] = y; xs[n - 1 - k] = x; }
        return n;
    }
    while (i < n) { TYPE x = xs[i]; int which = order(x, last); if (which < 0) { break; } last = x; i += 1; }
    return i;
}
+ (void)TYPEFew:(TYPE *)xs count:(WYVUInt64)n by:(int (^)(TYPE, TYPE))order
{
    TYPE other[32];
    [WYVOrder TYPELeaf:xs other:other count:n by:order];
}
+ (void)TYPEMany:(TYPE *)xs count:(WYVUInt64)n by:(int (^)(TYPE, TYPE))order
{
    TYPE other[n];
    // a look at pairs of neighbours: is it nearly in order?
    WYVUInt64 step = (n - 1) / 32;
    WYVUInt64 turned = 0;
    for (WYVUInt64 k = 0; k < 32; k++) {
        TYPE x = xs[k * step];
        TYPE y = xs[k * step + 1];
        int which = order(y, x);
        if (which < 0) { turned += 1; }
    }
    if (turned < 4) { [WYVOrder TYPEHalves:xs other:other count:n by:order]; return; }
    int rounds = 16;
    WYVUInt64 rest = n;
    while (rest > 1) { rest = rest / 2; rounds += 1; }
    [WYVOrder TYPEPart:xs other:other count:n rounds:rounds by:order];
}
// four in order, from xs to other, with no branch
+ (void)TYPEFour:(const TYPE *)xs other:(TYPE *)other count:(WYVUInt64)n at:(WYVUInt64)at by:(int (^)(TYPE, TYPE))order
{
    if (n < 4 || at > n - 4) { return; }
    TYPE p = xs[at];
    TYPE q = xs[at + 1];
    TYPE r = xs[at + 2];
    TYPE s = xs[at + 3];
    int qp = order(q, p);
    int sr = order(s, r);
    WYVUInt64 a = at + (qp < 0 ? 1 : 0);
    WYVUInt64 b = at + (qp < 0 ? 0 : 1);
    WYVUInt64 c = at + (sr < 0 ? 3 : 2);
    WYVUInt64 d = at + (sr < 0 ? 2 : 3);
    TYPE va = xs[a];
    TYPE vb = xs[b];
    TYPE vc = xs[c];
    TYPE vd = xs[d];
    int ca = order(vc, va);
    int db = order(vd, vb);
    WYVUInt64 least = ca < 0 ? c : a;
    WYVUInt64 most = db < 0 ? b : d;
    WYVUInt64 left = ca < 0 ? a : (db < 0 ? c : b);
    WYVUInt64 right = db < 0 ? d : (ca < 0 ? b : c);
    TYPE vl = xs[left];
    TYPE vr = xs[right];
    int rl = order(vr, vl);
    WYVUInt64 lo = rl < 0 ? right : left;
    WYVUInt64 hi = rl < 0 ? left : right;
    TYPE v0 = xs[least]; other[at] = v0;
    TYPE v1 = xs[lo]; other[at + 1] = v1;
    TYPE v2 = xs[hi]; other[at + 2] = v2;
    TYPE v3 = xs[most]; other[at + 3] = v3;
}
// the halves of xs[at ..< at + 2h], each in order, from both ends at once
+ (void)TYPEBoth:(const TYPE *)xs other:(TYPE *)other count:(WYVUInt64)n at:(WYVUInt64)at half:(WYVUInt64)h by:(int (^)(TYPE, TYPE))order
{
    BOOL whole = [WYVOrder TYPEEnds:xs + at right:xs + (at + h) low:other + at high:other + (at + h) count:h by:order];
    if (whole) { return; }
    // the order contradicts itself, and the two ends met in the wrong place: one end only, then
    WYVUInt64 a = at;
    WYVUInt64 b = at + h;
    for (WYVUInt64 k = at; k < at + 2 * h; k += 1) {
        BOOL left = b >= at + 2 * h;
        if (a < at + h && b < at + 2 * h) {
            TYPE x = xs[a];
            TYPE y = xs[b];
            int which = order(x, y);
            left = which <= 0;
        }
        if (left) { TYPE z = xs[a]; other[k] = z; a += 1; } else { TYPE z = xs[b]; other[k] = z; b += 1; }
    }
}
// r of the least k are from the right, and s of the greatest k from the left
+ (BOOL)TYPEEnds:(const TYPE *)left right:(const TYPE *)right low:(TYPE *)low high:(TYPE *)high count:(WYVUInt64)h by:(int (^)(TYPE, TYPE))order
{
    WYVUInt64 r = 0;
    WYVUInt64 s = 0;
    for (WYVUInt64 k = 0; k < h; k++) {
        TYPE x = left[k - r];
        TYPE y = right[r];
        int front = order(y, x);
        TYPE u = x; if (front < 0) { u = y; }
        low[k] = u;
        if (front < 0) { r += 1; }
        TYPE z = left[h - 1 - s];
        TYPE w = right[h - 1 - (k - s)];
        int back = order(w, z);
        TYPE v = w; if (back < 0) { v = z; }
        high[h - 1 - k] = v;
        if (back < 0) { s += 1; }
    }
    return r == s;
}
+ (void)TYPESmall:(TYPE *)xs count:(WYVUInt64)n done:(WYVUInt64)done by:(int (^)(TYPE, TYPE))order
{
    for (WYVUInt64 i = done; i < n; i += 1) {
        TYPE x = xs[i];
        WYVUInt64 j = i;
        while (j > 0) {
            TYPE y = xs[j - 1];
            int which = order(y, x);
            if (which <= 0) { break; }
            xs[j] = y;
            j -= 1;
        }
        xs[j] = x;
    }
}
+ (WYVUInt64)TYPEMiddle:(const TYPE *)xs count:(WYVUInt64)n a:(WYVUInt64)a b:(WYVUInt64)b c:(WYVUInt64)c by:(int (^)(TYPE, TYPE))order
{
    TYPE x = xs[a];
    TYPE y = xs[b];
    TYPE z = xs[c];
    int xy = order(x, y);
    int yz = order(y, z);
    int xz = order(x, z);
    if (xy < 0) { if (yz < 0) { return b; } if (xz < 0) { return c; } return a; }
    if (xz < 0) { return a; }
    if (yz < 0) { return c; }
    return b;
}
+ (void)TYPEMove:(const TYPE *)from to:(TYPE *)to count:(WYVUInt64)n { for (WYVUInt64 i = 0; i < n; i++) { TYPE x = from[i]; to[i] = x; } }
+ (void)TYPEEight:(TYPE *)xs other:(TYPE *)other count:(WYVUInt64)n by:(int (^)(TYPE, TYPE))order
{
    [WYVOrder TYPEFour:xs other:other count:n at:0 by:order];
    [WYVOrder TYPEFour:xs other:other count:n at:4 by:order];
    [WYVOrder TYPEBoth:other other:xs count:n at:0 half:4 by:order];
}
+ (void)TYPELeaf:(TYPE *)xs other:(TYPE *)other count:(WYVUInt64)n by:(int (^)(TYPE, TYPE))order
{
    if (n < 8) {
        if (n < 4) { [WYVOrder TYPESmall:xs count:n done:1 by:order]; return; }
        [WYVOrder TYPEFour:xs other:other count:n at:0 by:order];
        [WYVOrder TYPEMove:other to:xs count:4];
        [WYVOrder TYPESmall:xs count:n done:4 by:order];
        return;
    }
    if (n >= 16 && n < 32) {
        // four quarters, then two ends at a time
        WYVUInt64 q = n / 4;
        for (WYVUInt64 at = 0; at < 4 * q; at += q) { [WYVOrder TYPEFour:xs other:other count:n at:at by:order]; }
        for (WYVUInt64 at = 0; at < 4 * q; at += q) {
            [WYVOrder TYPEMove:other + at to:xs + at count:4];
            if (q > 4) { [WYVOrder TYPESmall:xs + at count:q done:4 by:order]; }
        }
        [WYVOrder TYPEBoth:xs other:other count:n at:0 half:q by:order];
        [WYVOrder TYPEBoth:xs other:other count:n at:2 * q half:q by:order];
        [WYVOrder TYPEBoth:other other:xs count:n at:0 half:2 * q by:order];
        [WYVOrder TYPESmall:xs count:n done:4 * q by:order];
        return;
    }
    WYVUInt64 h = n / 2;
    if (h >= 8) {
        [WYVOrder TYPEEight:xs other:other count:h by:order]; [WYVOrder TYPEEight:xs + h other:other count:h by:order];
        [WYVOrder TYPESmall:xs count:h done:8 by:order]; [WYVOrder TYPESmall:xs + h count:h done:8 by:order];
    } else {
        [WYVOrder TYPEFour:xs other:other count:n at:0 by:order]; [WYVOrder TYPEFour:xs other:other count:n at:h by:order];
        for (WYVUInt64 i = 0; i < 4; i++) { TYPE x = other[i]; xs[i] = x; TYPE y = other[h + i]; xs[h + i] = y; }
        [WYVOrder TYPESmall:xs count:h done:4 by:order]; [WYVOrder TYPESmall:xs + h count:h done:4 by:order];
    }
    [WYVOrder TYPEBoth:xs other:other count:n at:0 half:h by:order];
    [WYVOrder TYPEMove:other to:xs count:2 * h];
    [WYVOrder TYPESmall:xs count:n done:2 * h by:order];
}
+ (void)TYPEHalves:(TYPE *)xs other:(TYPE *)other count:(WYVUInt64)n by:(int (^)(TYPE, TYPE))order
{
    if (n <= 24) { [WYVOrder TYPESmall:xs count:n done:1 by:order]; return; }
    [WYVOrder TYPEHalves:xs other:other count:n / 2 by:order];
    [WYVOrder TYPEHalves:xs + n / 2 other:other count:n - n / 2 by:order];
    TYPE x = xs[n / 2 - 1];
    TYPE y = xs[n / 2];
    int which = order(x, y);
    if (which > 0) { [WYVOrder TYPEMerge:xs other:other count:n mid:n / 2 by:order]; }
}
+ (void)TYPEMerge:(TYPE *)xs other:(TYPE *)other count:(WYVUInt64)n mid:(WYVUInt64)mid by:(int (^)(TYPE, TYPE))order
{
    [WYVOrder TYPEMove:xs to:other count:mid];
    WYVUInt64 a = 0;
    WYVUInt64 b = mid;
    WYVUInt64 k = 0;
    while (a < mid && b < n) {
        TYPE x = other[a];
        TYPE y = xs[b];
        int which = order(x, y);
        if (which <= 0) { xs[k] = x; a += 1; } else { xs[k] = y; b += 1; }
        k += 1;
    }
    while (a < mid) { TYPE x = other[a]; xs[k] = x; a += 1; k += 1; }
}
+ (void)TYPEPart:(TYPE *)xs other:(TYPE *)other count:(WYVUInt64)n rounds:(int)rounds by:(int (^)(TYPE, TYPE))order
{
    if (n <= 24) { [WYVOrder TYPELeaf:xs other:other count:n by:order]; return; }
    // bad luck, or bad intent: from here on in halves, which is never slow
    if (rounds == 0) { [WYVOrder TYPEHalves:xs other:other count:n by:order]; return; }
    WYVUInt64 e = n / 8;
    WYVUInt64 m = [WYVOrder TYPEMiddle:xs count:n a:e b:e * 4 c:e * 7 by:order];
    if (n > 128) {
        WYVUInt64 p = [WYVOrder TYPEMiddle:xs count:n a:e / 2 b:e * 2 c:e * 3 by:order];
        WYVUInt64 q = [WYVOrder TYPEMiddle:xs count:n a:e * 5 b:e * 6 c:n - 1 by:order];
        m = [WYVOrder TYPEMiddle:xs count:n a:p b:m c:q by:order];
    }
    TYPE pivot = xs[m];
    WYVUInt64 l = 0;
    for (WYVUInt64 i = 0; i < n; i++) {
        TYPE x = xs[i];
        int which = order(x, pivot);
        xs[l] = x;
        other[i - l] = x;
        if (which < 0) { l += 1; }
    }
    [WYVOrder TYPEMove:other to:xs + l count:n - l];
    if (l < n / 16) {
        // few are less than the pivot: perhaps many are equal to it, and those are done
        [WYVOrder TYPELeast:xs + l other:other count:n - l pivot:pivot rounds:rounds - 1 by:order];
        [WYVOrder TYPEPart:xs other:other count:l rounds:rounds - 1 by:order];
        return;
    }
    [WYVOrder TYPEPart:xs other:other count:l rounds:rounds - 1 by:order];
    [WYVOrder TYPEPart:xs + l other:other count:n - l rounds:rounds - 1 by:order];
}
+ (void)TYPELeast:(TYPE *)xs other:(TYPE *)other count:(WYVUInt64)n pivot:(TYPE)pivot rounds:(int)rounds by:(int (^)(TYPE, TYPE))order
{
    WYVUInt64 l = 0;
    for (WYVUInt64 i = 0; i < n; i++) {
        TYPE x = xs[i];
        int which = order(x, pivot);
        xs[l] = x;
        other[i - l] = x;
        if (which <= 0) { l += 1; }
    }
    [WYVOrder TYPEMove:other to:xs + l count:n - l];
    [WYVOrder TYPEPart:xs + l other:other count:n - l rounds:rounds by:order];
}
@end
"

/-- `[balls sortUsingComparator:^(Ball a, Ball b) { … }]`, as `Ball:count:by:`. What is equal stays in
    its order, there is no slow case, and whatever the block says, nothing is lost.

    It divides around a middle element, down to 24, which are sorted by fours and merged from both
    ends at once; none of that has a branch that depends on the data. That each count stays behind
    the loop's index is proven, so their checks are gone. What is nearly in order is merged instead,
    with branches, which are then easy to foresee. -/
def orderFor (t : String) : String := orderText.replace "TYPE" t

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
  let some callee := (st.ifaces.lookup x).bind fun (sigs, _) => sigs.find? (·.selector == s)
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
  let newFirst := s!"{callee.first}${which}"
  let call : SExpr := .call x newFirst (args ++ brought)
  if (← get).versions.contains (x, newFirst) then return call
  modify fun s => { s with versions := (x, newFirst) :: s.versions }
  let some (((_, defs, _), at_)) := st.impls.zipIdx.find? fun ((n, defs, _), _) => n == x && defs.any (·.1.selector == s)
    | refuse callee.line s!"`{s}` is declared in @interface {x} but never implemented"
  let some (_, body) := defs.find? (·.1.selector == s) | refuse line "no such definition"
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
      if (env.lookup f).isNone && ["max", "min", "abs", "exp", "log", "sqrt", "sin", "cos", "tanh", "pow", "floor", "ceil"].contains f then
        refuse line s!"calling `{f}` is not implemented in the Lean core yet" (unsupported := true)
      let some (.block i sel n more) := env.lookup f | refuse line s!"`{f}` is not a block, and there are no functions but in an @interface: `[Name {f}:…]`"
      unless as.length == n do refuse line s!"the block `{f}` takes {n} arguments, not {as.length}"
      return .call i sel ((← as.mapM go) ++ more)
    if s == "sortUsingComparator:" then if let [b] := as then
      let type ← match env.lookup x with
        | some (.array t c) => if c then refuse line s!"`{x}` is `const`, so it cannot be sorted" else pure t
        | some (.growing t) => pure t
        | _ => refuse line s!"`{x}` is not an array"
      if type == "WYVString" then refuse line "sorting strings by a block; `[names sort]` puts them in order by bytes" (unsupported := true)
      unless (← get).orders.contains type do
        let m ← match parse (orderFor type) with
          | .ok m => pure m
          | .error d => throw [{ d with msg := s!"in the prelude: {d.msg}" }]
        modify fun st => { st with orders := type :: st.orders
                                   ifaces := match st.ifaces.lookup "WYVOrder" with
                                     | none => st.ifaces ++ m.ifaces
                                     | some _ => st.ifaces.map fun ((n, sigs, l) : String × List Sig × Nat) => (n, if n == "WYVOrder" then sigs ++ m.ifaces.flatMap (·.2.1) else sigs, l)
                                   impls := st.impls ++ m.impls }
      return ← versionFor place iface first env line "WYVOrder" s!"{type}:count:by:" [.var x, .var (manyOf x), b]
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
      | .growing t x _ _ => if t == "frozen" then [] else if t.startsWith "dictionary " then [(x, .value (.record t true false))] else [(x, .growing t)]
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

/-- The module without blocks. A function that takes one is there once for each it is passed. -/
def Module.unblock (m : Module) : Except (List Diag) Module := do
  let takes := m.ifaces.any (·.2.1.any Sig.takesBlock)
  unless takes || m.impls.any (fun i => i.2.1.any fun d => d.2.any (·.hasBlock)) do return m
  let work : B (List (String × List (Sig × List SStmt) × Nat)) :=
    m.impls.zipIdx.mapM fun ((n, defs, l), at_) => do
      let defs ← (defs.filter fun d => !d.1.takesBlock).mapM fun ((d, b) : Sig × List SStmt) => do
        unless takes || b.any (·.hasBlock) do return (d, b)
        modify fun s => { s with count := 0 }
        return (d, ← stmtsB at_ n d.first (d.params.filterMap fun p => (heldBy p).map (p.name, ·)) b)
      -- a function that is passed no block here is still to be checked: with one that does nothing
      return (n, defs, l)
  let work : B (List (String × List (Sig × List SStmt) × Nat)) := do
    let impls ← work
    for ((n, defs, _), at_) in m.impls.zipIdx do
      for (d, _) in defs do
        if !d.takesBlock || (← get).versions.any fun (x, f) => x == n && f.startsWith (d.first ++ "$") then continue
        unless (m.ifaces.lookup n).any fun (sigs, _) => sigs.any (·.selector == d.selector) do
          refuse d.line s!"`{d.selector}` is not declared in @interface {n}"
        let env := d.params.filterMap fun p => (heldBy p).map (p.name, ·)
        let args ← d.params.mapM fun p => match blockType p.ty with
          | none => pure (SExpr.var p.name)
          | some (ret, types) => match tokensOf (if ret == "void" then "}" else if ret == "BOOL" then "return NO; }" else s!"return ({ret})0; }") d.line with
            | .ok ts => pure (.block (types.zipIdx.map fun (t, i) => (t, s!"x{i}")) (ts.toList.filter (·.kind != .eof)) d.line)
            | .error e => throw [e]
        modify fun s => { s with count := 0 }
        discard <| versionFor at_ n (d.first ++ "$unused") env d.line n d.selector args
    return impls
  let (impls, s) ← work.run { ifaces := m.ifaces, impls := m.impls }
  -- the versions of what is in the prelude have an @implementation of their own
  let impls := impls ++ (s.impls.drop impls.length).map fun ((n, defs, l) : String × List (Sig × List SStmt) × Nat) => (n, defs.filter fun d => !d.1.takesBlock, l)
  let impls := impls.zipIdx.map fun ((n, defs, l), at_) => (n, defs ++ (s.made.filter (·.place == at_)).map fun d => (d.sig, d.body), l)
  let ifaces := s.ifaces.map fun ((n, sigs, l) : String × List Sig × Nat) =>
    (n, sigs.filter (!·.takesBlock) ++ (s.made.filter (·.iface == n)).map (·.sig), l)
  return { m with ifaces, impls }

end Wyve
