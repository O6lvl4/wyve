#!/usr/bin/env python3
"""Hold parser.wyv against the parser of wyvec, which is in Lean. Both read an expression from every
token on, of every .wyv file of the repository and of texts put together at random.

    python3 experiment/selfhost/compare_trees.py [how many random texts] [seed]"""
import concurrent.futures as cf, random, subprocess, sys, tempfile
from pathlib import Path

HERE, ROOT = Path(__file__).resolve().parent, Path(__file__).resolve().parents[2]
WYVEC = ROOT / "lean/.lake/build/bin/wyvec"
WORDS = ["x", "y", "Ball", "int", "float", "WYVUInt64", "char", "size_t", "void", "for", "in", "YES", "NO", "true", "false", "fma", "alloc", "WYVArray", "arrayWithLength", "self", "bool", "double", "BOOL",
         "WYVByte", "WYVInt64", "short", "long", "unsigned", "return", "const", "if", "else", "while", "shuffle", "break", "continue", "out", "inout", "oneway", "bycopy", "byref"]
PIECES = [*WORDS, "0", "7", "0x10", "1.5", "2.0f", '@"é"', '@""', *"+-*/%<>=(){}[];,:&|^!~.?", *"()[]:,.", "&&", "||", "==", "!=", "<=", ">=", "<<", ">>", "+=", "@[", "@{", "@end", '#import "a.wyv"', "\n"]
BINARY = ["+", "-", "*", "/", "%", "<", ">", "<=", ">=", "==", "!=", "&", "|", "^", "&&", "||", "<<", ">>"]

def expression(r, depth):
    """Mostly right."""
    e = lambda: expression(r, depth - 1)
    name = lambda: r.choice(WORDS) if r.random() < .06 else r.choice(["x", "y", "ball", "Ball", "xs"])
    many = lambda least=0: ", ".join(e() for _ in range(r.randint(least, 3)))
    if depth <= 0: return r.choice([name, name, lambda: str(r.randrange(99)), lambda: "1.5", lambda: "2.0f", lambda: '@"a"', lambda: "YES", lambda: f"{name()}.{name()}"])()
    return r.choice([
        lambda: f"{e()} {r.choice(BINARY)} {e()}", lambda: f"{e()} {r.choice(BINARY)} {e()} {r.choice(BINARY)} {e()}", lambda: f"({e()})", lambda: f"{r.choice('-!~')}{e()}", lambda: f"{e()} ? {e()} : {e()}",
        lambda: f"({r.choice(['int', 'double', 'BOOL', 'long', name()])}){e()}", lambda: f"({name()}){{{many(1)}}}", lambda: f"{name()}({many()}{r.choice(['', '', ','])})", lambda: f"fma({e()}, {e()}, {e()})",
        lambda: f"{name()}[{e()}]{r.choice(['', '.' + name()])}", lambda: f"[{r.choice([name(), 'int', '[a b]', '@\"t\"', name() + '[' + e() + ']', '(' + e() + ')'])} {name()}]{r.choice(['', '.' + name()])}",
        lambda: f"[{name()} {name()}:{e()}" + "".join(f" {r.choice([name(), ''])}:{e()}" for _ in range(r.randint(0, 3))) + "]", lambda: f"[WYVArray<{r.choice(['int', name()])}> arrayWithLength:{e()}]",
        lambda: "^" + r.choice(["", "int"]) + r.choice(["", "(void)", f"(int a, {name()} b)", "()"]) + "{ " + r.choice(["", "return x; ", "if (x) { y(); } ", "@{ } "]) + r.choice(["}", "}", ""]),
    ])()

def main():
    n, seed = int(sys.argv[1]) if len(sys.argv) > 1 else 3000, int(sys.argv[2]) if len(sys.argv) > 2 else 1
    r = random.Random(seed)
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); texts = []
        subprocess.run([WYVEC, "exe", HERE / "trees.wyv", "-o", d / "trees"], check=True)
        for f in sorted(p for top in ("lean/tests", "examples", "bench", "experiment") for p in (ROOT / top).rglob("*.wyv")): texts.append((str(f.relative_to(ROOT)), f.read_bytes()))
        files = len(texts)
        for i in range(n):
            t = expression(r, r.randint(1, 5)) if i % 3 else " ".join(r.choice(PIECES) for _ in range(r.randint(1, 14)))
            if i % 3 == 1 and len(t) > 3: k = r.randrange(len(t)); t = t[:k] + r.choice(["", " ", r.choice(PIECES)]) + t[k + 1:]
            if i % 4 == 0: t = "".join(c + r.choice(["", "", "", "\n"]) if c in " ()[]{}:," else c for c in t)
            texts.append((f"random {i}", t.encode()))
        for i, (_, t) in enumerate(texts): (d / f"{i}.wyv").write_bytes(t)
        def lean(k):
            (d / f"list{k}").write_text("".join(f"{d}/{i}.wyv\n" for i in range(k, len(texts), 6)))
            subprocess.run(["lake", "env", "lean", "--run", HERE / "DumpTrees.lean", d / f"list{k}"], check=True, cwd=ROOT / "lean")
        def one(i):
            p = subprocess.run([d / "trees", d / f"{i}.wyv"], capture_output=True, timeout=60)
            return p.returncode, p.stdout.decode(errors="replace").splitlines(), (d / f"{i}.wyv.lean").read_bytes().decode(errors="replace").splitlines()
        with cf.ThreadPoolExecutor(6) as pool:
            list(pool.map(lean, range(6))); got = list(pool.map(one, range(len(texts))))
        bad = trees = mistakes = 0; kinds = set()
        for (name, text), (code, wyve, lean) in zip(texts, got):
            trees += len(lean); wrong = [l.split(" ", 3)[3] for l in lean if " error " in l[:14]]; mistakes += len(wrong)
            kinds |= {" ".join(w.split()[:3]) for w in wrong}
            if wyve == lean and code == (lean == ["not read"]): continue
            bad += 1
            if bad <= 10:
                at = next((k for k, (a, b) in enumerate(zip(wyve, lean)) if a != b), min(len(wyve), len(lean)))
                print(f"{name}: {text[:150]!r}\n  wyve ({code}): {wyve[at:][:1]}\n  lean:     {lean[at:][:1]}")
        print(f"{files} files and {n} random texts: {trees} places to begin, {mistakes} with a mistake ({len(kinds)} kinds of them), {bad} texts differ")
        sys.exit(bad > 0)

if __name__ == "__main__": main()
