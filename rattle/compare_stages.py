#!/usr/bin/env python3
"""Hold a stage of the compiler in Rattle against the same in Lean, on the programs of corpus.py and on
copies of them with something changed.

    compare_stages.py texts CORPUS FOLDER STAGE HOME [copies of each] [seed]
    compare_stages.py check FOLDER      after `stages FOLDER/list STAGE MACHINE`

STAGES_LEAN may say where Stages.lean is as a program, which is ten times as fast (linux/stages.sh)."""
import collections, os, random, re, shutil, subprocess, sys
from pathlib import Path

ROOT, PARTS = Path(__file__).resolve().parents[1], 4
TOKEN = re.compile(r'@?"(?:[^"\\\n]|\\.)*"|//[^\n]*|[A-Za-z_@]\w*|\d[\w.]*|\s+|.')
# what is seldom in the tests
EXTRA = ["_x", "WYVString", "File", "Log",  "readonly", "const ", "@interface T ()\n+ (void)more;\n@end\n", "@interface String (More)\n- (int)more;\n@end\n", "self.", "-", "Ball", "[xs sort]", "String *s", "NO", "0"]

def changed(r, text):
    ts = TOKEN.findall(text); at = [i for i, t in enumerate(ts) if t.strip() and not t.startswith("//")]
    if not at: return text
    for _ in range(r.choice([1, 1, 2])):
        i, j = r.choice(at), r.choice(at)
        same = [k for k in at if ts[k][:1].isalpha() == ts[i][:1].isalpha()]
        ts[i] = r.choice([lambda: ts[r.choice(same)], lambda: ts[r.choice(same)], lambda: "", lambda: ts[i] + ts[j], lambda: r.choice(EXTRA) + ts[i], lambda: ts[i] + " " + ts[i]])()
    return "".join(ts)

KINDS = [["+", "-", "*", "/", "%"], ["<", "<=", ">", ">=", "==", "!="], ["&&", "||"], ["&", "|", "^", "<<", ">>"], ["=", "+="], ["break", "continue"], ["YES", "NO"],
         ["int", "float", "double", "Byte", "BOOL", "Int64", "UInteger"], ["0", "1", "2", "7", "300", "4294967296", "1.5f", "2.0", "3000000000"]]
WORDS = {"if", "else", "while", "for", "return", "const", "void", "self", "in", "struct", "switch", "case", "default", "do"}

def gently(r, text):
    """Something else that could stand in the same place, so that most copies get past the parser."""
    ts = TOKEN.findall(text)
    kind = lambda t: next((k for k in KINDS if t in k), KINDS[-1] if t[:1].isdigit() else None)
    name = lambda t: re.fullmatch(r"[a-z]\w*", t) and t not in WORDS and not kind(t)
    at = [i for i, t in enumerate(ts) if kind(t) or name(t)]
    if not at: return text
    for _ in range(r.choice([1, 1, 1, 2])):
        i = r.choice(at)
        if kind(ts[i]): ts[i] = r.choice(kind(ts[i]))
        else: ts[i] = r.choice([ts[k] for k in range(max(0, i - 80), min(len(ts), i + 80)) if name(ts[k])] or [ts[i]])
    return "".join(ts)

if sys.argv[1] == "texts":
    corpus, folder, stage, home = Path(sys.argv[2]).resolve(), Path(sys.argv[3]).resolve(), sys.argv[4], Path(sys.argv[5]).resolve()
    copies, r = int(sys.argv[6]) if len(sys.argv) > 6 else 6, random.Random(int(sys.argv[7]) if len(sys.argv) > 7 else 1)
    shutil.rmtree(folder, ignore_errors=True); shutil.copytree(corpus, folder)
    starts = [folder / Path(f).relative_to(corpus) for f in (corpus / "list").read_text().split()]
    for f in list(starts):
        text = f.read_text()
        for k in range(copies):
            g = f.with_name(f"{f.stem}__{k}.wyv")
            # a folder of a package is imported whole
            if (f.parent / "Package.wyv").exists(): break
            g.write_text((gently if k % 4 else changed)(r, text)); starts.append(g)
    r.shuffle(starts); (folder / "list").write_text("".join(f"{f}\n" for f in starts))
    env = {k: v for k, v in os.environ.items() if not k.startswith(("WYVE_", "XDG_")) or k in ("WYVE_SCAN", "WYVE_ASK")}
    env.update(HOME=str(home), ELAN_HOME=os.environ.get("ELAN_HOME", os.path.expanduser("~/.elan")))
    running = []
    for k in range(PARTS):
        (folder / f"list{k}").write_text("".join(f"{f}\n" for f in starts[k::PARTS]))
        program = [os.environ["STAGES_LEAN"]] if "STAGES_LEAN" in os.environ else ["lake", "env", "lean", "--run", ROOT / "rattle/Stages.lean"]
        running.append(subprocess.Popen([*program, folder / f"list{k}", stage], cwd=ROOT / "lean", env=env))
    assert not any([p.wait() for p in running]); print(len(starts), "programs")
else:
    folder = Path(sys.argv[2]).resolve(); bad = fine = 0; kinds = collections.Counter()
    files = (folder / "list").read_text().split()
    for file in files:
        lean, rattle = (Path(file + end).read_text() for end in (".lean", ".rattle"))
        said = next((l for l in lean.split("\n") if l.startswith(("error", "unsupported: ")) or l == "system"), None)
        if said: kinds[" ".join(w for w in said.split() if "`" not in w)[:70]] += 1
        else: fine += 1
        if lean != rattle:
            bad += 1
            if bad <= 6:
                a, b = lean.split("\n"), rattle.split("\n"); at = next((i for i, (x, y) in enumerate(zip(a, b)) if x != y), min(len(a), len(b)))
                x, y = a[at] if at < len(a) else "", b[at] if at < len(b) else ""
                c = max(0, len(os.path.commonprefix([x, y])) - 60)
                print(file, f"  Lean:   {x[c:c + 300]}", f"  Rattle: {y[c:c + 300]}", sep="\n")
    print(f"{len(files)} programs, {fine} fine, {len(files) - fine} refused ({len(kinds)} kinds), {bad} differ"); sys.exit(bad > 0)
