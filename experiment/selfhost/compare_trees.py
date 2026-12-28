#!/usr/bin/env python3
"""Hold parser.wyv against the parser of wyvec, which is in Lean. Both read an expression, and
then the statements up to a `}`, from every token on, of every .wyv file of the repository and of texts
put together at random.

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

def statement(r, depth):
    e = lambda d=1: expression(r, r.randint(0, d))
    name = lambda: r.choice(WORDS) if r.random() < .04 else r.choice(["x", "y", "i", "xs", "d"])
    many = lambda n=3: " ".join(statement(r, depth - 1) for _ in range(r.randint(0, n)))
    body = lambda: statement(r, depth - 1) if r.random() < .4 else "{ " + many() + " }"
    change = lambda: r.choice([f"{name()}++", f"--{name()}", f"{name()} {r.choice(['=', '+=', '-=', '*=', '%=', '<<=', '>>=', '&=', '^=', '=='])} {e()}", f"{name()}[{e()}]{r.choice(['', '.' + name()])} {r.choice(['= ' + e(), '+= ' + e(), '++', '|= ' + e()])}", f"i = i + 1", "i++", "[a b]", "f(x)"])
    kind = r.choice(["int", "float", "WYVString", "Ball", name()]); listed = lambda: ", ".join(e() for _ in range(r.randint(0, 3))) + r.choice(["", "", ","])
    pairs = lambda: ", ".join(f'{r.choice([chr(64) + chr(34) + r.choice("abc") + chr(34), e()])}: {e()}' for _ in range(r.randint(0, 3))) + r.choice(["", ","])
    text = lambda: '@"' + "".join(r.choice(["a", "é", "\\n", "%d", "%zu", "%@", "%c", "%f", "%.2f", "%.0020f", "%.21f", "%%", "%", "%5d", "%-05i", "%+8.3f", "% x", "%0lX", "%llu", "%c", "%lld", "%zx", "%3c", "%.f", "%5@", "%z", "%-3", "%ll", "%1000d", "%01234567890123456789012x", "%lllu", "%u", "%zd", "%-5%", "%lf", "%5zu"][: 21 if r.random() < .8 else 34]) for _ in range(r.randint(0, 5))) + '"'
    def log():
        t = text(); n = sum(t.replace("%%", "").count(c) for c in ["%d", "%zu", "%@", "%c", "%f", "%.2f", "%.0020f", "%5d", "%-05i", "%+8.3f", "% x", "%0lX", "%llu", "%lld", "%zx", "%3c", "%5zu"]) + (r.random() < .1)
        return f"{r.choice(['WYVLog', 'WYVPrint', 'NSLog'][: 2 if r.random() < .95 else 3])}({t}{''.join(', ' + e() for _ in range(n))});"
    simple = [lambda: change() + ";", lambda: f"{r.choice(['int', 'BOOL', 'WYVUInt64', 'long'])} {name()} = {e()}" + r.choice(["", f", {name()} = {e()}", f", *{name()} = {e()}"][: 2 if r.random() < .9 else 3]) + ";", lambda: f"return{r.choice(['', ' ' + e(2)])};", lambda: r.choice(["break;", "continue;", ";", "else x++;"]),
        lambda: f"{r.choice(['', '', 'const ', 'static const ', 'static '])}{r.choice([kind, 'int', 'Ball'])} " + ", ".join(r.choice([lambda: f"{name()} = {e()}", lambda: f"{name()}[{r.choice(['', '2', '3', e()])}]" + r.choice(["", " = {" + ", ".join(r.choice([e(), "{" + e() + ", 1}"]) for _ in range(r.randint(0, 3))) + r.choice(["", ","]) + "}"]), lambda: f"*{name()} = {e()}"][: 2 if r.random() < .95 else 3])() for _ in range(r.randint(1, 3))) + ";",
        lambda: "const " + r.choice(["x = 1;", "{ }", f"WYVString s = {e()};", f"WYVArray<int> *xs = @[1, 2];", "const int x = 1;", "WYVArray<int> *xs = f;", "[a b];", "WYVMutableArray<int> *xs = [WYVMutableArray<int> array];"]), lambda: f"{kind} {name()}[{e()}];", lambda: f"{kind} *{name()} = {e()};", lambda: f"Ball {name()} = {r.choice([e(), '{' + e() + ', ' + e() + '}'])};", log, log,
        lambda: f"WYVArray<{kind}> *{name()} = {r.choice([e(), '@[' + listed() + ']'])};", lambda: f"WYVMutableArray<{kind}> *{name()} = " + r.choice([f"[WYVMutableArray<{r.choice([kind, kind, 'int'])}> {r.choice(['array', 'arrayWithCapacity:' + e(), name()])}]", f"[@[{listed()}] {r.choice(['mutableCopy', name()])}]", e(), "@[1]"]) + ";",
        lambda: f"WYVDictionary<{kind}> *d = {r.choice(['@{' + pairs() + '}', e()])};", lambda: f"WYVMutableDictionary<{kind}> *d = " + r.choice([f"[@{{{pairs()}}} {r.choice(['mutableCopy', name()])}]", f"[WYVMutableDictionary<{r.choice([kind, kind, 'int'])}> {r.choice(['dictionary', 'dictionary', name()])}]", "@{}"]) + ";", lambda: f"{name()}{r.choice([' ', ';', ' x'])};"]
    if depth <= 0: return r.choice(simple)()
    def switch():
        cases = "".join(r.choice([f"case {r.choice([str(r.randrange(4)), chr(39) + 'a' + chr(39), '-1', '0x1', '~1', '1 ^ -1', e()])}: ", f"case {r.randrange(4)}: ", "default: " if r.random() < .4 else "case 7: "]) + r.choice(["", many(2) + " break; ", many(2) + " break; ", many(1) + " return 1; ", "{ " + many(1) + " break; } ", many(2)]) for _ in range(r.randint(0, 4)))
        return f"switch ({e()}) {{ {cases}}}"
    start = lambda: r.choice(["", "int i = 0", "WYVUInt64 i = 0", "WYVUInt64 i = 3", "WYVUInt64 i = 0, j = 1", change(), change() + ", " + change()])
    test = lambda: r.choice(["", e(), "i < n", "i < n", "i + 4 < n", "i + 18446744073709551615 < n", "i + 18446744073709551613 < xs.count"]); step = lambda: r.choice(["", "i++", "i++", "++i", "i = i + 1", "i += 1", "i += i + 1", "i--", change(), change() + ", " + change()])
    return r.choice(simple[:3] + [lambda: f"if ({e()}) {body()}" + r.choice(["", " else " + body(), " else " + body()])] * 2 + [lambda: f"for ({start()}; {test()}; {step()}) {body()}"] * 4 + [switch] * 4 + [lambda: f"while ({e()}) {body()}", lambda: f"do {body()} while ({e()});", lambda: f"@autoreleasepool {{ {many()} }}", lambda: f"{{ {many()} }}",
        lambda: f"for ({kind} {name()} in {r.choice([name(), name() + '.' + name(), '@[' + listed() + ']', '[T f]', '[' + name() + ' a:' + e() + ']', '[a b].' + name(), '@[' + listed() + '].' + name()])}) {body()}"])()

def main():
    n, seed = int(sys.argv[1]) if len(sys.argv) > 1 else 3000, int(sys.argv[2]) if len(sys.argv) > 2 else 1
    r = random.Random(seed)
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); texts = []
        subprocess.run([WYVEC, "exe", HERE / "trees.wyv", "-o", d / "trees"], check=True)
        for f in sorted(p for top in ("lean/tests", "examples", "bench", "experiment") for p in (ROOT / top).rglob("*.wyv")): texts.append((str(f.relative_to(ROOT)), f.read_bytes()))
        files = len(texts)
        for i in range(2 * n):
            t = expression(r, r.randint(1, 5)) if i % 3 else " ".join(r.choice(PIECES) for _ in range(r.randint(1, 14)))
            if i % 3 == 1 and len(t) > 3: k = r.randrange(len(t)); t = t[:k] + r.choice(["", " ", r.choice(PIECES)]) + t[k + 1:]
            if i % 4 == 0: t = "".join(c + r.choice(["", "", "", "\n"]) if c in " ()[]{}:," else c for c in t)
            if i >= n:
                t = " ".join(statement(r, r.randint(0, 3)) for _ in range(r.randint(1, 3))) + " }"
                if i % 3 == 0: k = r.randrange(len(t)); t = t[:k] + r.choice(["", " ", "\n", r.choice(PIECES)]) + t[k + 1:]
            texts.append((f"random {i}", t.encode()))
        for i, (_, t) in enumerate(texts): (d / f"{i}.wyv").write_bytes(t)
        def lean(k):
            how = ["statements"] if k >= 6 else []
            (d / f"list{k}").write_text("".join(f"{d}/{i}.wyv\n" for i in range(k % 6, len(texts), 6)))
            subprocess.run(["lake", "env", "lean", "--run", HERE / "DumpTrees.lean", d / f"list{k}", *how], check=True, cwd=ROOT / "lean")
        def one(i, how):
            p = subprocess.run([d / "trees", *how, d / f"{i}.wyv"], capture_output=True, timeout=60)
            return p.returncode, p.stdout.decode(errors="replace").split("\n"), (d / f"{i}.wyv.lean").read_bytes().decode(errors="replace").split("\n")
        bad = trees = mistakes = 0; kinds = set()
        for what, first, how in (("expressions", 0, []), ("statements", 6, ["--statements"])):
            with cf.ThreadPoolExecutor(6) as pool:
                list(pool.map(lean, range(first, first + 6))); got = list(pool.map(lambda i: one(i, how), range(len(texts))))
            for (name, text), (code, wyve, there) in zip(texts, got):
                trees += len(there); wrong = [l.split(" ", 3)[3] for l in there if " error " in l[:14]]; mistakes += len(wrong)
                kinds |= {" ".join(w.split()[:3]) for w in wrong}
                if wyve == there and code == (there[0] == "not read"): continue
                bad += 1
                if bad <= 10:
                    at = next((k for k, (a, b) in enumerate(zip(wyve, there)) if a != b), min(len(wyve), len(there)))
                    print(f"{what}, {name}: {text[:300]!r}\n  wyve ({code}): {wyve[at:][:1]}\n  lean:     {there[at:][:1]}")
        print(f"{files} files and {2 * n} random texts: {trees} places to begin, {mistakes} with a mistake ({len(kinds)} kinds of them), {bad} texts differ")
        sys.exit(bad > 0)

if __name__ == "__main__": main()
