import Wyve.Core
/-
  Lowering of loop bodies to straight-line register code. `Instr` maps
  one-to-one onto LLVM instructions (address arithmetic is printed with the
  load or store it belongs to). `Proofs/Lower.lean` proves this preserves
  meaning; `Emit.lean` only prints it.
-/
namespace Wyve

inductive Operand
  | reg (n : Nat)
  | scalar (name : String)
  | lit (bits : UInt32)
  deriving DecidableEq, Repr

inductive Instr
  | load (dst : Nat) (arr : String) (idx : Idx)
  | bin (dst : Nat) (op : BinOp) (a b : Operand)
  | neg (dst : Nat) (a : Operand)
  | exp (dst : Nat) (a : Operand)
  | fma (dst : Nat) (a b c : Operand)
  | store (arr : String) (idx : Idx) (v : Operand)
  deriving Repr

/-- Code for `e`, where its value ends up, and the next free register. -/
def lowerExpr : Expr → Nat → List Instr × Operand × Nat
  | .lit b, n => ([], .lit b, n)
  | .var x, n => ([], .scalar x, n)
  | .load a x, n => ([.load n a x], .reg n, n + 1)
  | .bin op a b, n =>
    let (ca, ra, n1) := lowerExpr a n
    let (cb, rb, n2) := lowerExpr b n1
    (ca ++ cb ++ [.bin n2 op ra rb], .reg n2, n2 + 1)
  | .neg a, n =>
    let (ca, ra, n1) := lowerExpr a n
    (ca ++ [.neg n1 ra], .reg n1, n1 + 1)
  | .exp a, n =>
    let (ca, ra, n1) := lowerExpr a n
    (ca ++ [.exp n1 ra], .reg n1, n1 + 1)
  | .fma a b c, n =>
    let (ca, ra, n1) := lowerExpr a n
    let (cb, rb, n2) := lowerExpr b n1
    let (cc, rc, n3) := lowerExpr c n2
    (ca ++ cb ++ cc ++ [.fma n3 ra rb rc], .reg n3, n3 + 1)

def lowerAssign (a : Assign) (n : Nat) : List Instr × Nat :=
  let (c, r, n1) := lowerExpr a.rhs n
  (c ++ [.store a.arr a.idx r], n1)

def lowerBody : List Assign → Nat → List Instr × Nat
  | [], n => ([], n)
  | a :: as, n =>
    let (c, n1) := lowerAssign a n
    let (cs, n2) := lowerBody as n1
    (c ++ cs, n2)

/-! ## Meaning of the register code -/

variable {F : Type}

structure State (F : Type) where
  regs : Nat → F
  mem : Mem F

def Operand.eval (o : Ops F) (env : Env F) (regs : Nat → F) : Operand → F
  | .reg n => regs n
  | .scalar x => env.scalar x
  | .lit b => o.lit b

def setReg (regs : Nat → F) (n : Nat) (v : F) : Nat → F :=
  fun k => if k = n then v else regs k

def Instr.exec (o : Ops F) (env : Env F) (i : Int) (s : State F) : Instr → State F
  | .load d a x => { s with regs := setReg s.regs d (s.mem.get (env.loc a (x.at i))) }
  | .bin d op a b =>
    { s with regs := setReg s.regs d (o.bin op (a.eval o env s.regs) (b.eval o env s.regs)) }
  | .neg d a => { s with regs := setReg s.regs d (o.neg (a.eval o env s.regs)) }
  | .exp d a => { s with regs := setReg s.regs d (o.exp (a.eval o env s.regs)) }
  | .fma d a b c =>
    { s with regs := setReg s.regs d (o.fma (a.eval o env s.regs) (b.eval o env s.regs) (c.eval o env s.regs)) }
  | .store a x v => { s with mem := s.mem.set (env.loc a (x.at i)) (v.eval o env s.regs) }

def execCode (o : Ops F) (env : Env F) (i : Int) (s : State F) (c : List Instr) : State F :=
  c.foldl (Instr.exec o env i) s

end Wyve
