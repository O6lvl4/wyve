#!/usr/bin/env python3
"""Hold constants, `Package.wyv`, `Package.lock` and hashes in Rattle against those in Lean.

    compare_settle.py texts FOLDER [how many] [seed]
    compare_settle.py check FOLDER      after `settle FOLDER/list`"""
import collections, random, subprocess, sys
from pathlib import Path

ROOT, folder = Path(__file__).resolve().parents[1], Path(sys.argv[2]).resolve()
TYPES = ["int", "int", "WYVInteger", "WYVUInteger", "WYVByte", "BOOL", "float", "double", "WYVString"]
WHOLE = ["0", "1", "2", "3", "7", "31", "32", "63", "255", "256", "16777216", "16777217", "2147483647", "2147483648", "9007199254740993", "9223372036854775807", "9223372036854775808", "18446744073709551615"]

def value(r, t, names, depth):
    if r.random() < .04: t = r.choice(TYPES)
    e = lambda u=t: value(r, u, names, depth - 1)
    if t == "WYVString": return r.choice(['@"a"', '@"é"', r.choice(names or ["Z"]), "1" if r.random() < .1 else '@""'])
    if names and r.random() < .25: return r.choice(names)
    real = t in ("float", "double")
    if depth <= 0:
        if t == "BOOL": return r.choice(["YES", "NO"])
        return r.choice([r.choice(WHOLE[:8]), r.choice(WHOLE), "-" + r.choice(WHOLE), *(["1.5", "0.1f", "3e38f", "1e308", "0.0", "0.0f"] if real else [])])
    if t == "BOOL":
        u = r.choice(TYPES[:-1])
        return r.choice([f"({e(u)} {r.choice(['<', '<=', '>', '>=', '==', '!='])} {e(u)})", f"({e()} {r.choice(['&&', '||'])} {e()})", f"!{e()}", f"({e()} ? {e()} : {e()})"])
    cast = f"({t}){e(r.choice(TYPES[:-1]))}"
    ops = ["+", "-", "*", "/"] + ([] if real else ["%", "&", "|", "^", "<<", ">>"])
    return r.choice([f"({e()} {r.choice(ops)} {e()})", f"({e()} {r.choice(ops)} {value(r, t, [], 0)})", f"-{e()}", f"({e('BOOL')} ? {e()} : {e()})", cast, f"(~{e()})" if not real else cast])

def constants(r):
    names, out = [], []
    for k in range(r.randint(1, 5)):
        t = r.choice(TYPES); seen = names + (["Z", "A", "E"] if r.random() < .05 else [])
        out.append(f"const {t} {'ABCDE'[k]} = {value(r, t, seen, r.randint(0, 3))};"); names.append("ABCDE"[k])
    return "\n".join(out)

def odd(r, t):
    if r.random() < .5 or not t: return t
    k = r.randrange(len(t)); return t[:k] + r.choice(["", " ", "\n", ".", "/", "0", "@", '"', "x", t[k:k + 9] * 2]) + t[k + 1:]

def manifest(r):
    v = lambda: r.choice(["1.4.0", "0.1.10", "1.10.0", "01.2.3", "1.2", "10.20.30"])
    a = lambda: r.choice(["github.com/someone/physics", "a.b/c", "nodot/x", "a.b/.c", "a.b/-c", "a.b/c.", "a.b//c", "a.b/é"])
    need = lambda: f"@requires {r.choice(['Physics', 'Sound', 'Maths'])} " + r.choice([f'at:@"../{r.choice("ab")}"', f'{v()} from:@"{a()}"', f'{v()} from:@"{a()}"'])
    return f"@package Game{r.choice(['', '', f' from:@{chr(34)}{a()}{chr(34)}'])}\n" + "\n".join(need() for _ in range(r.randint(0, 3))) + "\n@end\n"

def lock(r):
    one = lambda: f"{r.choice(['github.com/a/b', 'x.y/z', 'x/z'][: 2 if r.random() < .9 else 3])} {r.choice(['1.0.0', '2.10.3', '0.0.1'])} sha256:{''.join(r.choice('0123456789abcdef') for _ in range(64))}"
    return "// Made\n" + "\n".join(one() for _ in range(r.randint(0, 4))) + "\n"

if sys.argv[1] == "texts":
    n, r = int(sys.argv[3]) if len(sys.argv) > 3 else 20000, random.Random(int(sys.argv[4]) if len(sys.argv) > 4 else 1)
    folder.mkdir(parents=True, exist_ok=True)
    for i in range(n): (folder / f"{i}.txt").write_text(constants(r) if i % 4 < 2 else odd(r, (manifest if i % 4 == 2 else lock)(r)))
    (folder / "list").write_text("".join(f"{folder}/{i}.txt\n" for i in range(n)))
    subprocess.run(["lake", "env", "lean", "--run", ROOT / "rattle/Settle.lean", folder / "list"], check=True, cwd=ROOT / "lean")
else:
    bad, kinds = 0, collections.Counter()
    files = (folder / "list").read_text().split()
    for i, file in enumerate(files):
        lean, rattle = (Path(file + end).read_text() for end in (".lean", ".rattle"))
        l = lean.split("\n")
        kinds[("constants", "constants", "manifest", "lock")[i % 4] + (" refused" if l[(0, 0, 1, 2)[i % 4]].startswith("error") else " fine")] += 1
        if lean != rattle:
            bad += 1
            if bad <= 8: print(repr(Path(file).read_text()), *[f"  Lean:   {a}\n  Rattle: {b}" for a, b in zip(l, rattle.split("\n")) if a != b][:1], sep="\n")
    print(f"{len(files)} texts, {bad} differ;", dict(kinds)); sys.exit(bad > 0)
