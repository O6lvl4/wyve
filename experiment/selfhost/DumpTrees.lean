import Wyve.Parse
/-! What the parser in Lean makes of each file, in the words of trees.wyv. For compare_trees.py. A second argument asks for statements. -/
namespace Wyve

def typeName (t : GTy) : String := ((typeNames.find? (·.2 == t)).map (·.1)).getD "?"

def BinOp.dump : BinOp → String | .add => "+" | .sub => "-" | .mul => "*" | .div => "/"
def Cmp.dump : Cmp → String | .lt => "<" | .le => "<=" | .gt => ">" | .ge => ">=" | .eq => "==" | .ne => "!="
def IOp.dump : IOp → String | .and => "&" | .or => "|" | .xor => "^" | .shl => "<<" | .shr => ">>" | _ => "?"

partial def SExpr.dump : SExpr → String
  | .int n => s!"{n}"
  | .float b => s!"f{b}"
  | .double b => s!"d{b}"
  | .string bs => bs.foldl (fun s b => s ++ s!" {b.toNat}") "(text" ++ ")"
  | .bool yes => if yes then "YES" else "NO"
  | .var x => x
  | .index a i => s!"(at {a} {i.dump})"
  | .bin op a b => s!"({BinOp.dump op} {a.dump} {b.dump})"
  | .neg a => s!"(neg {a.dump})"
  | .rem a b => s!"(% {a.dump} {b.dump})"
  | .fma a b c => s!"(fma {a.dump} {b.dump} {c.dump})"
  | .cmp c a b => s!"({Cmp.dump c} {a.dump} {b.dump})"
  | .bit op a b => s!"({IOp.dump op} {a.dump} {b.dump})"
  | .logic and a b => s!"({if and then "&&" else "||"} {a.dump} {b.dump})"
  | .not a => s!"(! {a.dump})"
  | .cond c a b => s!"(? {c.dump} {a.dump} {b.dump})"
  | .cast t a => s!"(cast {typeName t} {a.dump})"
  | .call i s as =>
    let all := String.join (as.map (" " ++ ·.dump))
    if i.startsWith "^" then s!"(run {i.drop 1}{all})" else if s == "#make" then s!"(make {i}{all})" else s!"(call {i} {s}{all})"
  | .send to s as => s!"(send {s} {to.dump}{String.join (as.map (" " ++ ·.dump))})"
  | .block ps body line => s!"(block {line} {body.length}{String.join (ps.map fun (t, x) => s!" {t} {x}")})"

mutual
partial def SStmt.dump : SStmt → String
  | .log ps l => s!"(log {l}{String.join (ps.map fun (p, e) => if p == .text then s!" {e.dump}" else s!" ({p.show} {e.dump})")})"
  | .assign a i add e l => s!"(assign {l} {a} {i.dump} {if add then "+=" else "="} {e.dump})"
  | .setVar x add e l => s!"(set {l} {x} {if add then "+=" else "="} {e.dump})"
  | .decl t x e l => s!"(declare {l} {typeName t} {x} {e.dump})"
  | .ite c a b l => s!"(if {l} {c.dump} {dumpAll a} {dumpAll b})"
  | .while c a b l => s!"(while {l} {c.dump} {dumpAll a} {dumpAll b})"
  | .ret none l => s!"(return {l})"
  | .ret (some e) l => s!"(return {l} {e.dump})"
  | .expr e l => s!"(do {l} {e.dump})"
  | .leave stay l => s!"({if stay then "continue" else "break"} {l})"
  | .record t x es list l =>
    let how := if list then "{" else "="
    s!"(record {l} {t} {x} {how}{String.join (es.map (" " ++ ·.dump))})"
  | .records t x e l => s!"(records {l} {t} {x} {e.dump})"
  | .pointer t x e l => s!"(pointer {l} {t} {x} {e.dump})"
  | .growing t x e l => s!"(growing {l} {t} {x} {e.dump})"
  | .pool b l => s!"(pool {l} {dumpAll b})"
  | .buffer t x e l => s!"(buffer {l} {typeName t} {x} {e.dump})"
  | .loop x lo sub hi b l => s!"(loop {l} {x} {lo} {sub} {hi.dump} {dumpAll b})"
partial def dumpAll (b : List SStmt) : String := "{" ++ " ".intercalate (b.map (·.dump)) ++ "}"
end

end Wyve

open Wyve in
/-- `list` names a file a line; what becomes of each goes to the same name with `.lean` added. -/
def main (args : List String) : IO Unit := do
  let bodies := args.length > 1
  for file in (← IO.FS.lines args.head!) do
    let text ← IO.FS.readFile file
    let mut out := #[]
    match tokensOf text 1 with
    | .error _ => out := #["not read"]
    | .ok all =>
      let mut rest := all.toList
      let count := rest.length
      for start in [0:count] do
        let read : P String := if bodies then dumpAll <$> parseStmts else (·.dump) <$> parseExpr
        out := out.push <| match read.run rest with
          | .ok (e, left) => s!"{start} {e} {count - left.length}"
          | .error d => s!"{start} error {d.line} {d.msg}"
        rest := rest.tail
    IO.FS.writeFile (file ++ ".lean") ("\n".intercalate out.toList ++ "\n")
