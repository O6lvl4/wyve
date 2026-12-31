"""Holds the text of whole programs for LLVM, `Assembled.wyv` and `Cutting.wyv`, against `emit.rt`. `dump module` writes down each program as it is before the
optimizer, for what machine it is, and into how many pieces it is to be cut, all three by the number of the file, and the text of each piece.

    wyvec exe selfhost/whole.wyv -o whole        and rattle/dump, built as rattle/wyvec is
    python3 selfhost/whole.py whole dump [wyvec by-rattle]

With the compiler written in Wyve, `wyvec.wyv`, and the one written in Rattle, it also starts at the files: every sixth program has to become the same
pieces, and some are made into programs by both, which have to print the same.
"""
import platform, re, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WHOLE, DUMP, *BOTH = (str(Path(p).resolve()) for p in sys.argv[1:])
RUN = [ROOT / "examples" / f"{n}.wyv" for n in ("account", "life", "route")] + [ROOT / "tests" / f"{n}.wyv" for n in (
    "lists", "blocks", "cores", "rows", "movable", "held", "program_bank", "program_events", "program_shelves")]
SOURCES = ROOT / "rattle/wyve/src/sources"
EACH = 24

def pieces(text): return re.split(rb"(?:\A|(?<=\n))== piece \d+\n", text)[1:]

def held(n, files, d):
    """What is different, and how many programs, pieces, and pieces that are left for later there are"""
    folder = Path(d) / f"out{n}"; folder.mkdir(); total = [0] * 4
    subprocess.run([DUMP, "module", str(folder), *map(str, files)], check=True, timeout=600)
    for i, f in enumerate(files):
        before, after = folder / f"{i}.module.before", folder / f"{i}.module.after"
        if not before.exists(): continue
        got = subprocess.run([WHOLE, str(SOURCES), str(before)], capture_output=True, timeout=600); mine, there = pieces(got.stdout), pieces(after.read_bytes())
        if BOTH and (i + n) % 6 == 0:
            own = subprocess.run([BOTH[0], str(SOURCES), f"--pieces={i}", str(f)], capture_output=True, timeout=600)
            # what is written down before the last check may still be refused by it, but then by both
            refused = own.stdout.startswith(b"wrong ") and subprocess.run([BOTH[1], "check", str(f)], capture_output=True, timeout=600).returncode != 0
            if not refused and not own.stdout.startswith(b"not written in Wyve yet") and own.stdout != got.stdout:
                return f"{f}, as number {i}: from the file on, other pieces than from the checked program\n{own.stdout[:300].decode(errors='replace')}{own.stderr[-300:].decode(errors='replace')}", total
            total[3] += 1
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

def same(f, d):
    """What is different when the program is made by each of the two compilers and runs"""
    aim = ("mac" if sys.platform == "darwin" else "linux") + ("-arm" if platform.machine() in ("arm64", "aarch64") else "-x86"); a, b = Path(d) / f"{f.stem}.a", Path(d) / f"{f.stem}.b"
    text = subprocess.run([BOTH[0], str(SOURCES), f"--ir={aim}", str(f)], capture_output=True, timeout=600)
    if text.returncode: return f"{f}: {text.stdout[-300:].decode()}{text.stderr[-300:].decode()}"
    a.with_suffix(".ll").write_bytes(text.stdout)
    for make in (["clang", "-O1", "-Wno-override-module", str(a.with_suffix(".ll")), "-o", str(a), "-lm", "-lpthread"], [BOTH[1], "exe", str(f), "-o", str(b)]):
        made = subprocess.run(make, capture_output=True, text=True, timeout=600)
        if made.returncode: return f"{f}: {made.stderr[:600]}"
    one, two = (subprocess.run([str(x)], capture_output=True, stdin=subprocess.DEVNULL, timeout=60) for x in (a, b))
    return None if (one.stdout, one.returncode) == (two.stdout, two.returncode) else f"{f} prints {one.stdout[:300]}, and made by Rattle {two.stdout[:300]}"

with tempfile.TemporaryDirectory() as d:
    files = sorted(p for d_ in ("tests", "examples", "bench") for p in (ROOT / d_).rglob("*.wyv") if not {"invalid", "planned"} & set(p.parts))
    small = [t for f in [*sorted((ROOT / "selfhost").glob("aimed*.txt")), ROOT / "selfhost/small.txt"] for t in f.read_text().rstrip("\n").split("\n//////// \n")]
    for i, t in enumerate(small): f = Path(d) / f"small{i}.wyv"; f.write_text(t, newline=""); files.append(f)
    lots = len(files) // EACH + 1; total = [0] * 4
    with ThreadPoolExecutor(4) as pool:
        for other, seen in pool.map(lambda n: held(n, files[n::lots], d), range(lots)):
            if other: sys.exit(other)
            total = [a + b for a, b in zip(total, seen)]
    print(f"{total[0]} programs in {total[1]} pieces, the same; {total[2]} pieces are left for later")
    if BOTH:
        with ThreadPoolExecutor(4) as pool: wrong = [x for x in pool.map(lambda f: same(f, d), RUN) if x]
        if wrong: sys.exit("\n".join(wrong))
        print(f"{total[3]} programs from the file on, the same; {len(RUN)} of them made and run, which print the same")
