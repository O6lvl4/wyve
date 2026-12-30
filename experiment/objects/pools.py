"""Two builds of wyvec, in turns on one machine: pools.py BEFORE AFTER"""
import subprocess, sys
from pathlib import Path
H = Path(__file__).parent
def sh(*a):
    p = subprocess.run([str(x) for x in a], capture_output=True, text=True, cwd=H)
    if p.returncode: print(p.stdout, p.stderr); sys.exit(1)
    return p.stdout.strip()
for how, w in zip(("before", "after"), sys.argv[1:]):
    for f in ("small", "num"): sh(w, "exe", f + ".wyv", "-o", H / f"{how}_{f}")
sh("clang", "-O3", "-march=native", "-o", "c_push", "push.c")
for _ in range(5):
    for f in ("before_small", "after_small", "before_num", "after_num", "c_push"): print(f"{f:14}", sh(H / f).replace("\n", " | "), flush=True)
