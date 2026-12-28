import Wyve.Lower
/-
  A kernel as LLVM sees it: basic blocks, phis, branches, and 64-bit integers
  that wrap. `Emit.lean` prints this structure one construct per line.
  `Proofs/Cfg.lean` proves that `lowerKernel` preserves meaning.
-/
namespace Wyve

inductive Label
  | entry
  | head (l : Nat)
  | body (l : Nat)
  | done (l : Nat)
  deriving DecidableEq, Repr

/-- `i64` registers. -/
inductive IReg
  /-- the induction variable of loop `l`, and its successor -/
  | iv (l : Nat)
  | next (l : Nat)
  /-- the left side of `i + s < n` -/
  | test (l : Nat)
  /-- an array index -/
  | index (k : Nat)
  deriving DecidableEq, Repr

inductive IVal
  | reg (r : IReg)
  | lit (v : BitVec 64)
  | size (name : String)
  deriving DecidableEq, Repr

inductive CInstr
  | iadd (dst : IReg) (nuw : Bool) (a : IVal) (c : BitVec 64)
  /-- `icmp ult` into the condition register of loop `l` -/
  | ult (l : Nat) (a b : IVal)
  | load (dst : Nat) (arr : String) (idx : IVal)
  /-- `tag` only names the address in the printed text -/
  | store (tag : Nat) (arr : String) (idx : IVal) (v : Operand)
  | bin (dst : Nat) (op : BinOp) (a b : Operand)
  | neg (dst : Nat) (a : Operand)
  | exp (dst : Nat) (a : Operand)
  | fma (dst : Nat) (a b c : Operand)
  deriving Repr

inductive Term
  | ret
  | br (t : Label)
  /-- on the condition register of loop `l` -/
  | cbr (l : Nat) (t e : Label)
  deriving DecidableEq, Repr

structure Phi where
  dst : IReg
  incoming : List (Label × IVal)
  deriving Repr

structure Block where
  label : Label
  phi : Option Phi
  code : List CInstr
  term : Term
  deriving Repr

/-! ## Lowering -/

/-- The index value for `x`, and the instruction computing it if one is needed. -/
def lowerIdx (iv : IVal) (tag : Nat) (x : Idx) : List CInstr × IVal :=
  if !x.iv then ([], .lit (BitVec.ofInt 64 x.off))
  else if x.off = 0 then ([], iv)
  else ([.iadd (.index tag) false iv (BitVec.ofInt 64 x.off)], .reg (.index tag))

def Instr.toC (iv : IVal) (tag : Nat) : Instr → List CInstr
  | .load d a x => let (c, v) := lowerIdx iv tag x; c ++ [.load d a v]
  | .store a x r => let (c, v) := lowerIdx iv tag x; c ++ [.store tag a v r]
  | .bin d op a b => [.bin d op a b]
  | .neg d a => [.neg d a]
  | .exp d a => [.exp d a]
  | .fma d a b c => [.fma d a b c]

/-- `tag` counts instructions, so every index register is assigned once. -/
def toC (iv : IVal) : List Instr → Nat → List CInstr
  | [], _ => []
  | i :: is, tag => i.toC iv tag ++ toC iv is (tag + 1)

def Bound.toC (l : Nat) : Bound → List CInstr
  | .param n 0 => [.ult l (.reg (.iv l)) (.size n)]
  | .param n s => [.iadd (.test l) false (.reg (.iv l)) (BitVec.ofNat 64 s),
      .ult l (.reg (.test l)) (.size n)]
  | .lit h => [.ult l (.reg (.iv l)) (.lit (BitVec.ofNat 64 h))]

/-- Blocks for the remaining statements, given the block being filled (`cur`,
    `pre`) and the next free register, tag and loop number. -/
def lowerStmts : List Stmt → Label → List CInstr → Nat → Nat → Nat → List Block
  | [], cur, pre, _, _, _ => [⟨cur, none, pre, .ret⟩]
  | .assign a :: ss, cur, pre, reg, tag, l =>
    let (c, reg') := lowerBody [a] reg
    lowerStmts ss cur (pre ++ toC (.lit 0) c tag) reg' (tag + c.length) l
  | .loop _ lo hi b _ :: ss, cur, pre, reg, tag, l =>
    let (c, reg') := lowerBody b reg
    ⟨cur, none, pre, .br (.head l)⟩ ::
    ⟨.head l, some ⟨.iv l, [(cur, .lit (BitVec.ofNat 64 lo)), (.body l, .reg (.next l))]⟩,
      hi.toC l, .cbr l (.body l) (.done l)⟩ ::
    ⟨.body l, none, toC (.reg (.iv l)) c tag ++ [.iadd (.next l) true (.reg (.iv l)) 1],
      .br (.head l)⟩ ::
    lowerStmts ss (.done l) [] reg' (tag + c.length) (l + 1)

def lowerKernel (body : List Stmt) : List Block := lowerStmts body .entry [] 0 0 0

/-! ## Meaning -/

variable {F : Type}

structure CState (F : Type) where
  regs : Nat → F
  ints : IReg → BitVec 64
  conds : Nat → Bool
  mem : Mem F

def IVal.eval (env : Env F) (s : CState F) : IVal → BitVec 64
  | .reg r => s.ints r
  | .lit v => v
  | .size n => BitVec.ofNat 64 (env.size n)

def CState.setInt (s : CState F) (r : IReg) (v : BitVec 64) : CState F :=
  { s with ints := fun q => if q = r then v else s.ints q }

/-- `none` is undefined behaviour. `getelementptr` reads an index as signed. -/
def CInstr.exec (o : Ops F) (env : Env F) (s : CState F) : CInstr → Option (CState F)
  | .iadd d nuw a c =>
    let x := a.eval env s
    if nuw && 2 ^ 64 ≤ x.toNat + c.toNat then none else some (s.setInt d (x + c))
  | .ult l a b =>
    some { s with conds := fun q => if q = l then (a.eval env s).ult (b.eval env s) else s.conds q }
  | .load d a x => some { s with regs := setReg s.regs d (s.mem.get (env.loc a (x.eval env s).toInt)) }
  | .store _ a x v => some { s with mem := s.mem.set (env.loc a (x.eval env s).toInt) (v.eval o env s.regs) }
  | .bin d op a b =>
    some { s with regs := setReg s.regs d (o.bin op (a.eval o env s.regs) (b.eval o env s.regs)) }
  | .neg d a => some { s with regs := setReg s.regs d (o.neg (a.eval o env s.regs)) }
  | .exp d a => some { s with regs := setReg s.regs d (o.exp (a.eval o env s.regs)) }
  | .fma d a b c =>
    some { s with regs := setReg s.regs d (o.fma (a.eval o env s.regs) (b.eval o env s.regs) (c.eval o env s.regs)) }

def runCode (o : Ops F) (env : Env F) (c : List CInstr) (s : CState F) : Option (CState F) :=
  c.foldlM (CInstr.exec o env) s

/-- Arriving at a block from `from_`. -/
def Block.enter (env : Env F) (b : Block) (from_ : Label) (s : CState F) : Option (CState F) :=
  match b.phi with
  | none => some s
  | some p => (p.incoming.lookup from_).map fun v => s.setInt p.dst (v.eval env s)

/-- Run from the start of block `cur` until `ret`, for at most `fuel` blocks. -/
def execCfg (o : Ops F) (env : Env F) (f : List Block) :
    Nat → Label → Label → CState F → Option (Mem F)
  | 0, _, _, _ => none
  | fuel + 1, from_, cur, s => do
    let b ← f.find? (·.label = cur)
    let s ← b.enter env from_ s
    let s ← runCode o env b.code s
    match b.term with
    | .ret => some s.mem
    | .br t => execCfg o env f fuel cur t s
    | .cbr l t e => execCfg o env f fuel cur (if s.conds l then t else e) s

end Wyve
