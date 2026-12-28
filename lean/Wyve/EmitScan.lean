import Wyve.Scan
/-
  The stages of a scan as LLVM IR, on vectors of a fixed size, which any CPU has or
  LLVM makes do without. That this spells `Look.run` is trusted, and tested.
-/
namespace Wyve

def Cmp.unsigned : Cmp → String
  | .lt => "ult" | .le => "ule" | .gt => "ugt" | .ge => "uge" | .eq => "eq" | .ne => "ne"

/-- Compare the `w` elements from `%at` on: `%{l}.hit`, one bit for each. -/
def Scan.vector (u : Scan) (l at_ : String) (w : Nat) : List String :=
  let v := if w = 1 then "i8" else s!"<{w} x i8>"
  let b := if w = 1 then "i1" else s!"<{w} x i1>"
  let load (x arr : String) := [s!"%{l}.p{x} = getelementptr inbounds i8, ptr %{arr}, i64 {at_}", s!"%{l}.v{x} = load {v}, ptr %{l}.p{x}, align 1"]
  let all (x scalar : String) := if w = 1 then [s!"%{l}.v{x} = add i8 {scalar}, 0"] else
    [s!"%{l}.s{x} = insertelement {v} poison, i8 {scalar}, i64 0",
     s!"%{l}.v{x} = shufflevector {v} %{l}.s{x}, {v} poison, <{w} x i32> zeroinitializer"]
  (u.tests.mapIdx fun i t =>
    load s!"{i}a" t.arr ++
    (match t.rhs with | .arr x => load s!"{i}b" x | .var x => all s!"{i}b" s!"%{x}" | .byte c => all s!"{i}b" s!"{c.toNat}") ++
    [s!"%{l}.t{i} = icmp {t.op.unsigned} {v} %{l}.v{i}a, %{l}.v{i}b",
     if i = 0 then s!"%{l}.h0 = and {b} %{l}.t0, %{l}.t0" else s!"%{l}.h{i} = and {b} %{l}.h{i - 1}, %{l}.t{i}"]).flatten ++
  [s!"%{l}.hit = and {b} %{l}.h{u.tests.length - 1}, %{l}.h{u.tests.length - 1}"]

/-- `%{l}.any`, and `%{l}.first` in the block `{l}.found`, which returns. -/
def foundIn (l at_ : String) (w : Nat) (on : String) : List String :=
  if w = 1 then [s!"br i1 %{l}.hit, label %{l}.found, label %{on}", s!"{l}.found:", s!"ret i64 {at_}"] else
  -- a mask with some bits for each element, in memory order: that of a little-endian machine
  let (mask, bits) := if w = 4 then ([s!"%{l}.b = bitcast <4 x i8> %{l}.wide to i32", s!"%{l}.m = zext i32 %{l}.b to i64"], 3) else if w = 8 then ([s!"%{l}.m = bitcast <8 x i8> %{l}.wide to i64"], 3) else
    ([s!"%{l}.pairs = bitcast <16 x i8> %{l}.wide to <8 x i16>",
      s!"%{l}.half = lshr <8 x i16> %{l}.pairs, splat (i16 4)", s!"%{l}.cut = trunc <8 x i16> %{l}.half to <8 x i8>",
      s!"%{l}.m = bitcast <8 x i8> %{l}.cut to i64"], 2)
  [s!"%{l}.wide = sext <{w} x i1> %{l}.hit to <{w} x i8>"] ++ mask ++
  [s!"%{l}.any = icmp ne i64 %{l}.m, 0", s!"br i1 %{l}.any, label %{l}.found, label %{on}", s!"{l}.found:",
   s!"%{l}.zeros = call i64 @llvm.cttz.i64(i64 %{l}.m, i1 true)", s!"%{l}.first = lshr i64 %{l}.zeros, {bits}",
   s!"%{l}.r = add i64 {at_}, %{l}.first", s!"ret i64 %{l}.r"]

/-- One stage: it starts at `at_`, coming from the block `pred`, and leaves for `next`.
    The block and the place it leaves from. -/
def Scan.stage (u : Scan) (l : String) (at_ pred next : String) : Look → List String × String × String
  | .skim w =>
    (looping w
      -- in this form LLVM finds the short way to ask whether any is set
      [s!"%{l}.wide = sext <{w} x i1> %{l}.hit to <{w} x i8>", s!"%{l}.words = bitcast <{w} x i8> %{l}.wide to <{w / 4} x i32>",
       s!"%{l}.most = call i32 @llvm.vector.reduce.umax.v{w / 4}i32(<{w / 4} x i32> %{l}.words)", s!"%{l}.any = icmp ne i32 %{l}.most, 0",
       s!"br i1 %{l}.any, label %{l}.out, label %{l}.on"], s!"%{l}.k", s!"{l}.out")
  | .each w => (looping w (foundIn l s!"%{l}.k" w s!"{l}.on"), s!"%{l}.k", s!"{l}.out")
  | .once w =>
    -- what is left is known where this is used, so LLVM drops the question
    ([s!"{l}:", s!"%{l}.left = sub i64 %{u.n}, {at_}", s!"%{l}.fits = icmp uge i64 %{l}.left, {w}",
      s!"br i1 %{l}.fits, label %{l}.look, label %{l}.out", s!"{l}.look:"] ++ u.vector l at_ w ++ foundIn l at_ w s!"{l}.on" ++
      [s!"{l}.on:", s!"%{l}.k2 = add i64 {at_}, {w}", s!"br label %{l}.out", s!"{l}.out:",
       s!"%{l}.k = phi i64 [ {at_}, %{l} ], [ %{l}.k2, %{l}.on ]", s!"br label %{next}"], s!"%{l}.k", s!"{l}.out")
  | .last w =>
    ([s!"{l}:", s!"%{l}.done = icmp eq i64 {at_}, %{u.n}", s!"br i1 %{l}.done, label %{next}, label %{l}.look", s!"{l}.look:",
      s!"%{l}.k = sub i64 %{u.n}, {w}"] ++ u.vector l s!"%{l}.k" w ++ foundIn l s!"%{l}.k" w next, s!"%{u.n}", l)
where
  looping (w : Nat) (rest : List String) : List String :=
    [s!"{l}:", s!"%{l}.k = phi i64 [ {at_}, %{pred} ], [ %{l}.k2, %{l}.on ]", s!"%{l}.left = sub i64 %{u.n}, %{l}.k",
     s!"%{l}.fits = icmp uge i64 %{l}.left, {w}", s!"br i1 %{l}.fits, label %{l}.look, label %{l}.out", s!"{l}.look:"] ++
    u.vector l s!"%{l}.k" w ++ rest ++
    [s!"{l}.on:", s!"%{l}.k2 = add i64 %{l}.k, {w}", s!"br label %{l}", s!"{l}.out:", s!"br label %{next}"]

def Scan.stages (u : Scan) (name pred : String) : Nat → String → List Look → List String
  | _, _, [] => []
  | i, at_, s :: ss =>
    let l := s!"{name}{i}"
    let next := if ss.isEmpty then ".none" else s!"{name}{i + 1}"
    let (code, k, out) := u.stage l at_ pred next s
    code ++ u.stages name out (i + 1) k ss

/-- The body of the function: `scanCode`, for each of the lengths it tells apart. -/
def Scan.text (u : Scan) (wide : Bool) : String :=
  let way (name pred : String) (n : Nat) := u.stages name pred 0 "0" (scanCode wide n)
  let lines :=
    [s!"%.long = icmp uge i64 %{u.n}, 16", "br i1 %.long, label %.more, label %.short", ".more:"] ++
    (if wide then [s!"%.wide = icmp uge i64 %{u.n}, 64", "br i1 %.wide, label %.e0, label %.a0"] else ["br label %.a0"]) ++ [".short:",
     s!"%.some = icmp uge i64 %{u.n}, 8", "br i1 %.some, label %.b0, label %.few", ".few:",
     s!"%.four = icmp uge i64 %{u.n}, 4", "br i1 %.four, label %.d0, label %.c0"] ++
    (if wide then way ".e" ".more" 64 else []) ++ way ".a" ".more" 16 ++ way ".b" ".short" 8 ++ way ".d" ".few" 4 ++ way ".c" ".few" 0 ++ [".none:", s!"ret i64 %{u.n}"]
  String.join (lines.map fun s => if s.endsWith ":" then s ++ "\n" else s!"  {s}\n")

def scanIntrinsics : List (String × String) :=
  [("@llvm.cttz.i64", "declare i64 @llvm.cttz.i64(i64, i1 immarg)"),
   ("@llvm.vector.reduce.umax.v16i32", "declare i32 @llvm.vector.reduce.umax.v16i32(<16 x i32>)")]

end Wyve
