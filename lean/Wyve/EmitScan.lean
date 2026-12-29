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

/-- x86 has an instruction that makes a number of what passes, one bit for each. Arm has none, and gets
    there soonest by four bits for each. -/
def oneBit : Bool := x86

/-- `%{l}.any`: whether any of `w` (32 or 64) passes. The 16 at a time are put together first; then
    half of the bits of each are enough. The instructions that go across a vector take longer. -/
def anyOf (l : String) (w : Nat) : List String :=
  if oneBit then [s!"%{l}.bits = bitcast <{w} x i1> %{l}.hit to i{w}", s!"%{l}.any = icmp ne i{w} %{l}.bits, 0"] else
  let part (i : Nat) := [s!"%{l}.o{i} = shufflevector <{w} x i1> %{l}.not, <{w} x i1> poison, <16 x i32> <{", ".intercalate ((List.range 16).map fun j => s!"i32 {16 * i + j}")}>",
    s!"%{l}.s{i} = sext <16 x i1> %{l}.o{i} to <16 x i8>"]
  let both (to a b : String) := s!"%{l}.{to} = and <16 x i8> %{l}.{a}, %{l}.{b}"
  [s!"%{l}.not = xor <{w} x i1> %{l}.hit, splat (i1 true)"] ++ (List.range (w / 16)).flatMap part ++
  (if w = 32 then [both "all" "s0" "s1"] else [both "all0" "s0" "s1", both "all1" "s2" "s3", both "all" "all0" "all1"]) ++
  [s!"%{l}.w = bitcast <16 x i8> %{l}.all to <8 x i16>", s!"%{l}.h = lshr <8 x i16> %{l}.w, splat (i16 4)",
   s!"%{l}.c = trunc <8 x i16> %{l}.h to <8 x i8>", s!"%{l}.least = bitcast <8 x i8> %{l}.c to i64", s!"%{l}.any = icmp ne i64 %{l}.least, -1"]

/-- `%{l}.{m}`, from the 16 of `hit`: four bits for each element, in memory order, which is that of a
    little-endian machine. -/
def maskOf (l m hit : String) : List String :=
  [s!"%{l}.{m}.wide = sext <16 x i1> %{l}.{hit} to <16 x i8>", s!"%{l}.{m}.pairs = bitcast <16 x i8> %{l}.{m}.wide to <8 x i16>",
   s!"%{l}.{m}.half = lshr <8 x i16> %{l}.{m}.pairs, splat (i16 4)", s!"%{l}.{m}.cut = trunc <8 x i16> %{l}.{m}.half to <8 x i8>",
   s!"%{l}.{m} = bitcast <8 x i8> %{l}.{m}.cut to i64"]

/-- Go on at `on` if none of the `w` passes. If one does, the block `{l}.found` works out where, `%{l}.r`,
    and goes to `.here`. -/
def foundIn (l at_ : String) (w : Nat) (on : String) : List String :=
  let leave := ["br label %.here"]
  if oneBit && w > 1 then
    [s!"%{l}.bits = bitcast <{w} x i1> %{l}.hit to i{w}", s!"%{l}.any = icmp ne i{w} %{l}.bits, 0",
     s!"br i1 %{l}.any, label %{l}.found, label %{on}", s!"{l}.found:", s!"%{l}.m = zext i{w} %{l}.bits to i64",
     s!"%{l}.zeros = call i64 @llvm.cttz.i64(i64 %{l}.m, i1 true)", s!"%{l}.r = add i64 {at_}, %{l}.zeros"] ++ leave else
  if w = 1 then [s!"br i1 %{l}.hit, label %{l}.found, label %{on}", s!"{l}.found:", s!"%{l}.r = add i64 {at_}, 0"] ++ leave else
  if w = 32 then
    -- if the first 16 all fail, what passes is among the others, and `.least` has just that
    anyOf l w ++ [s!"br i1 %{l}.any, label %{l}.found, label %{on}", s!"{l}.found:"] ++ maskOf l "m0" "o0" ++
    [s!"%{l}.none0 = icmp eq i64 %{l}.m0, -1", s!"%{l}.others = select i1 %{l}.none0, i64 %{l}.least, i64 %{l}.m0",
     s!"%{l}.base = select i1 %{l}.none0, i64 16, i64 0", s!"%{l}.m = xor i64 %{l}.others, -1", s!"%{l}.zeros = call i64 @llvm.cttz.i64(i64 %{l}.m, i1 true)",
     s!"%{l}.in = lshr i64 %{l}.zeros, 2", s!"%{l}.first = add i64 %{l}.base, %{l}.in", s!"%{l}.r = add i64 {at_}, %{l}.first"] ++ leave
  else
  let (mask, bits) := if w = 16 then (maskOf l "m" "hit", 2) else
    ([s!"%{l}.wide = sext <{w} x i1> %{l}.hit to <{w} x i8>"] ++
     (if w = 4 then [s!"%{l}.b = bitcast <4 x i8> %{l}.wide to i32", s!"%{l}.m = zext i32 %{l}.b to i64"] else [s!"%{l}.m = bitcast <8 x i8> %{l}.wide to i64"]), 3)
  mask ++
  [s!"%{l}.any = icmp ne i64 %{l}.m, 0", s!"br i1 %{l}.any, label %{l}.found, label %{on}", s!"{l}.found:",
   s!"%{l}.zeros = call i64 @llvm.cttz.i64(i64 %{l}.m, i1 true)", s!"%{l}.first = lshr i64 %{l}.zeros, {bits}",
   s!"%{l}.r = add i64 {at_}, %{l}.first"] ++ leave

/-- `.fours`: the four times eight are gathered into one vector of 32 and compared at once. -/
def Scan.fours (u : Scan) (l next : String) : List String :=
  let at' (k : Nat) := if k = 0 then "0" else s!"%{l}.at{k}"
  let list (n : Nat) (from' : Nat) := ", ".intercalate ((List.range n).map fun j => s!"i32 {from' + j}")
  let load (x arr : String) := (List.range 4).flatMap (fun k =>
      [s!"%{l}.p{x}{k} = getelementptr inbounds i8, ptr %{arr}, i64 {at' k}", s!"%{l}.v{x}{k} = load <8 x i8>, ptr %{l}.p{x}{k}, align 1"]) ++
    [s!"%{l}.l{x} = shufflevector <8 x i8> %{l}.v{x}0, <8 x i8> %{l}.v{x}1, <16 x i32> <{list 16 0}>",
     s!"%{l}.u{x} = shufflevector <8 x i8> %{l}.v{x}2, <8 x i8> %{l}.v{x}3, <16 x i32> <{list 16 0}>",
     s!"%{l}.v{x} = shufflevector <16 x i8> %{l}.l{x}, <16 x i8> %{l}.u{x}, <32 x i32> <{list 32 0}>"]
  let all (x scalar : String) := [s!"%{l}.s{x} = insertelement <32 x i8> poison, i8 {scalar}, i64 0",
     s!"%{l}.v{x} = shufflevector <32 x i8> %{l}.s{x}, <32 x i8> poison, <32 x i32> zeroinitializer"]
  [s!"{l}:", s!"%{l}.at3 = sub i64 %{u.n}, 8", s!"%{l}.at1 = call i64 @llvm.umin.i64(i64 %{l}.at3, i64 8)", s!"%{l}.at2 = call i64 @llvm.usub.sat.i64(i64 %{l}.at3, i64 8)"] ++
  (u.tests.mapIdx fun i t => load s!"{i}a" t.arr ++
    (match t.rhs with | .arr x => load s!"{i}b" x | .var x => all s!"{i}b" s!"%{x}" | .byte c => all s!"{i}b" s!"{c.toNat}") ++
    [s!"%{l}.t{i} = icmp {t.op.unsigned} <32 x i8> %{l}.v{i}a, %{l}.v{i}b",
     if i = 0 then s!"%{l}.h0 = and <32 x i1> %{l}.t0, %{l}.t0" else s!"%{l}.h{i} = and <32 x i1> %{l}.h{i - 1}, %{l}.t{i}"]).flatten ++
  [s!"%{l}.bits = bitcast <32 x i1> %{l}.h{u.tests.length - 1} to i32", s!"%{l}.any = icmp ne i32 %{l}.bits, 0", s!"br i1 %{l}.any, label %{l}.found, label %{next}",
   s!"{l}.found:", s!"%{l}.m = zext i32 %{l}.bits to i64", s!"%{l}.zeros = call i64 @llvm.cttz.i64(i64 %{l}.m, i1 true)",
   s!"%{l}.in = and i64 %{l}.zeros, 7", s!"%{l}.second = icmp uge i64 %{l}.zeros, 8", s!"%{l}.third = icmp uge i64 %{l}.zeros, 16", s!"%{l}.fourth = icmp uge i64 %{l}.zeros, 24",
   s!"%{l}.from1 = select i1 %{l}.second, i64 %{l}.at1, i64 0", s!"%{l}.from2 = select i1 %{l}.third, i64 %{l}.at2, i64 %{l}.from1",
   s!"%{l}.from = select i1 %{l}.fourth, i64 %{l}.at3, i64 %{l}.from2", s!"%{l}.r = add i64 %{l}.from, %{l}.in", "br label %.here"]

/-- One stage: it starts at `at_`, coming from the block `pred`, and leaves for `next`.
    The block and the place it leaves from. -/
def Scan.stage (u : Scan) (l : String) (at_ pred next : String) : Look → List String × String × String
  | .skim w =>
    (looping w
      (anyOf l w ++ [s!"br i1 %{l}.any, label %{l}.out, label %{l}.on"]), s!"%{l}.k", s!"{l}.out")
  | .each w => (looping w (foundIn l s!"%{l}.k" w s!"{l}.on"), s!"%{l}.k", s!"{l}.out")
  | .over w => (looping w (foundIn l s!"%{l}.k" w s!"{l}.on") "ugt", s!"%{l}.k", s!"{l}.out")
  | .once w =>
    -- what is left is known where this is used, so LLVM drops the question
    ([s!"{l}:", s!"%{l}.left = sub i64 %{u.n}, {at_}", s!"%{l}.fits = icmp uge i64 %{l}.left, {w}",
      s!"br i1 %{l}.fits, label %{l}.look, label %{l}.out", s!"{l}.look:"] ++ u.vector l at_ w ++ foundIn l at_ w s!"{l}.on" ++
      [s!"{l}.on:", s!"%{l}.k2 = add i64 {at_}, {w}", s!"br label %{l}.out", s!"{l}.out:",
       s!"%{l}.k = phi i64 [ {at_}, %{l} ], [ %{l}.k2, %{l}.on ]", s!"br label %{next}"], s!"%{l}.k", s!"{l}.out")
  | .fours => (u.fours l next, s!"%{u.n}", l)
  | .last w =>
    ([s!"{l}:", s!"%{l}.k = sub i64 %{u.n}, {w}"] ++ u.vector l s!"%{l}.k" w ++ foundIn l s!"%{l}.k" w next, s!"%{u.n}", l)
where
  looping (w : Nat) (rest : List String) (fits : String := "uge") : List String :=
    [s!"{l}:", s!"%{l}.k = phi i64 [ {at_}, %{pred} ], [ %{l}.k2, %{l}.on ]", s!"%{l}.left = sub i64 %{u.n}, %{l}.k",
     s!"%{l}.fits = icmp {fits} i64 %{l}.left, {w}", s!"br i1 %{l}.fits, label %{l}.look, label %{l}.out", s!"{l}.look:"] ++
    u.vector l s!"%{l}.k" w ++ rest ++
    [s!"{l}.on:", s!"%{l}.k2 = add i64 %{l}.k, {w}", s!"br label %{l}", s!"{l}.out:", s!"br label %{next}"]

def Scan.stages (u : Scan) (name pred : String) : Nat → String → List Look → List String
  | _, _, [] => []
  | i, at_, s :: ss =>
    let l := s!"{name}{i}"
    let next := if ss.isEmpty then ".none" else s!"{name}{i + 1}"
    let (code, k, out) := u.stage l at_ pred next s
    code ++ u.stages name out (i + 1) k ss

/-- The body of the function: `scanCode`, for one length of each kind that it tells apart. The questions
    asked here have to be those of `scanCode`: a length on the wrong side of one gets the stages of others. -/
def Scan.text (u : Scan) (wide : Bool) : String :=
  let way (name pred : String) (n : Nat) := u.stages name pred 0 "0" (scanCode wide x86 n)
  let few := [".few:", s!"%.four = icmp uge i64 %{u.n}, 4", "br i1 %.four, label %.d0, label %.c0"]
  let lines := (if !wide && x86 then
      -- fewer than 8 become a very large number here, so one question tells 8 to 32 from all others
      [s!"%.over = sub i64 %{u.n}, 8", "%.usual = icmp ule i64 %.over, 24", "br i1 %.usual, label %.g0, label %.other",
       ".other:", s!"%.many = icmp ugt i64 %{u.n}, 32", "br i1 %.many, label %.f0, label %.few"] ++ few ++
      way ".g" ".entry" 8 ++ way ".f" ".other" 33 ++ way ".d" ".few" 4 ++ way ".c" ".few" 0
    else
    [s!"%.long = icmp uge i64 %{u.n}, 16", "br i1 %.long, label %.more, label %.short",
     ".more:", s!"%.one = icmp ule i64 %{u.n}, 32", "br i1 %.one, label %.a0, label %.many", ".many:"] ++
    (if wide then [s!"%.wide = icmp uge i64 %{u.n}, 128", "br i1 %.wide, label %.e0, label %.f0"] else ["br label %.f0"]) ++
    [".short:", s!"%.some = icmp uge i64 %{u.n}, 8", "br i1 %.some, label %.b0, label %.few"] ++ few ++
    way ".a" ".more" 16 ++ way ".f" ".many" 33 ++ (if wide then way ".e" ".many" 128 else []) ++ way ".b" ".short" 8 ++ way ".d" ".few" 4 ++ way ".c" ".few" 0) ++
    [".none:", s!"ret i64 %{u.n}"]
  -- That what was found is before the end, as `scan_correct` has it, is told to LLVM, so nobody has to ask
  -- again: here, where all the ways have met, as it does not put together what it knows of each.
  let from' := (lines.filter (·.endsWith ".found:")).map fun s => (s.dropEnd 7).toString
  let lines := lines ++ [".here:", s!"%.r = phi i64 {", ".intercalate (from'.map fun l => s!"[ %{l}.r, %{l}.found ]")}",
    s!"%.inside = icmp ult i64 %.r, %{u.n}", "call void @llvm.assume(i1 %.inside)", "ret i64 %.r"]
  String.join (lines.map fun s => if s.endsWith ":" then s ++ "\n" else s!"  {s}\n")

/-- `umin` and `usub.sat` are those of the matrix unit: see `smeIntrinsics`. -/
def scanIntrinsics : List (String × String) :=
  [("@llvm.cttz.i64", "declare i64 @llvm.cttz.i64(i64, i1 immarg)")]

end Wyve
