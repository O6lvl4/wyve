"""Holds what is written in Wyve here against the compiler in Rattle: both print what they make of a text, and it has to be the same.

    wyvec exe selfhost/tokens.wyv -o tokens        the same for exprs.wyv, and rattle/dump, built as rattle/wyvec is
    python3 selfhost/compare.py tokens exprs dump [SEED [HOW MANY BROKEN TEXTS]]
"""
import random, re, subprocess, sys, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TOKENS, EXPRS, DUMP = (str(Path(p).resolve()) for p in sys.argv[1:4])
R = random.Random(int(sys.argv[4]) if len(sys.argv) > 4 else 1)
MANY = int(sys.argv[5]) if len(sys.argv) > 5 else 6000

# what is put into a text to break it
BITS = ["'","\\","\"","@","@\"","/*","*/","//","#","#import ","#import \"a\"","#pragma mark x","#pragma x","#define N","#if","@[","@{","@(","@'","@1","@YES","@symbol(\"a","@link(\"b\")","0x","0x1.8p1","0x1p","1e","1e+","08","0777","1.5f","2ull","2abc","usize","é","'é'","'\\é'","'\\n'","''","'''","'a","\\q","$","a$b","\t","\r","…","\n","`","~","?",".5",".","..","<<=","&&","|=","^=","0x1.p-3f","0xffffffffffffffff","0x1ffffffffffffffff","18446744073709551615","18446744073709551616","01777777777777777777777","02777777777777777777777","1e400","1e-400","1e39f","3.4028235e38f","3.4028236e38f","@\"a\" @\"b\"","@\"\\n\\0\\\"x\"","@\"é\\t\""]

def number():
    """A number as somebody might write it, or nearly."""
    k=R.randrange(7); d=lambda n:"".join(R.choice("0123456789") for _ in range(n)); h=lambda n:"".join(R.choice("0123456789abcdefABCDEF") for _ in range(n))
    e=lambda m:R.choice(["","e%d"%R.randint(-m,m),"E+%d"%R.randint(0,m)])
    if k==0: return d(R.randint(1,21))+R.choice(["","u","UL","LLU","lu","x","_"])
    if k==1: return d(R.randint(1,20))+"."+d(R.randint(0,20))+e(330)
    if k==2: return d(R.randint(1,12))+"."+d(R.randint(0,12))+e(46)+R.choice("fF")
    if k==3: return "0x"+h(R.randint(0,18))+R.choice(["","u","L","g"])
    if k==4: return "0x"+h(R.randint(0,9))+"."+h(R.randint(0,9))+R.choice(["","p%d"%R.randint(-1100,1100),"P+%d"%R.randint(0,140),"p"])+R.choice(["","f","F","z"])
    if k==5: return "0"+"".join(R.choice("01234567") for _ in range(R.randint(1,23)))
    return R.choice(["1","9007199254740993","0.1","8388608.5","16777217"])+e(320)+R.choice(["","f"])

def broken(texts):
    """A few numbers, or a part of a program with something in it that should not be."""
    if R.randrange(3) == 0: return " ".join(number() for _ in range(R.choice([1, 1, 6])))
    s = R.choice(texts); a = R.randrange(max(1, len(s))); t = s[a:a + R.randint(1, 900)]
    for _ in range(R.randint(1, 3)):
        j = R.randrange(len(t) + 1); w = R.random()
        t = t[:j] + R.choice(BITS) + t[j:] if w < .7 else t[:j] + t[j + R.randint(1, 4):] if w < .9 else t[:j] + R.choice(BITS)
    return t

TYPES = {"Array": "int", "MutableArray": "int", "Dictionary": "String *, int", "MutableDictionary": "int", "Set": "String *", "MutableSet": "String *"}

def giving():
    """A program in which variables are given arrays, dictionaries and sets, in right and wrong ways: what the names are changed for."""
    c = R.choice; names = ["a", "b", "c"]; kind = c(["Array", "Array", "Dictionary", "Set"]); inner = c([TYPES["Mutable" + kind], "Array<int> *", "Array<Array<int> *> *"])
    x = lambda: c(names); ty = lambda: f"{c(['Mutable', 'Mutable', 'Mutable', ''])}{kind}{c([f'<{inner}>', f'<{inner}>', ''])} *"
    def value():
        return c([lambda: f"[Mutable{kind} {kind.lower()}]", lambda: f"[Mutable{kind}<{inner}> {kind.lower()}]", lambda: f"[[Mutable{kind} alloc] init]", lambda: f"[Mutable{kind} new]", x, x, lambda: f"[{x()} mutableCopy]",
            lambda: f"[{x()} copy]", lambda: "[@[@1, @2] mutableCopy]", lambda: "@[1, 2]", lambda: '@{@"k": @1}', lambda: f"[T made:{x()}]", lambda: f"[T made:{x()} by:{x()}.count]", lambda: f"{x()}.xs", lambda: f"p.{x()}",
            lambda: f"{x()}[0]", lambda: f"{x()}.count > 1 ? {x()} : {x()}", lambda: f"[{x()} subarrayWithRange:MakeRange(0, 1)]", lambda: f"[{c(['Array', 'MutableArray', 'Set', 'MutableSet'])}{c(['', '<int>'])} {c(['arrayWithObject', 'arrayWithObjects', 'arrayWithArray', 'setWithObject', 'setWithObjects', 'setWithArray', 'arrayWithObjects'])}:{c(['1', '1, nil', '1, 2, nil', '1, 2', 'nil', x(), '[MutableArray arrayWithObject:3], nil', '(1, 2), nil', 'x count:3'])}]"])()
    def line(deep):
        v = x(); more = lambda: " ".join(line(deep + 1) for _ in range(R.randint(1, 3))) if deep < 3 else "n += 1;"
        return c([lambda: f"{ty()}{v} = {value()};", lambda: f"{ty()}{v} = {value()};", lambda: f"{v} = {value()};", lambda: f"{v} = {value()};", lambda: f"{v} = {value()};", lambda: f"{{ {more()} }}", lambda: f"if (n > 1) {{ {more()} }} else {v} = {value()};",
            lambda: f"for (int i in {v}) {{ {more()} }}", lambda: f"for (int i in {v}) {x()} = {value()};", lambda: f"for ({ty()}{v} in {x()}) {{ {more()} }}", lambda: f"while (n) {{ {more()} }}", lambda: f"for (; n; {v} = {value()}) {{ n -= 1; }}", lambda: f"void (^f)(void) = ^{{ {more()} }};",
            lambda: f"g(&{v});", lambda: f"[{v} addObject:n];", lambda: f"n = {v}.count;", lambda: f"n ? {v} : {x()};", lambda: f"do {v} = {value()}; while (n);", lambda: f"p.{v} = {value()};", lambda: f"@autoreleasepool {{ {more()} }}", lambda: f"switch (n) {{ case 1: {v} = {value()}; break; default: {more()} }}",
            lambda: f"String *{c(['', 'const '])}s = @\"x\";", lambda: f"{c(['WYVString *t;', 'WYVObject *o;', 'WYV_ENUM(int, A);', 'WYVProgram;', 'WYV_ASSUME_NONNULL_END', 'WYVOther x;', 'UInteger m = UIntegerMax;', 'Integer k = IntegerMin;', 'UInt64 w;', 'Set.x = Object: n;', '_Nullable int q;'])}"])()
    body = " ".join(line(0) for _ in range(R.randint(2, 9)))
    head = c(["int main(void)", f"+ (void)m:({ty()})a", f"- (instancetype)initWith:(nonnull {ty()})b and:({ty()}_Nullable)c", f"+ ({ty()})m:({ty()})a n:(int)b", "- (id)init", "+ (instancetype)made", "- (id)other"])
    return f"@interface T : Struct\n@property {ty()}xs;\n@end\n@implementation T\n{head}\n{{\n    {body}\n}}\n@end\n".replace("; ", c([";\n", "; "]))

def format():
    """A format, right or nearly."""
    piece = lambda: R.choice(["%", "%", "%%", "a: ", " ", "é"]) if R.random() < .3 else "%" + R.choice(["", "", "", "-", "0", "+", " ", "-0", "+ "]) + R.choice(["", "", "", "8", "12", "999", "1000", "0001000", "007"]) + R.choice(["", "", "", ".2", ".20", ".21", ".0021", "."]) + R.choice(["d", "i", "ld", "li", "lld", "lli", "zd", "zi", "zu", "lu", "u", "llu", "c", "f", "g", "x", "lx", "llx", "zx", "X", "lX", "llX", "zX", "@", "@", "@", "@", "s", "l", "q_x", "#x", ""])
    return "".join(piece() for _ in range(R.choice([1, 1, 1, 2, 3])))

def word(): return R.choice(["a", "b", "xs", "p", "Ball", "String", "Array", "MutableArray", "MutableString", "int", "BOOL", "long", "unichar", "bool", "short", "size_t", "true", "false", "super", "for", "Byte", "Dictionary", "Set", "UInt64", "Struct", "id"])

def type_of(deep=0):
    t = lambda: type_of(deep + 1) if deep < 3 else word()
    return R.choice([word, word, lambda: word() + " *", lambda: f"Array<{t()}> *", lambda: f"MutableArray<{t()}> *", lambda: f"Dictionary<{t()}> *", lambda: f"MutableDictionary<{word()}, {t()}> *", lambda: f"MutableDictionary<String *, {t()}> *", lambda: f"{R.choice(['Set', 'MutableSet'])}{R.choice(['', f'<{t()}>'])} *",
        lambda: f"const {t()}", lambda: f"{word()} {R.choice(['', '*'])}(^{R.choice(['', '', 'name'])})({R.choice(['void', '', t() + ', ' + t() + ' x', word() + ' *a'])})", lambda: "Node **", lambda: "3"])()

def expression(deep=0):
    """An expression, right or nearly."""
    c = R.choice; e = lambda: expression(deep + 1) if deep < 4 else c(["1", "a", "2.5", '@"s"', "0x10", "1.5f", "YES"]); v = lambda: c(["a", "xs", "p.q", "p.q.r", "self.t", "p.rows.lastObject", "p.firstObject.b"])
    many = lambda: ", ".join(e() for _ in range(R.randint(0, 3))) + c(["", "", "", ","])
    literal = lambda: f'@"{format()}"'
    dot = lambda: c(["", "", "", ".f", ".f.g", f"[{e()}]", f"[{e()}].h", f".k[{e()}]"])
    return c([lambda: f"{e()} {c(['+', '-', '*', '/', '%', '<', '<=', '>', '>=', '==', '!=', '&', '|', '^', '<<', '>>', '&&', '||', '=', '++', '--'])} {e()}", lambda: f"{e()} {c(['+', '-', '*', '/', '%', '<', '==', '&', '|', '&&', '||'])} {e()}", lambda: f"({e()})", lambda: f"({word()}){e()}", lambda: f"({word()} *){e()}{c(['', '.a'])}", lambda: f"((Add *){e()}){dot()}",
        lambda: f"{e()} ? {e()} : {e()}", lambda: f"{e()} ?: {e()}", lambda: c(["-", "+", "!", "~", "&", "++", "--", "await "]) + e(), lambda: v() + dot(), lambda: v() + dot() + dot(), lambda: f"{v()}[{e()}][{e()}]{dot()}", lambda: f"xs[{e()}:3]", lambda: f"@[{many()}]", lambda: "@{" + ", ".join(f"{c([e(), '1', chr(64) + chr(34) + 'k' + chr(34)])}: {e()}" for _ in range(R.randint(0, 3))) + "}",
        lambda: f"{c(['fma', 'fmaf', 'f', 'arc4random', 'arc4random_uniform'])}({many()}){dot()}", lambda: f"fma({e()}, {e()}, {e()})", lambda: "(Ball){" + c([many(), f".x = {e()}, .p = {{{many()}}}", f"{{{many()}}}, {{1}}", ".x 3"]) + "}", lambda: f"[{v()} {c(['count', 'go:' + e(), 'at:' + e() + ' by:' + e(), 'at:' + e() + ' :' + e(), 'at:' + e() + ':' + e(), 'if:3 for:2', '3'])}]{dot()}", lambda: f"[{e()} length]{dot()}",
        lambda: f"[[{word()} alloc] {c(['init', 'initWith:' + e(), 'go'])}]", lambda: f"[{word()} {c(['alloc', 'new', 'array', 'init'])}]", lambda: f"[{c(['Array', 'MutableArray', 'MutableArray<int>', 'Array<int>', 'Array<String *>'])} {c(['arrayWithLength:' + e(), 'array', 'x'])}]", lambda: f"[p.xs[{e()}]{c(['', '[2]', '.q', '.q[3]'])} go]",
        lambda: f"[{c(['String', 'MutableString', 'Other'])} stringWithFormat:{c([literal, literal, literal, v])()}{c(['', ', ' + e(), ', ' + e() + ', ' + e(), ', a'])}]{dot()}", lambda: f"[s {c(['stringByAppendingFormat', 'appendFormat'])}:{c([literal, literal, v])()}{c(['', ', ' + e()])}]",
        lambda: f"[{c(['xs', '[xs copy]'])} {c(['sortUsingSelector', 'sortedArrayUsingSelector', 'keysSortedByValueUsingSelector'])}:{c(['@selector', '@selector', '@selector', 'x', '@other'])}({c(['compare:', 'compare:', 'caseInsensitiveCompare:', 'other:', 'compare'])})]{dot()}", lambda: f"[p respondsToSelector:{c(['@selector(play:to:)', '@selector()', '@selector(3)', '@selector(a:', 'x', '@selector(b)'])}]",
        lambda: f"^{c(['', '', 'int ', 'Node *'])}{c(['', '(void)', '()', f'({word()} a, Ball *b)', '(int a, Dictionary *bindings)', '(Dictionary *b)'])} {{ return {e()}; {c(['', '{ }', '@{1: 2};'])} {c(['}', '}', '}', ''])}", lambda: "sizeof(xs) / sizeof(xs[0])", lambda: "sizeof(xs) / sizeof(*xs)", lambda: c(["sizeof(xs) / sizeof(ys[0])", "sizeof(int)", "sizeof(xs) / sizeof(xs[1])"]), lambda: "@available(znver4)", lambda: c(["", ")", "@interface", ";", "x"])])()

def same(what, files, *how, part="tokens"):
    mine, theirs = (subprocess.run([*tool, *how, *map(str, files)], capture_output=True, timeout=300) for tool in ([EXPRS if part == "exprs" else TOKENS], [DUMP, part]))
    if mine.returncode: sys.exit(f"{what}: mine stopped with {mine.returncode}: {mine.stderr.decode()[-300:]}")
    a, b = mine.stdout.split(b"\n"), theirs.stdout.split(b"\n")
    for i, (x, y) in enumerate(zip(a, b)):
        if x != y:
            file = next((l for l in reversed(a[:i + 1]) if l.startswith(b"== ")), b"?").decode()
            sys.exit(f"{what}: {file}\n  Wyve:   {x.decode()[:600]}\n  Rattle: {y.decode()[:600]}")
    if len(a) != len(b): sys.exit(f"{what}: one says more than the other")
    wrong = [l.split(b" wrong ", 1)[1] for l in a if b" wrong " in l]; kinds = {re.sub(rb"`[^`]*`", b"`", l) for l in wrong}
    print(f"{what}: {len(files)} files, {len(a)} lines, the same; {len(wrong)} with a mistake, of {len(kinds)} kinds")

programs = sorted(p for d in ("tests", "examples", "bench") for p in (ROOT / d).rglob("*.wyv"))
same("programs", programs)
same("programs, with the names", programs, "--names")
same("programs, for 32 bits", programs, "--names", "--narrow", "--own", "Object", "--own", "Set")
same("an expression and a type from each token", programs, part="exprs")
same("the library", sorted((ROOT / "rattle/wyve/src/sources").rglob("*.wyv")), "--inside")
with tempfile.TemporaryDirectory() as d:
    texts = [p.read_text() for p in programs]; files = []
    for i in range(MANY):
        files.append(Path(d) / f"{i}.wyv"); files[-1].write_text(broken(texts), newline="")
    made = []
    for i in range(MANY):
        made.append(Path(d) / f"made{i}.wyv"); made[-1].write_text(giving(), newline="")
    same("variables given another array", made, "--names")
    same("the same from each token of these", made, part="exprs")
    exprs = []
    for i in range(MANY):
        exprs.append(Path(d) / f"expr{i}.wyv"); exprs[-1].write_text(";\n".join(R.choice([expression, expression, type_of])() for _ in range(8)) + "\n", newline="")
    same("expressions and types, from each token", exprs, part="exprs")
    same("the same from each token of broken texts", files, part="exprs")
    same("broken texts", files); same("broken texts, with the names", files, "--names"); same("broken texts of the library", files, "--inside")
