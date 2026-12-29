#!/usr/bin/env python3
"""Give both compilers the same commands and hold what they say, write and return against each other.

    compare_commands.py run WYVEC TREE OUT [more]     once with each, TREE being a folder with examples/ and lean/tests/
    compare_commands.py check LEAN RATTLE      the two OUTs"""
import json, os, shutil, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

def one(wyvec, tree, f, command):
    # a name of its own for what is written, the same for both compilers
    out = Path(os.environ["TMPDIR"]) / ("cmp-" + f.replace("/", "_").replace(".", "_") + "-" + command[0] + (".xcodeproj" if command[0] == "xcode" else ""))
    args = [a.replace("OUT", str(out)) for a in command]
    env = {**os.environ, "WYVE_CACHE": "", **({"WYVE_PIECE": "200"} if command[-1] == "pieces" else {})}
    args = [a for a in args if a != "pieces"]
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
    # this one takes 11 GB
    small = "SMALL" in os.environ
    with ThreadPoolExecutor(3) as pool: done = dict(pool.map(lambda j: one(wyvec, tree, *j), [(f, c) for f in files for c in commands if not (small and c[0] == "oracle" and Path(f).name == "sorting.wyv")]))
    Path(sys.argv[4]).write_text(json.dumps(done, indent=1)); print(len(files), "files,", len(done), "commands")
else:
    a, b = (json.loads(Path(p).read_text()) for p in sys.argv[2:4]); bad = 0
    assert a.keys() == b.keys()
    for k in a:
        if a[k] != b[k]:
            bad += 1
            if bad <= 12: print(k, *(f"  {n}: {str(x)[:500]}" for n, x in [("Lean  ", a[k]), ("Rattle", b[k])]), sep="\n")
    print(f"{len(a)} commands, {sum(v[0] == 0 for v in a.values())} fine, {bad} differ"); sys.exit(bad > 0)
