import Wyve.Verify
/-
  How fast could this kernel be on this machine, and how fast is it?

  The ceiling is measured, not looked up: a loop with the kernel's own mix of
  vector loads, stores and arithmetic, but nothing that depends on anything,
  run from the first-level cache. No arrangement of those instructions can beat
  it. An arrangement with fewer of them could, so a result above 100% means the
  count below missed a saving.
-/
namespace Wyve

/-- What one iteration needs, in vector instructions per vector of elements. -/
structure Mix where
  loads : Nat := 0
  stores : Nat := 0
  /-- additions, subtractions, negations -/
  adds : Nat := 0
  muls : Nat := 0
  divs : Nat := 0
  fmas : Nat := 0
  deriving DecidableEq, Repr, Inhabited

def Mix.fp (m : Mix) : Nat := m.adds + m.muls + m.divs + m.fmas

/-- Does the value change from one iteration to the next? -/
def Expr.varies : Expr → Bool
  | .lit _ | .var _ => false
  | .load _ x => x.iv
  | .bin _ a b => a.varies || b.varies
  | .neg a | .exp a => a.varies
  | .fma a b c => a.varies || b.varies || c.varies

/-- Arithmetic that cannot be moved out of the loop. -/
def Expr.work : Expr → Mix → Mix
  | e@(.bin op a b), m =>
    let m := b.work (a.work m)
    if !e.varies then m else match op with
      | .add | .sub => { m with adds := m.adds + 1 }
      | .mul => { m with muls := m.muls + 1 }
      | .div => { m with divs := m.divs + 1 }
  | e@(.neg a), m =>
    let m := a.work m
    if e.varies then { m with adds := m.adds + 1 } else m
  | e@(.exp a), m =>
    -- 8 that are fused, and about as many that are not
    let m := a.work m
    if e.varies then { m with fmas := m.fmas + 8, adds := m.adds + 8, muls := m.muls + 2 } else m
  | e@(.fma a b c), m =>
    let m := c.work (b.work (a.work m))
    if e.varies then { m with fmas := m.fmas + 1 } else m
  | _, m => m

/-- The mix of a loop body: each element is loaded once, not at all if the body
    has just written it, and written once. -/
def mixOf (body : List Assign) : Mix := Id.run do
  let mut m : Mix := {}
  let mut known : List (String × Idx) := []
  let mut written : List (String × Idx) := []
  for a in body do
    for t in a.rhs.loads do
      if t.2.iv && !known.contains t then
        known := t :: known
        m := { m with loads := m.loads + 1 }
    m := a.rhs.work m
    if a.idx.iv && !written.contains (a.arr, a.idx) then
      written := (a.arr, a.idx) :: written
      m := { m with stores := m.stores + 1 }
    known := (a.arr, a.idx) :: known
  return m

/-! ## The measuring program -/

/-- Assembly for `n` vectors' worth of the mix. Results go to registers nobody
    reads, and operands come from registers nobody writes. -/
def Mix.asm (m : Mix) (n : Nat) (arm : Bool) : List String := Id.run do
  let mut out := []
  let mut dst := 0
  let mut la := 0
  let mut sa := 0
  let next (d : Nat) := (d + 1) % (if arm then 16 else 8)
  for _ in List.range n do
    for _ in List.range m.loads do
      out := (if arm then s!"ldr q{dst}, [%[a], #{16 * la}]" else s!"vmovups {32 * la}(%[a]), %%ymm{dst}") :: out
      dst := next dst; la := (la + 1) % 128
    for (op, k) in [("mul", m.muls), ("add", m.adds), ("div", m.divs), ("mla", m.fmas)] do
      for _ in List.range k do
        out := (if arm then s!"f{op} v{dst}.4s, v{16 + dst % 8}.4s, v{24 + dst % 8}.4s"
          else s!"v{if op = "mla" then "fmadd231" else op}ps %%ymm{8 + dst % 4}, %%ymm{12 + dst % 4}, %%ymm{dst}") :: out
        dst := next dst
    for _ in List.range m.stores do
      out := (if arm then s!"str q{16 + sa % 16}, [%[b], #{16 * sa}]"
        else s!"vmovups %%ymm{8 + sa % 8}, {32 * sa}(%[b])") :: out
      sa := (sa + 1) % 128
  return out.reverse

/-- A C function running `rounds` rounds of `code`. -/
def asmLoop (name : String) (code : List String) (arm : Bool) : String :=
  let clobbers := (List.range (if arm then 32 else 16)).map fun i =>
    if arm then s!"\"v{i}\"" else s!"\"xmm{i}\""
  s!"static void {name}(uint64_t rounds) \{\n  __asm__ volatile(\"1:\\n\"\n" ++
    String.join (code.map fun l => s!"    \"{l}\\n\"\n") ++
    (if arm then "    \"subs %[n], %[n], #1\\nb.ne 1b\\n\"\n" else "    \"dec %[n]\\njnz 1b\\n\"\n") ++
    s!"    : [n] \"+r\"(rounds) : [a] \"r\"(pa), [b] \"r\"(pb) : \"cc\", \"memory\", {", ".intercalate clobbers});\n}\n"

/-- Sizes and counts shared by the generator and the report. -/
def Mix.unroll (m : Mix) : Nat := max 1 (240 / max 1 (m.loads + m.stores + m.fp))

def peakSupport : String := "#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>
#include <string.h>
#include <time.h>
#ifdef __APPLE__
#include <libproc.h>
#include <unistd.h>
#include <pthread.h>
static double ticks(void) {
  struct rusage_info_v4 r; proc_pid_rusage(getpid(), RUSAGE_INFO_V4, (rusage_info_t*)&r); return (double)r.ri_cycles; }
static void settle(void) { pthread_set_qos_class_self_np(QOS_CLASS_USER_INTERACTIVE, 0); }
static double scale = 1.0;
static void calibrate(void) {}
#else
static double ticks(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1e9 + t.tv_nsec; }
static void settle(void) {}
static double scale;  /* cycles per nanosecond, from a chain of additions taking one cycle each */
static void chain(uint64_t n) {
#if defined(__x86_64__)
  uint64_t a = 0, b = 1; __asm__ volatile(\"1:\\n.rept 20\\nadd %2, %0\\n.endr\\ndec %1\\njnz 1b\" : \"+r\"(a), \"+r\"(n) : \"r\"(b) : \"cc\");
#else
  uint64_t a = 0, b = 1; __asm__ volatile(\"1:\\n.rept 20\\nadd %0, %0, %2\\n.endr\\nsubs %1, %1, #1\\nb.ne 1b\" : \"+r\"(a), \"+r\"(n) : \"r\"(b) : \"cc\");
#endif
}
static void calibrate(void) {
  double best = 1e99;
  for (int i = 0; i < 20; i++) { double t = ticks(); chain(100000); t = ticks() - t; if (t < best) best = t; }
  scale = 2e6 / best; }
#endif
static float *pa, *pb;
/* fewest cycles per call of f(rounds) over many short tries */
#define BEST(var, call, rounds) double var = 1e99; do { \\
  uint64_t rounds = 1; double t; \\
  for (;;) { t = ticks(); call; t = (ticks() - t) * scale; if (t > 300000 || rounds > (1ull << 40)) break; rounds *= 2; } \\
  for (int i = 0; i < 60; i++) { t = ticks(); call; t = (ticks() - t) * scale / (double)rounds; if (t < var) var = t; } } while (0)
"

/-! ## Whole products on the matrix unit

    A product is nothing but multiplications and additions, one of each per step, and the unit
    does `w * w` of those steps with one instruction. How many of these it does when nothing
    keeps it waiting is the ceiling. Time counts here and not the cores' cycles, as the unit has
    a clock of its own. -/

def unitSupport : String := "
static double clock_ns(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1e9 + t.tv_nsec; }
static uint64_t unit_lanes(void) { uint64_t n; __asm__ volatile(\".arch_extension sme2\\nrdsvl %0, #4\" : \"=r\"(n)); return n / 16; }
static void unit(uint64_t rounds) {
  __asm__ volatile(\".arch_extension sme2\\nsmstart\\nptrue p0.s\\n1:\\n.rept 16\\nfmopa za0.s, p0/m, p0/m, z0.s, z1.s\\nfmopa za1.s, p0/m, p0/m, z2.s, z3.s\\n\"
    \"fmopa za2.s, p0/m, p0/m, z4.s, z5.s\\nfmopa za3.s, p0/m, p0/m, z6.s, z7.s\\n.endr\\nsubs %0, %0, #1\\nb.ne 1b\\nsmstop\"
    : \"+r\"(rounds) :: \"cc\", \"memory\", \"v0\", \"v1\", \"v2\", \"v3\", \"v4\", \"v5\", \"v6\", \"v7\", \"v8\", \"v9\", \"v10\", \"v11\", \"v12\", \"v13\", \"v14\", \"v15\",
      \"v16\", \"v17\", \"v18\", \"v19\", \"v20\", \"v21\", \"v22\", \"v23\", \"v24\", \"v25\", \"v26\", \"v27\", \"v28\", \"v29\", \"v30\", \"v31\"); }
/* least nanoseconds per call, after a while of the same: new threads need that to spread out */
#define BESTNS(var, call, rounds) double var = 1e99; do { \\
  uint64_t rounds = 1; double t; \\
  for (;;) { t = clock_ns(); call; t = clock_ns() - t; if (t > 1000000) break; rounds *= 2; } \\
  for (t = clock_ns(); clock_ns() - t < 30000000;) { call; } \\
  for (int i = 0; i < 40; i++) { t = clock_ns(); call; t = (clock_ns() - t) / (double)rounds; if (t < var) var = t; } } while (0)
"

end Wyve
