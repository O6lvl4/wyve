#!/usr/bin/env python3
"""Hold constants.wyv against the part of wyvec that works out constants, which is in Lean: the programs of the
repository, and constants put together at random, some in several files.

    python3 experiment/selfhost/compare_constants.py [how many random programs] [seed]"""
import concurrent.futures as cf, random, subprocess, sys, tempfile
from pathlib import Path
import guarded
from compare_trees import HERE, ROOT, WYVEC

TYPES = ["int", "int", "WYVInt32", "WYVUInteger", "WYVUInt64", "WYVInteger", "WYVInt64", "WYVByte", "float", "double", "BOOL", "WYVString *"]
WHOLE = ["int", "WYVUInteger", "WYVInt64", "WYVByte"]
EDGES = [0, 1, 1, 2, 3, 7, 8, 10, 31, 32, 63, 64, 100, 127, 128, 255, 256, 2**24, 2**24 + 1, 2**31 - 1, 2**31, 2**31 + 1, 2**32 - 1, 2**32,
         2**53, 2**53 + 1, 2**62, 2**63 - 1025, 2**63 - 1024, 2**63 - 512, 2**63 - 1, 2**63, 2**63 + 1, 2**64 - 1024, 2**64 - 1]
FLOATS = ["0.0f", "1.0f", "0.5f", "3.4e38f", "1e-45f", "0.1f", "16777216.0f", "7.f"]
DOUBLES = ["0.0", "1.0", "0.1", "0.2", "1e308", "5e-324", "2.5", "9007199254740992.0"]

CALM = False      # small numbers and the right types, so that more comes to a value

def number(r):
    if CALM and r.random() < .95: return str(r.randrange(1, 9))
    return str(r.choice(EDGES) if r.random() < .45 else r.randrange(12) if r.random() < .8 else r.randrange(2**r.randint(1, 64)))

def expression(r, names, kind, depth):
    """Mostly of the kind that is asked for: whole, float, double or truth."""
    if r.random() < (.002 if CALM else .04): kind = r.choice(["whole", "float", "double", "truth"])
    e = lambda k=kind, d=depth - 1: expression(r, names, k, d)
    if depth <= 0 or r.random() < .15:
        fits = [n for n in names if not CALM or n[-1] == kind[0]]
        if fits and r.random() < .5: return r.choice(fits)
        if r.random() < (.001 if CALM else .015): return r.choice(["nothing", "a.b", "f(1)", "[A b]", '@"x"', "x[1]", "fma(1, 2, 3)", "(Ball){1}", "@[1]", "'a'"])
        if kind == "truth": return r.choice(["YES", "NO"])
        if kind == "float": return r.choice([*FLOATS, number(r)])
        if kind == "double": return r.choice([*DOUBLES, *FLOATS, number(r)])
        return number(r)
    if kind == "truth":
        k = r.choice(["whole", "whole", "float", "double", "truth"])
        return r.choice([f"({e(k)} {r.choice(['<', '<=', '>', '>=', '==', '!='])} {e(k)})", f"({e()} {r.choice(['&&', '||'])} {e()})", f"!{e()}", f"({e()} ? {e()} : {e()})", f"(BOOL){e()}"])
    if kind == "whole":
        return r.choice([lambda: f"({e()} {r.choice('+-*/%')} {e()})", lambda: f"({e()} {r.choice('+-*/%&|^')} {e()})", lambda: f"({e()} {r.choice(['<<', '>>'])} {r.randrange(70) if r.random() < .7 else e()})",
            lambda: f"-{e()}", lambda: f"~{e()}", lambda: f"({r.choice(WHOLE)}){e()}", lambda: f"({e('truth')} ? {e()} : {e()})", lambda: f"({e()} ?: {e()})" if r.random() < .1 else e()])()
    return r.choice([lambda: f"({e()} {r.choice('+-*/')} {e()})", lambda: f"({e('whole')} {r.choice('+-*/')} {e()})", lambda: f"-{e()}", lambda: f"({kind}){e()}", lambda: f"({e('truth')} ? {e()} : {e()})", lambda: e("whole"),
        lambda: f"({e()} % {e()})" if r.random() < .2 else e()])()

def constants(r, prefix, seen):
    lines, names = [], list(seen)
    for i in range(r.randint(1, 5)):
        see = names + ([f"{prefix}{i}w", f"{prefix}{i + 1}w"] if r.random() < (.005 if CALM else .05) else [])
        t = r.choice(TYPES)
        kind = {"float": "float", "double": "double", "BOOL": "truth", "WYVString *": "string"}.get(t, "whole")
        # a name ends with what it is
        x = f"{prefix}{i}{kind[0]}" if r.random() < .93 else r.choice(["SHARED", "SHARED", "Ball"])
        if r.random() < .12:
            one = lambda k: f"{prefix}E{i}{k}w" + (f" = {expression(r, see, 'whole', r.randint(0, 2))}" if r.random() < .5 else "")
            lines.append(f"{r.choice(['enum {', f'typedef WYV_ENUM(int, Kind{prefix}{i}) {{'])} {', '.join(one(k) for k in range(r.randint(1, 4)))} }};"); names.append(f"{prefix}E{i}0w")
            continue
        if t == "WYVString *": value = r.choice(['@"é\\n"', '@""', '@"a" @"b"', r.choice([s for s in see if not CALM or s[-1] == "s"] or ['@"z"']) if see else '@"x"', "3" if r.random() < (0 if CALM else .1) else '@"y"'])
        else: value = expression(r, see, kind, r.choice([0, 1, 1, 2, 2, 3, 4]))
        lines.append(f"{r.choice(['', 'static '])}const {t} {x} = {value};"); names.append(x)
    return lines, names

def program(r, d):
    global CALM
    CALM = r.random() < .65
    d.mkdir(); files = ["main.wyv", *(["a.wyv", "b.wyv", "c.wyv"][: r.choice([0, 0, 0, 1, 2, 3])])]; seen = {}
    for i, f in reversed(list(enumerate(files))):
        others = [g for g in files[i + 1:] if r.random() < .8]
        if r.random() < .04 and i > 0: others.append("main.wyv")
        body, seen[f] = constants(r, "MABC"[i], [n for g in others for n in seen.get(g, [])])
        if r.random() < .08: body.append(f"@interface T{i}\n+ (int)f;\n@end\n@implementation T{i}\n+ (int)f {{ return SHARED; }}\n@end")
        (d / f).write_text("".join(f'#import "{g}"\n' for g in others) + "\n".join(body) + "\n")
    return d / "main.wyv"

def main():
    n, seed = int(sys.argv[1]) if len(sys.argv) > 1 else 3000, int(sys.argv[2]) if len(sys.argv) > 2 else 1
    r = random.Random(seed)
    with tempfile.TemporaryDirectory() as d:
        d = Path(d).resolve(); starts = []
        subprocess.run([WYVEC, "exe", HERE / "files.wyv", "-o", d / "files"], check=True)
        for f in sorted(p for top in ("lean/tests", "examples", "bench", "experiment") for p in (ROOT / top).rglob("*.wyv")):
            if "packages" in f.parts: continue
            # what Lean writes goes beside a file, so those of the repository are reached from here
            starts.append(d / f"own{len(starts)}.wyv"); starts[-1].write_text(f'#import "{Path(*[".."] * (len(d.parts) - 1)) / f.relative_to("/")}"\n')
        ours = len(starts)
        starts += [program(r, d / f"p{i}") for i in range(n)]
        def lean(k):
            (d / f"list{k}").write_text("".join(f"{s}\n" for s in starts[k::4]))
            subprocess.run(["lake", "env", "lean", "--run", HERE / "DumpTrees.lean", d / f"list{k}", "constants"], check=True, cwd=ROOT / "lean")
        def one(s):
            code, out = guarded.run([d / "files", "--constants", s])
            return code, out.decode(errors="replace"), Path(f"{s}.lean").read_bytes().decode(errors="replace")
        with cf.ThreadPoolExecutor(2) as pool: list(pool.map(lean, range(4))); got = list(pool.map(one, starts))
        bad = wrong = 0; kinds = set()
        for s, (code, wyve, there) in zip(starts, got):
            failed = there.startswith("error "); wrong += failed
            if failed: kinds.add(" ".join(w for w in there.split()[2:] if "`" not in w and not w.strip("-,").isdigit() and "/" not in w))
            if wyve == there and code == failed or "packages are not here yet" in wyve and "`@import` needs" in there: continue
            bad += 1
            if bad <= 10:
                print(f"{s}\n  wyve ({code}): {wyve[:600]}\n  lean:     {there[:600]}")
                if s.name == "main.wyv": print("".join(f"--- {f.name}\n{f.read_text()}" for f in sorted(s.parent.glob("*.wyv")))[:1500])
        if "-v" in sys.argv: print("\n".join(sorted(kinds)))
        print(f"{ours} files and {n} random programs: {wrong} with a mistake ({len(kinds)} kinds of them), {bad} differ")
        sys.exit(bad > 0)

if __name__ == "__main__": main()
