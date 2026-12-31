"""Holds the functions of the type check that are written in Wyve against those in Rattle: `dump typed` writes down what the check gets and what
comes of it. `funs.wyv` reads both and writes them again, which has to give the same: then `Typed.wyv` has a place for all there is. What
`Ready.wyv` does before the check is worked out from the program, not read. With `--check` it checks the functions itself, and what comes of each has to be the same, down to the mistakes, but for those that it says `later` to:
there is something in them that is not written in Wyve yet. Besides the programs that there are, this gets some with expressions made at random.

    wyvec exe selfhost/funs.wyv -o funs        and rattle/dump, built as rattle/wyvec is
    python3 selfhost/funs.py funs dump

With a third one, `wyvec exe selfhost/wyvec.wyv -o front`, it is held against `dump checked` too: that goes the whole way, from the files to the checked functions. With `-` for the
first one, only that.
"""
import random, re, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FUNS, DUMP = (str(Path(p).resolve()) for p in sys.argv[1:3])
FRONT = str(Path(sys.argv[3]).resolve()) if len(sys.argv) > 3 else None
EACH = 100

TYPES = ["int", "Int64", "UInteger", "UInt32", "UInt64", "Byte", "BOOL", "float", "double"]
NAMES = {"int": ["a", "v.x", "xs[a]", "ps[c].x", "p[c]", "ps[1].x"], "Int64": ["b"], "UInteger": ["c", "xs.count", "s.length", "ps.count", "n"], "UInt32": ["d"],
         "UInt64": ["w"], "Byte": ["e", "s[c]", "s[0]"], "BOOL": ["f", "YES", "NO"], "float": ["g", "2.5f", "sqrtf(g)"], "double": ["h", "v.y", "0.5", "ps[c].y", "sqrt(h)", "fabs(h)"]}
NUMBERS = ["0", "1", "2", "7", "31", "32", "255", "256", "2147483647", "2147483648", "4294967295", "4294967296", "9223372036854775807", "9223372036854775808",
           "18446744073709551615", "16777217", "9007199254740993"]
PARAMS = "(int)a b:(Int64)b c:(UInteger)c d:(UInt32)d w:(UInt64)w e:(Byte)e f:(BOOL)f g:(float)g h:(double)h xs:(Array<int> *)xs s:(String *)s v:(P)v ps:(Array<P> *)ps ws:(Array<W> *)ws w0:(W)w0 p:(const int *)p n:(UInteger)n"

def number(r): return r.choice(NUMBERS[:7] if r.random() < .7 else NUMBERS)

CALLS = {"int": ["[T add:{int} to:{int}]", "[v sum:{int}]", "[v grow:{int}]", "[ps[{UInteger}] sum:{int}]", "[ws[{UInteger}].at sum:{int}]", "[ws[{UInteger}].at grow:{int}]", "[T of:v]",
                 "[T of:ps[{UInteger}]]", "[T make:{int}].x", "[w0.at sum:{int}]", "[[T make:{int}] sum:{int}]", "[T first:xs]", "[T many:p n:n]", "[T many:p + 1 n:{UInteger}]"],
         "double": ["[T half:{double}]", "[T make:{int}].y", "[T wrap:v].at.y", "w0.at.y"], "UInteger": ["[T size:s]", "[T size:@\"abc\"]", "[s length]", "[T wide:{UInteger}]"],
         "BOOL": ["[T is:{int}]", "({BOOL} && {BOOL})", "({BOOL} || {BOOL})", "!{BOOL}", "({BOOL} && {int})", "!{int}", "[s isEqualToString:@\"abc\"]"], "float": ["[T low:{float}]"],
         "Byte": ["[T byte:{Byte}]"], "Int64": ["[T far:{Int64}]"], "UInt32": ["[T bits:{UInt32}]"], "UInt64": ["[T all:{UInt64}]"]}

def expression(r, t, deep):
    """Mostly of the type `t`, so that not every one of them is a mistake"""
    if r.random() < .05: t = r.choice(TYPES)
    if deep > 0 and r.random() < r.calls:
        if r.random() < .3:
            test = expression(r, "BOOL", deep - 1) if r.random() < .85 else expression(r, t, deep - 1) + " ?: " + expression(r, t, deep - 1)
            return f"({test})" if " ?: " in test else f"({test} ? {expression(r, t, deep - 1)} : {expression(r, t, deep - 1)})"
        return re.sub(r"{(\w+)}", lambda m: expression(r, m[1], deep - 1), r.choice(CALLS[t]))
    if deep == 0 or r.random() < .2:
        return ("-" if r.random() < .2 else "") + number(r) if t != "BOOL" and r.random() < .3 else r.choice(NAMES[t])
    q, whole, one = r.random(), t not in ("float", "double"), lambda: expression(r, t, deep - 1)
    if t == "BOOL": u = r.choice(TYPES); return f'({expression(r, u, deep - 1)} {r.choice(["<", "<=", ">", ">=", "==", "!="])} {expression(r, u, deep - 1)})'
    if q < .45: return f'({one()} {r.choice("+-*/")} {one()})'
    if q < .55 and whole: return f'({one()} {r.choice("%&|^")} {one()})'
    if q < .65 and whole: return f'({one()} {r.choice(["<<", ">>"])} {r.choice([number(r), expression(r, r.choice(TYPES), deep - 1)])})'
    if q < .77: return f'({"~" if q < .7 else "-"}{one()})'
    if q < .82: return f'{r.choice(["MIN", "MAX"])}({one()}, {one()})'
    if q < .85: return f'{r.choice(["abs", "fabs", "sqrt", "floor", "round"])}({one()})'
    if q < .88: return f'fma({one()}, {one()}, {one()})'
    return f'({t}){expression(r, r.choice(TYPES), deep - 1)}'

def statement(r, names):
    q, t = r.random(), r.choice(TYPES)
    if q < .35: names.append(f"l{len(names)}"); return f"{t} {names[-1]} = {expression(r, t, 2)};"
    if q < .45: return f'{r.choice(["a", "b", "c", "g", "h", "n", "v.x", "l0", "f", "d"])} {r.choice(["=", "+=", "-="])} {expression(r, t, 2)};'
    if q >= .6: return ""
    other = f" else {{ {statement(r, names[:])} }}" if r.random() < .5 else ""
    return f'if ({expression(r, r.choice(["BOOL", t]), 2)}) {{ {statement(r, names[:])} }}{other}'

TARGETS = """@interface P : Struct
@property int x;
@property double y;
- (int)sum:(int)n;
- (int)grow:(int)n;
@end
@implementation P
- (int)sum:(int)n { return self.x + n; }
- (int)grow:(int)n { self.x += n; return n; }
@end
@interface W : Struct
@property P at;
@property int k;
@end
@interface T
+ (int)add:(int)a to:(int)b;
+ (int)of:(P)p;
+ (P)make:(int)n;
+ (W)wrap:(P)p;
+ (int)first:(Array<int> *)xs;
@bounds(p: n)
+ (int)many:(const int *)p n:(UInteger)n;
+ (double)half:(double)x;
+ (UInteger)size:(String *)s;
+ (UInteger)wide:(UInteger)n;
+ (BOOL)is:(int)n;
+ (float)low:(float)x;
+ (Byte)byte:(Byte)b;
+ (Int64)far:(Int64)n;
+ (UInt32)bits:(UInt32)n;
+ (UInt64)all:(UInt64)n;"""
DONE = """@implementation T
+ (int)add:(int)a to:(int)b { return a + b; }
+ (int)of:(P)p { return p.x; }
+ (P)make:(int)n { return (P){.x = n, .y = 0.5}; }
+ (W)wrap:(P)p { return (W){.at = p, .k = 1}; }
+ (int)first:(Array<int> *)xs { return xs[0]; }
+ (int)many:(const int *)p n:(UInteger)n { return p[n - 1]; }
+ (double)half:(double)x { return x / 2; }
+ (UInteger)size:(String *)s { return s.length; }
+ (UInteger)wide:(UInteger)n { return n; }
+ (BOOL)is:(int)n { return n > 0; }
+ (float)low:(float)x { return x; }
+ (Byte)byte:(Byte)b { return b; }
+ (Int64)far:(Int64)n { return n; }
+ (UInt32)bits:(UInt32)n { return n; }
+ (UInt64)all:(UInt64)n { return n; }"""

def block(r, names, loops, deep):
    """Statements in braces, with loops in loops, and ways out of them"""
    own, out = names[:], []
    one = lambda: r.choice(["a", "3", "xs[c]", "grow[c]", "v.x", "a + 1", "ps[1].x", "p[0]", "l", *own])
    # most of it is right, so that what comes after it is looked at, too
    asks = lambda: r.choice(["f", f"{one()} > {one()}", f"{one()} % 2 == 0", "xs.count > c", "h < 2", "s[0] == 65", "grow.count > c"] + [f"!(a < {one()})", "a > 1 && f"] * (r.random() < .1)) if r.random() < .97 else expression(r, "BOOL", 1)
    does = lambda: r.choice([f"a {r.choice(['+=', '-=', '='])} {one()};", f"l = a * {one()};", "c += 1;", "h += 0.5;", "f = a > 2;", f"int m{r.randrange(100000)} = {one()};"]) if r.random() < .97 else statement(r, own)
    for _ in range(r.randint(1, 3)):
        q, i = r.random(), f"i{r.randrange(100000)}"
        inner = lambda more, *known: block(r, own + list(known), loops + more, deep - 1)
        if deep == 0 or q < .25: out.append(does())
        elif q < .5:
            to = r.choice(["3", "a", "n", "c", "xs.count", "grow.count", "grow.count", "(int)grow.count", "(int)xs.count", "s.length", "ps.count", "b", "2147483648", "v.x", "a + 1"]); step = r.choice([f"{i}++"] * 5 + [f"{i} += 2", f"{i} = {i} - 1"])
            t = "int" if to in ("3", "a", "(int)xs.count", "(int)grow.count", "v.x", "a + 1") or r.random() < .3 else r.choice(["UInteger", "int"])
            out.append(f'for ({t} {i} = {r.choice("0012")}; {i} {r.choice(["<"] * 6 + ["<=", "!="])} {to}; {step}) {inner(1, *([i] if t == "int" else []))}')
        elif q < .56: out.append(f"for (int x{i} in xs) {inner(1, 'x' + i)}" if r.random() < .8 else f"for (P x{i} in ps) {inner(1, 'x' + i + '.x')}")
        elif q < .66: out.append(f'while ({r.choice([asks(), "YES", f"({asks()} && {asks()})"])}) {inner(1)}')
        elif q < .7: out.append(f'do {inner(1)} while ({asks()});')
        elif q < .75: out.append(f'@autoreleasepool {inner(0)}')
        elif q < .8: out.append(inner(0))
        elif q < .85: out.append(f'if ({asks()} && {asks()}) {inner(0)}')
        elif q < .9: out.append(f'if ({asks()} || {asks()}) {{ return {r.choice(["0", "a", "-1", "1 + a"])}; }}')
        else: out.append(f'if ({asks()}) {{ {does()} {r.choice(["break", "continue"]) if loops or r.random() < .1 else "return 0"}; }}')
    return "{ " + " ".join(out) + " }"

def looping(seed):
    """The same with loops. Fewer functions, so that one mistake does not hide the others"""
    r, declared, bodies = random.Random(seed), [], []; r.calls = seed % 3 * .15
    for i in range(25):
        head = f"+ (int)f{i}:{PARAMS} grow:(MutableArray<int> *)grow" + r.choice(["", " all:(MutableArray<P> *)all"]); declared.append(f"@bounds(p: n)\n{head};")
        arrays = "".join(r.sample(["int k[4]; ", "const int t[] = {1, -2, 3}; ", "const double u[2] = {1, 2.5}; ", "P q[3]; ", "Byte m[n + 1]; ", "const float w1[] = {-1.5f, %s}; " % r.choice(["3", "3", "16777217"])], r.choice([0, 0, 1, 2])))
        bodies.append(f"{head} {{ {arrays}int l = 1; {block(r, [], 0, 3)} {r.choice(['return a;'] * 12 + ['', 'while (YES) { }'])} }}")
    return "\n".join([TARGETS, *declared, "@end", DONE, *bodies, "@end"])

def made(seed):
    r, declared, bodies = random.Random(seed), [], []; r.calls = seed % 2 * .35
    for i in range(25):
        t, names = r.choice(TYPES), []; head = f"+ ({t})f{i}:{PARAMS}"; declared.append(f"@bounds(p: n)\n{head};")
        bodies.append(f'{head} {{ {" ".join(statement(r, names) for _ in range(r.randint(0, 3)))} return {expression(r, t, 3)}; }}')
    return "\n".join([TARGETS, *declared, "@end", DONE, *bodies, "@end"])

def kernels(seed):
    """Kernels, of which about half may not be compiled: each with its contracts, one loop or more, and assignments in and out of them"""
    r, declared, bodies = random.Random(seed), [], []
    often = lambda x, *more: x if r.random() < .8 else r.choice(more)
    def at(i): return often(i, f"{i} + 1", f"{i} - 1", f"2 + {i}", "0", "3", f"{i} + 2305843009213693952", f"{i} - 2305843009213693953", "n")
    def term(i, deep, own):
        if deep == 0 or r.random() < .3: return often(r.choice([f"x[{at(i)}]", f"y[{at(i)}]", "k", "1.5f", *own]), "0.0f", "2.0f", f"z[{at(i)}]", "n", "1", "q", i)
        q = r.random(); one = lambda: term(i, deep - 1, own)
        return f"({one()} {r.choice('+-*/')} {one()})" if q < .7 else f"-{one()}" if q < .8 else f"exp({one()})" if q < .9 else f"fmaf({one()}, {one()}, {one()})"
    def puts(i):
        own, out = [], []
        for _ in range(r.randint(1, 3)):
            if r.random() < .15: own.append(f"e{len(own)}"); out.append(f"float {own[-1]} = {term(i, 1, own[:-1])};")
            else: out.append(f"{r.choice('zzzyzx' if r.random() < .3 else 'zzzy')}[{at(i)}] {often('=', '+=')} {term(i, 2, own)};")
        return "\n".join(out)
    for i in range(20):
        head = f"+ (void)f{i}:({often('const float *', 'float *')}{often('restrict ', '')})x y:(float *{r.choice(['restrict ', ''])})y z:(float *{often('restrict ', '')})z k:(float)k n:(UInteger)n m:(UInteger)m"
        said = [often("@bounds(x: n, y: n, z: n)", "@bounds(x: n, z: n)", "@bounds(x: n, y: m, z: n)", "@bounds(x: n*m, y: n, z: n)", ""), r.choice(["", "@vectorize(require)", "@vectorize(require)"]),
                often("", "@profile(airborne)", "@profile(airborne)"), r.choice(["", "", "@limit(n: 64)", "@limit(n: 64, m: 8)"]), r.choice(["", "@effect(reads(x, y), writes(z, y))", "@effect(reads(x), writes(z))"]),
                often("", "@peak(50%)", "@peak(50%, at: 32)", "@peak(50%, at: 100)")]
        loops = [f"for (UInteger i = {often('0', '1', '2')}; {often('i', 'i + 1', 'i + 2')} < {often('n', 'm', '16', 'k')}; i++) {{\n{puts('i')}\n}}" if r.random() < .85 else puts("0") for _ in range(often(1, 2, 3))]
        declared.append("\n".join(x for x in said if x) + f"\n{head};"); bodies.append(f"{head}\n{{\n" + "\n".join(loops) + "\n}")
    return "\n".join(["@interface K", *declared, "@end\n@implementation K", *bodies, "@end"])

def turned(seed):
    """The programs with loops for a matrix unit, or a search, with a word or two in them exchanged for others"""
    r = random.Random(seed); text = (ROOT / r.choice(["tests/matrix.wyv", "tests/product.wyv", "tests/scan.wyv", "examples/matmul.wyv"])).read_text()
    for _ in range(r.randint(0, 2)):
        words = [m for m in re.finditer(r"\b[a-z]\w*\b|[-+*<]|==|!=|&&|\|\||\b[0-9.]+f?\b", text) if m[0] not in ("return", "for", "if", "int", "float", "const")]; a, b = r.choice(words), r.choice(words)
        text = text[:a.start()] + b[0] + text[a.end():]
    if r.random() < .3: at = r.choice([m.end() for m in re.finditer(r"[;{]\n", text)]); text = text[:at] + "{ }\n" + text[at:]
    return text

def asking(seed):
    """Methods with another way for some CPUs, which does the same or not quite"""
    r = random.Random(seed); cpus = ["x86_64", "avx2", "bmi2", "avx512f", "avx512bw", "avx512vl", "znver3", "znver4", "znver5", "icelake_server", "arm64", "sme", "sme2", "apple_m1", "apple_m4"]
    plain = ["return x;", "return x + 1;", "return (x + 1);", "int r = x + 1; return r;", "int s = 0; for (UInteger i = 0; i < n; i++) { s += a[i]; } return s;", "Int64 s = 0; for (UInteger i = 0; i < n; i++) { s += (Int64)a[i]; } return (int)s;",
             "a[0] = x; return x;", "if (x > 1) { a[1] = 2; } return x;", "UInteger k = 0; for (UInteger i = 0; i < n; i++) { if (a[i] > 0) { a[k] = a[i]; k += 1; } } return (int)k;", "return [A twice:x];", "return y;", "return x + (int)n;", "int b[4]; b[0] = x; return b[0];"]
    def ask(deep):
        a = r.choice(plain); b = a if r.random() < .7 else r.choice(plain); all_of = ", ".join(r.sample(cpus, r.choice([1, 1, 2, 3])) + (["tested"] if r.random() < .25 else []))
        if deep and r.random() < .3: b = ask(0)
        if r.random() < .15: a = f"{{ {a} }}"
        return f"if ({'!' if r.random() < .2 else ''}@available({all_of})) {{ {a} }} else {{ {b} }}"
    each = [f"+ (int)f{i}:(int)x in:(int *)a count:(UInteger)n" for i in range(r.choice([1, 1, 2]))]
    return "\n".join(["@interface A", "+ (int)twice:(int)x;", *(f"@bounds(a: n)\n{h};" for h in each), "@end\n@implementation A\n+ (int)twice:(int)x { return x * 2; }",
                      *(f"{h}\n{{\n    {'int x2 = x; ' if r.random() < .2 else ''}{ask(1)}\n}}" for h in each), "@end\nint main(void) { return 0; }\n"])

def functions_of(text):
    """What comes of each function, by its name"""
    parts = (p.split(b"\n", 1) for p in re.split(rb"(?:\A|\n)== ", text.rstrip(b"\n"))[1:])
    return {p[0]: p[1] if len(p) > 1 else b"" for p in parts}

def written():
    files = sorted(p for d in ("tests", "examples", "bench") for p in (ROOT / d).rglob("*.wyv") if not {"invalid", "planned"} & set(p.parts))
    small = [t for f in [*sorted((ROOT / "selfhost").glob("aimed*.txt")), ROOT / "selfhost/small.txt"] for t in f.read_text().rstrip("\n").split("\n//////// \n")]
    return files, small + [made(i) for i in range(200)] + [looping(i) for i in range(100)] + [kernels(i) for i in range(100)] + [turned(i) for i in range(100)] + [asking(i) for i in range(150)]

def apart(got, there, what, f, mine):
    """The first difference between two versions of the functions of a file, if there is one, and how many are not left for later"""
    done = 0
    for x, right in there.items():
        own = got.get(x, b"nothing")
        if own == b"later": continue
        if own != right:
            a, b = own.split(b"\n"), right.split(b"\n"); at = next((k for k in range(min(len(a), len(b))) if a[k] != b[k]), min(len(a), len(b)))
            shown = lambda x: b" / ".join(x[max(0, at - 5):at + 4]).decode()[:500]
            return f"line {at + 1} of {what} of {x.decode()} in {f}\n  Wyve:   {shown(a)}\n  Rattle: {shown(b)}\n{mine.stderr.decode()[-300:]}", 0
        done += 1
    return None, done

def held(n, files, d):
    """What is different in these files, and how many programs, functions, and functions with a mistake there are"""
    folder = Path(d) / f"out{n}"; folder.mkdir(); programs = functions = wrong = checked = kernels = emitted = 0
    subprocess.run([DUMP, "typed", str(folder), *map(str, files)], check=True, timeout=600)
    for i, f in enumerate(files):
        before, after = folder / f"{i}.typed.before", folder / f"{i}.typed.after"
        if not before.exists(): continue
        mine = subprocess.run([FUNS, f"--kernels={i}", str(before), str(after)], capture_output=True, timeout=600)
        made, _, texts = mine.stdout.partition(b"== for LLVM\n")
        got, there = made.rstrip(b"\n").split(b"\n"), (before.read_bytes().rstrip(b"\n") + b"\n" + after.read_bytes()).rstrip(b"\n").split(b"\n")
        if got != there:
            at = next((k for k in range(min(len(got), len(there))) if got[k] != there[k]), min(len(got), len(there)))
            shown = lambda x: b" / ".join(x[max(0, at - 5):at + 4]).decode()[:500]
            return f"line {at + 1} of what comes out of {f}\n  Wyve:   {shown(got)}\n  Rattle: {shown(there)}\n{mine.stderr.decode()[-300:]}", (0,) * 6
        text = b"\n" + after.read_bytes().partition(b"== whole\n")[0]; programs += 1; functions += text.count(b"\n== ") - text.count(b"\n== kernel "); kernels += text.count(b"\n== kernel "); wrong += text.count(b"\nwrong ")
        mine = subprocess.run([FUNS, "--check", str(before)], capture_output=True, timeout=600); got, there = functions_of(mine.stdout), functions_of(text.partition(b"\n== kernel ")[0])
        other, n = apart(got, there, "what the check makes", f, mine); checked += n
        if other: return other, (0,) * 6
        # the text for LLVM. The number says for what machine
        text = folder / f"{i}.typed.text"; mine = subprocess.run([FUNS, f"--emit={i}", str(after)], capture_output=True, timeout=600)
        other, n = apart(functions_of(mine.stdout + texts), functions_of(text.read_bytes()), "the text for LLVM", f, mine); emitted += n
        if other: return other, (0,) * 6
        before.unlink(); after.unlink(); text.unlink()
    return None, (programs, functions, wrong, checked, kernels, emitted)

def files_of(text):
    """What is said of each file, by its path"""
    parts = (p.split(b"\n", 1) for p in re.split(rb"(?:\A|\n)@@ ", text)[1:])
    return {p[0].decode(): p[1].rstrip(b"\n") if len(p) > 1 else b"" for p in parts}

def whole(files):
    """The same for the whole way, from the files on, and for the messages: what is different, if anything is"""
    texts = str(ROOT / "rattle/wyve/src/sources")
    return compared(files, [FRONT, texts], [DUMP, "checked"]) or compared(files, [FRONT, texts, "--said"], [DUMP, "said"])

def compared(files, one, other):
    mine, theirs = (files_of(subprocess.run([*c, *map(str, files)], capture_output=True, timeout=600).stdout) for c in (one, other))
    for f in map(str, files):
        got, there = mine.get(f, b"nothing"), theirs.get(f)
        if there is None: return f"the one in Rattle says nothing of {f}"
        if got != there:
            a, b = got.split(b"\n"), there.split(b"\n"); at = next((k for k in range(min(len(a), len(b))) if a[k] != b[k]), min(len(a), len(b)))
            shown = lambda x: b" / ".join(x[max(0, at - 5):at + 4]).decode()[:500]
            return f"line {at + 1} of what comes of {f}\n  Wyve:   {shown(a)}\n  Rattle: {shown(b)}"
    return None

with tempfile.TemporaryDirectory() as d:
    files, small = written(); total = [0] * 6
    for i, t in enumerate(small):
        f = Path(d) / f"small{i}.wyv"; f.write_text(t, newline=""); files.append(f)
    if sys.argv[1] != "-":
        with ThreadPoolExecutor(4) as pool:
            for other, seen in pool.map(lambda n: held(n, files[n::len(files) // EACH + 1], d), range(len(files) // EACH + 1)):
                if other: sys.exit(other)
                total = [a + b for a, b in zip(total, seen)]
        print(f"{total[0]} programs with {total[1]} functions and {total[4]} kernels, the same; {total[2]} have a mistake. {total[3]} are checked in Wyve, and the text of {total[5]} is written there")
    if FRONT:
        with ThreadPoolExecutor(4) as pool:
            seen = list(pool.map(lambda n: whole(files[n * 20:n * 20 + 20]), range((len(files) + 19) // 20)))
        for other in seen:
            if other: sys.exit(other)
        print(f"{len(files)} programs go the whole way, from the file on, and come out the same")
