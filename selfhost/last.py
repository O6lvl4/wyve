"""Holds the last check of functions, `Proved.wyv`, against `verify.rt`. `dump proved` writes down each program as it is when it is checked, and 60 of its
functions with one thing changed: a name for another one, a type, or something left out. For each both have to say the same three times: is every array used as what
it holds, do the fields of structs go to a call together, and is every access and every call allowed.

    wyvec exe selfhost/last.wyv -o last        and rattle/dump, built as rattle/wyvec is
    python3 selfhost/last.py last dump
"""
import subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LAST, DUMP = (str(Path(p).resolve()) for p in sys.argv[1:3])
EACH = 50

def held(n, files, d):
    """What is different, and how many programs, functions, and answers that are a no there are"""
    folder = Path(d) / f"out{n}"; folder.mkdir(); total = [0] * 5
    subprocess.run([DUMP, "proved", str(folder), *map(str, files)], check=True, timeout=600)
    for i, f in enumerate(files):
        before, after = folder / f"{i}.proved.before", folder / f"{i}.proved.after"
        if not before.exists(): continue
        got = subprocess.run([LAST, str(before)], capture_output=True, timeout=600); mine, there = got.stdout.decode().splitlines(), after.read_text().splitlines()
        if mine != there:
            at = next((k for k in range(min(len(mine), len(there))) if mine[k] != there[k]), min(len(mine), len(there)))
            return f"answer {at + 1} for {f}\n  Wyve:   {mine[at:at + 1]}\n  Rattle: {there[at:at + 1]}\n{got.stderr.decode()[-300:]}", total
        said = [l.split()[-3:] for l in there]
        total = [a + b for a, b in zip(total, [1, len(there), *(sum(s[k] == "0" for s in said) for k in range(3))])]
        before.unlink(); after.unlink()
    return None, total

with tempfile.TemporaryDirectory() as d:
    files = sorted(p for x in ("tests", "examples", "bench") for p in (ROOT / x).rglob("*.wyv") if not {"invalid", "planned"} & set(p.parts))
    small = [t for f in [*sorted((ROOT / "selfhost").glob("aimed*.txt")), ROOT / "selfhost/small.txt"] for t in f.read_text().rstrip("\n").split("\n//////// \n")]
    for i, t in enumerate(small):
        f = Path(d) / f"small{i}.wyv"; f.write_text(t, newline=""); files.append(f)
    total, parts = [0] * 5, len(files) // EACH + 1
    with ThreadPoolExecutor(4) as pool:
        for other, seen in pool.map(lambda n: held(n, files[n::parts], d), range(parts)):
            if other: sys.exit(other)
            total = [a + b for a, b in zip(total, seen)]
    print(f"{total[0]} programs with {total[1]} functions, the same. A no: {total[2]} for what arrays hold, {total[3]} for fields together, {total[4]} for accesses and calls")
