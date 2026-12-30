"""Holds the text of whole programs for LLVM, `Assembled.wyv` and `Cutting.wyv`, against `emit.rt`. `dump module` writes down each program as it is before the
optimizer, for what machine it is, and into how many pieces it is to be cut, all three by the number of the file, and the text of each piece.

    wyvec exe selfhost/whole.wyv -o whole        and rattle/dump, built as rattle/wyvec is
    python3 selfhost/whole.py whole dump
"""
import re, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WHOLE, DUMP = (str(Path(p).resolve()) for p in sys.argv[1:3])
SOURCES = ROOT / "rattle/wyve/src/sources"
EACH = 24

def pieces(text): return re.split(rb"(?:\A|(?<=\n))== piece \d+\n", text)[1:]

def held(n, files, d):
    """What is different, and how many programs, pieces, and pieces that are left for later there are"""
    folder = Path(d) / f"out{n}"; folder.mkdir(); total = [0] * 3
    subprocess.run([DUMP, "module", str(folder), *map(str, files)], check=True, timeout=600)
    for i, f in enumerate(files):
        before, after = folder / f"{i}.module.before", folder / f"{i}.module.after"
        if not before.exists(): continue
        got = subprocess.run([WHOLE, str(SOURCES), str(before)], capture_output=True, timeout=600); mine, there = pieces(got.stdout), pieces(after.read_bytes())
        if len(mine) != len(there): return f"{f} is cut into {len(mine)} pieces, and in Rattle into {len(there)}\n{got.stderr.decode()[-300:]}", total
        for k, (own, right) in enumerate(zip(mine, there)):
            total[1] += 1
            if own.startswith(b"later: "): total[2] += 1; continue
            if own == right: continue
            a, b = own.split(b"\n"), right.split(b"\n"); at = next((j for j in range(min(len(a), len(b))) if a[j] != b[j]), min(len(a), len(b)))
            shown = lambda x: b" / ".join(x[max(0, at - 3):at + 3]).decode()[:500]
            return f"line {at + 1} of piece {k} of {f}\n  Wyve:   {shown(a)}\n  Rattle: {shown(b)}", total
        total[0] += 1; before.unlink(); after.unlink()
    return None, total

with tempfile.TemporaryDirectory() as d:
    files = sorted(p for d_ in ("tests", "examples", "bench") for p in (ROOT / d_).rglob("*.wyv") if not {"invalid", "planned"} & set(p.parts))
    small = [t for f in [*sorted((ROOT / "selfhost").glob("aimed*.txt")), ROOT / "selfhost/small.txt"] for t in f.read_text().rstrip("\n").split("\n//////// \n")]
    for i, t in enumerate(small): f = Path(d) / f"small{i}.wyv"; f.write_text(t, newline=""); files.append(f)
    lots = len(files) // EACH + 1; total = [0] * 3
    with ThreadPoolExecutor(4) as pool:
        for other, seen in pool.map(lambda n: held(n, files[n::lots], d), range(lots)):
            if other: sys.exit(other)
            total = [a + b for a, b in zip(total, seen)]
    print(f"{total[0]} programs in {total[1]} pieces, the same; {total[2]} pieces are left for later")
