#!/usr/bin/env python3
"""Hold the loader in Rattle against the one in Lean: programs of several files and packages, those of the
repository and some put together at random.

    compare_files.py texts FOLDER HOME [how many] [seed]   HOME gets the fetched packages; `files` has to run with it
    compare_files.py check FOLDER      after `files FOLDER/list`"""
import collections, hashlib, os, random, shutil, subprocess, sys
from pathlib import Path

ROOT, folder = Path(__file__).resolve().parents[1], Path(sys.argv[2]).resolve()
sys.path.insert(0, str(ROOT / "experiment/selfhost"))
from compare_files import NAMES, declaration, program

PACKAGES = ["Physics", "Sound", "Maths"]
FETCHED = {"x.y/one": "One", "x.y/two": "Two", "x.y/bad": "Bad"}

def fetched(store):
    lock = {}
    for a, n in FETCHED.items():
        d = store / f"{a}@1.2.0"; d.mkdir(parents=True, exist_ok=True)
        (d / "Package.wyv").write_text(f"@package {n}\n" + ('@requires One 1.0.0 from:@"x.y/one"\n' if n == "Two" else "") + ('@requires Sound at:@"../s"\n' if n == "Bad" else "") + "@end\n")
        (d / "a.wyv").write_text(("@import One;\n" if n == "Two" else "") + f"typedef struct {{ int a; }} {n}Ball;\nconst int {n.upper()} = 3;\n")
        sha = lambda t: hashlib.sha256(t).hexdigest()
        lock[a] = sha("".join(f"{sha(f.read_bytes())}  {f.name}\n" for f in sorted(d.iterdir())).encode())
    return lock

def packaged(r, d, lock):
    """A game and the packages that it needs, in folders beside each other."""
    names = r.sample(NAMES, len(NAMES))
    for p in ["Game", *PACKAGES]:
        home = d / p.lower(); home.mkdir(parents=True)
        needs = [q for q in PACKAGES if q != p and r.random() < (.8 if p == "Game" else .12)] + ([p] if r.random() < .02 else [])
        far = [a for a in FETCHED if r.random() < (.12 if p == "Game" else .02)]
        lines = [f'@requires {q} at:@"{r.choice(["../", "./../"]) if r.random() < .98 else ""}{q.lower()}"' for q in needs]
        lines += [f'@requires {FETCHED[a]} {r.choice(["1.0.0", "1.2.0", "1.1.9", "1.3.0", "2.0.0"][: 3 if r.random() < .8 else 5])} from:@"{a}"' for a in far]
        name = p if r.random() < .98 else r.choice(["Sound", "String", "WYVString", "Other"])
        (home / "Package.wyv").write_text(f"@package {name}\n" + "\n".join(lines) + "\n@end\n")
        if far and r.random() < .95:
            (home / "Package.lock").write_text("".join(f"{a} 1.2.0 sha256:{lock[a] if r.random() < .93 else '0' * 64}\n" for a in far if r.random() < .95) + ("odd\n" if r.random() < .05 else ""))
        for f in ["main.wyv"] if p == "Game" else r.sample(["a.wyv", "b.wyv"], r.randint(1, 2)) if r.random() < .98 else []:
            out = []
            for q in needs + [FETCHED[a] for a in far] + (["Nowhere"] if r.random() < .02 else []):
                if r.random() < .8: out.append(f"@import {q}" + (f" ({r.choice(NAMES)} as {r.choice(['Mine', 'Yours', *NAMES])})" if r.random() < .12 else "") + ";")
            if r.random() < .3: out.append(f'#import "{r.choice(["a.wyv", "b.wyv", "../sound/a.wyv"])}"')
            mine = [names.pop() for _ in range(r.randint(0, 2)) if names] + ([r.choice(NAMES)] if r.random() < .1 else [])
            out += [declaration(r, n) for n in mine] + ([f"const int {r.choice('KLM')} = {r.choice(['1', 'K', 'K + 1', 'ONE'])};"] if r.random() < .3 else [])
            (home / f).write_text("\n".join(out) + "\n")
    return d / "game/main.wyv"

if sys.argv[1] == "texts":
    home, n, r = Path(sys.argv[3]).resolve(), int(sys.argv[4]) if len(sys.argv) > 4 else 4000, random.Random(int(sys.argv[5]) if len(sys.argv) > 5 else 1)
    lock = fetched(home / ".cache/wyve/packages"); starts = []
    for top in ("lean/tests", "examples", "bench", "experiment"):
        shutil.copytree(ROOT / top, folder / "own" / top, ignore=lambda d, fs: [f for f in fs if not (f.endswith((".wyv", ".lock")) or os.path.isdir(os.path.join(d, f)))])
    starts += [f for f in sorted((folder / "own").rglob("*.wyv")) if f.name != "Package.wyv"]
    for i in range(n): starts.append(program(r, folder / f"p{i}") if i % 2 else packaged(r, folder / f"p{i}", lock))
    (folder / "list").write_text("".join(f"{s}\n" for s in starts))
    env = {k: v for k, v in os.environ.items() if not k.startswith(("WYVE_", "XDG_"))}
    env.update(HOME=str(home), ELAN_HOME=os.environ.get("ELAN_HOME", os.path.expanduser("~/.elan")))
    subprocess.run(["lake", "env", "lean", "--run", ROOT / "rattle/Programs.lean", folder / "list"], check=True, cwd=ROOT / "lean", env=env)
else:
    bad = wrong = 0; kinds = collections.Counter()
    files = (folder / "list").read_text().split()
    for file in files:
        lean, rattle = (Path(file + end).read_text() for end in (".lean", ".rattle"))
        said = next((l for l in lean.split("\n") if l.startswith(("error: ", "unsupported: ")) or l == "system"), None)
        if said: wrong += 1; kinds[" ".join(w for w in said.split() if "`" not in w)[:60]] += 1
        if lean != rattle:
            bad += 1
            if bad <= 6: print(file, *[f"  Lean:   {a[:500]}\n  Rattle: {b[:500]}" for a, b in zip(lean.split("\n"), rattle.split("\n")) if a != b][:2], sep="\n")
    print(f"{len(files)} programs, {wrong} with a mistake ({len(kinds)} kinds of them), {bad} differ")
    print("the most common:", "; ".join(f"{n} {k}" for k, n in kinds.most_common(12))); sys.exit(bad > 0)
