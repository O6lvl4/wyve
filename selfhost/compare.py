"""Holds what is written in Wyve here against the compiler in Rattle: both print what they make of a text, and it has to be the same.

    wyvec exe selfhost/tokens.wyv -o tokens        the same for packages.wyv, loads.wyv, joined.wyv, passes.wyv, exprs.wyv and modules.wyv, and rattle/dump, built as rattle/wyvec is
    python3 selfhost/compare.py tokens packages loads joined passes exprs modules dump [SEED [HOW MANY BROKEN TEXTS]]
"""
import hashlib, os, random, re, subprocess, sys, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TOKENS, PACKAGES, LOADS, JOINED, PASSES, EXPRS, MODULES, DUMP = (str(Path(p).resolve()) for p in sys.argv[1:9])
R = random.Random(int(sys.argv[9]) if len(sys.argv) > 9 else 1)
MANY = int(sys.argv[10]) if len(sys.argv) > 10 else 6000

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

def statement(deep=0):
    """A statement, right or nearly."""
    c = R.choice; e = lambda: expression(3); x = lambda: c(["a", "b", "xs", "s", "d", "p.q", "exit"]); few = lambda one, most=3, sep=", ": sep.join(one() for _ in range(R.randint(0, most)))
    inner = lambda: statement(deep + 1) if deep < 3 else c(["n++;", "break;", "continue;", "return;", "return 1;"]); body = lambda: c([lambda: "{ " + few(inner, 3, " ") + " }", lambda: "{ " + few(inner, 3, " ") + " }", inner])()
    held = lambda: c(["int", "int", "String *", "Ball", "Array<int> *", "MutableArray<int> *", "long", "Byte"]); keyed = lambda: c(["int", "String *, int", "int, int", "float, int", "Ball"]); n = lambda: c(["a", "b", "xs", "s"]); step = lambda: c([f"{x()}++", f"++{x()}", f"{x()}--", f"{x()} += {e()}", f"{x()} = {e()}", "i++", "[T go]", "f(1)"])
    over = lambda: c([x, x, lambda: "@[1, 2]", lambda: "[T f]", lambda: "[xs reverseObjectEnumerator]", lambda: "[[p.xs reverseObjectEnumerator] allObjects]", copy, lambda: "rows[i]", lambda: "p.rows[i].items", lambda: "ps[[T f]].xs", lambda: "self.children", lambda: "p.xs[1][2]"])()
    def copy():
        who = c(["xs", "p.xs", "[T all]", "d"])
        return c([f"[{who} sortedArrayUsingComparator:^(int a, int b) {{ return a - b; }}]", f"[{who} sortedArrayUsingSelector:@selector(compare:)]", f"[{who} arrayByAddingObject:{e()}]", f"[{who} arrayByAddingObjectsFromArray:ys]", f"[[{who} reverseObjectEnumerator] allObjects]", f"[{who} subarrayWithRange:MakeRange(0, 2)]", f"[{who} copy]", f"[{who} mutableCopy]",
            f"[{who} filteredArrayUsingPredicate:[Predicate predicateWithBlock:^BOOL(int x, Dictionary *bindings) {{ return x > 1; }}]]", f"[{who} keysSortedByValueUsingComparator:^(int a, int b) {{ return b - a; }}]", f"[{who} keysSortedByValueUsingSelector:@selector(compare:)]", f"[{who} keysSortedByValueUsingComparator:cmp]", f"[{who} filteredArrayUsingPredicate:q]"])
    def case(): return few(lambda: c(["case 1:", "case 2:", "case A:", "case NotFound:", "case NotReadable:", "case NotANumber:", "case 'a':", "default:", f"case {e()}:"]), 2, " ") + c(["case 3:", "case B:", "", ""]) + " " + few(inner, 2, " ") + c([" break;", " break;", " return;", "", " { break; }", " if (n) break;", " if (n) { continue; } break;"])
    make = lambda k: c([f"[{k} array]", f"[{k} new]", f"[[{k} alloc] init]", f"[{k}<int> array]", f"[{k} arrayWithCapacity:{e()}]", f"[{k} arrayWithLength:{e()}]", f"[[{k} alloc] initWithLength:3]", f"[[{k} alloc] initWithCapacity:3]", f"[{k} string]", f"[{k} dictionary]", f"[[{k} new] init]", f"[{k}<int> dictionary]", f"[{k} dictionaryWithCapacity:3]", f"[[{k} alloc] initx]", f"[{k} set]", f"[{k} setWithArray:@[1, 2]]", f"[{k} setWithArray:xs]", f"[[{k} alloc] initWithArray:xs]", f"[{k} setWithSet:s]", f"[[{k} alloc] initWithSet:s]", f"[[{k} alloc] go]", f"[[{k} new] set]", f"[{k} stringWithString:@\"a\"]",
        f"[{k} stringWithCapacity:9]", f"[[{k} alloc] initWithString:s]", f"[{k} stringWithFormat:@\"%d\", 1]", f"[{k} arrayWithObjects:1, 2, nil]", "[@[1, 2] mutableCopy]", "[@[1, 2] copy]", "@[1, 2, xs]", "[@{@\"a\": 1} mutableCopy]", "@{@\"a\": 1, @\"b\": 2}", "@{1: 2, 1: 3}", copy(), f"[{copy()} mutableCopy]", over(), "[s mutableCopy]", "[[T f] mutableCopy]", "s.values", "nil", e()])
    grows = lambda: (lambda k: f"{k}{c(['', '', '<' + held() + '>', '<' + held() + '>', '<' + keyed() + '>'])} *{n()}{c([' = ' + make(k), ' = ' + make(k), ' = ' + make(k), '', ' = ' + make(k) + ', *b = ' + make(k), ' = ' + make(k) + ', c'])};")(c(["Array", "MutableArray", "MutableArray", "Dictionary", "MutableDictionary", "Set", "MutableSet", "MutableString"]))
    one = lambda: c([f"{n()}", f"{n()} = {e()}", f"{n()} = b = {e()}", f"{n()} = xs[{c(['1', 'i + 1', '[T f]', 'g(1)', '@[1]'])}] = 3", f"{n()} = f(1) = 2", f"{n()} = {{{few(e)}}}", f"{n()}[4]", f"{n()}[] = {{{few(e, 5)}}}", f"{n()}[2] = {{1, 2, {e()}}}", f"{n()}[]", f"{n()}[2][3]", f"{n()}[2][2] = {{{{1, 2}}, {{{e()}}}}}", f"{n()}[][2] = {{{c(['0', '{1}', '1, 2', '{1, 2}, {3,}'])}}}", f"{n()}[][2]", f"*{n()} = {e()}", f"*{n()}", f"{n()} 3"])
    s = c([lambda: f"{c(['int', 'float', 'double', 'BOOL', 'UInteger', 'Byte', 'Ball', 'String *', 'String', 'Ball *', 'Range', 'long', 'char', 'auto', 'Node *'])} {', '.join(one() for _ in range(c([1, 1, 1, 2, 3])))};", grows, grows, grows, lambda: f"{c(['const ', 'const ', 'static const ', 'static ', 'const const '])}{inner()}", lambda: f"const int a{c(['', ' = 1', '[2]', ', b = 2'])};",
        lambda: f"if ({c([e(), '1', '0', 'a = 1', '@available(znver4)', '!@available(sme, tested)', '@available(tested)', '@available()', '@available(*)', '@available(macOS)', '@available(x)', '@available(avx2) && a', 'self = [super init]', '(self = [super init])'])}) {body()}{c(['', '', ' else ' + body()])}", lambda: f"while ({c([e(), '1', 'n'])}) {body()}", lambda: f"do {body()} while ({c([e(), '1', 'a < b', '!a', 'n'])});", lambda: "do n++;",
        lambda: f"for (UInteger i = {c(['0', '3', 'n'])}; {c(['i', 'i + 2', 'i + 18446744073709551615', 'j', 'i * 2'])} {c(['<', '<', '<='])} {e()}; {c(['i++', 'i++', 'i += 1', '++i', 'i++, n--'])}) {body()}", lambda: f"for ({c(['', 'int i = 0', step(), step() + ', ' + step(), 'Node *a = b', 'auto i = 0', 'Ball b'])}; {c(['', e()])}; {c(['', step(), step() + ', ' + step()])}) {body()}",
        lambda: f"for ({c(['int', 'const int', 'String *', 'Ball', 'Node *', 'auto', 'float', 'long', 'Array<int> *', 'MutableArray<int> *', 'Dictionary<int> *', 'MutableDictionary<String *, int> *', 'const Ball', 'const String *'])} {n()} {c(['in', 'in', 'in', 'in', 'on'])} {over()}) {body()}", lambda: f"switch ({c([e(), 'a', 'r.error', 'r.error'])}) {{ {few(case, 4, ' ')} }}", lambda: f"switch (r.error) {{ {few(lambda: c(['case NotFound: ', 'case NotReadable: ', 'case NotANumber: ']) + 'break;', 3, ' ')} }}",
        lambda: f"switch (a) {{ case 1: {inner()} {c(['break;', ''])} case 2: {inner()} {c(['break;', 'return;'])} {c(['default: ' + inner(), ''])} }}", lambda: f"return {c(['', e(), copy(), '[' + copy() + ' mutableCopy]', '@[1, 2]', '[@[1, 2] mutableCopy]', '@{@' + chr(34) + 'a' + chr(34) + ': 1}', '[@{} mutableCopy]', '[MutableArray array]', '[MutableDictionary dictionary]', '[@[1] containsObject:a]', '@[@{}]'])};",
        lambda: step() + ";", lambda: f"{x()} = {e()}, {x()} = {e()};", lambda: f"{c(['xs[1]', 'p.xs[i]', 'ps[i].x', 'p.b[i].h[j]', 'p.b[i].h[j].k', 'xs[1][2]', 'xs[1:2]', '3'])} {c(['=', '+=', '-=', '*=', '/=', '%=', '&=', '|=', '^=', '<<=', '>>=', '<', '++', '--', '= b =', '-= c +='])} {e()};", lambda: f"p.d = {c(['@{1: 2}', '[@{1: 2} mutableCopy]', '[@{} copy]'])};",
        lambda: f"{c(['Log', 'Print'])}({c(['@', '@', '@', 'x'])}{chr(34) if True else ''}{format()}{chr(34)}{c(['', ', ' + e(), ', a, b'])});", lambda: "Log(name);", lambda: f"[{c(['Ticks shared', 'T go'])}].count += 1;", lambda: f"[T go:{e()}];", lambda: "exit(1);", lambda: f"@autoreleasepool {body()}", lambda: f"@synchronized(t) {body()}", lambda: f"@{c(['try', 'throw', 'end'])} {{ }}", lambda: c(["switch (a) { default: break; default: break; }", "int a[1] = {1, 2};", "Array<int> *a = @[1, a];", "MutableDictionary<int> *d = [@{@\"k\": d} mutableCopy];", "[int shared].x = 1;", "@synchronized(3) { }", "if (@available(3)) { }", "__block int a = 1;", "__weak T a;", "__strong T *a;", "break;", "continue;", "break", "else { }", "goto x;", "case 1:", "async f();", "void f();", "NSLog(@\"a\");", "printf(\"a\");", "long a = 1;", "short b;", "bool c = 1;", "await [T f];", "Async<int> *a = [T f];", "Async<int> a;", "auto const a = 1;", "auto a;", "int (^f)(int) = ^(int a) { return a; };", "int (^f)(int);", "int (^)(int) f = g;", "Ball (^f)(void) = 3;", "void (^exit)(int) = ^(int a) { };", "int (a);", "f(3);", "a b c;", ";", "{ }"])])()
    return s

def contract():
    c = R.choice; n = lambda: c(["0", "1", "2", "4", "8", "3", "64", "8192", "2000", "x"]); x = lambda: c(["x", "y", "n", "xs", "for"])
    pairs = lambda v: ", ".join(f"{x()}: {v()}" for _ in range(c([1, 1, 2, 3])))
    return c([lambda: f"@effect({', '.join(c(['reads', 'writes', 'writes', 'other']) + '(' + c(['', 'x', 'x, y']) + ')' for _ in range(c([1, 2, 2, 3])))})", lambda: f"@vectorize({', '.join(c(['require', 'require', 'width: ' + n(), 'interleave: ' + n(), 'other']) for _ in range(c([1, 2, 3])))})", lambda: "@vectorize(require)", lambda: f"@bounds({pairs(lambda: c(['n', 'n', 'n * m']))})", lambda: "@bounds(x: n)",
        lambda: f"@align({pairs(n)})", lambda: "@align(x: 64)", lambda: f"@limit({pairs(n)})", lambda: f"@interrupt({c(['3', '3', '65536', 'x'])}, {c(['at', 'at', 'on'])}: 0x{c(['40', '80'])})", lambda: "@async", lambda: "@interruptible", lambda: f"@symbol({c(['@', ''])}{chr(34)}{c(['write', 'main', 'wyve_x', '9a', 'a b', '', 'sqlite3_close'])}{chr(34)})", lambda: f"@symbol(@{chr(34)}write{chr(34)})", lambda: f"@link(@{chr(34)}{c(['sqlite3', '-x', 'a b', '', 'a+b.c'])}{chr(34)})", lambda: f"@{c(['symbol', 'link'])}(x)",
        lambda: f"@fp({c(['reassoc', 'fast'])})", lambda: f"@peak({c(['80', '0', '101', '50'])}%{c(['', ', at: 1000', ', at: 0', ', on: 3'])})", lambda: f"@profile({c(['airborne', 'other'])})", lambda: f"@{c(['outer', 'transpose', 'product', 'scan'])}({c(['require', 'require', 'x'])}{c(['', '', ', threads: 4', ', threads: 9', ', at: 2', ', near', ', order', ', far'])})", lambda: "@other", lambda: "@end"])()

def method(body, many=None):
    c = R.choice; held = lambda: c(["int", "float *", "const float *", "float *restrict", "int restrict", "String *", "const int", "Ball", "Ball *", "const Ball *", "id<Player>", "const id<Player>", "id<A, B>", "id<Player> *", "Array<int> *", "MutableArray<String *> *", "Set<int> *", "NSError **", "int (^)(int)", "@noalias int *", "@align int *", "@x int", "long", "void", "3"])
    gives = c(["void", "void", "int", "BOOL", "String *", "String", "Ball", "Ball *", "Array<int> *", "Array<Ball> *", "MutableArray<int> *", "Dictionary<int> *", "MutableDictionary<int, int> *", "MutableSet<int> *", "float *", "bool", "long", "for", "instancetype", "id", "3", "Foo Bar"])
    names = ["x", "y", "n"]; k = R.randint(0, 3); R.shuffle(names)
    name = c(["go", "with", "init", "dealloc", "for", "count"]) + "".join(f"{c(['', ' to', ' and']) if i else ''}:({held()}){names[i] if R.random() < .9 else 'x'}" for i in range(k))
    return f"{c(['-', '-', '+'])} ({gives}){name}" + (f" {{ {c(['', 'return 1;', 'return @[1];', '[self go];', statement(2)])} }}" if body else c([";", ";", ";", ";", ";", ";", ""]))

def member(heap=False):
    c = R.choice; words = ["readonly", "nonatomic", "copy", "strong", "retain", "weak", "atomic", "getter=isOn", "setter=setOn:", "setter=setOn", "assign", "readwrite", "nullable", "nonnull", "class", "unsafe_unretained", "other", "3"]
    how = lambda: "" if R.random() < .5 else "(" + ", ".join(c(words[:4] + words[:12] + words) for _ in range(c([1, 1, 2]))) + ") "
    kind = c(["int", "float", "UInt32", "Byte", "UInteger", "String *", "Ball", "Node *", "Node *", "Array<int> *", "MutableArray<Ball> *", "Array<Array<int> *> *", "MutableArray<String *> *", "Dictionary<int> *", "Set<int> *", "MutableString *", "BOOL", "long", "bool", "*", "3"]); names = c(["on", "a", "b", "c", "_d", "_e", "a, b", "a, *b", "next"])
    return f"{kind} {names};", f"@property {how()}{kind} {names};"

def declaration():
    c = R.choice; many = lambda one, most, sep=" ": sep.join(one() for _ in range(R.randint(0, most))); e = lambda: c(["1", "2 + 3", "-1", "2.5f", "@\"a\"", "A", "YES", "g(1)"]); name = lambda: c(["Ball", "Node", "Player", "T", "T", "Other"])
    says = lambda: many(contract, 2) if R.random() < .3 else ""
    inside = lambda heap=False: "\n".join(c([lambda: member()[1], lambda: member()[1], lambda: says() + " " + method(False), lambda: says() + " " + method(False), lambda: c(["@required", "@optional", "@offset(8)", "@offset(3)", "const int Q = 1;", "@class B;", "typedef int Z;", ";"])] if R.random() < .95 else [declaration])() for _ in range(R.randint(0, 5)))
    kept = lambda: c(["", "", "", " <Player>", " <Player, Other>", " <Player, Player>"])
    own = lambda: c(["", "", "", " { int _count; }", " { @private int _a; float _b; @public Ball _c; }", " { int count; }", " { int _; }"])
    regs = lambda: " ".join(c(["", "", "@offset(8) ", "@offset(6) ", "@offset(0) "]) + f"@property {c(['', '', '(readonly) ', '(atomic) ', '(nonatomic) ', '(atomic, nonatomic) ', '(getter=x) '])}{c(['UInt32', 'UInt32', 'Byte', 'UInteger', 'int', 'Ball'])} {c(['a', 'b', 'c', 'd', 'e, f'])};" for _ in range(R.randint(0, 4)))
    return c([lambda: f"@interface {name()}{c(['', ' : Struct', ' : Struct', ' : Struct', ' : Object', ' : Object', ' : CLibrary', ' : CObject', ' : NSObject', ' ()', ' (More)'])}{kept()}{own()}\n{inside()}\n@end", lambda: f"@interface {name()}{c([' : Struct', ' : Object', ' ()'])}\n" + "\n".join(member()[1] for _ in range(R.randint(1, 3))) + "\n@end",
        lambda: f"@interface {name()} : {c(['CObject', 'CLibrary'])}\n@symbol(@\"f\") {c(['', '@bounds(x: n)', '@link(@' + chr(34) + 'm' + chr(34) + ')'])} {c(['+ (int)go:(float *)x n:(UInteger)n;', '- (void)dealloc;', '+ (void)dealloc;', '+ (Ball)f;', '- (int)f;', '+ (Ball *)f;'])}\n{c(['', '@symbol(@' + chr(34) + 'g' + chr(34) + ') - (void)dealloc;', '+ (int)h;'])}\n@end",
        lambda: f"@interface {name()} : {c(['Device', 'Shared'])}\n{regs()}\n{many(lambda: c(['@interrupt(3, at: 0x40) - (void)tick;', '@interrupt(4, at: 0x40) - (int)tock;', '- (void)go;', '@property int z;']), 2)}\n@end", lambda: f"@implementation {name()}{c(['', '', '', ' (More)'])}{own()}\n{many(lambda: method(True), 3, chr(10))}\n{c(['', '', '@synthesize a;', '@synthesize a = _a, b = c;', '- (id)forwardingTargetForSelector:(SEL)s { return ' + c(['self.next', '_next', 'self.a.b', 'nil', '3']) + '; }', '- (id)forwardingTargetForSelector:(int)s { }', '- (id)forwardingTargetForSelector:(SEL)s { go(); }', 'const int K = 3;', '@property int q;'])}\n@end",
        lambda: f"@protocol {name()}{c(['', '', ';', ', B;', ' <Other>'])}\n{inside()}\n@end", lambda: f"@protocol {name()}\n{many(lambda: c(['- (int)go;', '- (void)f:(int)x;', '- (void)f:(id<A>)x;', '@optional', '@required', '@property (readonly) int n;', '@property (strong) Node *next;', '@property (weak) Node *up;', '@property String *name;', '@property (copy) String *s;', '@property Array<int> *xs;', '@property Ball ball;', '@bounds(x: n) - (void)g:(float *)x n:(UInteger)n;', '@async - (void)h;', '+ (int)k;']), 5, chr(10))}\n@end",
        lambda: f"{c(['const ', 'const ', 'static const ', 'static ', ''])}{c(['int', 'float', 'BOOL', 'String *', 'String *const', 'Ball', 'long', 'bool'])} {c(['K', 'L', 'M', 'A'])}{c([' = ' + e(), ' = ' + e(), ' = ' + e() + ', N = ' + e(), '[] = {' + many(e, 3, ', ') + '}', '[4] = {1, 2}', '[2]', '[] = {1}, P[3] = {4}', '[2] = {1}, R = 3', '(int n)', ''])};", lambda: f"typedef enum {c(['', '', ': int ', 'Tag ', 'Tag : int ', ': long '])}{{ {many(lambda: c(['A', 'B', 'C', 'D']) + c(['', '', ' = ' + e()]), 4, ', ')}{c(['', ','])} }} {c(['Color', 'Color', ''])};", lambda: f"enum {{ {many(lambda: c(['X', 'Y', 'Z']), 3, ', ')} }};",
        lambda: f"typedef struct {c(['', '', 'Tag '])}{{ {many(lambda: member()[0], 3)} }} {name()};", lambda: f"typedef {c(['int', 'long', 'bool', 'Ball', 'NS_ENUM(int, A)', 'int *', 'Array<int> *', '3'])} {c(['Name', 'Name', '3'])};", lambda: f"typedef int (^{c(['Name', ''])})(int, Ball b);", lambda: f"@layout({c(['columns', 'columns', 'rows', 'other'])}) {c(['typedef struct { int x; } ' + name() + ';', '@interface ' + name() + ' : Struct\\n@property int x;\\n@end', 'const int V = 1;', '@interface A\\n@end'])}",
        lambda: f"int main({c(['void', 'void', '', 'int argc'])}) {{ {c(['', 'return 0;', statement(2)])} }}", lambda: c(["@class A, B;", ";", "extern int x;", "struct A { int b; };", "@import A;", "#import \"a.wyv\"", "int f(int a) { }", "@selector(a)", "x", "3", "@interface", "@end", "int notmain(void) { }", "@interface int : Struct\n@property int a;\n@end"])])()

def aimed():
    """What is right but for one thing, if anything."""
    c = R.choice; line = lambda how, what: c([f"@interface T : {how}\n{what}\n@end", f"@interface T : {how}\n- (void)f;\n{what}\n- (int)g;\n@end"])
    return c([lambda: line("Struct", contract() + " - (void)go:(float *)x n:(UInteger)n;"), lambda: line("Struct", contract() + " " + contract() + " - (void)go:(const float *)x to:(float *)y n:(UInteger)n;"), lambda: line("Struct", member()[1]), lambda: line("Object", member()[1]), lambda: line("Struct", method(False)), lambda: line("Struct", contract()),
        lambda: line("Struct", c(["@property (getter=isOn, setter=setOn:) BOOL on;", "@property (getter=isOn) Ball on;", "@property (setter=setOn:) String *on;", "@property (readonly, setter=setOn:) int on;", "@property (readonly, getter=isOn) int on;", "@property (getter=a) Array<int> *xs;", "@property (getter=isOn) int a, b;", "@property (getter=isOn) BOOL on;\n- (BOOL)isOn;", "@property (setter=setOn) int a;", "@property (getter=3) int a;"])) + c(["", "", "\n@implementation T\n- (BOOL)isOn { return YES; }\n@end"]),
        lambda: line("CLibrary", contract() + c([" @symbol(@\"f\")", "", ""]) + c([" + (int)go:(float *)x n:(UInteger)n;", " + (void)f;", " + (Ball)f;", " - (void)f;", "\n@property int x;"])), lambda: f"@interface D : CObject\n@symbol(@\"f\") - (void)dealloc;\n{c(['@property int x;', '@symbol(@' + chr(34) + 'g' + chr(34) + ') - (int)go;', '- (int)go;'])}\n@end", lambda: f"@interface D : {c(['Device', 'Shared'])}\n@property UInt32 a;\n{c(['@offset(3) @property UInt32 b;', '@offset(8) - (void)f;', '@offset(x) @property UInt32 b;', '@property Byte b, c; @property UInteger d;', '@offset(2) @property Byte b;', '@property UInt32 a;', '@property (readonly) UInt32 s;', '@property (nonatomic) UInt32 s;', '- (void)f; @property int q;', '@interrupt(3, at: 64) - (void)t; @interrupt(3, at: 64) - (void)u;', '@interrupt(70000, at: 64) - (void)t;', '@interrupt(3, on: 64) - (void)t;', '@interrupt(3, at: x) - (void)t;', '@interrupt(3, at: 64) - (int)t;', '@offset(8) @property (atomic) UInt32 z;'])}\n@end",
        lambda: "@interface T : Struct\n@property int a;\n@property (readonly) int r;\n@end\n" + c(["@interface T ()\n@property int a;\n@end", "@interface T ()\n@property (readwrite) int r;\n@end", "@interface T ()\n@property float r;\n@end", "@interface T ()\n@property int b;\n- (void)p;\n@end", "@interface T (More) <A>\n@property int c;\n@end", "@interface T (More)\n- (int)more;\n@end", "@implementation T { int _b; float _c; }\n- (int)f { return _b; }\n@end", "@implementation T { int _a; }\n@end", "@implementation T\n@synthesize a, r = _r;\n@end", "@implementation T\n@synthesize z;\n@end", "@implementation T\n@synthesize a = b;\n@end", "@interface T : Struct\n@end", "typedef struct { int x; } T;", "@protocol T\n@end", "@interface U ()\n@property int a;\n@end", "@implementation U { int _a; }\n@end", "@implementation T\n+ (int)f { return [self g:3]; }\n+ (int)g:(int)n { return n; }\n@end"]),
        lambda: "@interface U\n- (void)f;\n@end\n" + c(["@interface U ()\n@property int a;\n@end", "@implementation U { int _a; }\n@end"]), lambda: "@implementation T\n" + "\n".join(f"- (id)forwardingTargetForSelector:({c(['SEL', 'SEL', 'int'])})s {{ return {c(['self.a', '_b'])}; }}" for _ in range(c([1, 2]))) + "\n@end", lambda: f"@interface T\n@property int a;\n@end", lambda: f"@interface {c(['int', 'float'])} : Struct\n@property int a;\n@end", lambda: c(["typedef struct { int a; } int;", "typedef struct { int a; } Byte;", "typedef struct { int a; } 3;", "typedef struct { void a; } T;", "typedef struct { for a; } T;"]), lambda: f"int {c(['f', 'g', 'main'])}{c(['(void)', '(int a)', ''])} {{ }}",
        lambda: line("Struct", c(["@outer(require) @product(require) - (void)f;", "@product(require, threads: 9) - (void)f;", "@peak(50%, at: x) - (void)f;", "@bounds(x: 3) - (void)f;", "@property (copy, strong) String *s;", "@property (strong, copy) String *s;"])), lambda: c(["const String *K[2];", "const String *K[];", "const int K[2];", "const int a[] = {1}, b = 2;", "const 3 = 1;", "static;", "const int 3 = 1;", "@interface UInt32 : Struct\n@property int a;\n@end", "@interface L : CLibrary\n@property int a;\n@end",
            "@implementation T\n- (id)forwardingTargetForSelector:(Foo)s { return _a; }\n@end", "@implementation T\n@bounds(x: n) - (void)f { }\n@end", "@interface T <A>\n@end", "@interface T : Struct <A, A>\n@end", "@protocol A\n@property (getter=x) int a;\n@end", "@interface T (3)\n@end", "int notmain(void) { }", ";\n#import \"a.wyv\"", "@interface S : Shared\n@property (atomic, nonatomic) UInt32 a;\n@end"]), lambda: c(["const void a = 1;", "const for b = 1;", "static const short c = 1;", "@class 3;", "@protocol 3\n@end", "@protocol A, 3;", "@protocol A <3>\n@end", "@protocol A <B>\n- (int)f;\n- (int)f;\n@end", "@protocol A\n@property int f;\n- (int)f;\n@end", "@protocol A\n- (int)f;\n@property (weak) Node *f;\n@end", "@protocol A\n@end\n@protocol A\n@end", "@protocol A\n@end\n@interface A : Struct\n@end", "int main(void) { }\nint main(void) { }", "const int a[] = {1, 2}, b[4] = {3};\nconst int a = 2;", "const int a = 1;\nconst float a[] = {1.5, 2};", "const float a[3] = {1.5}; const BOOL b[2] = {YES}; const double d[2] = {2};"]), lambda: line("Object", c(["@property (weak) String *s;", "@property (copy) Node *n;", "@property (weak) Node *a, *b;", "@property (strong) Array<Node *> *all;", "@property (weak) MutableArray<Node *> *all;", "@property (copy) Array<int> *xs;", "@property (strong) int n;", "@property String *3;", "@property Node *3;", "@property int a; @property float a;", "@property Ball b;"]))])()

def before(deep=0):
    """What is changed before anything is parsed, right or nearly."""
    c = R.choice; many = lambda one, most, sep=" ": sep.join(one() for _ in range(R.randint(0, most))); more = lambda: many(lambda: before(deep + 1), 2) if deep < 3 else c(["n++;", "*stop = YES;", "return;"]); x = lambda: c(["sum", "n", "a", "xs"])
    small = lambda: c(["*stop = YES;", "*stop = NO;", "return;", "return ;", "return 1;", f"{x()} += 1;", f"if (x > 2) {{ {c(['return;', '*stop = YES;', 'sum += x;'])} }}", "for (int k = 0; k < 3; k++) { return; }", "while (n) n--;", "do { sum++; } while (n);", "for (int y in xs) sum += y;", "void (^g)(void) = ^{ return; };", "void (^g)(void) = ^{ sum = 1; };", "f(^(int a) { return a; });", "int q = a ^ b;", "(^f)(3);", "n = *stop;", "[xs addObject:x];"])
    body = lambda: many(lambda: small() if R.random() < .8 else more(), 4)
    block = lambda: "^" + c(["", "", "void "]) + c(["(int x, UInteger i, BOOL *stop)", "(int x, UInteger i, BOOL *stop)", "(String *key, int value, BOOL *stop)", "(String *line, BOOL *stop)", "(Array<int> *row, UInteger i, BOOL *stop)", "(Dictionary<String *, int> *row, UInteger i, BOOL *done)", "(int x, UInteger i)", "(int x, UInteger i, BOOL stop)", "(int, UInteger i, BOOL *stop)", ""]) + c([" { ", " { ", " { ", " "]) + body() + c([" }", " }", " }", ""])
    each = lambda: f"[{c(['xs', 'xs', 'd', 'p.d', '[T all]', 's', 'self.rows'])} {c(['enumerateObjectsUsingBlock', 'enumerateObjectsUsingBlock', 'enumerateKeysAndObjectsUsingBlock', 'enumerateLinesUsingBlock', 'enumerateObjectsUsingBlock'])}:{block()}]{c([';', ';', ';', ';', '.x;', ''])}"
    types = lambda: c(["int", "String *", "Ball", "Array<String *> *", "MutableArray<int> *", "Array<Ball> *", "Dictionary<int> *", "String", "Node *", "3", "Array<Array<int> *> *"])
    result = lambda: f"Result<{types()}> {c(['*', '*', '*', ''])}"; made = lambda: f"[Result {c(['value', 'value', 'error', 'other'])}:{c(['3', 'NotFound', '[T f:[xs count]]', '@' + chr(34) + 'a' + chr(34), '[Result value:1]'])}]"
    case = lambda: c(["case Red: return 1;", "case Green: return 2;", "case Blue: return 3;", "case Red: case Green: return 4;", "case Red: { return 5; }", "case 3: return 6;", "case Blue: n++; return 7;", "case Green: break;", "default: return 0;", "case Red: return;"])
    return c([each, each, each, lambda: f"__block int sum = 0; {each()}", lambda: f"{{ __block {c(['int sum = 0', 'int sum', 'String *n = s', 'int a[3]', 'int sum, n', '3'])}; {each()} {more()} }}", lambda: f"- ({result()})get {{ return {made()}; }}", lambda: f"{result()}r = {made()};", lambda: f"{result()}r = [T get]; {made()};", lambda: f"- (int)f {{ return {made()}; }}", lambda: f"Array<Result<int> *> *all;",
        lambda: f"typedef enum {c(['', ': int ', 'Tag '])}{{ Red, Green = 3, Blue }} {c(['Color', ''])};", lambda: "enum { Red, Green };", lambda: f"- (int)of:(Color)c {{ switch ({c(['c', 'a.b(1)', '[T f]'])}) {{ {many(case, 4)} }} {c(['', '', 'return 0;'])} }}", lambda: f"- (int)all:(Color)c {{ switch (c) {{ case Red: return 1; case Green: return 2; case Blue: {c(['return 3;', '{ return 3; }', 'return 3; ;', 'return f(1);', 'n = 1;'])} }} }}", lambda: f"typedef {c(['int Name', 'Ball Other', 'int (^Name)(int, Ball b)', 'void (^)(void)', 'struct { int a; } Pair', 'struct Tag { int a; }', '3 x', 'Array<int> *Row'])};",
        lambda: f"FileManager *files = [FileManager defaultManager]; {c(['', '{ '])}[files removeItemAtPath:p]; x.files = files; {c(['', '} '])}[[FileManager defaultManager] go:files];", lambda: f"int main({c(['int argc, const char *argv[]', 'int argc, char **argv', 'int argc, const char * const *argv', 'int argc, char *argv', 'int argc', 'void', 'int n, const char *args[]', 'int argc, int **argv'])}) {{ {more()} return 0; }}", lambda: f"r = {c(['MakeRange(1, 2)', 'MakeRange((a), f(b))', 'MakeRange(MakeRange(1, 2).length, (3))', 'MakeRange', 'MakeRange(1, 2', 'f(MakeRange(0, n)))'])};",
        lambda: f"@property {c(['', '(nonatomic) ', '(copy, '])}{c(['Color', 'int', 'String *', 'Array<int> *', '3'])} {c(['a', 'a, b', '*a, c', '3'])}{c([';', ';', ''])}", lambda: c(["@interface A : Struct", "@interface A (More)", "@protocol P;", "@protocol P, Q;", "@protocol P <Q>", "@end", "- (void)go;", "+ (int)of:(int)x { }", "- (void)enumerateObjectsUsingBlock:(int)b;", "const int K = 3;"]), lambda: "{ " + more() + " }", lambda: "} "])()

WORDS = re.compile(r'@"(?:[^"\\\\]|\\\\.)*"|//[^\n]*|\w+|\s+|.', re.S)

def holding():
    """Properties, variables and C arrays in structs, of types that become structs, right or nearly."""
    c = R.choice; most = lambda right, wrong: c(right) if R.random() < .93 else c(wrong); m = lambda w: c(["", "Mutable"]) + w
    plain = lambda: most(["int", "Ball", "double", "BOOL", "Byte", "UInt64", "UInteger", "float"], ["String", "Node *", "", "1", "a.b"]); key = lambda: most(["int", "UInteger", "Byte", "Int64", "UInt32", "Integer"], ["float", "BOOL", "Ball", "1", ""])
    some = lambda: c(["String *", "String *", plain()]); by = lambda: c(["", "", "String *, ", key() + ", "])
    def of(kind, inner): return m(kind) + most(["<"], ["", " ", "<<"]) + inner + most([">"], ["", "> >", ","]) + most([" *"], ["", " **"])
    array = lambda: of("Array", some()); held = lambda: c([array, array, lambda: of("Dictionary", by() + some()), lambda: of("Dictionary", by() + some()), lambda: of("Set", c(["String *", key()])), lambda: of("Array", array()), lambda: of("Array", array()),
        lambda: of("Array", of("Array", array())), lambda: of("Array", of("Array", of("Array", array()))), lambda: of("Dictionary", by() + array()), lambda: of("Array", of("Dictionary", by() + some())), lambda: of("Dictionary", by() + of("Dictionary", some())), plain])()
    told = lambda: c(["", "", "", "(copy) ", "(nonatomic, copy) ", "(nonatomic, strong) ", "(strong) ", "(nonatomic) ", "() ", "(getter=all, copy) ", "(copy "] if R.random() < .4 else [""])
    size = lambda: most(["4", "2", "16", "1", "N", "3"], ["0", "17", "18446744073709551615", "M", "", "n + 1", "2.0"])
    field = lambda: most(["x", "xs", "y"], ["", "*p", "1"]) + most([f"[{size()}]", f"[{size()}]", ""], ["[2][2]", "[", "]", "()", "{"])
    line = lambda: f"{most(['int', 'float', 'UInt64', 'Byte', 'BOOL', 'Int32'], ['Ball', 'int *', 'String *', 'Array<int>', 'const int', 'long'])} {', '.join(field() for _ in range(c([1, 1, 2, 3])))}{most([';'], ['', ',', '}'])}"
    variable = lambda: f"{held()} _{c('abc')};"; prop = lambda: f"@property {told()}{held()} {most(['a', 'b', 'c'], ['a[4]', 'a[N]', ''])};"
    return "\n".join(c([lambda: "const int N = 5;", lambda: "const int N = 5; const int N = 6;", lambda: f"typedef struct {c(['', 'Tag '])}{{ {' '.join(line() for _ in range(R.randint(1, 3)))} }} Row;",
        lambda: f"@interface T{c([' : Struct', ' : Struct', ' : Object', ''])}\n" + "\n".join(prop() for _ in range(R.randint(1, 3))) + f"\n- ({held()})m:({held()})x;\n@end", lambda: prop(),
        lambda: f"@implementation T{c([' ', '', ' (More) '])}{{ {' '.join(variable() for _ in range(R.randint(1, 3)))} }}\n- ({held()})m:({held()})x {{ {held()} y = z; {line()} }}\n@end"])() for _ in range(c([1, 1, 2, 3]))) + "\n"

def package():
    """A `Package.wyv` or a `Package.lock`, right or nearly, or a few paths."""
    c = R.choice; most = lambda right, wrong: c(right) if R.random() < .85 else c(wrong)
    n = lambda: c(["0", "1", "2", "10", "18446744073709551615"]) if R.random() < .95 else c(["01", "", "+1", "x", "-1", "18446744073709551616", "99999999999999999999999"])
    version = lambda: ".".join(n() for _ in range(3 if R.random() < .95 else c([1, 2, 4])))
    part = lambda: most(["someone", "physics", "a-b", "a_b", "x.y", "9"], ["", ".", "..", ".a", "-a", "a.", "a b", "é", "a:b", "a" * 190])
    address = lambda: "/".join([most(["github.com", "a.b"], ["github", ".com", "", "-a.b"])] + [part() for _ in range(c([1, 2, 2, 3, 0] if R.random() < .3 else [1, 2]))])
    text = lambda s: f'@"{s}"' if R.random() < .95 else c([s, f'"{s}"', '@"\\xff"', '@"\\xe3\\x81"', '@"\\xc0\\x80"', '@"\\xed\\xa0\\x80"', '@"\\xe3\\x81\\x82"', "1"])
    name = lambda: most(["Game", "Physics", "Sound", "Math"], ["1", "", "String", "NSString", '@"a"', "int", "@end", "Wyve$X"])
    k = R.randrange(10)
    if k < 6:
        need = lambda: c(["", "  ", "\t", "// "] if R.random() < .1 else [""]) + most(["@requires"], ["@require", "requires", "@requires:", "@property"]) + " " + name() + " " + most([f"at:{text('../' + part())}", f"{version()} from:{text(address())}", f"{version()} from:{text(address())}"],
            [f"{version()}", f"{version()}  from {text(address())}", f"at {text('a')}", "", f"from:{text(address())}", f"{version()} at:{text('a')}", f"{version()},"])
        return most(["@package"], ["", "@packages", "// a\n@package"]) + " " + name() + c(["", "", f" from:{text(address())}", " from", " from:"] if R.random() < .3 else ["", f" from:{text(address())}"]) + "\n" \
            + "".join(need() + c(["\n", "\n", "\n\n", " // why\n"]) for _ in range(R.randrange(4))) + most(["@end\n", "@end"], ["", "@end @end", "@end x", "}"])
    if k < 9:
        digest = lambda: "sha256:" * (R.random() < .97) + "".join(c("0123456789abcdef" if R.random() < .999 else "gA") for _ in range(64 if R.random() < .95 else c([63, 65, 0])))
        return "// Made\n" * R.randrange(2) + "".join(c([f"{address()} {version()} {digest()}"] * 9 + ["", "  ", "//", " // x", "a b"]) + c(["\n"] * 9 + [" \n", "\r\n"]) for _ in range(R.randrange(4)))
    return "\n".join("/".join(c(["", ".", "..", "a", "b.wyv", "Package.wyv", "é"]) for _ in range(R.randrange(1, 7))) if R.random() < .7 else version() for _ in range(12))

def content(imports):
    """A small file with these imports, that declares some types and uses some, its own, those of others and the library's."""
    c = R.choice; name = lambda: c(["Ball", "Box", "World", "Kind", "Speed", "Range", "Result", "Error", "Number", "FileManager", "Set", "Arguments"] if R.random() < .15 else ["Ball", "Box", "World", "Kind", "Speed"])
    held = lambda: c([name(), "int", "Ball *", "Array<int> *", "Array<String *> *", "MutableSet<int> *", "Dictionary<String *, Ball> *", "Result<Ball> *", "Result<String *> *", "Date *", "Range", "Array<Array<int> *> *"])
    declare = lambda: c([lambda: f"@interface {name()} : {c(['Struct', 'Struct', 'Object'])}\n@property {held()} a;\n- ({held()})m:({held()})x;\n@end", lambda: f"typedef enum {{ {c(['Red', 'Blue'])}, Green }} {name()};", lambda: f"typedef {c(['int', 'Ball', 'Speed', 'Box'])} {name()};",
        lambda: f"typedef struct {{ {name()} b; int xs[{c('0244')}]; }} {name()};", lambda: f"const int {c(['N', 'M'])} = 4;"])()
    use = lambda: c([lambda: f"{held()} v = [x f];", lambda: "NSString *s = [String stringWithContentsOfFile:p].value;", lambda: "Array<String *> *all = [[ProcessInfo processInfo] arguments];", lambda: "[[FileManager defaultManager] contentsOfDirectoryAtPath:p];",
        lambda: "double t = ProcessInfo.systemUptime;", lambda: "Range r = [s rangeOfString:t].value; r = MakeRange(1, 2);", lambda: f"Number *n = {c(['d[k]', '@1'])};", lambda: "Number *n;", lambda: "for (Number *n in xs) { }", lambda: "[xs enumerateObjectsUsingBlock:^(int x, UInteger i, BOOL *stop) { n += x; }];",
        lambda: "[xs enumerateObjectsUsingBlock:f];", lambda: "switch (k) { case Red: break; case Green: break; }", lambda: "Date *d = [Date date];", lambda: "return [Result value:3];", lambda: "[s stringByTrimmingCharactersInSet:[CharacterSet whitespaceCharacterSet]];", lambda: "xs = [ys copy];",
        lambda: "auto e = Error; n = arc4random();", lambda: "[s caseInsensitiveCompare:t]; [s integerValue]; [s lastPathComponent];"])()
    return "\n".join(imports) + "\n" + "\n".join(declare() for _ in range(R.randrange(3))) + (f"\n@implementation {name()}\n- ({held()})m:({held()})x {{ {' '.join(use() for _ in range(R.randrange(1, 4)))} }}\n@end" if R.random() < .7 else "") + "\n" + c(["", "", "", "'", "/*"] if R.random() < .06 else [""])

def several_types():
    """Interfaces, enumerations, other words for types and `id<…>` in every place, right or nearly."""
    c = R.choice; name = lambda: c(["Ball", "Node", "Box", "Speed", "Kind", "Each"]); rare = lambda right, wrong: right if R.random() < .93 else wrong
    inner = lambda: rare(c(["Node *", "Node *", "id<Player>", "int", "Speed", "String *", "Box *"]), c(["id<Player> *", "id", "Node", "Node **", "id<>"]))
    ty = lambda: c([f"{name()} *", name(), "int", f"Array<{inner()}> *", f"MutableArray<{inner()}> *", f"Dictionary<String *, {inner()}> *", f"MutableDictionary<{c(['int, ', 'String *, ', ''])}{inner()}> *", "id<Player>", "const id<Player>"])
    declare = lambda: c([lambda: f"@interface {name()} : {c(['Struct', 'Object', 'Object'])}\n@property {c(['', '(strong) '])}{ty()} {c(['a', 'Speed', 'b'])};\n- ({ty()}){c(['m', 'Ball', 'Speed'])}:({ty()})x;\n@end", lambda: f"typedef {c([name(), 'int', 'Speed', 'float'])} {c([name(), 'Speed', 'Each', 'int'])};",
        lambda: f"typedef void (^Each)({c([name(), 'int'])} x);", lambda: f"typedef enum {{ Red, Blue }} {name()};", lambda: "@protocol Player\n- (void)play;\n@end", lambda: f"typedef struct {{ {name()} a; Speed s; }} {name()};", lambda: f"const Speed N = {c(['1', '2'])};"])()
    use = lambda: c([lambda: f"{ty()} v = [{name()} make:x];", lambda: f"for ({c(['id<Player>', name() + ' *'])} p in all) {{ [p play]; }}", lambda: f"x.{name()} = ({c(['Speed', 'int', 'Kind'])})y;", lambda: f"[{name()} {name()}:({name()}){{1}}];", lambda: "id<Player> p = q;", lambda: f"int {name()} = 3;",
        lambda: f"{name()} *n = [[{name()} alloc] init];", lambda: "[xs each:^(Speed x) { y = x; }];"])()
    return "\n".join(declare() for _ in range(R.randint(1, 5))) + (f"\n@implementation {name()}\n{c('+-')} ({ty()})m:({ty()})x {{ {' '.join(use() for _ in range(R.randint(1, 3)))} }}\n@end\n" if R.random() < .8 else "\n")

def worked_out():
    """Constants to be worked out, right or nearly, of all types and by all signs, with numbers near the ends of the types."""
    c = R.choice; types = ["int", "int", "UInteger", "Integer", "UInt32", "Byte", "UInt64", "Int64", "float", "float", "double", "double", "BOOL", "String *"]; made = []
    ends = [0, 1, 2, 3, 5, 7, 8, 31, 32, 33, 63, 64, 127, 128, 255, 256, 65535, 2**24, 2**24 + 1, 2**31 - 1, 2**31, 2**31 + 1, 2**32 - 1, 2**32, 2**53, 2**53 + 1, 2**62, 2**63 - 1, 2**63, 2**63 + 1, 2**64 - 1]
    given = ["M_PI", "M_E", "M_SQRT1_2", "INT_MAX", "INT_MIN", "INT64_MIN", "IntegerMax", "IntegerMin", "UIntegerMax", "UINT_MAX", "UINT8_MAX", "INFINITY", "NAN", "FLT_MAX", "FLT_MIN", "FLT_EPSILON", "DBL_MAX", "DBL_MIN", "DBL_EPSILON", "INT64_MAX", "UINT64_MAX", "M_2_SQRTPI"]
    def leaf(t):
        near = [n for n, u in made if u == t] or [n for n, _ in made] or ["1"]
        if R.random() < .04: return c(given)
        if R.random() < .015: return c(["later", "nothing", "[T f]", '@"s"', "YES", "sqrt(2.0)", "xs[0]"])
        if R.random() < .4: return c(near)
        if t == "BOOL": return c(["YES", "NO"])
        if t == "String *": return c(['@"a"', '@"b\\n"', c(near)])
        if t == "float": return c(["1.5f", "0.1f", "3", "16777217", "1e30f", "0.0f", "2.0"])
        if t == "double": return c(["1.5", "0.1", "3", "9007199254740993", "1e300", "0.0", "2.5f"])
        top = {"int": 2**31, "Byte": 256, "UInt32": 2**32}.get(t, 2**64)
        return str(c([n for n in ends if n < top] if R.random() < .95 else ends))
    def value(t, deep=0):
        if deep > 2 or R.random() < .4: return leaf(t)
        v = lambda u=t: value(u, deep + 1); number = lambda: c(types[:-2])
        if t == "BOOL": return c([lambda: (lambda u: f"{v(u)} {c(['<', '<=', '>', '>=', '==', '!='])} {v(u)}")(number()), lambda: f"!{v()}", lambda: f"({v()} {c(['&&', '||'])} {v()})", lambda: f"({v()} ? {v()} : {v()})"])()
        whole = t not in ("float", "double", "String *")
        return c([lambda: f"({v()} {c(['+', '-', '*', '/'])} {v()})", lambda: f"({v()} {c(['+', '-', '*', '/', '%', '&', '|', '^', '<<', '>>'] if whole or R.random() < .02 else ['+', '-', '*', '/'])} {v()})", lambda: f"({v()} {c(['<<', '>>', '/', '%'])} {c(['1', '3', '8', '31', '0', '64', '-1'])})" if whole else v(),
            lambda: "-" + v(), lambda: f"~{v()}" if whole else v(), lambda: f"({t})({v(number())})", lambda: f"({value('BOOL', deep + 1)} ? {v()} : {v()})", lambda: f"{c(['MIN', 'MAX'])}({v()}, {v()})", lambda: v(number()) if R.random() < .1 else v()])()
    out = []
    for i in range(R.randint(1, 4)):
        t = c(types); n = f"C{i}" if R.random() < .97 else c(["C0", "M_PI", "INT_MAX"])
        out.append(f"const {t} {n} = {value(t)};"); made.append((n, t))
    return "\n".join(out + ["const int later = 4;"] * (R.random() < .5)) + "\n"

def cases():
    """Enumerations and what is made of their names, and constant arrays, right or nearly."""
    c = R.choice; kinds = {"Color": ["Red", "Green", "Blue"], "Shape": ["Square", "Circle"], "Many": [f"M{i}" for i in range(9)]}
    out = [f"typedef enum{c(['', ' : int', ' Tag'])} {{ {', '.join(n + c(['', '', '', f' = {c(names)}', ' = 3']) if R.random() < .3 else n for n in names)} }} {k};" for k, names in kinds.items() if R.random() < .9]
    of = lambda k: c(kinds[k]) if R.random() < .75 else c(["Red", "Square", "M3", "7", "x", "N"]); kind = lambda: c(list(kinds))
    out += ["const int N = 3;"] * (R.random() < .8) + [c([lambda: f"const int {'N' if R.random() < .1 else 'N' + str(R.randrange(99))} = {c(['4', '2', '0', 'Red'])};", lambda: f"const {c(['int', 'float', 'Byte', 'Ball'])} TABLE[{c(['', 'N', '4', '2'])}] = {{{', '.join(c(['1', '2', 'N', 'Red', '2 + N', '1.5f']) for _ in range(R.randrange(5)))}}};", lambda: f"const {c(['String *', 'String *const '])}WORDS[{c(['', 'N', '3', '70000'])}] = {{{', '.join(c(['@\"a\"', '@\"b\"', 'SAID', 'N']) for _ in range(R.randrange(1, 5)))}}};", lambda: 'const String *SAID = @"said";'])() for _ in range(R.randrange(4))]
    def use():
        k = kind(); x = c(["k", "p.kind", "self.kind"])
        some = kinds[k] if R.random() < .5 else R.sample(kinds[k], R.randint(1, len(kinds[k])))
        return c([lambda: f"switch ({x}) {{ {' '.join('case ' + (n if R.random() < .97 else of(k)) + ': break;' for n in some)} {c(['', '', 'default: break;'])} }}", lambda: f"{k} k = {of(k)};", lambda: f"{{ {k} {c(['k', 'j'])} = {of(k)}; k = {of(k)}; if (k {c(['==', '!='])} {of(k)}) {{ int k = 3; k = Red; }} }}", lambda: f"{x} {c(['=', '==', '!='])} {of(k)};",
            lambda: f"{k} *k; k = {of(k)};", lambda: "return TABLE[k];", lambda: "int s = TABLE.count; for (int x in TABLE) { s += x; }", lambda: "String *w = WORDS[1];", lambda: "int TABLE = 3; TABLE += 1;", lambda: "[xs each:^(int x) { y = TABLE[x]; }];", lambda: "TABLE[0] = 2;"])()
    k = kind()
    return "\n".join(out) + f"\n@interface T : Struct\n@property {kind()} kind;\n@property {c([kind(), 'int'])} {'kind' if R.random() < .03 else 'other'};\n@end\n@implementation T\n- (int)m:({k})k with:({kind()}){c(['j', 'TABLE'])} {{ {' '.join(use() for _ in range(R.randint(1, 3)))} return 0; }}\n+ ({kind()})n:({kind()})k {{ {use()} return 0; }}\n@end\n"

def project(d):
    """Files that import each other and packages, right or nearly, in the folder `d`: the file to begin with."""
    c = R.choice; most = lambda right, wrong: c(right) if R.random() < .95 else c(wrong)
    put = lambda path, text: (path.parent.mkdir(parents=True, exist_ok=True), path.write_text(text, newline=""))
    names = ["main.wyv", "a.wyv", "b.wyv", "sub/c.wyv"][:R.randint(1, 4)]; packages = R.sample(["Physics", "Sound", "Waves"], c([0, 0, 1, 2, 3, 3])); renamed = lambda: c([f" ({most(['Ball', 'Box'], ['1', ''])} {most(['as'], ['is'])} {most(['Mine', 'Ball', 'Other'], [''])}{c(['', ', World as W', ','] if R.random() < .3 else [''])})"] + [""] * 3)
    def file(here, others, needs):
        out = [f'#import "{os.path.relpath(o, os.path.dirname(here) or ".")}"' for o in R.sample(others, R.randint(0, min(2, len(others))))]
        if R.random() < .12: out.append(c(['#import "none.wyv"', '#import "/etc/hosts.wyv"', '#import "a.txt"', '#import ".wyv"', '#import "A.wyv"', '#import "Package.wyv"', '#import "../out.wyv"', f'#import "./{os.path.basename(here)}"', '#import "sub"', '#import "folder.wyv"', *out]))
        out += [f"@import {n}{renamed()};" for n in R.sample(needs, R.randint(0, len(needs)))]
        if R.random() < .06: out.append(c(["@import Nothing;", "@import Game;", "@import ;", "@import Physics", *[f"@import {n};" for n in needs]]))
        return content(out)
    versions = {n: (f"1.{R.randrange(4)}.0", f"1.{R.randrange(3)}.0") for n in packages}; fetched = {n for n in packages if R.random() < .4}
    def requires(who): return "".join(f"@requires {n} " + (f'{versions[n][1]} from:@"a.b/{n.lower()}"\n' if n in fetched else f'at:@"{most(["../" * who + n], ["nowhere", "."])}"\n') for n in packages if R.random() < .93)
    put(d / "out.wyv", content([])); (d / "game/folder.wyv").mkdir(parents=True)
    lock = []
    for k, n in enumerate(packages):
        folder = d / f"store/a.b/{n.lower()}@{versions[n][0]}" if n in fetched else d / "game" / n
        others = [f"{x}.wyv" for x in "xy"][:R.randint(1, 2)] if R.random() < .97 else []; needs = packages if R.random() < .15 else packages[k + 1:]
        put(folder / "Package.wyv", f"@package {most([n], ['Game', 'String', 'Other'])}\n" + (requires(1) if R.random() < .8 else "") + most(["@end\n"], [""]))
        for o in others: put(folder / o, file(o, [x for x in others if x != o], needs) + c(["", "", "", "int main(void) { return 0; }\n"]))
        if n in fetched:
            if R.random() < .3: put(folder / "deep/note.txt", "x\n")
            files = sorted((str(f.relative_to(folder)).encode(), f.read_bytes()) for f in folder.rglob("*") if f.is_file())
            all = hashlib.sha256(b"".join(hashlib.sha256(t).hexdigest().encode() + b"  " + p + b"\n" for p, t in files)).hexdigest()
            if R.random() < .95: lock.append(f"a.b/{n.lower()} {versions[n][0]} sha256:{all if R.random() < .93 else '0' * 64}\n")
            if R.random() < .03: put(folder / "new.wyv", "")
    if packages or R.random() < .3: put(d / "game/Package.wyv", f"@package Game\n{requires(0)}@end\n")
    if lock or R.random() < .1: put(d / "game/Package.lock", "".join(lock) + most([""], ["what\n"]))
    if R.random() < .05: put(d / "game/sub/Package.wyv", "@package Inner\n@end\n")
    for n in names: put(d / "game" / n, file(n, [x for x in names if x != n], packages))
    return d / "game/main.wyv"

def altered(texts):
    """A real program with a word less, twice, or another one in its place."""
    all = WORDS.findall(R.choice(texts)); i = R.randrange(len(all)); j = R.randrange(len(all))
    k = R.randrange(4)
    if k == 0: del all[i]
    elif k == 1: all.insert(i, all[j])
    elif k == 2: all[i] = all[j]
    else: all[i], all[j] = all[j], all[i]
    return "".join(all)

def same(what, files, *how, part="tokens", say=True):
    mine, theirs = (subprocess.run([*tool, *how, *map(str, files)], capture_output=True, timeout=300) for tool in ([*{"passes": [PASSES, str(ROOT / "rattle/wyve/src/sources")], "loads": [LOADS, str(ROOT / "rattle/wyve/src/sources")], "joined": [JOINED, str(ROOT / "rattle/wyve/src/sources")]}.get(part, [{"tokens": TOKENS, "exprs": EXPRS, "modules": MODULES, "packages": PACKAGES}.get(part)])], [DUMP, part]))
    if mine.returncode: sys.exit(f"{what}: mine stopped with {mine.returncode}: {mine.stderr.decode()[-300:]}")
    a, b = mine.stdout.split(b"\n"), theirs.stdout.split(b"\n")
    for i, (x, y) in enumerate(zip(a, b)):
        if x != y:
            file = next((l for l in reversed(a[:i + 1]) if l.startswith(b"== ")), b"?").decode()
            # a made one is gone afterwards, so it is shown
            text = Path(file[3:]).read_text(errors="replace") if file.startswith("== /") and "tmp" in file else ""
            sys.exit(f"{what}: {file}\n  Wyve:   {x.decode()[:600]}\n  Rattle: {y.decode()[:600]}\n{text[:6000]}")
    if len(a) != len(b): sys.exit(f"{what}: one says more than the other")
    wrong = [l.split(b" wrong ", 1)[1] for l in a if b" wrong " in l]; kinds = {re.sub(rb"`[^`]*`", b"`", l) for l in wrong}
    if say: print(f"{what}: {len(files)} files, {len(a)} lines, the same; {len(wrong)} with a mistake, of {len(kinds)} kinds")

programs = sorted(p for d in ("tests", "examples", "bench") for p in (ROOT / d).rglob("*.wyv"))
same("programs", programs)
same("programs, with the names", programs, "--names")
same("programs, for 32 bits", programs, "--names", "--narrow", "--own", "Object", "--own", "Set")
same("what comes before the parser", programs, part="passes")
same("with all that they import", programs, part="loads"); same("the same for 32 bits", programs[::9], "--narrow", part="loads"); same("one module of all that", programs, part="joined")
same("as packages, and their hashes", programs, part="packages")
same("an expression, a type and a statement from each token", programs, part="exprs")
same("whole programs", programs, part="modules")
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
    described = []
    for i in range(MANY * 4):
        described.append(Path(d) / f"package{i}.wyv"); described[-1].write_text(package(), newline="")
    same("what is written about packages", described, part="packages")
    # fetched packages have one place for all, so there is a run for each few
    projects = [project(Path(d) / f"project{i}") for i in range(MANY)]
    for i, p in enumerate(projects):
        if (p.parent.parent / "store").exists(): (Path(d) / f"project{i}").rename(Path(d) / f"fetched{i}")
    os.environ["WYVE_PACKAGES"] = str(Path(d) / "nowhere"); same("files that import each other", [p for p in projects if p.exists()], part="loads"); same("one module of these", [p for p in projects if p.exists()], part="joined")
    for f in sorted(Path(d).glob("fetched*"))[:MANY // 10]:
        os.environ["WYVE_PACKAGES"] = str(f / "store"); same("packages that were fetched", [f / "game/main.wyv"], part="joined", say=False)
    exprs = []
    for i in range(MANY):
        exprs.append(Path(d) / f"expr{i}.wyv"); exprs[-1].write_text(";\n".join(R.choice([expression, expression, type_of])() for _ in range(8)) + "\n", newline="")
    same("expressions and types, from each token", exprs, part="exprs")
    stmts = []
    for i in range(MANY):
        stmts.append(Path(d) / f"stmt{i}.wyv"); stmts[-1].write_text("\n".join(statement() for _ in range(6)) + "\n}\n", newline="")
    same("statements, from each token", stmts, part="exprs")
    same("the same from each token of broken texts", files, part="exprs")
    first = []
    for i in range(MANY * 3):
        first.append(Path(d) / f"first{i}.wyv"); first[-1].write_text("\n".join(before() for _ in range(R.choice([1, 1, 2, 4]))) + "\n", newline="")
    same("made for what comes before the parser", first, part="passes")
    for i in range(MANY * 3):
        first[i].write_text(holding(), newline="")
    same("what properties hold", first, part="passes")
    same("broken texts, before the parser", files, part="passes")
    # few at a time, as the first mistake ends it
    several = []; small = [t for t in texts if len(t) < 6000]
    for i in range(MANY):
        several.append(Path(d) / f"several{i}.wyv"); several[-1].write_text(several_types(), newline="")
    same("words for types, and objects in arrays", several, part="joined")
    for i in range(MANY):
        several[i].write_text((worked_out if i % 3 else cases)(), newline="")
    same("constants, enumerations and constant arrays", several, part="joined")
    for i in range(MANY // 2):
        several[i].write_text(altered(small), newline="")
    same("one module of programs with a word changed", several[:MANY // 2], part="joined")
    decls = []; small = [t for t in texts if len(t) < 6000]
    for i in range(MANY * 4):
        decls.append(Path(d) / f"decl{i}.wyv"); decls[-1].write_text("\n".join((aimed if i % 3 else declaration)() for _ in range(R.choice([1, 1, 1, 2]))) + "\n", newline="")
    same("declarations", decls, part="modules")
    for i in range(MANY):
        decls[i].write_text(altered(small), newline="")
    same("programs with a word changed", decls[:MANY], part="modules")
    same("broken texts", files); same("broken texts, with the names", files, "--names"); same("broken texts of the library", files, "--inside")
