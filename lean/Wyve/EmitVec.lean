import Wyve.EmitSme
/-
  The program for a matrix product once more, for a CPU without a matrix unit: on
  vectors of four floats, which any CPU has or LLVM makes do without. It is the
  program that `product_correct` speaks of, which holds for vectors of any length;
  only the spelling is another. That it is right is trusted, and tested, as that
  of `EmitSme` is.

  Row `r` of the four tiles is one vector of 16 floats, `%.za{r}`. LLVM keeps the
  four of them in registers, as a number of a row is always written out: a loop
  over at most `vl` rows is printed as four times its body.
-/
namespace Wyve.VecText
open Sme SmeText

/-- The vector length. -/
def width : Nat := 4

/-- How a predicate is taken: `whole` where it is known that all lanes are active. -/
structure Way where
  whole : Bool := false

def Ix.uses : Ix → Bool
  | .i | .up => true
  | .lit _ | .arg _ | .vl | .ctr _ => false
  | .add a b | .mul a b | .sub a b | .min a b | .div a b => uses a || uses b

def Ix.same : Ix → Ix → Bool
  | .lit a, .lit b => a == b
  | .arg a, .arg b => a == b
  | .i, .i | .up, .up | .vl, .vl => true
  | .ctr a, .ctr b => a == b
  | .add a b, .add c d | .mul a b, .mul c d | .sub a b, .sub c d | .min a b, .min c d | .div a b, .div c d => same a c && same b d
  | _, _ => false

/-- Is `b` what `a` is, `t` vectors further on? -/
def Pred.next (t : Nat) (a b : Pred) : Bool :=
  match a.lo, b.lo with
  | .add x (.mul (.lit 0) .vl), .add y (.mul (.lit k) .vl) => Ix.same x y && k == t && Ix.same a.hi b.hi
  | _, _ => false

/-- The same instruction on each of the four tiles: then it is one on 16 lanes. -/
def four? : Code → Option Op
  | .seq (.op a) (.seq (.op b) (.seq (.op c) (.op d))) => match a, b, c, d with
    | .mopa 0 pn pm zn zm, .mopa 1 pn1 pm1 zn1 zm1, .mopa 2 pn2 pm2 zn2 zm2, .mopa 3 pn3 pm3 zn3 zm3 =>
      if [zn1, zn2, zn3].all (· == zn) && zm1 == zm + 1 && zm2 == zm + 2 && zm3 == zm + 3 &&
          [pn1, pn2, pn3].all (fun p => Ix.same p.lo pn.lo && Ix.same p.hi pn.hi) &&
          Pred.next 1 pm pm1 && Pred.next 2 pm pm2 && Pred.next 3 pm pm3 then some a else none
    | .storeRow 0 r p arr off, .storeRow 1 r1 p1 arr1 off1, .storeRow 2 r2 p2 arr2 off2, .storeRow 3 r3 p3 arr3 off3 =>
      let at' (o : Ix) (q : Pred) := match off, o with
        | .add x y, .add x' y' => Ix.same y p.lo && Ix.same y' q.lo && Ix.same x x'
        | _, _ => false
      if [r1, r2, r3].all (Ix.same r) && [arr1, arr2, arr3].all (· == arr) && Pred.next 1 p p1 && Pred.next 2 p p2 && Pred.next 3 p p3 &&
          at' off1 p1 && at' off2 p2 && at' off3 p3 then some a else none
    | _, _, _, _ => none
  | _ => none

/-- The predicates in it, and for how many lanes. -/
def Op.preds : Op → List (Pred × Nat)
  | .load _ p _ _ | .store _ p _ _ | .loadRow _ _ p _ _ | .storeRow _ _ p _ _ | .storeCol _ _ p _ _ => [(p, width)]
  | .load4 _ p _ _ | .store4 _ p _ _ => [(p, 4 * width)]
  | .zero => []
  | .mopa _ p q _ _ => [(p, width), (q, width)]

def Code.preds : Code → List (Pred × Nat)
  | .op x => Op.preds x
  | .seq a b | .atMost _ _ a b => preds a ++ preds b
  | .loop _ b | .each _ _ b => preds b

def vec (n : Nat) : String := s!"<{n} x float>"

/-- Which of `n` lanes are active. -/
def mask (up i : String) (n : Nat) (p : Pred) : SmeM String := do
  let left ← (Ix.sub p.hi p.lo).emit up i
  let one ← value s!"insertelement <{n} x i64> poison, i64 {left}, i64 0"
  let all ← value s!"shufflevector <{n} x i64> {one}, <{n} x i64> poison, <{n} x i32> zeroinitializer"
  value s!"icmp ult <{n} x i64> <{", ".intercalate ((List.range n).map fun k => s!"i64 {k}")}>, {all}"

/-- The copies have room for whole vectors, so there all lanes may be read. -/
def isCopy (arr : String) : Bool := arr == Product.left || arr == Product.right

def load (w : Way) (up i : String) (n : Nat) (p : Pred) (arr : String) (off : Ix) : SmeM String := do
  let a ← address up i arr off
  if w.whole then return ← value s!"load {vec n}, ptr {a}, align 4"
  let m ← mask up i n p
  if isCopy arr then
    let v ← value s!"load {vec n}, ptr {a}, align 4"
    -- nobody has written to the others
    let v ← value s!"freeze {vec n} {v}"
    return ← value s!"select <{n} x i1> {m}, {vec n} {v}, {vec n} zeroinitializer"
  value s!"call {vec n} @llvm.masked.load.v{n}f32.p0(ptr {a}, i32 4, <{n} x i1> {m}, {vec n} zeroinitializer)"

def store (w : Way) (up i : String) (n : Nat) (p : Pred) (arr : String) (off : Ix) (v : String) : SmeM Unit := do
  let a ← address up i arr off
  if w.whole then line s!"store {vec n} {v}, ptr {a}, align 4" else
  let m ← mask up i n p
  line s!"call void @llvm.masked.store.v{n}f32.p0({vec n} {v}, ptr {a}, i32 4, <{n} x i1> {m})"

/-- Where row `r` of tile `t` is; `r` is a number that is written out. -/
def row (t : Nat) (r : String) : SmeM String := value s!"getelementptr float, ptr %.za{r}, i64 {width * t}"

def named (z : List (Nat × String)) (k : Nat) : String := (z.lookup k).getD "; no such vector"

/-- `d` becomes the 16 lanes of the vectors `d` to `d + 3`. -/
def Op.emit (w : Way) (up i : String) (z : List (Nat × String)) : Op → SmeM (List (Nat × String))
  | .load d p arr off => return (d, ← load w up i width p arr off) :: z
  | .load4 d p arr off => return (d, ← load w up i (4 * width) p arr off) :: z
  | .store d p arr off => do store w up i width p arr off (named z d); return z
  | .store4 d p arr off => do store w up i (4 * width) p arr off (named z d); return z
  | .zero => do
    for r in List.range width do line s!"store {vec 16} zeroinitializer, ptr %.za{r}, align 64"
    return z
  | .loadRow t r p arr off => do
    let v ← load w up i width p arr off
    line s!"store {vec width} {v}, ptr {← row t (← r.emit up i)}, align 4"
    return z
  | .storeRow t r p arr off => do
    let v ← value s!"load {vec width}, ptr {← row t (← r.emit up i)}, align 4"
    store w up i width p arr off v
    return z
  | .storeCol t c p arr off => do
    let c ← c.emit up i
    let mut v := "poison"
    for r in List.range width do
      let whole ← value s!"load {vec width}, ptr {← row t (toString r)}, align 4"
      let x ← value s!"extractelement {vec width} {whole}, i64 {c}"
      v ← value s!"insertelement {vec width} {v}, float {x}, i64 {r}"
    store w up i width p arr off v
    return z
  -- only ever for all four, which is `emitFour`
  | .mopa .. => do line "; a tile of its own is not spelled here"; return z

def emitFour (w : Way) (up i : String) (z : List (Nat × String)) : Op → SmeM Unit
  | .mopa _ pn pm zn zm => do
    let rows ← if w.whole then pure "" else mask up i width pn
    let cols ← if w.whole then pure "" else mask up i 16 pm
    for r in List.range width do
      let x ← value s!"shufflevector {vec width} {named z zn}, {vec width} poison, <16 x i32> <{", ".intercalate (List.replicate 16 s!"i32 {r}")}>"
      let had ← value s!"load {vec 16}, ptr %.za{r}, align 64"
      let v ← value s!"call {vec 16} @llvm.fma.v16f32({vec 16} {x}, {vec 16} {named z zm}, {vec 16} {had})"
      let v ← if w.whole then pure v else do
        let on ← value s!"extractelement <{width} x i1> {rows}, i64 {r}"
        let v ← value s!"select <16 x i1> {cols}, {vec 16} {v}, {vec 16} {had}"
        value s!"select i1 {on}, {vec 16} {v}, {vec 16} {had}"
      line s!"store {vec 16} {v}, ptr %.za{r}, align 64"
  | .storeRow _ r p arr off => do
    let v ← value s!"load {vec 16}, ptr %.za{← r.emit up i}, align 64"
    store w up i 16 p arr off v
  | _ => line "; no such four"

/-- At most a vector's worth? -/
def Ix.few : Ix → Bool | .min _ .vl => true | _ => false

/-- `for k < n`: `body` gets the name of `k`. -/
def counting (n : String) (body : String → SmeM Unit) : SmeM Unit := do
  let k ← fresh
  let before := (← get).here
  line s!"br label %.head{k}"
  label s!".head{k}"
  line s!"%.i{k} = phi i64 [ 0, %{before} ], [ %.i{k}.next, %.latch{k} ]"
  line s!"%.more{k} = icmp ult i64 %.i{k}, {n}"
  line s!"br i1 %.more{k}, label %.body{k}, label %.exit{k}"
  label s!".body{k}"
  body s!"%.i{k}"
  line s!"br label %.latch{k}"
  label s!".latch{k}"
  line s!"%.i{k}.next = add i64 %.i{k}, 1"
  line s!"br label %.head{k}"
  label s!".exit{k}"

def either (c : String) (a b : SmeM Unit) : SmeM Unit := do
  let k ← fresh
  line s!"br i1 {c}, label %.then{k}, label %.else{k}"
  label s!".then{k}"
  a
  line s!"br label %.join{k}"
  label s!".else{k}"
  b
  line s!"br label %.join{k}"
  label s!".join{k}"

def Code.emit (w : Way) (c : Code) (up i : String) (z : List (Nat × String)) : SmeM (List (Nat × String)) :=
  match four? c with
  | some x => do emitFour w up i z x; return z
  | none => match c with
  | .op x => Op.emit w up i z x
  | .seq a b => do emit w b up i (← emit w a up i z)
  | .loop n b => do
    let count ← n.emit up i
    let round (w : Way) : SmeM Unit :=
      if Ix.few n then do
        for r in List.range width do
          either (← value s!"icmp ult i64 {r}, {count}") (discard <| emit w b i (toString r) z) (pure ())
      else counting count fun k => discard <| emit w b i k z
    -- whether all lanes are active is asked once, before the loop, and there are two of it
    let ps := Code.preds b
    if w.whole || ps.isEmpty || ps.any (fun (p, _) => Ix.uses p.lo || Ix.uses p.hi) then round w else do
      let mut all := "true"
      for (p, lanes) in ps do
        let one ← value s!"icmp ule i64 {← (Ix.add p.lo (.lit lanes)).emit up i}, {← p.hi.emit up i}"
        all ← value s!"and i1 {all}, {one}"
      either all (round { whole := true }) (round w)
    return z
  | .each c n b => do
    counting (← n.emit up i) fun k => do
      let outer := (← get).ctrs
      modify fun o => { o with ctrs := (c, k) :: outer }
      let _ ← emit w b up i z
      modify fun o => { o with ctrs := outer }
    return z
  | .atMost m n a b => do
    let c ← value s!"icmp ule i64 {← m.emit up i}, {← n.emit up i}"
    either c (discard <| emit w a up i z) (discard <| emit w b up i z)
    return z

end VecText
open Sme SmeText

def ProductFn.vecSymbol (k : ProductFn) : String := k.fn.symbol ++ ".vec"

/-- `b` is read as it lies up to this many elements: its rows are far apart in memory, and the first
    cache has few places for each distance. -/
def smallForVec : Nat := 1024

/-- The product for a CPU without a matrix unit. It asks for a `ProductFn`, so for the proof's premises. -/
def emitVec (k : ProductFn) (params : String) : String :=
  let (_, out) := (VecText.Code.emit {} (k.u.codeWith smallForVec) "0" "0" []).run {}
  let params := params ++ String.join ((SmeFn.product k).scratch.map fun (x, _) => s!", ptr noalias %{x}")
  s!"\n; the same on vectors\ndefine internal void @{k.vecSymbol}({params}) noinline nounwind " ++ "{\n.entry:\n" ++
    s!"  %.vl = add i64 {VecText.width}, 0\n" ++
    String.join ((List.range VecText.width).map fun r => s!"  %.za{r} = alloca <16 x float>, align 64\n") ++ text out ++ "  ret void\n}\n"

/-- For fewer multiplications the loops are done before the copies are made. -/
def worthVec : Nat := 130

/-- Take it if there is enough to do, or go on to the loops. -/
def emitVecGuard (k : ProductFn) (args : String) : String :=
  let go : SmeM Unit := do
    -- a product that is too large for 64 bits may look small; the loops are right as well
    let mut all ← value s!"icmp uge i64 {← (Ix.mul (.mul (.arg k.u.rows) (.arg k.u.inner)) (.arg k.u.cols)).emit "0" "0"}, {worthVec}"
    for (a, b) in k.u.guard do
      let one ← value s!"icmp ule i64 {← a.emit "0" "0"}, {← b.emit "0" "0"}"
      all ← value s!"and i1 {all}, {one}"
    line s!"br i1 {all}, label %.vec, label %.loops"
    line ".vec:"
    emitCall (.product k) args k.vecSymbol
    line "ret void"
    line ".loops:"
  s!"  %.vl = add i64 {VecText.width}, 0\n" ++ text (go.run {}).2

def vecIntrinsics : List (String × String) :=
  [("@llvm.fma.v16f32", "declare <16 x float> @llvm.fma.v16f32(<16 x float>, <16 x float>, <16 x float>)")] ++
  [4, 16].flatMap fun n =>
    [(s!"@llvm.masked.load.v{n}f32.p0", s!"declare <{n} x float> @llvm.masked.load.v{n}f32.p0(ptr, i32 immarg, <{n} x i1>, <{n} x float>)"),
     (s!"@llvm.masked.store.v{n}f32.p0", s!"declare void @llvm.masked.store.v{n}f32.p0(<{n} x float>, ptr, i32 immarg, <{n} x i1>)")]

end Wyve
