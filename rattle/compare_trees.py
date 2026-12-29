#!/usr/bin/env python3
"""Hold the parser in Rattle against the one in Lean: from every token on, an expression, statements, and a file.

    compare_trees.py texts FOLDER [how many random texts of each kind] [seed]   writes texts, lists, and what Lean makes
    compare_trees.py check FOLDER      after `trees FOLDER/HOW/list` for expressions, statements and module"""
import random, subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "experiment/selfhost"))
from compare_trees import PIECES, SELDOM, expression, module, statement

folder, KINDS, PARTS = Path(sys.argv[2]).resolve(), ("expressions", "statements", "module"), 2

def cut(r, t):
    k = r.randrange(len(t))
    return t[:k] + r.choice(["", " ", "\n", r.choice(PIECES)]) + t[k + 1:]

if sys.argv[1] == "texts":
    n, r = int(sys.argv[3]) if len(sys.argv) > 3 else 3000, random.Random(int(sys.argv[4]) if len(sys.argv) > 4 else 1)
    texts = [f.read_text() for top in ("lean/tests", "examples", "bench", "experiment") for f in sorted((ROOT / top).rglob("*.wyv"))] + SELDOM
    files = len(texts)
    for i in range(n):
        t = expression(r, r.randint(1, 5)) if i % 3 else " ".join(r.choice(PIECES) for _ in range(r.randint(1, 14)))
        texts.append(cut(r, t) if i % 3 == 1 and len(t) > 3 else t)
        t = " ".join(statement(r, r.randint(0, 3)) for _ in range(r.randint(1, 3))) + " }"
        texts.append(cut(r, t) if i % 3 == 0 else t)
        t = module(r)
        texts.append(cut(r, t) if i % 3 == 0 and t else t)
    running = []
    for how in KINDS:
        d = folder / how; d.mkdir(parents=True, exist_ok=True)
        for i, t in enumerate(texts): (d / f"{i}.wyv").write_text(t)
        (d / "list").write_text("".join(f"{d}/{i}.wyv\n" for i in range(len(texts))))
        for k in range(PARTS):
            (d / f"list{k}").write_text("".join(f"{d}/{i}.wyv\n" for i in range(k, len(texts), PARTS)))
            running.append(subprocess.Popen(["lake", "env", "lean", "--run", ROOT / "experiment/selfhost/DumpTrees.lean", d / f"list{k}", *([how] if how != "expressions" else [])], cwd=ROOT / "lean"))
    assert not any([p.wait() for p in running])
    print(files, "files and", 3 * n, "random texts")
else:
    places = wrong = bad = 0; said = set()
    for how in KINDS:
        for file in (folder / how / "list").read_text().split():
            lean, rattle = (Path(file + end).read_text().split("\n") for end in (".lean", ".rattle"))
            places += len(lean) - 1
            errors = [l.split(" ", 3)[3] for l in lean if " error " in l[:14]]
            wrong += len(errors); said |= {" ".join(e.split()[:3]) for e in errors}
            if lean != rattle:
                bad += 1
                if bad <= 10:
                    at = next((k for k, (x, y) in enumerate(zip(lean, rattle)) if x != y), min(len(lean), len(rattle)))
                    print(f"{how}, {Path(file).name}\n  Lean:   {lean[at:][:1]}\n  Rattle: {rattle[at:][:1]}"[:1500])
    print(f"{places} places to begin, {wrong} with a mistake ({len(said)} kinds of them), {bad} texts differ")
    sys.exit(bad > 0)
