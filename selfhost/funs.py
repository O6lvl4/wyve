"""Holds the functions of the type check that are written in Wyve against those in Rattle: `dump typed` writes down what the check gets and what
comes of it. `funs.wyv` reads both and writes them again, which has to give the same: then `Typed.wyv` has a place for all there is. What
`Ready.wyv` does before the check is worked out from the program, not read.

    wyvec exe selfhost/funs.wyv -o funs        and rattle/dump, built as rattle/wyvec is
    python3 selfhost/funs.py funs dump
"""
import subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FUNS, DUMP = (str(Path(p).resolve()) for p in sys.argv[1:3])
EACH = 100

def written():
    files = sorted(p for d in ("tests", "examples", "bench") for p in (ROOT / d).rglob("*.wyv") if not {"invalid", "planned"} & set(p.parts))
    small = [t for f in [*sorted((ROOT / "selfhost").glob("aimed*.txt")), ROOT / "selfhost/small.txt"] for t in f.read_text().rstrip("\n").split("\n//////// \n")]
    return files, small

def held(n, files, d):
    """What is different in these files, and how many programs, functions, and functions with a mistake there are"""
    folder = Path(d) / f"out{n}"; folder.mkdir(); programs = functions = wrong = 0
    subprocess.run([DUMP, "typed", str(folder), *map(str, files)], check=True, timeout=600)
    for i, f in enumerate(files):
        before, after = folder / f"{i}.typed.before", folder / f"{i}.typed.after"
        if not before.exists(): continue
        mine = subprocess.run([FUNS, str(before), str(after)], capture_output=True, timeout=600)
        got, there = mine.stdout.rstrip(b"\n").split(b"\n"), (before.read_bytes().rstrip(b"\n") + b"\n" + after.read_bytes()).rstrip(b"\n").split(b"\n")
        if got != there:
            at = next((k for k in range(min(len(got), len(there))) if got[k] != there[k]), min(len(got), len(there)))
            shown = lambda x: b" / ".join(x[max(0, at - 5):at + 4]).decode()[:500]
            return f"line {at + 1} of what comes out of {f}\n  Wyve:   {shown(got)}\n  Rattle: {shown(there)}\n{mine.stderr.decode()[-300:]}", (0, 0, 0)
        text = b"\n" + after.read_bytes().partition(b"== whole\n")[0]; programs += 1; functions += text.count(b"\n== "); wrong += text.count(b"\nwrong ")
        before.unlink(); after.unlink()
    return None, (programs, functions, wrong)

with tempfile.TemporaryDirectory() as d:
    files, small = written(); total = [0, 0, 0]
    for i, t in enumerate(small):
        f = Path(d) / f"small{i}.wyv"; f.write_text(t, newline=""); files.append(f)
    with ThreadPoolExecutor(4) as pool:
        for other, seen in pool.map(lambda n: held(n, files[n::len(files) // EACH + 1], d), range(len(files) // EACH + 1)):
            if other: sys.exit(other)
            total = [a + b for a, b in zip(total, seen)]
    print(f"{total[0]} programs with {total[1]} functions, the same; {total[2]} have a mistake")
