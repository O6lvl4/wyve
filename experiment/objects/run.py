import subprocess, sys, time
from pathlib import Path
H = Path(__file__).parent; W = H.parent.parent / "build/wyvec"
def sh(*a):
    p = subprocess.run([str(x) for x in a], capture_output=True, text=True, cwd=H)
    if p.returncode: print(p.stdout, p.stderr); sys.exit(1)
    return p.stdout.strip()
for f in ["w1", "w2", "w4", "walk", "build", "num", "dict"]: sh(W, "exe", f + ".wyv", "-o", H / ("wy_" + f))
trap = ["-fsanitize=signed-integer-overflow", "-fsanitize-trap=signed-integer-overflow"]
for f in ["c1swt", "c2swt", "c4swt"]: sh("clang", "-O3", "-march=native", *trap, "-o", f, f + ".c")
for f in ["c2ptr", "c4ptr", "walk", "build", "push"]: sh("clang", "-O3", "-march=native", "-o", "c_" + f, f + ".c")
sh("clang++", "-O3", "-march=native", "-o", "c_dict", "dict.cc")
runs = [("message, 1 type", "wy_w1", 2e8), ("  C switch, checks", "c1swt", 2e8), ("message, 2 types", "wy_w2", 2e8), ("  C switch, checks", "c2swt", 2e8), ("  C pointer", "c_c2ptr", 2e8),
    ("message, 4 types", "wy_w4", 2e8), ("  C switch, checks", "c4swt", 2e8), ("  C pointer", "c_c4ptr", 2e8), ("walk an array of objects", "wy_walk", 4e8), ("  C", "c_walk", 4e8), ("make, add, let go", "wy_build", 2e7), ("  C malloc", "c_build", 2e7)]
best = {}
for _ in range(5):
    for name, p, n in runs:
        t = time.perf_counter(); out = sh(H / p); d = time.perf_counter() - t; best[p] = min(best.get(p, (9e9, "")), (d / n * 1e9, out))
for name, p, n in runs: print(f"{name:28} {best[p][0]:7.2f} ns  {best[p][1]}")
for p in ["wy_num", "c_push", "wy_dict", "c_dict"] * 3: print(p, sh(H / p))
