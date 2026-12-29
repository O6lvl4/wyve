#!/usr/bin/env python3
"""Hold parser.wyv against the parser of wyvec, which is in Lean. Both read an expression, then
the statements up to a `}`, and then all to the end of the file, from every token on, of every .wyv file of the repository and of texts
put together at random.

    python3 experiment/selfhost/compare_trees.py [how many random texts] [seed]"""
import concurrent.futures as cf, random, subprocess, sys, tempfile
from pathlib import Path

HERE, ROOT = Path(__file__).resolve().parent, Path(__file__).resolve().parents[2]
WYVEC = ROOT / "lean/.lake/build/bin/wyvec"
WORDS = ["x", "y", "Ball", "int", "float", "WYVUInt64", "WYVUInteger", "WYVInteger", "WYVInt32", "char", "size_t", "void", "for", "in", "YES", "NO", "true", "false", "fma", "alloc", "WYVArray", "arrayWithLength", "self", "bool", "double", "BOOL",
         "WYVByte", "WYVInt64", "short", "long", "unsigned", "return", "const", "if", "else", "while", "shuffle", "break", "continue", "out", "inout", "oneway", "bycopy", "byref", "goto", "sizeof", "extern", "struct", "alloc", "init", "new", "super", "self", "nonnull", "_Nullable", "instancetype", "id", "initWithX", "__auto_type"]
PIECES = [*WORDS, "0", "7", "0x10", "1.5", "2.0f", '@"é"', '@""', *"+-*/%<>=(){}[];,:&|^!~.?", *"()[]:,.", "&&", "||", "==", "!=", "<=", ">=", "<<", ">>", "+=", "++", "--", "@try", "@protocol", "@[", "@{", "@end", '#import "a.wyv"', "\n"]
BINARY = ["+", "-", "*", "/", "%", "<", ">", "<=", ">=", "==", "!=", "&", "|", "^", "&&", "||", "<<", ">>"]

def format_of(r, e):
    """A format and what is given for it, mostly as much as it takes."""
    t = '@"' + "".join(r.choice(["a", "é", "\\n", "%d", "%zu", "%@", "%c", "%f", "%.2f", "%.0020f", "%.21f", "%%", "%", "%5d", "%-05i", "%+8.3f", "% x", "%0lX", "%llu", "%c", "%lld", "%zx", "%3c", "%.f", "%5@", "%z", "%-3", "%ll", "%1000d", "%01234567890123456789012x", "%lllu", "%u", "%zd", "%-5%", "%lf", "%5zu"][: 21 if r.random() < .8 else 34]) for _ in range(r.randint(0, 5))) + '"'
    n = sum(t.replace("%%", "").count(c) for c in ["%d", "%zu", "%@", "%c", "%f", "%.2f", "%.0020f", "%5d", "%-05i", "%+8.3f", "% x", "%0lX", "%llu", "%lld", "%zx", "%3c", "%5zu"]) + (r.random() < .1)
    return t, "".join(", " + (e() if r.random() < .7 else '@"b"') for _ in range(n))

def expression(r, depth):
    """Mostly right."""
    e = lambda: expression(r, depth - 1)
    name = lambda: r.choice(WORDS) if r.random() < .06 else r.choice(["x", "y", "ball", "Ball", "xs"])
    many = lambda least=0: ", ".join(e() for _ in range(r.randint(least, 3)))
    if depth <= 0: return r.choice([name, name, lambda: str(r.randrange(99)), lambda: "1.5", lambda: "2.0f", lambda: '@"a"', lambda: "YES", lambda: f"{name()}.{name()}"])()
    return r.choice([
        lambda: f"{e()} ?: {e()}", lambda: f"[[{r.choice(['Ball', 'T', 'int', name()])} alloc] {r.choice(['init', 'init', 'initWithX:' + e(), 'initWithX:' + e() + ' y:' + e(), name()])}]", lambda: f"[{r.choice(['super', 'self', name()])} {r.choice(['init', 'alloc', 'new', 'init:' + e()])}]",
        lambda: f"{name()}[{e()}][{e()}]{r.choice(['', '[' + e() + ']', '.' + name()])}", lambda: f"[{name()}[{e()}][{e()}] {name()}]",
        lambda: f"{e()} {r.choice(BINARY)} {e()}", lambda: f"{e()} {r.choice(BINARY)} {e()} {r.choice(BINARY)} {e()}", lambda: f"({e()})", lambda: f"{r.choice('-!~')}{e()}", lambda: f"{e()} ? {e()} : {e()}",
        lambda: f"({r.choice(['int', 'double', 'BOOL', 'long', name()])}){e()}", lambda: f"({name()}){{{many(1)}}}", lambda: f"({name()}){braces(r, depth - 1)}", lambda: f"{e()}{r.choice([chr(43) * 2, chr(45) * 2])}" if r.random() < .15 else e(), lambda: r.choice(["++", "&", "sizeof"]) + e() if r.random() < .15 else e(), lambda: f"{name()}({many()}{r.choice(['', '', ','])})", lambda: f"fma({e()}, {e()}, {e()})",
        lambda: f"{name()}[{e()}]{r.choice(['', '.' + name(), '.' + name() + '[' + e() + ']'])}", lambda: f"{name()}.{name()}[{e()}]", lambda: "[WYVString stringWithFormat:" + ("".join(format_of(r, e)) if r.random() < .95 else e()) + "]" + r.choice(["", "", ".length"]), lambda: f"[{r.choice([name(), 'int', '[a b]', '@\"t\"', name() + '[' + e() + ']', '(' + e() + ')'])} {name()}]{r.choice(['', '.' + name()])}",
        lambda: f"[{name()} {name()}:{e()}" + "".join(f" {r.choice([name(), ''])}:{e()}" for _ in range(r.randint(0, 3))) + "]", lambda: f"[WYVArray<{r.choice(['int', name()])}> arrayWithLength:{e()}]",
        lambda: "^" + r.choice(["", "int"]) + r.choice(["", "(void)", f"(int a, {name()} b)", "()"]) + "{ " + r.choice(["", "return x; ", "if (x) { y(); } ", "@{ } "]) + r.choice(["}", "}", ""]),
    ])()

def braces(r, depth):
    """What a struct is made of."""
    one = lambda: r.choice([lambda: expression(r, r.randint(0, 1)), lambda: braces(r, depth - 1) if depth > 0 else "{}", lambda: f".{r.choice(['x', 'y', 'int', 'for'][: 2 if r.random() < .9 else 4])} = {braces(r, depth - 1) if depth > 0 and r.random() < .3 else expression(r, 0)}"])()
    return "{" + ", ".join(one() for _ in range(r.randint(0, 3))) + r.choice(["", "", ","]) + "}"

def in_array(r, kind):
    """The type of an array in an array, and what is close to it."""
    if r.random() < .8: return f"WYVArray<{kind}> *"
    return r.choice([f"WYVArray<{kind}>", f"WYVMutableArray<{kind}> *", f"WYVDictionary<{kind}> *", f"WYVMutableDictionary<WYVString *, {kind}> *", f"WYVArray<WYVArray<{kind}> *> *", "WYVArray<long> *", "WYVArray<3> *", "WYVArray *", "WYVArray", f"Ball<{kind}> *"])

def statement(r, depth):
    e = lambda d=1: expression(r, r.randint(0, d))
    name = lambda: r.choice(WORDS) if r.random() < .04 else r.choice(["x", "y", "i", "xs", "d"])
    many = lambda n=3: " ".join(statement(r, depth - 1) for _ in range(r.randint(0, n)))
    body = lambda: statement(r, depth - 1) if r.random() < .4 else "{ " + many() + " }"
    change = lambda: r.choice([f"{name()}++", f"--{name()}", f"{name()} {r.choice(['=', '+=', '-=', '*=', '%=', '<<=', '>>=', '&=', '^=', '=='])} {e()}", f"{name()}[{e()}]{r.choice(['', '.' + name()])} {r.choice(['= ' + e(), '+= ' + e(), '++', '|= ' + e()])}", f"i = i + 1", "i++", "[a b]", "f(x)"])
    kind = r.choice(["int", "float", "WYVString", "Ball", name()])
    if r.random() < .25: kind = in_array(r, kind)
    listed = lambda: ", ".join(e() for _ in range(r.randint(0, 3))) + r.choice(["", "", ","])
    pairs = lambda: ", ".join(f'{r.choice([chr(64) + chr(34) + r.choice("abc") + chr(34), e()])}: {e()}' for _ in range(r.randint(0, 3))) + r.choice(["", ","])
    def log():
        t, more = format_of(r, e)
        return f"{r.choice(['WYVLog', 'WYVPrint', 'NSLog'][: 2 if r.random() < .95 else 3])}({t}{more});"
    key = lambda: r.choice(["", "", "WYVString *, ", "WYVString, ", "int, " if r.random() < .1 else ""])
    simple = [lambda: f"{r.choice(['int', 'float', 'double', 'BOOL', 'WYVByte', 'Ball', 'WYVString *', kind])} " + ", ".join(r.choice([name(), name(), f"{name()} = {e()}", f"{name()} = {braces(r, 2)}", f"*{name()} = {e()}", f"*{name()}" if r.random() < .3 else name()]) for _ in range(r.randint(1, 3))) + ";",
        lambda: f"WYVMutableArray<{kind}> *{name()}" + r.choice([";", " = " + r.choice(["[[WYVMutableArray alloc] init];", f"[[WYVMutableArray<{r.choice([kind, 'int'])}> alloc] {r.choice(['init', 'initWithCapacity:' + e(), 'array', 'new'])}];", "[WYVMutableArray new];", "[WYVMutableArray array];", "[[WYVMutableArray new] init];", f"[[WYVMutableArray alloc {name()}] init];"])]),
        lambda: f"{r.choice(['WYVMutableDictionary', 'WYVMutableDictionary', 'WYVDictionary'])}<{key()}{kind}> *d = " + r.choice([f"[[WYVMutableDictionary<{key()}{r.choice([kind, 'int'])}> alloc] {r.choice(['init', 'new', name()])}];", "[[WYVMutableDictionary alloc] init];", f"[WYVMutableDictionary {r.choice(['new', 'dictionary', 'alloc', 'init'])}];", "[[WYVMutableDictionary dictionary] init];", "@{" + pairs() + "};", f"[x {name()}];"]),
        lambda: r.choice(["goto x;", "@try { }", "@throw x;", "@finally { }", "@other;"]) if r.random() < .2 else "x++;", lambda: change() + ";", lambda: f"{r.choice(['int', 'BOOL', 'WYVUInteger', 'long'])} {name()} = {e()}" + r.choice(["", f", {name()} = {e()}", f", *{name()} = {e()}"][: 2 if r.random() < .9 else 3]) + ";", lambda: f"return{r.choice(['', ' ' + e(2)])};", lambda: r.choice(["break;", "continue;", ";", "else x++;"]),
        lambda: f"{r.choice(['', '', 'const ', 'static const ', 'static '])}{r.choice([kind, 'int', 'Ball'])} " + ", ".join(r.choice([lambda: f"{name()} = {e()}", lambda: f"{name()}[{r.choice(['', '2', '3', e()])}]" + r.choice(["", " = {" + ", ".join(r.choice([e(), "{" + e() + ", 1}"]) for _ in range(r.randint(0, 3))) + r.choice(["", ","]) + "}"]), lambda: f"*{name()} = {e()}"][: 2 if r.random() < .95 else 3])() for _ in range(r.randint(1, 3))) + ";",
        lambda: "const " + r.choice(["x = 1;", "{ }", "int x;", "int x = 1, y;", "Ball x, y = 1;", "WYVString *s;", "WYVString *s = a, *t;", "Ball Ball;", "for (;;) { }", "switch (x) { }", f"WYVString s = {e()};", f"WYVString *s = {e()};", f"WYVString *const s = {e()};", f"WYVArray<int> *xs = @[1, 2];", "const int x = 1;", "WYVArray<int> *xs = f;", "[a b];", "WYVMutableArray<int> *xs = [WYVMutableArray<int> array];"]), lambda: f"{kind} {name()}[{e()}];", lambda: f"{kind} *{name()} = {e()};", lambda: f"Ball {name()} = {r.choice([e(), '{' + e() + ', ' + e() + '}'])};", log, log,
        lambda: f"WYVArray<{kind}> *{name()} = {r.choice([e(), '@[' + listed() + ']'])};", lambda: f"WYVMutableArray<{kind}> *{name()} = " + r.choice([f"[WYVMutableArray<{r.choice([kind, kind, 'int'])}> {r.choice(['array', 'arrayWithCapacity:' + e(), name()])}]", f"[@[{listed()}] {r.choice(['mutableCopy', name()])}]", e(), "@[1]"]) + ";",
        lambda: f"WYVDictionary<{kind}> *d = {r.choice(['@{' + pairs() + '}', e()])};", lambda: f"WYVMutableDictionary<{kind}> *d = " + r.choice([f"[@{{{pairs()}}} {r.choice(['mutableCopy', name()])}]", f"[WYVMutableDictionary<{r.choice([kind, kind, 'int'])}> {r.choice(['dictionary', 'dictionary', name()])}]", "@{}"]) + ";", lambda: f"{name()}{r.choice([' ', ';', ' x'])};"]
    sets = lambda: r.choice(["=", "=", "+=", "*=", "|=", "%="])
    left = lambda: r.choice([name(), name(), f"{name()}.{name()}", f"{name()}[{r.choice(['1', 'i + 1', 'i', e(), 'i][2', 'f(x)'])}]", f"{name()}[i].{name()}", e()])
    rows = lambda d: "{" + ", ".join(rows(d - 1) if d > 0 and r.random() < .9 else e() for _ in range(r.randint(0, 3))) + r.choice(["", "", ","]) + "}"
    block = lambda: r.choice(["^(int a, int b) { return a; }", "^{ }", name(), "^int (int a) { return a; }", e()])
    simple += [lambda: f"{left()} = " + "".join(f"{left()} {sets()} " for _ in range(r.randint(0, 2))) + f"{e()};", lambda: ", ".join(change() for _ in range(r.randint(1, 3))) + ";", lambda: f"{r.choice(['int', 'Ball', 'float', 'WYVString *'])} {name()} = {left()} {sets()} {e()}" + r.choice(["", f", {name()} = {left()} = {e()}"]) + ";",
        lambda: f"{r.choice(['int', 'Ball', 'WYVString *'])} {name()}" + "".join(f"[{r.choice(['2', '3', e(), ''])}]" for _ in range(r.randint(2, 3))) + r.choice(["", "", " = {0}", " = " + rows(1), " = " + rows(2), " = 1"]) + r.choice(["", f", {name()}"]) + ";",
        lambda: f"{r.choice(['', '', 'const '])}__auto_type {name()} = {e()};", lambda: f"{r.choice(['', 'const '])}{r.choice(['int', 'void', 'Ball', name()])} (^{r.choice([name(), name(), ''])})({r.choice(['', 'void', 'int, int', 'int a, Ball b', 'int *'])}) {r.choice(['', name() + ' '])}{r.choice(['= ' + block(), '= ' + block(), ''])};",
        lambda: f"Ball *{name()} = {r.choice(['[[Ball alloc] init]', '[Ball new]', '[[Ball alloc] initWithX:3].x', '[[T alloc] init]', '[T new]'])};", lambda: r.choice(["self = [super init];", f"_x = {e()};", "self = nil;"])]
    if depth <= 0: return r.choice(simple)()
    def switch():
        cases = "".join(r.choice([f"case {r.choice([str(r.randrange(4)), chr(39) + 'a' + chr(39), '-1', '0x1', '~1', '1 ^ -1', e()])}: ", f"case {r.randrange(4)}: ", "default: " if r.random() < .4 else "case 7: "]) + r.choice(["", many(2) + " break; ", many(2) + " break; ", many(1) + " return 1; ", "{ " + many(1) + " break; } ", many(2)]) for _ in range(r.randint(0, 4)))
        return f"switch ({e()}) {{ {cases}}}"
    start = lambda: r.choice(["", "int i = 0", "WYVUInteger i = 0", "WYVUInteger i = 3", "WYVUInteger i = 0, j = 1", change(), change() + ", " + change()])
    test = lambda: r.choice(["", e(), "i < n", "i < n", "i + 4 < n", "i + 18446744073709551615 < n", "i + 18446744073709551613 < xs.count"]); step = lambda: r.choice(["", "i++", "i++", "++i", "i = i + 1", "i += 1", "i += i + 1", "i--", change(), change() + ", " + change()])
    return r.choice(simple[:3] + [lambda: f"if ({e()}) {body()}" + r.choice(["", " else " + body(), " else " + body()])] * 2 + [lambda: f"for ({start()}; {test()}; {step()}) {body()}"] * 4 + [switch] * 4 + [lambda: f"while ({r.choice([e(), str(r.randrange(3))])}) {body()}", lambda: f"do {body()} while ({r.choice([e(), e(), str(r.randrange(2)), chr(33) + e(), chr(126) + e()])});", lambda: f"if ({r.randrange(2)}) {body()}", lambda: r.choice(["if (self = [super init])", "if ((self = [super init]))", "if ((self = [super init])", f"if (({e()}))", f"if ({name()} = {e()})", f"if (self == {e()})"]) + " " + body() + r.choice(["", " else " + body()]), lambda: f"for (WYVUInteger i; i < {e()}; i++) {body()}", lambda: f"@autoreleasepool {{ {many()} }}", lambda: f"{{ {many()} }}",
        lambda: f"for ({kind} {name()} in {r.choice([name(), name() + '.' + name(), '@[' + listed() + ']', '[T f]', '[' + name() + ' a:' + e() + ']', '[a b].' + name(), '@[' + listed() + '].' + name()])}) {body()}"])()

def module(r):
    """What is in a file, mostly right."""
    odd = lambda p=.03: r.random() < p
    name = lambda: r.choice(WORDS) if odd() else r.choice(["x", "y", "n", "xs", "Ball", "count"])
    word = lambda: r.choice(["int", "int", "float", "WYVUInt64", "BOOL", "Ball", "WYVString"]) if not odd(.06) else r.choice([*WORDS, "WYVDictionary", "_Bool"])
    some = lambda f, a, b, s=", ": s.join(f() for _ in range(r.randint(a, b)))
    block = lambda: f"{r.choice(['void', 'int', word()])} (^{'x' if odd() else ''})({r.choice(['void', '', some(lambda: word() + r.choice(['', ' a', ' b', ' *' if odd(.1) else '']), 0, 3)])})"
    type = lambda: r.choice([word, word, lambda: f"{r.choice(['WYVArray', 'WYVMutableArray', 'WYVMutableDictionary'])}<{in_array(r, word())}> *", lambda: "nonnull " + word() + " *", lambda: "nullable WYVString *", lambda: word() + " * _Nullable", lambda: word() + " *", lambda: "const " + word() + r.choice([" *", " *", ""]), block, lambda: r.choice(["", "", "const "]) + f"{r.choice(['WYVArray', 'WYVMutableArray', 'WYVMutableDictionary'])}<{r.choice(['', '', '', 'WYVString *, ', 'WYVString, '])}{word()}>{'' if odd() else ' *'}"])()
    param = lambda: f"({'@noalias ' if odd(.2) else ''}{'@other ' if odd(.01) else ''}{type()}){name()}"
    def signature():
        ret = r.choice(["void", "int", "instancetype", "id", "nonnull instancetype", "WYVString * _Nonnull", word(), word() + " *", f"WYVArray<{word()}> *", f"WYVArray<{in_array(r, word())}> *"])
        return f"{r.choice('++-')} ({ret}){r.choice(['f', 'go', 'sum', 'in', 'for', 'init', 'initWithX'])}" + (":" + param() + "".join(f" {r.choice(['with', 'of', ''])}:{param()}" for _ in range(r.randint(0, 2))) if r.random() < .7 else "")
    def contract():
        n = lambda: str(r.choice([1, 2, 4, 8, 16, 1024] if not odd(.1) else [0, 3, 9, 64, 101, 2048, 67108864, 67108865]))
        k = r.choice(["effect", "vectorize", "bounds", "limit", "peak", "profile", "outer", "product", "scan", "transpose"] if not odd() else ["other", "property", "noalias", "class"])
        inside = {"effect": lambda: some(lambda: f"{r.choice(['reads', 'writes']) if not odd() else name()}({some(name, 0, 2)})", 1, 2), "bounds": lambda: some(lambda: f"{name()}: {name()}{r.choice(['', '', ' * ' + name()])}", 1, 2), "limit": lambda: some(lambda: f"{name()}: {n()}", 1, 2),
                  "vectorize": lambda: ", ".join(r.sample(["require", f"width: {n()}", f"interleave: {n()}", "require" if odd(.2) else "width: 4", "other" if odd(.1) else "require"], r.randint(1, 3)) + ([] if odd(.2) else [])), "peak": lambda: f"{n()}%{r.choice(['', f', at: {n()}', f', at: {r.choice([1, 0, 67108864, 67108865, 100000000])}', f', {name()}: 4' if odd(.2) else ''])}",
                  "profile": lambda: "airborne" if not odd(.1) else name()}.get(k, lambda: ("require" if not odd(.1) else name()) + (r.choice(["", f", threads: {n()}", f", threads: {r.choice([0, 1, 7, 8, 9])}", f", {name()}: 2" if odd(.2) else ""]) if k == "product" or odd(.1) else r.choice(["", ", near", f", {name()}" if odd(.2) else ""]) if k == "scan" else ""))()
        return f"@{k}({inside}) "
    contracts = lambda: "".join(contract() for _ in range(r.choice([0, 0, 0, 1, 1, 2, 3])))
    fields = lambda: f"{word()}{' *' if odd() else ''} {some(lambda: r.choice('abcdefgh'), 1, 2)};"
    enumeration = lambda: "{ " + some(lambda: r.choice(["A", "B", "C", "D", "E", "F", "G", "H"]) + r.choice(["", "", f" = {expression(r, 1)}"]), 0 if odd(.1) else 1, 3) + r.choice(["", ","]) + " }"
    head = lambda: r.choice(["", " E", " E : int", " : int", " : long" if odd(.1) else ""])
    def other():
        return r.choice([lambda: ";", lambda: f"@class {some(name, 1, 2)};", lambda: "#pragma mark - x\n",
            lambda: f"{r.choice(['const ', 'const ', 'static const ', 'static ' if odd(.2) else 'const '])}{word()} {some(lambda: r.choice('ABCDEFGHIJK') + ('[2]' if odd() else '') + (' = ' + expression(r, r.randint(0, 2)) if not odd() else '(int x)'), 1, 2)};", lambda: f"{word()} const K = {expression(r, 0)};",
            lambda: f"typedef struct{r.choice(['', ' S'])} {{ {some(fields, 0 if odd(.1) else 1, 3, ' ')} }} {r.choice(['P', 'Q', 'R', 'S'])};", lambda: f"typedef WYV_ENUM({'int' if not odd() else word()}, {name()}) {enumeration()};", lambda: f"typedef enum{head()} {enumeration()} {name() if not odd(.1) else ''};", lambda: f"enum{head()} {enumeration()};",
            lambda: f"typedef {word()} {r.choice([name(), name(), '* ' + name() if odd(.2) else name()])};", lambda: f"typedef {word()} (^{name() if not odd() else ''})({some(word, 0, 2)});", lambda: "typedef NS_ENUM(int, X) { A };" if odd(.2) else ";"])()
    between = lambda: other() + " " if odd(.12) else ""
    T = lambda: r.choice(["T", "U", "V", "W", "Ball", "Cube"])
    struct = lambda: f"@interface {T()} : {'WYVStruct' if not odd() else name()}\n" + ("{ int x; }" if odd() else "") + some(lambda: between() + r.choice([lambda: f"@property {r.choice(['', '(nonatomic) ', '(nonatomic, assign) ', '(nonnull) ', '(nonatomic, nullable) ', '(readonly)' if odd(.1) else '', '(strong)' if odd(.1) else '', '(3)' if odd(.1) else ''])}{fields()}"] * 2 + [lambda: contracts() + signature() + ";"])(), 1, 4, "\n") + "\n@end"
    plain = lambda: f"@interface {T()}{r.choice(['', '', '', ' ()', ' (Name)' if odd(.1) else ''])}\n" + some(lambda: between() + contracts() + signature() + ";", 0, 3, "\n") + ("@property int q;" if odd() else "") + (contract() if odd() else "") + "\n@end"
    synthesized = lambda: f"@synthesize {some(lambda: r.choice(['a', 'b', 'a = _a', 'b = _b', 'a = b', 'c = _c', name(), 'a = ' + name()]), 1, 3)}{r.choice([';', ';', ';', ''])}\n"
    body = lambda: "{ " + some(lambda: r.choice(["[self f];", "xs[self] = 1;", "f(self); return (self);", 'WYVDictionary<int> *d = @{@"a": 1}; [self f];', "return [self g:[self h]];", statement(r, r.randint(0, 1))]), 0, 2, " ") + " }"
    made = lambda: f"@implementation {T()}\n" + some(lambda: between() + (synthesized() if odd(.15) else "") + (contract() if odd(.02) else "") + signature() + " " + body(), 0, 3, "\n") + "\n@end"
    layout = lambda: f"@layout({r.choice(['columns', 'columns', 'rows', name() if odd(.2) else 'rows'])}) " + r.choice([struct, struct, other, plain])()
    program = lambda: f"int {'main' if not odd() else name()}({r.choice(['void', 'void', '', 'int argc' if odd(.2) else 'void'])}) {body()}"
    return some(lambda: r.choice([struct, plain, plain, made, made, made, other, other, other, layout, program, lambda: r.choice(["@protocol P", "extern int x;", "struct S { int x; };", "@import Foo;", '#import "a.wyv"', "@end", "x"]) if odd(.2) else ";"])(), 1, 5, "\n")

# What the random texts seldom come to.
SELDOM = [
    "@interface B : WYVStruct\n@property (nonnull) int a, b;\n- (instancetype)initWithA:(int)a;\n- (id)init;\n- (id)other;\n@end\n@implementation B\n@synthesize a = _a, b;\n- (instancetype)initWithA:(int)a { self = [super init]; if ((self = [super init])) { _a = a; } else return self; if (self = [self init]) x++; return self; }\n@end",
    "@interface B : WYVStruct\n@property int a;\n@end\n@implementation B\n@synthesize a = b;\n@end", "@interface B : WYVStruct\n@property int a;\n@end\n@implementation B\n@synthesize a, c;\n@end", "@implementation B\n@synthesize 3;\n@end", "@implementation B\n@synthesize a = ;\n@end", "@implementation B\n@synthesize a, c = _c;\n@end", "@implementation B\n@synthesize a = _b\n;@end",
    "int xs[2][3] = {{1, 2, 3}, {4}}, ys[][2] = {{1}}, zs[2][2][2] = {{{1}, {2, 3}}, {}}; int a[1][2] = {0}; int b[][2] = {0}; }", "Ball bs[2][1] = {{{1, 2}}, {{.x = 1}}}, c; int a[2][2] = {{1}, 2}; }", "int a[][2]; }",
    "a[i][j + 1] = b[1][2][3] = c.d[2] = e[1].f = 3; a[f(x)] = b = 1; a = b[f(x)] = 1; a = b[i][j][k] = 1; a = b[i % 2] = 1; a = 3 = 4; a = b += c *= 2; }", "int a = b = c = 1, d = e = 2; Ball b = c = d, e; WYVString *s = t = @\"a\", *u; }",
    "void (^f)(void) = ^{ x++; }; int (^)(int, Ball) g = f; const int (^h)(int a) = ^(int a) { return a; }; __auto_type x = 1; const __auto_type y = f; int (^for)(int) = g; int (^k)(int); }", "int (^k)(int) = 3; }", "int (^)(int) for = f; }",
    "Ball *b = [[Ball alloc] init]; }", "Ball *b = [Ball new]; Ball *b = [Ball new:1]; }", "Ball b = [[Ball alloc] make]; }", "Ball b = [Ball alloc]; Ball b = [a.b alloc]; }", "x = [super make]; }", "x = [super init]; x = [super.a init]; x = [super init:1]; }",
    "x = a ?: b ?: c; x = [a[1][2] f]; x = a[1][2].y; x = a[1][2].y[3]; if (a = 3) x++; while (a = b) x++; }", "a = 1, b++, c[1] = 2; ++a, b = 1; }",
    "WYVMutableDictionary<WYVString *, int> *d = [[WYVMutableDictionary<int> alloc] 3]; }", "WYVMutableDictionary<int> *d = [[WYVMutableDictionary alloc] for]; }",
    "WYVMutableDictionary<int> *d = [[WYVMutableDictionary<WYVString *, int> alloc] init]; }", "WYVMutableDictionary<int> *d = [[WYVMutableDictionary<float> alloc] init]; }",
    "switch (x) { case (T){.x = 1, {2}}: break; case (T){.x = 1, {2}}: break; } }", "switch (x) { case (T){.x = 1}: break; case (T){.y = 1}: break; case (T){1}: break; } }",
    "for (WYVUInteger i; i < n; i++) x++; for (WYVUInteger i, j; i < n; i++) x++; }", "do x++; while (a + 1); do x++; while (a << 1); do x++; while (a == 1); do x++; while (a ? b : c); do x++; while (-1); }",
    "@interface T\n@scan(require, near)\n+ (void)f:(int *)x;\n@scan(require)\n+ (void)g:(int *)x;\n@end", "@interface T\n@scan(require, for)\n+ (void)h;\n@end", "@interface T\n@scan(require, 3)\n+ (void)h;\n@end", "@outer(require, near) + (void)f;",
    "const WYVInt32 a = 1, b = 2; const Ball Ball = 1; const Ball Ball; }", "x = a++ * b; x = a * b++; x = a + b++; x = -a--; x = (++a); x = f(a++); x = a & &b; }",
    "for (int i = 0; i + 18446744073709551613 < n; i++) x++; for (int i = 0; i + 1099511627777 < n; i++) x++; for (int i = 1099511627777; i < n; i++) x++; }",
    "for (WYVArray<int> *row in rows) { x++; } for (WYVArray<WYVString *> *row in rows) x++; }", "for (WYVArray<int> *row in rows) for (int x in row) x++; for (int x in rows[i]) x++; for (Ball b in rows[i + 1]) x++; }", "for (WYVString *s in rows[i]) x++; }",
    "for (WYVString s in rows[i]) x++; for (int x in rows[i][j]) x++; }", "for (int 3 in rows[i]) x++; }", "for (int for in rows[i]) x++; }", "for (int x in rows[) x++; }", "for (WYVArray<int> *row of rows) x++; }", "for (WYVArray<int> *for in rows) x++; }",
    "for (WYVArray<int> row in rows) x++; }", "for (WYVArray<int> *row in rows[1]) x++; }", "for (WYVArray<int> *row in a.rows) x++; }", "for (WYVArray<WYVArray<int> *> *row in rows) x++; }", "for (WYVArray x in @[1]) x++; }", "for (WYVArray x in rows[1]) x++; }",
    "WYVArray<WYVArray<int> *> *a = @[@[1, 2], @[], xs,]; WYVMutableArray<WYVArray<Ball> *> *b = [@[@[c]] mutableCopy]; rows[1] = @[4]; x = @[1, @[2]][0]; [rows addObject:@[1, 2,]]; }",
    "WYVMutableArray<WYVArray<int> *> *a = [WYVMutableArray<WYVArray<int> *> array]; WYVMutableArray<WYVArray<int> *> *b = [WYVMutableArray<WYVArray<float> *> array]; }", "WYVMutableArray<WYVArray<int> *> *a = [WYVMutableArray<int> array]; }",
    "WYVArray<WYVArray<int> *> *a = [WYVArray<WYVArray<int> *> arrayWithLength:3]; WYVArray<WYVArray<int> *> *b = c; WYVArray<WYVArray<int> *> *d; }", "x = [WYVArray<WYVArray<int> *> make:3]; }", "WYVMutableDictionary<WYVString *, WYVArray<int> *> *d = [WYVMutableDictionary dictionary]; }",
    "@interface T\n+ (WYVArray<WYVArray<int> *> *)f;\n@end", "@interface T\n+ (int)f:(WYVArray<WYVArray<int> *> *)a with:(WYVMutableArray<WYVArray<WYVString> *> *)b;\n@end", "@interface T\n+ (int)f:(WYVMutableDictionary<WYVArray<int> *> *)a;\n@end",
]

def main():
    n, seed = int(sys.argv[1]) if len(sys.argv) > 1 else 3000, int(sys.argv[2]) if len(sys.argv) > 2 else 1
    r = random.Random(seed)
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); texts = []
        subprocess.run([WYVEC, "exe", HERE / "trees.wyv", "-o", d / "trees"], check=True)
        for f in sorted(p for top in ("lean/tests", "examples", "bench", "experiment") for p in (ROOT / top).rglob("*.wyv")): texts.append((str(f.relative_to(ROOT)), f.read_bytes()))
        files = len(texts); texts += [(f"seldom {i}", t.encode()) for i, t in enumerate(SELDOM)]
        for i in range(3 * n):
            t = expression(r, r.randint(1, 5)) if i % 3 else " ".join(r.choice(PIECES) for _ in range(r.randint(1, 14)))
            if i % 3 == 1 and len(t) > 3: k = r.randrange(len(t)); t = t[:k] + r.choice(["", " ", r.choice(PIECES)]) + t[k + 1:]
            if i % 4 == 0: t = "".join(c + r.choice(["", "", "", "\n"]) if c in " ()[]{}:," else c for c in t)
            if i >= n:
                t = " ".join(statement(r, r.randint(0, 3)) for _ in range(r.randint(1, 3))) + " }"
                if i % 3 == 0: k = r.randrange(len(t)); t = t[:k] + r.choice(["", " ", "\n", r.choice(PIECES)]) + t[k + 1:]
            if i >= 2 * n:
                t = module(r)
                if i % 3 == 0: k = r.randrange(len(t)); t = t[:k] + r.choice(["", " ", "\n", r.choice(PIECES)]) + t[k + 1:]
            texts.append((f"random {i}", t.encode()))
        for i, (_, t) in enumerate(texts): (d / f"{i}.wyv").write_bytes(t)
        def lean(k):
            how = [[], ["statements"], ["module"]][k // 6]
            (d / f"list{k}").write_text("".join(f"{d}/{i}.wyv\n" for i in range(k % 6, len(texts), 6)))
            subprocess.run(["lake", "env", "lean", "--run", HERE / "DumpTrees.lean", d / f"list{k}", *how], check=True, cwd=ROOT / "lean")
        def one(i, how):
            p = subprocess.run([d / "trees", *how, d / f"{i}.wyv"], capture_output=True, timeout=60)
            return p.returncode, p.stdout.decode(errors="replace").split("\n"), (d / f"{i}.wyv.lean").read_bytes().decode(errors="replace").split("\n")
        bad = trees = mistakes = 0; kinds = set()
        for what, first, how in (("expressions", 0, []), ("statements", 6, ["--statements"]), ("files", 12, ["--module"])):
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
        print(f"{files} files and {3 * n} random texts: {trees} places to begin, {mistakes} with a mistake ({len(kinds)} kinds of them), {bad} texts differ")
        sys.exit(bad > 0)

if __name__ == "__main__": main()
