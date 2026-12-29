import Wyve.Load
import Wyve.EmitFn
/-! What becomes of each program on its way to the check, in the words of `stages/main.rt`. For compare_stages.py. -/
namespace Wyve
def typeName (t : GTy) : String := ((typeNames.find? (·.2 == t)).map (·.1)).getD "?"

def BinOp.dump : BinOp → String | .add => "+" | .sub => "-" | .mul => "*" | .div => "/"
def Cmp.dump : Cmp → String | .lt => "<" | .le => "<=" | .gt => ">" | .ge => ">=" | .eq => "==" | .ne => "!="
def IOp.dump : IOp → String | .and => "&" | .or => "|" | .xor => "^" | .shl => "<<" | .shr => ">>" | .wadd => "?+" | _ => "?"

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
    | _, _, some n => n
    | some t, _, _ => typeName t
    | _, some t, _ => if s.givesString then "WYVString" else typeName t ++ "*"
    | _, _, _ => "void"
  let bit (b : Bool) := if b then "1" else "0"
  s!" ({s.line} {s.shown} {ret}{String.join (s.params.map fun p => s!" ({p.name} {p.ty.dump} {bit p.noalias} {bit (s.fixed.contains p.name)}{((s.contracts.aligns.lookup p.name).map fun n => s!" align {n}").getD ""})")}{s.contracts.dump})"

def Module.stage (m : Module) : String :=
  let all {α} (l : List α) (f : α → String) := String.join (l.map f)
  all m.ifaces (fun (n, sigs, l) => s!"(interface {l} {n}{all sigs fun s => (if s.isPrivate then "1" else "0") ++ s.dump})\n") ++
  all m.impls (fun (n, defs, l) => s!"(implementation {l} {n}{all defs fun (s, b) => s!"{s.dump} {dumpAll b}\n"})\n") ++
  all m.structs (fun (n, fs) => s!"(struct {n}{all fs fun (f, t) => s!" {f}:{typeName t}"})\n") ++
  all m.parts (fun (n, f, t) => s!"(part {n} {f} {t})") ++ all m.texts (fun (n, f) => s!"(string {n} {f})") ++
  all m.lists (fun (n, f, t) => s!"(list {n} {f} {t})") ++
  all m.layouts (fun (n, os, size) => s!"(layout {n} {os} {size})") ++
  all m.constsOf.zipIdx fun (v, k) => s!"\n{k}:{all v fun (n, e) => s!" {n}={e.dump}"}"

/-- The first part of `elabProg`, word for word. -/
def flatOf (m : Module) : E Module := do
  for (n, _, line) in m.ifaces do
    if preludeNames.contains n || (n == programName && !m.impls.any fun (n', defs, _) => n' == n && defs.any (·.1.selector == "main")) then
      err line s!"`{n}` is the language's own"
  let m := (← m.rowed).boxed
  let written := m
  let m ← (← (← (← ((← m.gridded).surfaced m).owned).conform).reassociated).settle
  let (m, sorts) ← m.unblock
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
  let m ← (← { m with impls, ifaces }.listed).texted
  let copied (e : SExpr) : SExpr := match e with | .call "WYVString" "stringWithBytes:length:" _ => .send e "stringByAppendingString:" [.string []] | e => e
  let impls := m.impls.map fun ((n, defs, l) : String × List (Sig × List SStmt) × Nat) => (n, defs.map fun ((d, b) : Sig × List SStmt) => (d, b.map (SStmt.mapped copied)), l)
  let m : Module := { m with impls }
  let formats := (m.impls.flatMap fun ((_, defs, _) : String × List (Sig × List SStmt) × Nat) => defs.flatMap fun d => d.2.flatMap (·.formats)).eraseDups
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
  return m

def flatStage (m : Module) : String :=
  let one (n : String) (d : Sig) : String :=
    let shape := d.shape.map fun (x, r) => s!"{x}:{(r.map (·.type)).getD "-"}"
    let sp := " ".intercalate
    s!"\n{n} {d.selector} ret {(d.ret.map typeName).getD "-"} also {sp (d.also.map typeName)} shape {sp shape} values {sp d.values} strings {sp d.strings} grows {sp (d.grows.map fun (x, t) => s!"{x}:{t}")} reads {sp d.reads}"
  m.stage ++ String.join (m.ifaces.flatMap fun (n, sigs, _) => sigs.map (one n)) ++ String.join (m.impls.flatMap fun (n, defs, _) => defs.map fun d => one n d.1)

def numberOf (t : Option GTy) : String := (t.map typeName).getD "-"
def IOp.signOf : IOp → String | .add => "+" | .sub => "-" | .mul => "*" | .div => "/" | .rem => "%" | .and => "&" | .or => "|" | .xor => "^" | .shl => "<<" | .shr => ">>" | .wadd => "?+" | .wsub => "?-" | .wmul => "?*"

partial def GE.dump : {t : GTy} → GE t → String
  | t, .var _ x => s!"{x}:{typeName t}"
  | _, .i32 v => s!"{v.toNat}#int"
  | _, .u64 v => s!"{v.toNat}#WYVUInt64"
  | _, .f32 v => s!"{v.toNat}#float"
  | _, .u8 v => s!"{v.toNat}#WYVByte"
  | _, .i64 v => s!"{v.toNat}#WYVInt64"
  | _, .f64 v => s!"{v.toNat}#double"
  | t, .bin _ op a b => s!"({op.signOf} {typeName t} {a.dump} {b.dump})"
  | t, .neg _ a => s!"(neg {typeName t} {a.dump})"
  | _, .fma a b c => s!"(fma {a.dump} {b.dump} {c.dump})"
  | _, .cmp t op a b => s!"({op.dump} {typeName t} {a.dump} {b.dump})"
  | _, .conv a b e => s!"(conv {typeName a} {typeName b} {e.dump})"
  | _, .bits a b e => s!"(bits {typeName a} {typeName b} {e.dump})"
  | _, .load t a n i => s!"(load {typeName t} {a} {n} {i.dump})"
  | _, .size a n => s!"(size {a} {n})"

def bytesOf (b : List (BitVec 8)) : String := String.join (b.map fun b => s!" {b.toNat}")
def placeOf' (v : GTy × String) : String := s!" {v.2}:{typeName v.1}"
def bindOf (b : String × GTy × Nat) : String := s!" {b.1}:{typeName b.2.1}:{b.2.2}"

partial def GS.dump : GS → String
  | .skip => "skip"
  | .seq a b => s!"<{a.dump}; {b.dump}>"
  | .set t x e => s!"(set {typeName t} {x} {e.dump})"
  | .store t a n i e => s!"(store {typeName t} {a} {n} {i.dump} {e.dump})"
  | .ite c a b => "(if " ++ c.dump ++ " {" ++ a.dump ++ "} {" ++ b.dump ++ "})"
  | .while c b => "(while " ++ c.dump ++ " {" ++ b.dump ++ "})"
  | .ret => "ret"
  | .retv t e => s!"(retv {typeName t} {e.dump})"
  | .retp a len off n => s!"(retp {a} {len} {off} {n})"
  | .hand v xs more => s!"(hand{(v.map placeOf').getD " -"} |{String.join (xs.map fun x => s!" {x.1}:{x.2}")} |{String.join (more.map placeOf')})"
  | .call k =>
    let args := String.join (k.args.map fun | .val _ e => s!" {e.dump}" | .ptr x e => s!" &{x}+{e.dump}")
    let checks := String.join (k.checks.map fun (a, b, c) => s!" {a}:{b}:{c}")
    let takes := String.join (k.takes.map fun (b, n) => s!"{bindOf b}:{n}")
    s!"(call {k.fn} {numberOf k.ret}{(k.dst.map placeOf').getD " -"} ({" ".intercalate k.names}) |{args} |{checks} |{(k.bind.map bindOf).getD " -"} |{takes} |{String.join (k.also.map placeOf')})"
  | .name k t x a n => s!"(name {k} {typeName t} {x} {a} {n})"
  | .alloc k t x n => s!"(alloc {k} {typeName t} {x} {n.dump})"
  | .lit k x b => s!"(lit {k} {x}{bytesOf b})"
  | .join k x a an b bn => s!"(join {k} {x} {a} {an} {b} {bn})"
  | .grow k t x n => s!"(grow {k} {typeName t} {x} {n})"
  | .assume a b => s!"(assume {a} {b})"
  | .open k => s!"(open {k})"
  | .close k => s!"(close {k})"

def pairsOf (l : List (String × String)) : String := String.join (l.map fun (a, b) => s!" {a}:{b}")
def bitOf (b : Bool) : String := if b then "1" else "0"
def sizeOf' (n : Option Nat) : String := match n with | some n => toString n | none => "-"
def effectOf (e : Option (List String × List String)) : String := match e with
  | some (r, w) => s!"({" ".intercalate r}) ({" ".intercalate w})" | none => "-"
def goalOf (g : Option Goal) : String := match g with | some g => s!"{g.percent} {sizeOf' g.size} {g.line}" | none => "-"
def paramsOf (ps : List Param) : String := String.join (ps.map fun p => s!" ({p.name} {p.ty.dump} {bitOf p.noalias})")

def Fn.dump (f : Fn) : String :=
  let accel := match f.accel with | some .outer => "outer" | some .transpose => "transpose" | some .product => "product" | some .scan => "scan" | some .near => "near" | some .order => "order" | none => "-"
  s!"fn {f.line} {f.iface} {f.selector} {f.symbol}{paramsOf f.params} ret {numberOf f.ret} gives {numberOf f.gives} hands{pairsOf f.hands} also{String.join (f.also.map (" " ++ typeName ·))}" ++
  s!" effect {effectOf f.effect} bounds{pairsOf f.bounds} accel {accel} threads {f.threads} peak {goalOf f.peak}\n" ++
  String.join (f.bufs.map fun b => s!" buf {b.name} {typeName b.elem} {b.len.dump}{bytesOf b.data}\n") ++
  String.join (f.records.map fun r => s!" record {r.base} {r.type}{String.join (r.fields.map fun (x, t) => s!" {x}:{typeName t}")} {bitOf r.columns} {match r.layout with | some (os, n) => s!"{os} {n}" | none => "-"}\n") ++ f.body.dump

def Idx.dump (i : Idx) : String := (if i.iv then "i+" else "") ++ toString i.off
partial def Expr.dump : Expr → String
  | .exp a => s!"(exp {a.dump})" | .lit b => s!"{b}" | .var x => x | .load a i => s!"{a}[{i.dump}]"
  | .bin op a b => s!"({BinOp.dump op} {a.dump} {b.dump})" | .neg a => s!"(neg {a.dump})" | .fma a b c => s!"(fma {a.dump} {b.dump} {c.dump})"
def Assign.dump (a : Assign) : String := s!" ({a.line} {a.arr}[{a.idx.dump}] {a.rhs.dump})"
def Kernel.dump (k : Kernel) : String :=
  s!"kernel {k.line} {k.iface} {k.selector} {k.symbol}{paramsOf k.params} effect {effectOf (k.effect.map fun e => (e.reads, e.writes))} vectorize {match k.vectorize with | some v => s!"{sizeOf' v.width} {sizeOf' v.interleave}" | none => "-"}" ++
  s!" bounds{pairsOf k.bounds} limits{String.join (k.limits.map fun (n, m) => s!" {n}:{m}")} airborne {bitOf k.airborne} peak {goalOf k.peak}\n" ++
  String.join (k.body.map fun
    | .assign a => a.dump
    | .loop iv lo hi b l => s!" (loop {l} {iv} {lo} {match hi with | .param n m => s!"{n}-{m}" | .lit n => toString n}{String.join (b.map Assign.dump)})")

def Prog.dump (p : Prog) : String := String.join (p.map fun (x, d) => s!"{x} = {match d with | .fn f => f.dump | .kernel k => k.1.dump | .sys op => s!"sys {op.symbol}"}\n")

def stageOf (stage : String) (m : Module) : E String := do
  if stage == "flat" then return flatStage (← flatOf m)
  if stage == "text" then
    let p ← elabModule m
    let bar := "=====\n"
    let pieces := (pieces p 200 true ++ pieces p 1500 true 3).map fun q => bar ++ emitPart "FILE" q false
    let told : Prog := Prog.rounds ((← elabProg m true).map fun d => (d.1, d.2.optMarked))
    let (text, checks) := separate (emitPart "FILE" { own := told, prints := p.1.prints, args := p.1.args } true)
    return emit "FILE" p false ++ bar ++ emit "FILE" p true ++ String.join pieces ++ bar ++ text ++ String.join (checks.map fun c => s!"{c.id} {c.symbol} {c.line} {c.what}\n")
  if stage == "best" then return s!"{(← elabModule m).1.best.dump}\n{(← elabProg m true).best.dump}"
  if stage == "checked" then return s!"{(← elabModule m).1.dump}\n{(← elabProg m true).dump}"
  let m := (← m.rowed).boxed
  let written := m
  let m ← (← (← (← ((← m.gridded).surfaced m).owned).conform).reassociated).settle
  if stage == "settled" then return m.stage
  let (m, sorts) ← m.unblock
  let m := (← (← m.rowed).boxed.gridded).surfaced written
  if stage != "unblocked" then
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
    let m : Module := { m with impls, ifaces }
    let m ← if stage == "tabled" then pure m else pure (← (← m.listed).texted)
    return s!"{m.stage}\ntables {tables}"
  return s!"{m.stage}\nsorts {" ".intercalate sorts}"
end Wyve

open Wyve in
def main (args : List String) : IO Unit := do
  for file in (← IO.FS.lines args.head!) do
    let out ← try
      let (fs, wrong) ← load file
      let made : E String := match wrong with
        | some d => .error [d]
        | none => match fs.join with | .error d => .error [d] | .ok m => stageOf args[1]! m
      pure <| match made with
        | .ok s => s
        | .error ds => String.join (ds.map (·.renderIn fs file))
    catch _ => pure "system"
    IO.FS.writeFile (file ++ ".lean") (out ++ "\n")
