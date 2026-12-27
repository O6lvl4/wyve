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

def _root_.Wyve.Sme.Ix.emit (i : String) : Ix → SmeM String
  | .lit n => return toString n
  | .arg x => return s!"%{x}"
  | .i => return i
  | .vl => return "%.vl"
  | .add a b => do value s!"add i64 {← a.emit i}, {← b.emit i}"
  | .mul a b => do value s!"mul i64 {← a.emit i}, {← b.emit i}"
  | .sub a b => do value s!"call i64 @llvm.usub.sat.i64(i64 {← a.emit i}, i64 {← b.emit i})"
  | .min a b => do value s!"call i64 @llvm.umin.i64(i64 {← a.emit i}, i64 {← b.emit i})"

def _root_.Wyve.Sme.Pred.emit (i : String) (p : Pred) : SmeM String := do
  value s!"call <vscale x 4 x i1> @llvm.aarch64.sve.whilelo.nxv4i1.i64(i64 {← p.lo.emit i}, i64 {← p.hi.emit i})"

def address (i arr : String) (off : Ix) : SmeM String := do
  value s!"getelementptr float, ptr %{arr}, i64 {← off.emit i}"

/-- `z` holds the LLVM names of the vectors loaded so far. -/
def _root_.Wyve.Sme.Op.emit (i : String) (z : List (Nat × String)) : Op → SmeM (List (Nat × String))
  | .load d pg arr off => do
    let p ← pg.emit i
    let v ← value s!"call <vscale x 4 x float> @llvm.aarch64.sve.ld1.nxv4f32(<vscale x 4 x i1> {p}, ptr {← address i arr off})"
    return (d, v) :: z
  | .loadRow t r pg arr off => row "ld1w" t r pg arr off
  | .storeRow t r pg arr off => row "st1w" t r pg arr off
  | .mopa t pn pm zn zm => do
    let v (k : Nat) := (z.lookup k).getD "; no such vector"
    line s!"call void @llvm.aarch64.sme.mopa.nxv4f32(i32 {t}, <vscale x 4 x i1> {← pn.emit i}, <vscale x 4 x i1> {← pm.emit i}, <vscale x 4 x float> {v zn}, <vscale x 4 x float> {v zm})"
    return z
where
  row (op : String) (t : Nat) (r : Ix) (pg : Pred) (arr : String) (off : Ix) : SmeM (List (Nat × String)) := do
    let p ← pg.emit i
    let a ← address i arr off
    let s ← value s!"trunc i64 {← r.emit i} to i32"
    line s!"call void @llvm.aarch64.sme.{op}.horiz(<vscale x 4 x i1> {p}, ptr {a}, i32 {t}, i32 {s})"
    return z

/-- Vectors do not outlive the loop that loads them. -/
def _root_.Wyve.Sme.Code.emit : Code → String → List (Nat × String) → SmeM (List (Nat × String))
  | .op x, i, z => x.emit i z
  | .seq a b, i, z => do b.emit i (← a.emit i z)
  | .loop n b, i, z => do
    let k ← fresh
    let count ← n.emit i
    let before := (← get).here
    line s!"br label %.head{k}"
    label s!".head{k}"
    line (s!"%.i{k} = phi i64 [ 0, %{before} ], [ %.i{k}.next, %.latch{k} ]")
    line s!"%.more{k} = icmp ult i64 %.i{k}, {count}"
    line s!"br i1 %.more{k}, label %.body{k}, label %.exit{k}"
    label s!".body{k}"
    let _ ← b.emit s!"%.i{k}" z
    line s!"br label %.latch{k}"
    label s!".latch{k}"
    line s!"%.i{k}.next = add i64 %.i{k}, 1"
    line s!"br label %.head{k}"
    label s!".exit{k}"
    return z

end SmeText
open Sme SmeText

def OuterFn.symbol (k : OuterFn) : String := k.fn.symbol ++ ".sme"

/-- The matrix unit's version. It asks for an `OuterFn`, so for the proof's premises. -/
def emitOuter (k : OuterFn) (params : String) : String :=
  let (_, out) := (k.u.code.emit "0" []).run {}
  s!"\n; the same block on the matrix unit\ndefine internal void @{k.symbol}({params}) noinline nounwind " ++
    "\"aarch64_pstate_sm_body\" \"aarch64_new_za\" \"target-features\"=\"+sme\" {\n.entry:\n" ++
    "  %.vl = call i64 @llvm.aarch64.sme.cntsw()\n" ++
    String.join (out.lines.reverse.map fun s => if s.endsWith ":" then s ++ "\n" else s!"  {s}\n") ++
    "  ret void\n}\n"

/-- `Outer.guard`: take the matrix unit if the block fits, or go on to the loops. -/
def emitGuard (k : OuterFn) (args : String) : List String :=
  let u := k.u
  ["%.vl = call i64 @llvm.aarch64.sme.cntsw()", "%.vl2 = shl i64 %.vl, 1",
   s!"%.fit.rows = icmp ule i64 %{u.rows}, %.vl2", s!"%.fit.cols = icmp ule i64 %{u.cols}, %.vl2",
   s!"%.fit.stride = icmp ule i64 %{u.cols}, %{u.stride}",
   s!"%.room = call i64 @llvm.usub.sat.i64(i64 %{u.stride}, i64 %{u.cols})",
   s!"%.fit.col = icmp ule i64 %{u.col}, %.room",
   "%.fit.1 = and i1 %.fit.rows, %.fit.cols", "%.fit.2 = and i1 %.fit.stride, %.fit.col",
   "%.fit = and i1 %.fit.1, %.fit.2", "br i1 %.fit, label %.sme, label %.loops", ".sme:",
   s!"call void @{k.symbol}({args})", "ret void", ".loops:"]

def smeIntrinsics : List (String × String) :=
  [("@llvm.aarch64.sme.cntsw", "declare i64 @llvm.aarch64.sme.cntsw()"),
   ("@llvm.usub.sat.i64", "declare i64 @llvm.usub.sat.i64(i64, i64)"),
   ("@llvm.umin.i64", "declare i64 @llvm.umin.i64(i64, i64)"),
   ("@llvm.aarch64.sve.whilelo.nxv4i1.i64", "declare <vscale x 4 x i1> @llvm.aarch64.sve.whilelo.nxv4i1.i64(i64, i64)"),
   ("@llvm.aarch64.sve.ld1.nxv4f32", "declare <vscale x 4 x float> @llvm.aarch64.sve.ld1.nxv4f32(<vscale x 4 x i1>, ptr)"),
   ("@llvm.aarch64.sme.ld1w.horiz", "declare void @llvm.aarch64.sme.ld1w.horiz(<vscale x 4 x i1>, ptr, i32 immarg, i32)"),
   ("@llvm.aarch64.sme.st1w.horiz", "declare void @llvm.aarch64.sme.st1w.horiz(<vscale x 4 x i1>, ptr, i32 immarg, i32)"),
   ("@llvm.aarch64.sme.mopa.nxv4f32", "declare void @llvm.aarch64.sme.mopa.nxv4f32(i32 immarg, <vscale x 4 x i1>, <vscale x 4 x i1>, <vscale x 4 x float>, <vscale x 4 x float>)")]

end Wyve
