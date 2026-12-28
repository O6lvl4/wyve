import Wyve.Outer
import Wyve.Emit
/-
  `Sme.Code`, spelled as LLVM IR. Every construct has one spelling; the numbers
  of the model are 64-bit integers here, and none of them can reach 2^63, being
  offsets into live arrays or a few vector lengths more.
-/
namespace Wyve.SmeText
open Sme

structure SmeOut where
  next : Nat := 0
  /-- the block being written, for the loops' phis -/
  here : String := ".entry"
  lines : List String := []
  /-- the names of the numbered counters, the newest first -/
  ctrs : List (Nat × String) := []

abbrev SmeM := StateM SmeOut

def line (s : String) : SmeM Unit := modify fun o => { o with lines := s :: o.lines }

def fresh : SmeM Nat := modifyGet fun o => (o.next, { o with next := o.next + 1 })

def value (rhs : String) : SmeM String := do
  let x := s!"%.t{← fresh}"
  line s!"{x} = {rhs}"
  return x

def label (l : String) : SmeM Unit := do
  line s!"{l}:"
  modify fun o => { o with here := l }

def _root_.Wyve.Sme.Ix.emit (up i : String) : Ix → SmeM String
  | .lit n => return toString n
  | .arg x => return s!"%{x}"
  | .i => return i
  | .up => return up
  | .ctr n => return ((← get).ctrs.lookup n).getD "; no such counter"
  | .vl => return "%.vl"
  | .add a b => do value s!"add i64 {← a.emit up i}, {← b.emit up i}"
  | .mul a b => do value s!"mul i64 {← a.emit up i}, {← b.emit up i}"
  | .sub a b => do value s!"call i64 @llvm.usub.sat.i64(i64 {← a.emit up i}, i64 {← b.emit up i})"
  | .min a b => do value s!"call i64 @llvm.umin.i64(i64 {← a.emit up i}, i64 {← b.emit up i})"
  | .div a b => do value s!"udiv i64 {← a.emit up i}, {← b.emit up i}"

def _root_.Wyve.Sme.Pred.emit (up i : String) (p : Pred) : SmeM String := do
  value s!"call <vscale x 4 x i1> @llvm.aarch64.sve.whilelo.nxv4i1.i64(i64 {← p.lo.emit up i}, i64 {← p.hi.emit up i})"

/-- The same for four vectors together. -/
def _root_.Wyve.Sme.Pred.emit4 (up i : String) (p : Pred) : SmeM String := do
  value s!"call target(\"aarch64.svcount\") @llvm.aarch64.sve.whilelo.c32(i64 {← p.lo.emit up i}, i64 {← p.hi.emit up i}, i32 4)"

def fourVectors : String := s!"\{{", ".intercalate (List.replicate 4 "<vscale x 4 x float>")}}"

def address (up i arr : String) (off : Ix) : SmeM String := do
  value s!"getelementptr float, ptr %{arr}, i64 {← off.emit up i}"

/-- `z` holds the LLVM names of the vectors loaded so far. -/
def _root_.Wyve.Sme.Op.emit (up i : String) (z : List (Nat × String)) : Op → SmeM (List (Nat × String))
  | .load d pg arr off => do
    let p ← pg.emit up i
    let v ← value s!"call <vscale x 4 x float> @llvm.aarch64.sve.ld1.nxv4f32(<vscale x 4 x i1> {p}, ptr {← address up i arr off})"
    return (d, v) :: z
  | .load4 d pg arr off => do
    let p ← pg.emit4 up i
    let v ← value s!"call {fourVectors} @llvm.aarch64.sve.ld1.pn.x4.nxv4f32(target(\"aarch64.svcount\") {p}, ptr {← address up i arr off})"
    let parts ← (List.range 4).mapM fun q => return (d + q, ← value s!"extractvalue {fourVectors} {v}, {q}")
    return parts ++ z
  | .store4 d pg arr off => do
    let p ← pg.emit4 up i
    let vs := (List.range 4).map fun q => s!"<vscale x 4 x float> {(z.lookup (d + q)).getD "; no such vector"}"
    line s!"call void @llvm.aarch64.sve.st1.pn.x4.nxv4f32({", ".intercalate vs}, target(\"aarch64.svcount\") {p}, ptr {← address up i arr off})"
    return z
  | .store d pg arr off => do
    let p ← pg.emit up i
    line s!"call void @llvm.aarch64.sve.st1.nxv4f32(<vscale x 4 x float> {(z.lookup d).getD "; no such vector"}, <vscale x 4 x i1> {p}, ptr {← address up i arr off})"
    return z
  | .zero => do
    line "call void @llvm.aarch64.sme.zero(i32 255)"
    return z
  | .loadRow t r pg arr off => row "ld1w.horiz" t r pg arr off
  | .storeRow t r pg arr off => row "st1w.horiz" t r pg arr off
  | .storeCol t c pg arr off => row "st1w.vert" t c pg arr off
  | .mopa t pn pm zn zm => do
    let v (k : Nat) := (z.lookup k).getD "; no such vector"
    line s!"call void @llvm.aarch64.sme.mopa.nxv4f32(i32 {t}, <vscale x 4 x i1> {← pn.emit up i}, <vscale x 4 x i1> {← pm.emit up i}, <vscale x 4 x float> {v zn}, <vscale x 4 x float> {v zm})"
    return z
where
  row (op : String) (t : Nat) (r : Ix) (pg : Pred) (arr : String) (off : Ix) : SmeM (List (Nat × String)) := do
    let p ← pg.emit up i
    let a ← address up i arr off
    let s ← value s!"trunc i64 {← r.emit up i} to i32"
    line s!"call void @llvm.aarch64.sme.{op}(<vscale x 4 x i1> {p}, ptr {a}, i32 {t}, i32 {s})"
    return z

/-- Vectors do not outlive the loop that loads them. -/
def _root_.Wyve.Sme.Code.emit : Code → String → String → List (Nat × String) → SmeM (List (Nat × String))
  | .op x, up, i, z => x.emit up i z
  | .seq a b, up, i, z => do b.emit up i (← a.emit up i z)
  | .loop n b, up, i, z => do
    let k ← fresh
    let count ← n.emit up i
    let before := (← get).here
    line s!"br label %.head{k}"
    label s!".head{k}"
    line (s!"%.i{k} = phi i64 [ 0, %{before} ], [ %.i{k}.next, %.latch{k} ]")
    line s!"%.more{k} = icmp ult i64 %.i{k}, {count}"
    line s!"br i1 %.more{k}, label %.body{k}, label %.exit{k}"
    label s!".body{k}"
    let _ ← b.emit i s!"%.i{k}" z
    line s!"br label %.latch{k}"
    label s!".latch{k}"
    line s!"%.i{k}.next = add i64 %.i{k}, 1"
    line s!"br label %.head{k}"
    label s!".exit{k}"
    return z
  | .each c n b, up, i, z => do
    let k ← fresh
    let count ← n.emit up i
    let before := (← get).here
    line s!"br label %.head{k}"
    label s!".head{k}"
    line (s!"%.i{k} = phi i64 [ 0, %{before} ], [ %.i{k}.next, %.latch{k} ]")
    line s!"%.more{k} = icmp ult i64 %.i{k}, {count}"
    line s!"br i1 %.more{k}, label %.body{k}, label %.exit{k}"
    label s!".body{k}"
    let outer := (← get).ctrs
    modify fun o => { o with ctrs := (c, s!"%.i{k}") :: outer }
    let _ ← b.emit up i z
    modify fun o => { o with ctrs := outer }
    line s!"br label %.latch{k}"
    label s!".latch{k}"
    line s!"%.i{k}.next = add i64 %.i{k}, 1"
    line s!"br label %.head{k}"
    label s!".exit{k}"
    return z
  | .atMost m n a b, up, i, z => do
    let k ← fresh
    let (m, n) := (← m.emit up i, ← n.emit up i)
    line s!"%.few{k} = icmp ule i64 {m}, {n}"
    line s!"br i1 %.few{k}, label %.then{k}, label %.else{k}"
    label s!".then{k}"
    let _ ← a.emit up i z
    line s!"br label %.join{k}"
    label s!".else{k}"
    let _ ← b.emit up i z
    line s!"br label %.join{k}"
    label s!".join{k}"
    return z

end SmeText
open Sme SmeText

/-- Four vectors at once are of SME2, which the machines that have the unit have too. -/
def SmeFn.features : SmeFn → String | .product _ => "+sme2" | _ => "+sme"

def SmeFn.symbol (k : SmeFn) : String := k.fn.symbol ++ ".sme"

def text (out : SmeOut) : String :=
  String.join (out.lines.reverse.map fun s => if s.endsWith ":" then s ++ "\n" else s!"  {s}\n")

/-- The matrix unit's version. It asks for an `SmeFn`, so for the proofs' premises. -/
def emitUnit (k : SmeFn) (params : String) : String :=
  let (_, out) := (k.code.emit "0" "0" []).run {}
  let params := params ++ String.join (k.scratch.map fun (x, _) => s!", ptr noalias %{x}")
  s!"\n; the same on the matrix unit\ndefine internal void @{k.symbol}({params}) noinline nounwind " ++
    s!"\"aarch64_pstate_sm_body\" \"aarch64_new_za\" \"target-features\"=\"{k.features}\" " ++ "{\n.entry:\n" ++
    "  %.vl = call i64 @llvm.aarch64.sme.cntsw()\n" ++ text out ++ "  ret void\n}\n"

/-- Call the matrix unit's version, with memory for its copies. -/
def emitCall (k : SmeFn) (args : String) (symbol : String := k.symbol) : SmeM Unit := do
  if k.scratch.isEmpty then line s!"call void @{symbol}({args})" else
  line "%.scratch = call {ptr, ptr} @wyve_pool_open()"
  -- one piece of memory, which is there again for the next call, cut into the parts
  let whole ← (Ix.mul (k.scratch.foldr (fun p n => Ix.add p.2 n) (.lit 0)) (.lit 4)).emit "0" "0"
  let start ← value s!"call ptr @wyve_pool_alloc_raw(i64 {whole})"
  let mut args := args
  let mut off := Ix.lit 0
  for (_, n) in k.scratch do
    args := args ++ s!", ptr {← value s!"getelementptr float, ptr {start}, i64 {← off.emit "0" "0"}"}"
    off := .add off n
  line s!"call void @{symbol}({args})"
  line "call void @wyve_pool_close({ptr, ptr} %.scratch)"

/-! ### By several threads

    Each does the product of some rows of `a` with all of `b`, as a call of its own with memory
    of its own (`product_parts`). -/

/-- Products of fewer multiplications are done sooner by one. -/
def worthSharing : Nat := 6000000

/-- The arguments, by type and name. -/
def argList (args : String) : List (String × String) :=
  (args.splitOn ", ").map fun s => match s.splitOn " %" with | [t, x] => (t, x) | _ => ("", s)

/-- Divide the work, if there is enough. -/
def emitShare (k : SmeFn) (u : Product) (args : String) : SmeM Unit := do
  let all := argList args
  let work ← (Ix.mul (.mul (.arg u.rows) (.arg u.inner)) (.arg u.cols)).emit "0" "0"
  let much ← value s!"icmp uge i64 {work}, {worthSharing}"
  line s!"br i1 {much}, label %.many, label %.one"
  line ".many:"
  let job ← value s!"alloca [{all.length + 1} x i64]"
  for (t, x) in all, n in List.range all.length do
    line s!"store {t} %{x}, ptr {← value s!"getelementptr i64, ptr {job}, i64 {n}"}"
  -- whole blocks for each but the last
  let step ← (Ix.mul (Product.upTo (Product.upTo (.arg u.rows) (.lit k.threads)) .vl) .vl).emit "0" "0"
  line s!"store i64 {step}, ptr {← value s!"getelementptr i64, ptr {job}, i64 {all.length}"}"
  line s!"call void @wyve_team_run(ptr @{k.fn.symbol}.part, ptr {job}, i64 {k.threads})"
  line "ret void"
  line ".one:"

/-- What thread `t` does: its rows of `a` and `c`, and all of `b`. -/
def emitShared (k : SmeFn) (u : Product) (args : String) : String :=
  let all := argList args
  let code : SmeM Unit := do
    let there (n : Nat) := value s!"getelementptr i64, ptr %.job, i64 {n}"
    let given (x : String) := if x = u.a ∨ x = u.c ∨ x = u.rows then x ++ ".all" else x
    for (t, x) in all, n in List.range all.length do line s!"%{given x} = load {t}, ptr {← there n}"
    let step ← value s!"load i64, ptr {← there all.length}"
    let first ← value s!"mul i64 %.t, {step}"
    let left ← value s!"call i64 @llvm.usub.sat.i64(i64 %{given u.rows}, i64 {first})"
    line s!"%{u.rows} = call i64 @llvm.umin.i64(i64 {step}, i64 {left})"
    line s!"%{u.a} = getelementptr float, ptr %{given u.a}, i64 {← value s!"mul i64 {first}, %{u.inner}"}"
    line s!"%{u.c} = getelementptr float, ptr %{given u.c}, i64 {← value s!"mul i64 {first}, %{u.cols}"}"
    line s!"br i1 {← value s!"icmp eq i64 %{u.rows}, 0"}, label %.none, label %.some"
    line ".some:"
    emitCall k args
    line "br label %.none"
    line ".none:"
  s!"\ndefine internal void @{k.fn.symbol}.part(ptr %.job, i64 %.t) noinline nounwind \"target-features\"=\"+sme\" " ++ "{\n.entry:\n" ++
    "  %.vl = call i64 @llvm.aarch64.sme.cntsw()\n" ++ text (code.run {}).2 ++ "  ret void\n}\n"

/-- Take the matrix unit if the guard holds, or go on to the loops. -/
def emitGuard (k : SmeFn) (args : String) : String :=
  let conds : SmeM Unit := do
    let mut all := "true"
    for (a, b) in k.guard do
      let one ← value s!"icmp ule i64 {← a.emit "0" "0"}, {← b.emit "0" "0"}"
      all ← value s!"and i1 {all}, {one}"
    line s!"br i1 {all}, label %.sme, label %.loops"
    line ".sme:"
    match k with
    | .product p => if p.fn.threads > 1 then emitShare k p.u args
    | _ => pure ()
    emitCall k args
    line "ret void"
    line ".loops:"
  "  %.vl = call i64 @llvm.aarch64.sme.cntsw()\n" ++ text (conds.run {}).2

/-- Everything the matrix unit's way consists of, but for the choice. -/
def emitUnits (k : SmeFn) (params args : String) : String :=
  emitUnit k params ++ match k with
    | .product p => if p.fn.threads > 1 then emitShared k p.u args else ""
    | _ => ""

def smeIntrinsics : List (String × String) :=
  [("@llvm.aarch64.sme.cntsw", "declare i64 @llvm.aarch64.sme.cntsw()"),
   ("@llvm.usub.sat.i64", "declare i64 @llvm.usub.sat.i64(i64, i64)"),
   ("@llvm.umin.i64", "declare i64 @llvm.umin.i64(i64, i64)"),
   ("@llvm.aarch64.sve.whilelo.nxv4i1.i64", "declare <vscale x 4 x i1> @llvm.aarch64.sve.whilelo.nxv4i1.i64(i64, i64)"),
   ("@llvm.aarch64.sve.ld1.nxv4f32", "declare <vscale x 4 x float> @llvm.aarch64.sve.ld1.nxv4f32(<vscale x 4 x i1>, ptr)"),
   ("@llvm.aarch64.sve.st1.nxv4f32", "declare void @llvm.aarch64.sve.st1.nxv4f32(<vscale x 4 x float>, <vscale x 4 x i1>, ptr)"),
   ("@llvm.aarch64.sve.whilelo.c32", "declare target(\"aarch64.svcount\") @llvm.aarch64.sve.whilelo.c32(i64, i64, i32 immarg)"),
   ("@llvm.aarch64.sve.st1.pn.x4.nxv4f32", "declare void @llvm.aarch64.sve.st1.pn.x4.nxv4f32(<vscale x 4 x float>, <vscale x 4 x float>, <vscale x 4 x float>, <vscale x 4 x float>, target(\"aarch64.svcount\"), ptr)"),
   ("@llvm.aarch64.sve.ld1.pn.x4.nxv4f32", "declare {<vscale x 4 x float>, <vscale x 4 x float>, <vscale x 4 x float>, <vscale x 4 x float>} @llvm.aarch64.sve.ld1.pn.x4.nxv4f32(target(\"aarch64.svcount\"), ptr)"),
   ("@llvm.aarch64.sme.zero", "declare void @llvm.aarch64.sme.zero(i32 immarg)"),
   ("@llvm.aarch64.sme.ld1w.horiz", "declare void @llvm.aarch64.sme.ld1w.horiz(<vscale x 4 x i1>, ptr, i32 immarg, i32)"),
   ("@llvm.aarch64.sme.st1w.horiz", "declare void @llvm.aarch64.sme.st1w.horiz(<vscale x 4 x i1>, ptr, i32 immarg, i32)"),
   ("@llvm.aarch64.sme.st1w.vert", "declare void @llvm.aarch64.sme.st1w.vert(<vscale x 4 x i1>, ptr, i32 immarg, i32)"),
   ("@llvm.aarch64.sme.mopa.nxv4f32", "declare void @llvm.aarch64.sme.mopa.nxv4f32(i32 immarg, <vscale x 4 x i1>, <vscale x 4 x i1>, <vscale x 4 x float>, <vscale x 4 x float>)")]

end Wyve
