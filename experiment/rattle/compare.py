#!/usr/bin/env python3
"""compare.py cases COUNT > cases.txt       random calls, a line each, for the program of driver/main.rt
compare.py against WYVEC cases.txt answers.txt   has wyvec check each as a .wyv file, and compares the answers"""
import collections, concurrent.futures, pathlib, random, re, subprocess, sys, tempfile

def wyv(names, wants, own):
    bit = lambda b: "@noalias " if b == "1" else ""
    params = " ".join(f"{'g' if i == 0 else f'to{i}'}:({bit(w)}float *)p{i}" for i, w in enumerate(wants))
    arrays = " ".join(f"{'h' if i == 0 else f'and{i}'}:({bit(o)}float *)a{i}" for i, o in enumerate(own))
    args = " ".join(f"{'g' if i == 0 else f'to{i}'}:a{n}" for i, n in enumerate(names))
    g, h = f"+ (void){params} count:(WYVUInteger)n", f"+ (void){arrays} count:(WYVUInteger)n"
    bounds = lambda c, xs: "@bounds(" + ", ".join(f"{c}{i}: n" for i in range(len(xs))) + ")"
    return (f"@interface T\n{bounds('p', wants)}\n{g};\n{bounds('a', own)}\n{h};\n@end\n"
            f"@implementation T\n{g}\n{{\n    return;\n}}\n{h}\n{{\n    [T {args} count:n];\n}}\n@end\n")

def ask(wyvec, folder, k, line):
    f = pathlib.Path(folder) / f"{k}.wyv"
    f.write_text(wyv(*line.split()))
    done = subprocess.run([wyvec, "check", f], capture_output=True, text=True)
    out = done.stdout + done.stderr
    if done.returncode == 0:
        return "ok"
    if m := re.search(r"\[WVN050\]: `p(\d+)` of `.*` is @noalias", out):
        return f"{m[1]} {m[1]}"
    if m := re.search(r"\[WVN050\]: `a\d+` is passed both as `p(\d+)` and as `p(\d+)`", out):
        return f"{m[1]} {m[2]}"
    return "other: " + out.strip()

if sys.argv[1] == "cases":
    rng = random.Random(50)
    for _ in range(int(sys.argv[2])):
        n, arrays = rng.randint(1, 6), rng.randint(1, 6)
        likely = rng.choice([0.2, 0.5, 0.9])
        bits = lambda c, p: "".join("1" if rng.random() < p else "0" for _ in range(c))
        print("".join(str(rng.randrange(arrays)) for _ in range(n)), bits(n, likely), bits(arrays, rng.choice([0.5, 1])))
else:
    cases, answers = (pathlib.Path(f).read_text().splitlines() for f in sys.argv[3:5])
    assert len(cases) == len(answers), (len(cases), len(answers))
    with tempfile.TemporaryDirectory() as folder, concurrent.futures.ThreadPoolExecutor(4) as pool:
        theirs = list(pool.map(lambda k: ask(sys.argv[2], folder, k, cases[k]), range(len(cases))))
    kinds = collections.Counter("ok" if t == "ok" else "other" if t.startswith("other") else
                                "not @noalias" if len(set(t.split())) == 1 else "passed twice" for t in theirs)
    wrong = [(c, a, t) for c, a, t in zip(cases, answers, theirs) if a != t]
    print(f"{len(cases)} cases, {len(set(cases))} distinct, {len(wrong)} differ;", dict(kinds))
    for w in wrong[:5]: print("case, Rattle, wyvec:", w)
    sys.exit(bool(wrong))
