"""Holds the passes that are written in Wyve (selfhost/passes) against those in Rattle, each by itself: `dump stage` writes down each program
as it was before and after a pass, the one in Wyve reads the first of them, and what it makes of that has to be the second.

    wyvec exe selfhost/stage.wyv -o stage        and rattle/dump, built as rattle/wyvec is
    python3 selfhost/stages.py stage dump [SEED [HOW MANY CHANGED TEXTS [PASS…]]]
"""
import random, re, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
STAGE, DUMP = (str(Path(p).resolve()) for p in sys.argv[1:3])
R = random.Random(int(sys.argv[3]) if len(sys.argv) > 3 else 1)
MANY = int(sys.argv[4]) if len(sys.argv) > 4 else 3000
# the passes there are, from the tool itself, and each a second time where the compiler has it twice
PASSES = sys.argv[5:] or re.findall(r'isEqualToString:@"(\w+)"\]\) \{ \[', (ROOT / "selfhost/stage.wyv").read_text())
ORDER = (ROOT / "rattle/dump/stages.rt").read_text()
AGAIN = ("2", "_in_blocks")
PASSES = [p + how for how in ("", *AGAIN) for p in PASSES if f'"{p}{how}"' in ORDER]
WORDS = re.compile(r'@"(?:[^"\\\\]|\\\\.)*"|//[^\n]*|\w+|\s+|.', re.S)
EACH = 250

def written():
    """The programs in tests, examples and bench, and small ones that test.py makes: those have what is rare, and the mistakes."""
    files = sorted(p for d in ("tests", "examples", "bench") for p in (ROOT / d).rglob("*.wyv") if not {"invalid", "planned"} & set(p.parts))
    small = [t for f in [*sorted((ROOT / "selfhost").glob("aimed*.txt")), ROOT / "selfhost/small.txt"] for t in f.read_text().rstrip("\n").split("\n//////// \n")]
    return files, small

def altered(texts):
    """One of them with a word less, twice, or another one in its place."""
    all = WORDS.findall(R.choice(texts)); words = [i for i, w in enumerate(all) if not w.isspace()]; i, j = R.choice(words), R.choice(words)
    k = R.randrange(4)
    if k == 0: del all[i]
    elif k == 1: all.insert(i, all[j])
    elif k == 2: all[i] = all[j]
    else: all[i], all[j] = all[j], all[i]
    return "".join(all)

def held(n, files, d):
    """What is different in these files, and for each pass how many went through it, were changed by it, and have a mistake"""
    folder = Path(d) / f"out{n}"; folder.mkdir(); seen = {}
    subprocess.run([DUMP, "stage", ",".join(PASSES), str(folder), *map(str, files)], stdout=subprocess.DEVNULL, check=True, timeout=600)
    for p in PASSES:
        mine = subprocess.run([STAGE, str(ROOT / "rattle/wyve/src/sources"), p, str(folder), str(len(files))], capture_output=True, timeout=600)
        # a program has lines with `== interfaces` in it, so its own line has a mark
        parts = dict(x.split(b"\n", 1) for x in (b"\n" + mine.stdout).split(b"\n@@ ")[1:] if b"\n" in x)
        went = changed = wrong = 0
        for i, f in enumerate(files):
            before, after = folder / f"{i}.{p}.before", folder / f"{i}.{p}.after"
            if not before.exists(): continue
            a, b = before.read_bytes(), after.read_bytes(); got = parts.get(f"{i}.{p}.before".encode())
            went += 1; changed += not a.startswith(b); wrong += b.startswith(b"wrong ")
            if got is None or got.rstrip(b"\n") != b.rstrip(b"\n"):
                x, y = ((got or b"").split(b"\n"), b.split(b"\n")); at = next((k for k in range(min(len(x), len(y))) if x[k] != y[k]), min(len(x), len(y)))
                why = f"  Wyve:   {b' / '.join(x[at:at + 4]).decode()[:500]}\n  Rattle: {b' / '.join(y[at:at + 4]).decode()[:500]}" if got is not None else f"  it stopped: {mine.stderr.decode()[-300:]}"
                return f"{p}, line {at + 1} of what comes out of {f}\n{why}\n{Path(f).read_text()[:6000]}", seen
        seen[p] = (went, changed, wrong)
        for i in range(len(files)):
            for w in ("before", "after"): (folder / f"{i}.{p}.{w}").unlink(missing_ok=True)
    return None, seen

def in_order(files):
    """Does `dump stage` go through the passes as the compiler does? What is wrong if not"""
    out = subprocess.run([DUMP, "stage", "-", "-", *map(str, files)], capture_output=True, text=True, check=True, timeout=600).stdout
    other = [l for l in out.splitlines() if l.endswith(" OTHER")]
    if other or not out: return f"the passes in rattle/dump/stages.rt are not those of flatten.rt, or in another order: {other[:3]}"

def whole(files):
    """All passes in a row, from the files on: a pass by itself reads its program from a text, so what two programs share by mistake shows only here."""
    said = []
    for how in ([STAGE, str(ROOT / "rattle/wyve/src/sources"), "+"], [DUMP, "stage", "+", "-"]):
        out = subprocess.run([*how, *map(str, files)], capture_output=True, timeout=600).stdout
        said.append(dict(x.split(b"\n", 1) for x in (b"\n" + out).split(b"\n@@ ")[1:] if b"\n" in x))
    for f in files:
        got, b = (x.get(str(f).encode(), b"nothing").rstrip(b"\n") for x in said)
        if got in (b, b"later"): continue
        x, y = got.split(b"\n"), b.split(b"\n"); at = next((k for k in range(min(len(x), len(y))) if x[k] != y[k]), min(len(x), len(y)))
        return f"all passes in a row, line {at + 1} of what comes out of {f}\n  Wyve:   {b' / '.join(x[at:at + 4]).decode()[:500]}\n  Rattle: {b' / '.join(y[at:at + 4]).decode()[:500]}\n{Path(f).read_text()[:6000]}"

with tempfile.TemporaryDirectory() as d:
    files, small = written(); all = list(files)
    for i, t in enumerate([*small, *(altered(small) for _ in range(MANY))]):
        f = Path(d) / f"small{i}.wyv"; f.write_text(t, newline=""); all.append(f)
    # large and small ones mixed, so that no part has all the large ones
    R.shuffle(all); total = {p: [0, 0, 0] for p in PASSES}
    with ThreadPoolExecutor(4) as pool:
        bad = pool.submit(in_order, [f for f in all if f.stat().st_size < 8000][::16])
        # every program of the repository, and some of the others
        some = [*files, *[f for f in all if str(f).startswith(d)][::8]]; chains = [pool.submit(whole, some[k::4]) for k in range(4)]
        for other, seen in pool.map(lambda n: held(n, all[n:n + EACH], d), range(0, len(all), EACH)):
            if other: sys.exit(other)
            for p, x in seen.items(): total[p] = [a + b for a, b in zip(total[p], x)]
    for r in (bad, *chains):
        if r.result(): sys.exit(r.result())
    print(f"all passes in a row: {len(some)} programs, the same")
    for p, (went, changed, wrong) in total.items(): print(f"{p}: {went} programs, the same; {changed} are changed by it, {wrong} have a mistake")
    # what is left to do the second time, and in blocks, is little, and for some passes nothing. So one of these times is enough
    base = lambda p: next((p[:-len(how)] for how in AGAIN if p.endswith(how)), p)
    seen = {base(p) for p, x in total.items() if x[1]}; never = sorted({base(p) for p in total} - seen)
    if never: sys.exit(f"nothing here is changed by {', '.join(never)}, which says nothing about it")
