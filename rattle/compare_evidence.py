#!/usr/bin/env python3
"""`wyvec evidence` of both compilers, on every program: the same IR, object and claims.

    compare_evidence.py LEAN RATTLE TREE

Two things differ on purpose. What is proven of the compiler in Lean is open in Rattle, as nothing is proven there; and
the parts that are trusted have other names."""
import json, os, subprocess, sys, tempfile, time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

def record(wyvec, tree, f):
    with tempfile.TemporaryDirectory() as d:
        try: p = subprocess.run([wyvec, "evidence", f, "-o", d], cwd=tree, env={**os.environ, "WYVE_CACHE": "", "WYVE_OWN": "1"}, capture_output=True, text=True, timeout=300)
        except subprocess.TimeoutExpired: return "too long", None
        e = Path(d) / "evidence.json"
        said = (p.stdout + p.stderr).replace(d, "OUT")
        return (p.returncode, "\n".join(l for l in said.split("\n") if "proven," not in l)), json.loads(e.read_text()) if e.exists() else None

def claims(j): return [(k.get("symbol"), k.get("kind"), k.get("file"), k.get("line"), k.get("airborne"), c) for k in [{"claims": j["module"]}] + j["kernels"] for c in k["claims"]]

def differ(a, b):
    if a[0] != b[0]: return f"{str(a[0])[:400]} | {str(b[0])[:400]}"
    if (a[1] is None) != (b[1] is None): return "only one wrote its evidence"
    if a[1] is None: return None
    a, b = a[1], b[1]
    for k in ["source", "ir", "object", "imports", "clang"]:
        if a[k] != b[k]: return f"{k}: {a[k]} | {b[k]}"
    x, y = claims(a), claims(b)
    if len(x) != len(y): return f"{len(x)} claims | {len(y)}"
    for p, q in zip(x, y):
        c, d = p[5], q[5]
        same = c["status"] == d["status"] or (c["status"], d["status"]) == ("proven", "open")
        by = c["by"] == d["by"] or c["status"] == "proven" or c["by"].startswith("trusted")
        if p[:5] != q[:5] or c["claim"] != d["claim"] or not same or not by: return f"{p} | {q}"
    for n in ["checked", "tested", "validated", "assumed", "failed"]:
        if a["totals"][n] != b["totals"][n]: return f"totals: {a['totals']} | {b['totals']}"
    if b["totals"]["proven"] or a["totals"]["proven"] + a["totals"]["open"] != b["totals"]["open"]: return "totals do not add up"
    return None

lean, rattle, tree = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2]), Path(sys.argv[3]).resolve()
files = sorted(str(f.relative_to(tree)) for d in ["examples", "lean/tests", "bench"] for f in (tree / d).rglob("*.wyv") if f.name != "Package.wyv")
def timed(j):
    start = time.time(); r = record(j[0], tree, j[1]); return time.time() - start, r
# a few take minutes, as their `main` runs in the model: those first, and with both compilers at once
slow = ["lean/tests/sorting.wyv", "lean/tests/named.wyv", "bench/blood/alloc.wyv", "lean/tests/forms.wyv", "bench/sort/sort.wyv"]
jobs = sorted([(w, f) for f in files for w in (lean, rattle)], key=lambda j: slow.index(j[1]) if j[1] in slow else len(slow))
bad = fine = 0
done, first = {}, [j for j in jobs if j[1] in slow]
# those use several threads each
for some, many in (first, 2), (jobs[len(first):], 4):
    with ThreadPoolExecutor(many) as pool: done.update(zip(some, pool.map(timed, some)))
for f in files:
    a, b = done[lean, f][1], done[rattle, f][1]; fine += a[1] is not None; d = differ(a, b)
    if d: bad += 1; print(f, d, sep="\n  ")
print("longest:", *(f"{j[1]} {t:.0f} s;" for j, (t, _) in sorted(done.items(), key=lambda d: -d[1][0])[:8]))
print(f"{len(files)} files, {fine} with evidence, {bad} differ"); sys.exit(bad > 0)
