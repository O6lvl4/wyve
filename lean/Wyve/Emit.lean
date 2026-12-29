import Wyve.Cfg
import Wyve.Verify
/-
  LLVM IR text. The blocks come from `lowerKernel`, which is proven; this file
  only spells them, one construct at a time, and adds attributes and metadata.
  It is trusted, and `wyvec oracle` tests it against the proven semantics.

  Every name made here starts with `.`, which no Wyve identifier can.
-/
namespace Wyve

def hex64 (n : UInt64) : String :=
  let ds := (Nat.toDigits 16 n.toNat).map Char.toUpper
  "0x" ++ String.ofList (List.replicate (16 - ds.length) '0' ++ ds)

/-- LLVM spells a `float` constant as the bits of the equal `double`. -/
def Operand.text : Operand → String
  | .reg n => s!"%.v{n}"
  | .scalar x => s!"%{x}"
  | .lit b => hex64 (Float32.ofBits b).toFloat.toBits

def BinOp.text : BinOp → String
  | .add => "fadd" | .sub => "fsub" | .mul => "fmul" | .div => "fdiv"

def Label.text : Label → String
  | .entry => ".entry" | .head l => s!".head{l}" | .body l => s!".body{l}" | .done l => s!".end{l}"

def IReg.text : IReg → String
  | .iv l => s!"%.i{l}" | .next l => s!"%.n{l}" | .test l => s!"%.a{l}" | .index k => s!"%.x{k}"

def IVal.text : IVal → String
  | .reg r => r.text
  | .lit v => toString v.toInt
  | .size n => s!"%{n}"

def CInstr.text : CInstr → List String
  | .iadd d nuw a c => [s!"{d.text} = add {if nuw then "nuw " else ""}i64 {a.text}, {c.toInt}"]
  | .ult l a b => [s!"%.c{l} = icmp ult i64 {a.text}, {b.text}"]
  | .load d a x => [s!"%.p{d} = getelementptr inbounds float, ptr %{a}, i64 {x.text}",
      s!"%.v{d} = load float, ptr %.p{d}, align 4"]
  | .store t a x v => [s!"%.ps{t} = getelementptr inbounds float, ptr %{a}, i64 {x.text}",
      s!"store float {v.text}, ptr %.ps{t}, align 4"]
  | .bin d op a b => [s!"%.v{d} = {op.text} float {a.text}, {b.text}"]
  | .neg d a => [s!"%.v{d} = fneg float {a.text}"]
  | .exp d a => [s!"%.v{d} = call float @wyve_expf(float {a.text})"]
  | .fma d a b c =>
    [s!"%.v{d} = call float @llvm.fma.f32(float {a.text}, float {b.text}, float {c.text})"]

def Term.text : Term → String
  | .ret => "ret void"
  | .br t => s!"br label %{t.text}"
  | .cbr l t e => s!"br i1 %.c{l}, label %{t.text}, label %{e.text}"

def Phi.text (p : Phi) : String :=
  s!"{p.dst.text} = phi i64 " ++
    ", ".intercalate (p.incoming.map fun (l, v) => s!"[ {v.text}, %{l.text} ]")

/-- `md` numbers the metadata node of loop 0; it hangs on the back edge. -/
def Block.text (md : Option Nat) (b : Block) : String :=
  let loopMd := match b.label, md with
    | .body l, some n => s!", !llvm.loop !{n + l}"
    | _, _ => ""
  let lines := (b.phi.map Phi.text).toList ++ b.code.flatMap CInstr.text ++ [b.term.text ++ loopMd]
  s!"{b.label.text}:\n" ++ String.join (lines.map (s!"  {·}\n"))

def Param.text (e : Option Effect) (p : Param) : String :=
  match p.ty with
  | .float => s!"float %{p.name}"
  -- a field that is not a `float` comes along unused
  | .arr _ _ => s!"ptr nocapture readnone %{p.name}"
  | .val _ | .record _ _ _ => s!"; `{p.name}` has no place in a kernel"
  | .usize => s!"i64 %{p.name}"
  | .ptr _ =>
    let access := match e with
      | none => ""
      | some e => if !e.writes.contains p.name then " readonly"
        else if !e.reads.contains p.name then " writeonly" else ""
    s!"ptr{if p.noalias then " noalias" else ""} nocapture{access} %{p.name}"

/-- Before anything else, the pointers with an `@align` are looked at, and one that is not where it was
    said to be stops the program. After that LLVM may count on them. -/
def alignText (aligns : List (String × Nat)) : String :=
  if aligns.isEmpty then "" else
  let one := aligns.zipIdx.map fun ((x, n), i) =>
    s!"  %.at{i} = ptrtoint ptr %{x} to i64\n  %.off{i} = and i64 %.at{i}, {n - 1}\n" ++
      if i == 0 then "" else s!"  %.off.{i} = or i64 %.off{i}, %.off{if i == 1 then "0" else s!".{i - 1}"}\n"
  let last := if aligns.length == 1 then "%.off0" else s!"%.off.{aligns.length - 1}"
  ".look:\n" ++ String.join one ++ s!"  %.astray = icmp ne i64 {last}, 0\n  br i1 %.astray, label %.trap, label %.placed\n" ++
    ".trap:\n  call void @llvm.trap()\n  unreachable\n.placed:\n" ++
    String.join (aligns.map fun (x, n) => s!"  call void @llvm.assume(i1 true) [ \"align\"(ptr %{x}, i64 {n}) ]\n") ++ "  br label %.entry\n"

/-- The only way to LLVM IR, and it asks for a `Verified` kernel. -/
def emitKernel (vk : Verified) (md : Nat) : String × List String :=
  let k := vk.1
  let loops := (k.body.filter Stmt.isLoop).length
  let text := s!"\n; kernel {k.iface} [{k.selector}]\ndefine void @{k.symbol}(" ++
    ", ".intercalate (k.params.map (Param.text k.effect)) ++
    s!") nounwind{if k.airborne then " \"no-builtins\"" else ""} \{\n" ++ alignText k.aligns ++
    String.join ((lowerKernel k.body).map (Block.text (k.vectorize.map fun _ => md))) ++ "}\n"
  let mds := match k.vectorize with
    | none => []
    | some v =>
      -- the name alone: LLVM 24 refuses the older `…enable", i1 true`
      let knobs := ["!{!\"llvm.loop.vectorize.enable\"}"] ++
        (v.width.map fun w => s!"!\{!\"llvm.loop.vectorize.width\", i32 {w}}").toList ++
        (v.interleave.map fun w => s!"!\{!\"llvm.loop.interleave.count\", i32 {w}}").toList
      let base := md + loops
      let refs := (List.range knobs.length).map fun i => s!", !{base + i}"
      (List.range loops).map (fun l => s!"distinct !\{!{md + l}{String.join refs}}") ++ knobs
  (text, mds)

end Wyve
