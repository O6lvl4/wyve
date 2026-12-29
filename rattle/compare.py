#!/usr/bin/env python3
"""Hold the lexer in Rattle against the one in Lean, in two steps, as what Rattle built may run in a sandbox.

    compare.py texts FOLDER [how many random texts] [seed]   writes the texts, FOLDER/list, and what Lean makes of them
    compare.py check FOLDER                                  after `tokens FOLDER/list`"""
import random, subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "experiment/selfhost"))
from compare import PIECES, number

PIECES = PIECES + 4 * ["WYVString ", "*", "const ", " WYVUInteger "] + [" WYVInteger ", " WYVInt32 "]
folder = Path(sys.argv[2]).resolve()
if sys.argv[1] == "texts":
    n, r = int(sys.argv[3]) if len(sys.argv) > 3 else 6000, random.Random(int(sys.argv[4]) if len(sys.argv) > 4 else 1)
    folder.mkdir(parents=True, exist_ok=True)
    texts = [f.read_bytes() for top in ("lean/tests", "examples", "bench", "experiment") for f in sorted((ROOT / top).rglob("*.wyv"))]
    print(len(texts), "files and", n, "random texts")
    for i in range(n):
        texts.append(("".join(r.choice(PIECES) + r.choice(["", "", " "]) for _ in range(r.randint(1, 9))) if i % 3 else " ".join(number(r) for _ in range(20))).encode())
    for i, t in enumerate(texts): (folder / f"{i}.wyv").write_bytes(t)
    (folder / "list").write_text("".join(f"{folder}/{i}.wyv\n" for i in range(len(texts))))
    subprocess.run(["lake", "env", "lean", "--run", ROOT / "experiment/selfhost/Dump.lean", folder / "list"], check=True, cwd=ROOT / "lean")
else:
    bad = tokens = wrong = 0
    for file in (folder / "list").read_text().split():
        lean, rattle = (Path(file + end).read_bytes() for end in (".lean", ".rattle"))
        tokens += lean.count(b"\n"); wrong += lean.split(b" ")[1] == b"error"
        if lean != rattle:
            bad += 1
            if bad <= 10:
                a, b = lean.splitlines(), rattle.splitlines()
                at = next((k for k, (x, y) in enumerate(zip(a, b)) if x != y), min(len(a), len(b)))
                print(f"{Path(file).read_bytes()[:120]!r}\n  Lean:   {a[at:][:1]}\n  Rattle: {b[at:][:1]}")
    print(f"{tokens} tokens, {wrong} texts with a mistake in them, {bad} differ")
    sys.exit(bad > 0)
