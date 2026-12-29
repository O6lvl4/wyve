#!/usr/bin/env python3
"""Give both compilers the same commands and hold what they say, write and return against each other.

The oracle looks at all of the prelude that a program uses, for minutes, and most of it is the same in all of them. So it
does that only for programs that together have each function of the prelude in each form that it takes, and for the others it
looks at what is their own.

    compare_commands.py run WYVEC TREE OUT [more]     once with each, TREE being a folder with examples/ and lean/tests/
    compare_commands.py check LEAN RATTLE      the two OUTs"""
import json, os, re, shutil, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

def prelude_of(wyvec, tree, f):
    """The functions of the prelude in the program, each with its text."""
    ir = subprocess.run([wyvec, "build", f], cwd=tree, env={**os.environ, "WYVE_CACHE": ""}, capture_output=True, text=True).stdout
    return {re.sub(r"[!#]\d+", "", m[0]) for m in re.finditer(r"(?ms)^define [^\n]*@WYV(?!Program_)\w+\(.*?^}\n", ir)}

def covering(wyvec, tree, files):
    with ThreadPoolExecutor(4) as pool: have = dict(zip(files, pool.map(lambda f: prelude_of(wyvec, tree, f), files)))
    left, chosen = set().union(*have.values()), []
    while left: chosen.append(max(files, key=lambda f: len(have[f] & left))); left -= have[chosen[-1]]
    return chosen

def one(wyvec, tree, f, command):
    # a name of its own for what is written, the same for both compilers
    out = Path(os.environ["TMPDIR"]) / ("cmp-" + f.replace("/", "_").replace(".", "_") + "-" + command[0] + (".xcodeproj" if command[0] == "xcode" else ""))
    args = [a.replace("OUT", str(out)) for a in command]
    env = {**os.environ, "WYVE_CACHE": "", **({"WYVE_PIECE": "200"} if command[-1] == "pieces" else {}), **({"WYVE_OWN": "1"} if command[-1] == "own" else {})}
    args = [a for a in args if a not in ("pieces", "own")]
    try:
        p = subprocess.run([wyvec, args[0], f, *args[1:]], cwd=tree, env=env, capture_output=True, stdin=subprocess.DEVNULL, timeout=400)
        said = [p.returncode, p.stdout.decode("utf8", "replace"), p.stderr.decode("utf8", "replace")]
    except subprocess.TimeoutExpired: said = ["too long"]
    if "-o" in args and args[0] == "exe" and out.exists():
        # a program can wait for input, or go on for long
        try:
            p = subprocess.run([str(out), "a", "b c"], cwd=tree, capture_output=True, input=b"one\ntwo\n", timeout=60); said += [p.returncode, p.stdout.decode("utf8", "replace"), p.stderr.decode("utf8", "replace")]
        except subprocess.TimeoutExpired: said.append("too long")
    if out.is_dir():
        # a project says where its compiler is
        said += [[str(f.relative_to(out)), f.read_text().replace(os.path.realpath(wyvec), "WYVEC")] for f in sorted(out.rglob("*")) if f.is_file()]; shutil.rmtree(out)
        beside = out.with_suffix("")
        if beside.is_dir(): said += [f.read_text() for f in sorted(beside.rglob("*")) if f.is_file()]; shutil.rmtree(beside)
    elif out.exists(): out.unlink()
    return " ".join([args[0], f]), said

if sys.argv[1] == "run":
    wyvec, tree = os.path.abspath(sys.argv[2]), Path(sys.argv[3]).resolve()
    files = sorted(str(f.relative_to(tree)) for d in ["examples", "lean/tests", "bench"] for f in (tree / d).rglob("*.wyv") if f.name != "Package.wyv")
    commands = [["check"], ["build"], ["header"], ["run"], ["exe", "-o", "OUT", "pieces"]] if len(sys.argv) < 6 else [["why"], ["xcode", "-o", "OUT"], ["oracle"]]
    jobs = [(f, c) for c in commands for f in files]
    if ["oracle"] in commands:
        # all of this one takes 11 GB
        small = [f for f in files if "SMALL" in os.environ and Path(f).name == "sorting.wyv"]
        whole = covering(wyvec, tree, [f for f in files if f not in small]); print("all of the prelude in", *whole)
        jobs = [(f, ["oracle"]) for f in whole] + [(f, ["oracle", "own"]) for f in files if f not in whole] + [j for j in jobs if j[1] != ["oracle"]]
    def timed(j):
        start = time.time(); r = one(wyvec, tree, *j); return time.time() - start, r
    with ThreadPoolExecutor(4) as pool: all_of = list(pool.map(timed, jobs))
    done = dict(r for _, r in all_of); print("longest:", *(f"{r[0]} {t:.0f} s;" for t, r in sorted(all_of, reverse=True)[:8]))
    Path(sys.argv[4]).write_text(json.dumps(done, indent=1)); print(len(files), "files,", len(done), "commands")
else:
    a, b = (json.loads(Path(p).read_text()) for p in sys.argv[2:4]); bad = 0
    assert a.keys() == b.keys()
    for k in a:
        if a[k] != b[k]:
            bad += 1
            if bad <= 12: print(k, *(f"  {n}: {str(x)[:500]}" for n, x in [("Lean  ", a[k]), ("Rattle", b[k])]), sep="\n")
    print(f"{len(a)} commands, {sum(v[0] == 0 for v in a.values())} fine, {bad} differ"); sys.exit(bad > 0)
