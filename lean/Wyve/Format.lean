import Wyve.Prelude
/-
  `[WYVString stringWithFormat:@"%@: %zu", name, n]`. The parser makes a call to `WYVFormat` of it,
  to a function whose name says what the format is made of. Here each of those that a module calls
  is written, in Wyve: it is compiled, checked and covered by the theorems like any other.
-/
namespace Wyve

mutual
/-- The functions of `WYVFormat` that are called in it. -/
partial def SExpr.formats : SExpr → List String
  | .index _ a | .neg a | .not a | .cast _ a => a.formats
  | .bin _ a b | .bit _ a b | .logic _ a b | .cmp _ a b | .rem a b => a.formats ++ b.formats
  | .fma a b c | .cond a b c => a.formats ++ b.formats ++ c.formats
  | .call x s as => (if x == formatName then [s] else []) ++ as.flatMap (·.formats)
  | .send x _ as => x.formats ++ as.flatMap (·.formats)
  | _ => []
partial def SStmt.formats : SStmt → List String
  | .log ps _ => ps.flatMap (·.2.formats)
  | .assign _ i _ e _ => i.formats ++ e.formats
  | .setVar _ _ e _ | .decl _ _ e _ | .expr e _ | .records _ _ e _ | .buffer _ _ e _ | .growing _ _ e _ | .pointer _ _ e _ => e.formats
  | .ite c a b _ => c.formats ++ a.flatMap (·.formats) ++ b.flatMap (·.formats)
  | .while c b s _ => c.formats ++ b.flatMap (·.formats) ++ s.flatMap (·.formats)
  | .ret e _ => e.toList.flatMap (·.formats)
  | .record _ _ es _ _ => es.flatMap (·.formats)
  | .pool b _ => b.flatMap (·.formats)
  | .loop _ _ _ hi b _ => hi.formats ++ b.flatMap (·.formats)
  | .leave .. => []
end

/-- Room for a number: 20 digits and a sign, or what a `double` with 20 places needs. -/
def Piece.room (p : Piece) : Nat := match p.plain with
  | .real _ => 360
  | .byte => 1
  | _ => 24

/-- The declaration and the body of one of them. -/
def formatFn (selector : String) : String × String :=
  let pieces := formatOf ((selector.splitOn ":").headD "")
  let values := (pieces.filterMap fun | .inr p => some p | _ => none).zipIdx
  let type (p : Piece) : String := match p.plain with
    | .string => "WYVString" | .size | .hex _ => "WYVUInt64" | .integer => "WYVInt64" | .byte => "WYVByte" | _ => "double"
  let head := s!"+ (WYVString *){" ".intercalate ((((selector.splitOn ":").filter (· != "")).zip values).map fun (l, p, i) => s!"{l}:({type p})p{i}")}"
  -- where the text of a number starts, in an array of `Piece.room`
  let spell (to : String) (p : Piece) (i : Nat) : String := match p.plain with
    | .size => s!"[WYVOutput spell:{to} size:24 digits:p{i} minus:NO]"
    | .integer => s!"[WYVOutput spell:{to} size:24 integer:p{i}]"
    | .real n => s!"[WYVOutput spell:{to} size:360 number:p{i} places:{n}]"
    | .hex up => s!"[WYVOutput spell:{to} size:24 hex:p{i} upper:{if up then "YES" else "NO"}]"
    | _ => "0"
  let body := match pieces with
    | [.inr .size] | [.inr .integer] =>
      -- a number alone is made where it stays
      s!"WYVArray<WYVByte> *text = [WYVArray<WYVByte> arrayWithLength:24];
         WYVUInteger at = {spell "text" (values.headD (.size, 0)).1 0};
         return [WYVString stringWithBytes:text + at length:24 - at];"
    | _ =>
      let isNumber (p : Piece) := !(p matches .string | .byte)
      let numbers := values.filter fun (p, _) => isNumber p
      let buffers := numbers.map fun (p, i) => s!"WYVByte n{i}[{p.room}];"
      let spelled := numbers.map fun (p, i) => (if p.plain == .byte then s!"n{i}[0] = p{i}; " else "") ++ s!"WYVUInteger a{i} = {spell s!"n{i}" p i}; WYVString *s{i} = [WYVString stringWithBytes:n{i} + a{i} length:{p.room} - a{i}];"
      let name (p : Piece) (i : Nat) := if isNumber p then s!"s{i}" else s!"p{i}"
      let fixed := (pieces.map fun | .inl b => b.length | .inr .byte => 1 | _ => 0).sum
      let sizes := (values.filter (·.1 != .byte)).map fun (p, i) => match p with
        | .wide _ w _ => s!"[WYVOutput widthOf:s{i} width:{w} flags:{p.flags}]"
        | _ => s!"{name p i}.length"
      let one (b : BitVec 8) := s!"text[at] = {b.toNat}; at += 1;"
      let (puts, _) := pieces.foldl (init := (([] : List String), 0)) fun (out, i) p => match p with
        | .inl b => (out ++ (b.map one), i)
        | .inr .byte => (out ++ [s!"text[at] = p{i}; at += 1;"], i + 1)
        | .inr q@(.wide _ w _) => (out ++ [s!"at += [WYVOutput pad:s{i} to:text + at room:text.length - at width:{w} flags:{q.flags}];"], i + 1)
        | .inr q => (out ++ [s!"at += [WYVOutput put:{name q i} to:text + at room:text.length - at];"], i + 1)
      "\n".intercalate (buffers ++ spelled ++
        [s!"WYVArray<WYVByte> *text = [WYVArray<WYVByte> arrayWithLength:{" + ".intercalate (sizes ++ [toString fixed])}];", "WYVUInteger at = 0;"] ++ puts ++
        ["return [WYVString stringWithBytes:text length:at];"])
  (head ++ ";", head ++ "\n{\n" ++ body ++ "\n}")

/-- All of them; nothing if there are none. -/
def formatSource (selectors : List String) : String :=
  if selectors.isEmpty then "" else
  let fs := selectors.map formatFn
  s!"@interface {formatName}\n{"\n".intercalate (fs.map (·.1))}\n@end\n@implementation {formatName}\n{"\n".intercalate (fs.map (·.2))}\n@end\n"

end Wyve
