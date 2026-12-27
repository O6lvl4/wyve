#!/usr/bin/env python3
"""Weaken the checker or the lowering, one change at a time, and require that
the proofs stop building. A change that survives is a hole in the theorems.
Works on temporary copies; run after `lake build`."""
import concurrent.futures, shutil, subprocess, sys, tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
V, L, C = "Wyve/Verify.lean", "Wyve/Lower.lean", "Wyve/Cfg.lean"
MUTANTS = [  # (what, file, from, to)
  ("legal: ignore writes", V, "(b.arr != a.arr || b.idx == a.idx) &&", "true &&"),
  ("legal: ignore reads", V, "l.1 != a.arr || l.2 == a.idx", "true"),
  ("legal: allow invariant write", V, "a.idx.iv && body.all", "body.all"),
  ("effect: ignore reads", V, "a.rhs.loads.all fun l => e.reads.contains l.1", "true"),
  ("effect: ignore writes", V, "e.writes.contains a.arr &&", "true &&"),
  ("gate: skip loops", V, "k.body.all (Stmt.vecOk k)", "true"),
  ("alias: never ask for noalias", V, "u.1 == a.arr || k.isNoalias a.arr || k.isNoalias u.1", "true"),
  ("memory: block numbers reused", "Wyve/Core.lean", "next := m.next + 1", "next := m.next"),
  ("memory: free does nothing", "Wyve/Core.lean", "if c = b then none else m.size c", "m.size c"),
  ("memory: one past the end", "Wyve/Core.lean", "l.2 < n", "l.2 ≤ n"),
  ("bounds: off by one", V, "t.2.off ≤ s", "t.2.off ≤ s + 1"),
  ("bounds: ignore start", V, "0 ≤ lo + t.2.off &&", "true &&"),
  ("bounds: wrong length", V, "n' == n &&", "true &&"),
  ("airborne: lengths optional", V, "Stmt.boundsOk k.bounds k.airborne", "Stmt.boundsOk k.bounds false"),
  ("airborne: limits optional", V, "k.effect.isSome && k.body.all (Stmt.limited k)", "k.effect.isSome"),
  ("gate: allow huge constants", V, "k.body.all Stmt.smallOk &&", "true &&"),
  ("lower: swap operands", L, "[.bin n2 op ra rb]", "[.bin n2 op rb ra]"),
  ("lower: reuse register", L, "lowerExpr b n1", "lowerExpr b n"),
  ("cfg: start one late", C, ".lit (BitVec.ofNat 64 lo)", ".lit (BitVec.ofNat 64 (lo + 1))"),
  ("cfg: step by two", C, "true (.reg (.iv l)) 1]", "true (.reg (.iv l)) 2]"),
  ("cfg: branches swapped", C, ".cbr l (.body l) (.done l)", ".cbr l (.done l) (.body l)"),
  ("cfg: phi keeps old value", C, "(.body l, .reg (.next l))", "(.body l, .reg (.iv l))"),
  ("cfg: test forgets offset", C, ".ult l (.reg (.test l)) (.size n)", ".ult l (.reg (.iv l)) (.size n)"),
  ("cfg: loop number reused", C, "(tag + c.length) (l + 1)", "(tag + c.length) l"),
  ("proof: sorry", "Wyve/Proofs/Lower.lean", "  | nil => rfl", "  | nil => sorry"),
]

def builds(change):
    with tempfile.TemporaryDirectory() as d:
        copy = Path(d) / "lean"
        shutil.copytree(HERE, copy)
        if change:
            what, file, a, b = change
            text = (copy / file).read_text()
            if text.count(a) != 1: raise SystemExit(f"{what}: pattern found {text.count(a)} times")
            (copy / file).write_text(text.replace(a, b))
        return subprocess.run(["lake", "build", "Wyve.Proofs.Audit"], cwd=copy, capture_output=True).returncode == 0

if not builds(None): sys.exit("the unmodified proofs do not build")
with concurrent.futures.ThreadPoolExecutor(3) as pool:
    alive = [m[0] for m, ok in zip(MUTANTS, pool.map(builds, MUTANTS)) if ok]
for m in alive: print(f"SURVIVED {m}")
print(f"{len(MUTANTS) - len(alive)}/{len(MUTANTS)} mutants rejected")
sys.exit(bool(alive))
