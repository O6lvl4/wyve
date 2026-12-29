import Wyve.Load
/-! What the parser in Lean makes of each file, in the words of show.wyv. For compare_trees.py and compare_files.py. A second argument asks for `statements`,
    a `module`, or the `program` that the file and all it imports are. -/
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

def Ty.dump (t : Ty) : String :=
  let bit (b : Bool) := if b then "1" else "0"
  match t with
  | .record n p c => s!"(record {n} {bit p} {bit c})"
  | t => match t.elem, t.scalar with
    | some e, _ => s!"(pointer {typeName e} {bit t.isConst})"
    | _, some v => typeName v
    | _, _ => "?"

def Contracts.dump (k : Contracts) : String :=
  let names (l : List String) := s!" ({" ".intercalate l})"
  let number (n : Option Nat) := match n with | some n => s!" {n}" | none => " -"
  (match k.effect with | some e => s!" (effect{names e.reads}{names e.writes})" | none => "") ++
  (match k.vectorize with | some v => s!" (vectorize{number v.width}{number v.interleave})" | none => "") ++
  (if k.bounds.isEmpty then "" else s!" (bounds{String.join (k.bounds.map fun (x, n) => s!" {x}:{n}")})") ++
  (if k.limits.isEmpty then "" else s!" (limit{String.join (k.limits.map fun (x, n) => s!" {x}:{n}")})") ++
  (if k.airborne then " (airborne)" else "") ++ (if k.reassoc then " (reassoc)" else "") ++
  (match k.accel with | some .outer => " (outer 1)" | some .transpose => " (transpose 1)" | some .product => s!" (product {k.threads})" | some .scan => " (scan 1)" | some .near => " (scan 2)" | some .order => " (scan 3)" | none => "") ++
  (match k.peak with | some g => s!" (peak {g.percent}{number g.size} {g.line})" | none => "")

def Sig.dump (s : Sig) : String :=
  let ret := match s.ret, s.gives, s.givesStruct with
    | some t, _, _ => typeName t
    | _, some t, _ => if s.givesString then "WYVString" else typeName t ++ "*"
    | _, _, some n => n
    | _, _, _ => "void"
  let bit (b : Bool) := if b then "1" else "0"
  s!" ({s.line} {s.shown} {ret}{String.join (s.params.map fun p => s!" ({p.name} {p.ty.dump} {bit p.noalias} {bit (s.fixed.contains p.name)}{((s.contracts.aligns.lookup p.name).map fun n => s!" align {n}").getD ""})")}{s.contracts.dump})"

def Module.dump (m : Module) : String :=
  let all {α} (l : List α) (f : α → String) := String.join (l.map f)
  all m.ifaces (fun (n, sigs, l) => s!"(interface {l} {n}{all sigs Sig.dump})") ++
  all m.extensions (fun (n, sigs, l) => s!"(extension {l} {n}{all sigs Sig.dump})") ++
  all m.impls (fun (n, defs, l) => s!"(implementation {l} {n}{all defs fun (s, b) => s!"{s.dump} {dumpAll b}"})") ++
  all m.structs (fun (n, fs) => s!"(struct {n}{all fs fun (f, t) => s!" {f}:{((m.parts.find? fun p => p.1 == n && p.2.1 == f).map (·.2.2)).getD (typeName t)}"})") ++
  all m.columnar (fun n => s!"(columns {n})") ++
  all m.defs fun d => s!"(constant {d.line} {d.name} {(d.type.map typeName).getD "WYVString"} {d.value.dump})"

end Wyve

open Wyve in
/-- `list` names a file a line; what becomes of each goes to the same name with `.lean` added. -/
def main (args : List String) : IO Unit := do
  let what := args[1]?.getD ""
  for file in (← IO.FS.lines args.head!) do
    if what == "program" || what == "constants" then
      let (fs, wrong) ← load file
      let read : Except Diag Module := match wrong with | some d => .error d | none => if what == "program" then fs.parsed else fs.join
      let said := match read with
        | .ok m => if what == "program" then m.dump else String.join (m.consts.map fun (n, e) => s!"({n} {e.dump})")
        | .error d => s!"error {d.line} {d.msg}{String.join (d.notes.map (" | " ++ ·))}"
      IO.FS.writeFile (file ++ ".lean") (said ++ "\n")
      continue
    let text ← IO.FS.readFile file
    let mut out := #[]
    match tokensOf text 1 with
    | .error _ => out := #["not read"]
    | .ok all =>
      let mut rest := all.toList
      let count := rest.length
      for start in [0:count] do
        let read : P String := if what == "module" then Module.dump <$> parseModule else if what == "statements" then dumpAll <$> parseStmts else (·.dump) <$> parseExpr
        out := out.push <| match read.run rest with
          | .ok (e, left) => s!"{start} {e} {count - left.length}"
          | .error d => s!"{start} error {d.line} {d.msg}{String.join (d.notes.map (" | " ++ ·))}"
        rest := rest.tail
    IO.FS.writeFile (file ++ ".lean") ("\n".intercalate out.toList ++ "\n")
