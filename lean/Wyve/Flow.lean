import Wyve.Fn
/-
  Functions as basic blocks. Every statement gets its own block; locals stay
  in named slots (`alloca` in LLVM) and registers never outlive a block, so
  there are no phis to get wrong. LLVM's own passes tidy this up.
-/
namespace Wyve

inductive Opnd : GTy → Type
  | reg (t : GTy) (n : Nat) : Opnd t
  | i32 (v : BitVec 32) : Opnd .i32
  | u64 (v : BitVec 64) : Opnd .u64
  | f32 (bits : UInt32) : Opnd .f32
  | i64 (v : BitVec 64) : Opnd .i64
  | f64 (v : BitVec 64) : Opnd .f64
  | u8 (v : BitVec 8) : Opnd .u8

/-- `bin`, `conv`, `load` and `store` trap by themselves when their check fails. -/
inductive GI
  | getvar (t : GTy) (d : Nat) (x : String)
  | size (d : Nat) (arr len : String)
  | setvar (t : GTy) (x : String) (v : Opnd t)
  | bin (t : GTy) (op : IOp) (d : Nat) (a b : Opnd t)
  | neg (t : GTy) (d : Nat) (a : Opnd t)
  | fma (d : Nat) (a b c : Opnd .f32)
  | conv (a b : GTy) (d : Nat) (v : Opnd a)
  | bits (a b : GTy) (d : Nat) (v : Opnd a)
  | cmp (t : GTy) (c : Cmp) (d : Nat) (a b : Opnd t)
  | load (t : GTy) (d : Nat) (arr len : String) (i : Opnd .u64)
  | store (t : GTy) (arr len : String) (i : Opnd .u64) (v : Opnd t)
  | alloc (level : Nat) (t : GTy) (x : String) (n : Opnd .u64)
  | lit (level : Nat) (x : String) (data : List (BitVec 8))
  | join (level : Nat) (x a an b bn : String)
  | grow (level : Nat) (t : GTy) (x n : String)
  | assume (a b : String)
  | open (level : Nat)
  | close (level : Nat)
  | name (level : Nat) (t : GTy) (x a an : String)

inductive OArg
  | val (t : GTy) (v : Opnd t)
  | ptr (name : String) (off : Opnd .u64)

inductive GT
  | jmp (l : Nat)
  | cbr (c : Opnd .bool) (t e : Nat)
  | ret
  | retv (t : GTy) (v : Opnd t)
  | retp (arr len off n : String)
  | hand (v : Option (GTy × String)) (xs : List (String × String)) (more : List (GTy × String))
  | trap
  /-- check the lengths, call, keep the result, and go on at `next` -/
  | call (c : CallNode) (args : List OArg) (next : Nat)

structure GBlock where
  label : Nat
  code : List GI
  term : GT

/-! ## Lowering -/

/-- Code for `e`, where its value ends up, and the next free register. -/
def lowerE : {t : GTy} → GE t → Nat → List GI × Opnd t × Nat
  | _, .var t x, n => ([.getvar t n x], .reg t n, n + 1)
  | _, .size arr len, n => ([.size n arr len], .reg .u64 n, n + 1)
  | _, .i32 v, n => ([], .i32 v, n)
  | _, .u64 v, n => ([], .u64 v, n)
  | _, .f32 b, n => ([], .f32 b, n)
  | _, .i64 v, n => ([], .i64 v, n)
  | _, .f64 v, n => ([], .f64 v, n)
  | _, .u8 v, n => ([], .u8 v, n)
  | _, .bin t op a b, n =>
    let (ca, ra, n1) := lowerE a n
    let (cb, rb, n2) := lowerE b n1
    (ca ++ (cb ++ [.bin t op n2 ra rb]), .reg _ n2, n2 + 1)
  | _, .neg t a, n =>
    let (ca, ra, n1) := lowerE a n
    (ca ++ [.neg t n1 ra], .reg _ n1, n1 + 1)
  | _, .conv a b e, n =>
    let (ca, ra, n1) := lowerE e n
    (ca ++ [.conv a b n1 ra], .reg b n1, n1 + 1)
  | _, .bits a b e, n =>
    let (ca, ra, n1) := lowerE e n
    (ca ++ [.bits a b n1 ra], .reg b n1, n1 + 1)
  | _, .fma a b c, n =>
    let (ca, ra, n1) := lowerE a n
    let (cb, rb, n2) := lowerE b n1
    let (cc, rc, n3) := lowerE c n2
    (ca ++ (cb ++ (cc ++ [.fma n3 ra rb rc])), .reg _ n3, n3 + 1)
  | _, .cmp t c a b, n =>
    let (ca, ra, n1) := lowerE a n
    let (cb, rb, n2) := lowerE b n1
    (ca ++ (cb ++ [.cmp t c n2 ra rb]), .reg _ n2, n2 + 1)
  | _, .load t arr len i, n =>
    let (ci, ri, n1) := lowerE i n
    (ci ++ [.load t n1 arr len ri], .reg t n1, n1 + 1)

def lowerArgs : List GArg → Nat → List GI × List OArg × Nat
  | [], n => ([], [], n)
  | .val t e :: as, n =>
    let (c, r, n1) := lowerE e n
    let (cs, rs, n2) := lowerArgs as n1
    (c ++ cs, .val t r :: rs, n2)
  | .ptr x e :: as, n =>
    let (c, r, n1) := lowerE e n
    let (cs, rs, n2) := lowerArgs as n1
    (c ++ cs, .ptr x r :: rs, n2)

/-- Blocks that start at label `s`, go on at label `e`, and use fresh labels
    from `k`; and the next fresh label. -/
def lowerS : GS → (s e k : Nat) → List GBlock × Nat
  | .skip, s, e, k => ([⟨s, [], .jmp e⟩], k)
  | .seq a b, s, e, k =>
    let (ba, k1) := lowerS a s k (k + 1)
    let (bb, k2) := lowerS b k e k1
    (ba ++ bb, k2)
  | .set t x v, s, e, k =>
    let (c, r, _) := lowerE v 0
    ([⟨s, c ++ [.setvar t x r], .jmp e⟩], k)
  | .store t arr len i v, s, e, k =>
    let (ci, ri, n1) := lowerE i 0
    let (cv, rv, _) := lowerE v n1
    ([⟨s, ci ++ (cv ++ [.store t arr len ri rv]), .jmp e⟩], k)
  | .ite c a b, s, e, k =>
    let (cc, rc, _) := lowerE c 0
    let (ba, k1) := lowerS a k e (k + 2)
    let (bb, k2) := lowerS b (k + 1) e k1
    (⟨s, cc, .cbr rc k (k + 1)⟩ :: (ba ++ bb), k2)
  | .while c b, s, e, k =>
    let (cc, rc, _) := lowerE c 0
    let (bb, k1) := lowerS b k s (k + 1)
    (⟨s, cc, .cbr rc k e⟩ :: bb, k1)
  | .ret, s, _, k => ([⟨s, [], .ret⟩], k)
  | .retv t v, s, _, k =>
    let (c, r, _) := lowerE v 0
    ([⟨s, c, .retv t r⟩], k)
  | .call c, s, e, k =>
    let (code, rs, _) := lowerArgs c.args 0
    ([⟨s, code, .call c rs e⟩], k)
  | .alloc l t x n, s, e, k =>
    let (c, r, _) := lowerE n 0
    ([⟨s, c ++ [.alloc l t x r], .jmp e⟩], k)
  | .retp arr len off n, s, _, k => ([⟨s, [], .retp arr len off n⟩], k)
  | .hand v xs more, s, _, k => ([⟨s, [], .hand v xs more⟩], k)
  | .name l t x a an, s, e, k => ([⟨s, [.name l t x a an], .jmp e⟩], k)
  | .lit l x d, s, e, k => ([⟨s, [.lit l x d], .jmp e⟩], k)
  | .join l x a an b bn, s, e, k => ([⟨s, [.join l x a an b bn], .jmp e⟩], k)
  | .grow l t x n, s, e, k => ([⟨s, [.grow l t x n], .jmp e⟩], k)
  | .assume a b, s, e, k => ([⟨s, [.assume a b], .jmp e⟩], k)
  | .open l, s, e, k => ([⟨s, [.open l], .jmp e⟩], k)
  | .close l, s, e, k => ([⟨s, [.close l], .jmp e⟩], k)

/-- Control starts at label 0; label 1 is where it falls off the end. -/
def lowerFn (fn : Fn) : List GBlock :=
  ⟨1, [], if fn.ret.isNone && fn.gives.isNone && fn.hands.isEmpty then .ret else .trap⟩ :: (lowerS fn.body 0 1 2).1

/-! ## Meaning -/

structure GState where
  regs : Store Nat
  frame : Frame

def Opnd.eval (o : FOps) (r : Store Nat) : {t : GTy} → Opnd t → t.den
  | _, .reg t n => r.get t n
  | _, .i32 v => v
  | _, .u64 v => v
  | _, .f32 b => o.lit b
  | _, .i64 v => v
  | _, .f64 v => v
  | _, .u8 v => v

def OArg.eval (o : FOps) (env : GEnv) (r : Store Nat) : OArg → ArgV
  | .val t v => .val t (v.eval o r)
  | .ptr x v => .ptr ((env.ptr x).1, (env.ptr x).2 + (v.eval o r).toNat) (v.eval o r)

def GState.put (s : GState) (t : GTy) (d : Nat) (v : t.den) : GState :=
  { s with regs := s.regs.set t d v }

/-- As LLVM addresses memory: the index is read as signed. -/
def accessLL (env : GEnv) (m : Mem Cell) (arr len : String) (i : BitVec 64) : Except Stop Loc :=
  if i.ult (env.size len) then
    let l : Loc := ((env.ptr arr).1, (env.ptr arr).2 + i.toInt)
    if i.toNat < 2 ^ 63 ∧ m.valid l then .ok l else .error .wild
  else .error .trap

def Frame.atLL (f : Frame) (arr len : String) (i : BitVec 64) : Except Stop Loc :=
  if f.gone arr then .error .trap else accessLL f.env f.mem arr len i

def GI.exec (o : FOps) (s : GState) : GI → Except Stop GState
  | .getvar t d x => .ok (s.put t d (s.frame.vars.get t x))
  | .size d arr len => .ok (s.put .u64 d (s.frame.size arr len))
  | .setvar t x v => .ok { s with frame := { s.frame with vars := s.frame.vars.set t x (v.eval o s.regs) } }
  | .bin t op d a b => do return s.put t d (← arith o t op (a.eval o s.regs) (b.eval o s.regs))
  | .neg t d a => .ok (s.put t d (negate o t (a.eval o s.regs)))
  | .fma d a b c =>
    .ok (s.put .f32 d (o.fma (a.eval o s.regs) (b.eval o s.regs) (c.eval o s.regs)))
  | .conv a b d v => do return s.put b d (← convert o a b (v.eval o s.regs))
  | .bits a b d v => do return s.put b d (← rebits o a b (v.eval o s.regs))
  | .cmp t c d a b => .ok (s.put .bool d (compare o t c (a.eval o s.regs) (b.eval o s.regs)))
  | .load t d arr len i => do
    return s.put t d (t.ofCell (s.frame.mem.get (← s.frame.atLL arr len (i.eval o s.regs))))
  | .store t arr len i v => do
    let l ← s.frame.atLL arr len (i.eval o s.regs)
    return { s with frame := { s.frame with mem := s.frame.mem.set l (t.toCell (v.eval o s.regs)) } }

  | .alloc k _ x n => do return { s with frame := ← s.frame.alloc k x (n.eval o s.regs) }
  | .name k _ x a an => do return { s with frame := ← s.frame.name k x a an }
  | .lit k x d => do return { s with frame := ← s.frame.lit k x d }
  | .join k x a an b bn => do return { s with frame := ← s.frame.join k x a an b bn }
  | .grow k _ x n => do return { s with frame := ← s.frame.grow k x n }
  | .assume a b =>
    if (s.frame.vars.get .u64 a).toNat ≤ (s.frame.vars.get .u64 b).toNat then .ok s else .error .wild
  | .open k => do return { s with frame := ← s.frame.open k }
  | .close k => do return { s with frame := ← s.frame.close k }

def runGI (o : FOps) (c : List GI) (s : GState) : Except Stop GState :=
  c.foldlM (GI.exec o) s

/-- Run from the start of block `l`, for at most `fuel` blocks, those of
    callees included. A jump to a missing block never ends; `lowerFn_correct`
    shows there is none. -/
def execFlow (o : FOps) (p : Prog) : Nat → List GBlock → Nat → GState → Option Outcome
  | 0, _, _, _ => none
  | fuel + 1, bs, l, s =>
    match bs.find? (·.label = l) with
    | none => none
    | some b =>
      match runGI o b.code s with
      | .error e => some (.error e)
      | .ok s =>
        match b.term with
        | .jmp l => execFlow o p fuel bs l s
        | .cbr c t e => execFlow o p fuel bs (if c.eval o s.regs then t else e) s
        | .ret => some (.ok (none, s.frame.mem))
        | .retv t v => some (.ok (some (.val t (v.eval o s.regs)), s.frame.mem))
        | .retp arr len off n => some (s.frame.part arr len off n)
        | .hand v xs more => some (s.frame.hand v xs more)
        | .trap => some (.error .trap)
        | .call c args next =>
          let vs := args.map (OArg.eval o s.frame.env s.regs)
          if s.frame.mayPass c vs then
            match p.enter o (fun fn f =>
                execFlow o p fuel (lowerFn fn) 0 ⟨⟨fun t _ => t.zero, []⟩, f⟩) c.fn vs s.frame.mem with
            | none => none
            | some (.error e) => some (.error e)
            | some (.ok (v, m)) =>
              match s.frame.receive c v m with
              | .error e => some (.error e)
              | .ok f => execFlow o p fuel bs next { s with frame := f }
          else some (.error .trap)

/-- A call of a compiled definition. -/
def Prog.flow (o : FOps) (p : Prog) (fuel : Nat) : CallSem :=
  p.enter o fun fn f => execFlow o p fuel (lowerFn fn) 0 ⟨⟨fun t _ => t.zero, []⟩, f⟩

end Wyve
