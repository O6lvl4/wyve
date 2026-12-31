#!/usr/bin/env python3
"""End-to-end tests for wyvec: the one in build/, or that of the variable WYVEC. Run from anywhere."""
import concurrent.futures, hashlib, json, math, os, random, re, shutil, subprocess, sys, tempfile, threading, time
from pathlib import Path

HERE = Path(__file__).resolve().parent
EX = HERE / "examples"
WYVEC = Path(os.environ.get("WYVEC", HERE / "build/wyvec")).resolve()
OK, REFUSED, UNSUPPORTED = 0, 1, 3
os.environ["WYVE_CACHE"] = ""

if sys.platform == "linux":
    # Many programs here are meant to stop with a signal. For each of them the system would write down all of its memory, which kept some machines
    # of CI busy for ten minutes. If that goes to a program, as on Ubuntu, a limit of 0 does not turn it off: 1 does.
    import resource; resource.setrlimit(resource.RLIMIT_CORE, (1, 1) if resource.getrlimit(resource.RLIMIT_CORE)[1] != 0 else (0, 0))

def run(*args, env={}):
    # the tests are about what `exe` and `lib` make; `quick_builds` is about the other
    if len(args) > 2 and args[:2] == (WYVEC, "run") and "--quick" not in args: args = (*args[:3], "--release", *args[3:])
    if args[:2] == (WYVEC, "run"): args = [a for a in args if a != "--quick"]
    # far more than any takes alone: on the machines of CI up to sixteen run at the same time on four cores
    p = subprocess.run([str(a) for a in args], capture_output=True, text=True, timeout=600, env={**os.environ, **env})
    return p.returncode, p.stdout + p.stderr

def codes(out): return set(re.findall(r"WVN\d+", out))

def expect(cond, detail=""):
    if not cond: raise AssertionError(detail)

def refusal(path, code):
    rc, out = run(WYVEC, "check", path)
    expect(rc == REFUSED, out)
    expect(code is None or codes(out) == {code}, out)

HEAD = """@interface T
{contracts}
+ (void)f:(float *{xq})x y:(float *{yq})y s:(float)s count:(UInteger)n;
@end
@implementation T
+ (void)f:(float *{xq})x y:(float *{yq})y s:(float)s count:(UInteger)n
{{
{body}
}}
@end
"""
def src(body, contracts="@vectorize(require)", xq="restrict", yq="restrict"):
    return HEAD.format(body=body, contracts=contracts, xq=xq, yq=yq)
def loop(body): return "for (UInteger i = 0; i < n; i++) { " + body + " }"

def bloop(cond, body, start=0): return f"for (UInteger i = {start}; {cond}; i++) {{ {body} }}"
B = "@bounds(x: n, y: n)"
AIR = "@profile(airborne) @effect(reads(y), writes(x)) @bounds(x: n, y: n) @limit(n: 64)"

def outer(old="", new="", bounds="@bounds(a: k * r, b: k * w, c: r * s)", c="float *restrict"):
    """The loops of `@outer(require)`, with one thing changed."""
    sig = f"+ (void)f:(const float *)a b:(const float *)b c:({c})c r:(UInteger)r w:(UInteger)w k:(UInteger)k s:(UInteger)s o:(UInteger)o"
    body = "for (UInteger p = 0; p < k; p++) { for (UInteger i = 0; i < r; i++) { for (UInteger j = 0; j < w; j++) { c[i * s + o + j] = fma(a[p * r + i], b[p * w + j], c[i * s + o + j]); } } }"
    assert old in body
    return (f"@interface T\n{bounds} @outer(require) {sig};\n@end\n@implementation T\n{sig} "
            f"{{ {body.replace(old, new, 1)} }}\n@end\n")
def scan(test="a[i] != b[i]", ret="i", start="0"):
    """The loop of `@scan(require)`, with one thing changed."""
    sig = "+ (UInteger)scan:(const Byte *)a and:(const Byte *)b for:(Byte)c count:(UInteger)n"
    return (f"@interface T\n@bounds(a: n, b: n) @scan(require)\n{sig};\n@end\n@implementation T\n{sig}\n"
            f"{{ for (UInteger i = {start}; i < n; i++) {{ if ({test}) {{ return {ret}; }} }} return n; }}\n@end\n")
def turn(old="", new="", b="float *restrict"):
    """The loops of `@transpose(require)`, with one thing changed."""
    sig = f"+ (void)f:(const float *)a b:({b})b r:(UInteger)r w:(UInteger)w"
    body = "for (UInteger p = 0; p < w; p++) { for (UInteger i = 0; i < r; i++) { b[p * r + i] = a[i * w + p]; } }"
    assert old in body
    return (f"@interface T\n@bounds(a: r * w, b: w * r) @transpose(require) {sig};\n@end\n@implementation T\n{sig} "
            f"{{ {body.replace(old, new, 1)} }}\n@end\n")
def properties(fields):
    return "".join(f"@property {f.strip()};\n" for f in fields.split(";") if f.strip())

def struct(body, fields="float x; int hits;", base="Struct", params="(P *)p", bounds="@bounds(p: n)"):
    """A function on an array of structs."""
    sig = f"+ (void)f:{params} count:(UInteger)n"
    return (f"@interface P : {base}\n{properties(fields)}@end\ntypedef struct {{ float x; int hits; }} Q;\n"
            f"@interface T\n{bounds} {sig};\n@bounds(q: n) + (void)g:(Q *)q count:(UInteger)n;\n@bounds(x: n) + (void)h:(float *)x count:(UInteger)n;\n@end\n"
            f"@implementation T\n{sig} {{ {body} }}\n+ (void)g:(Q *)q count:(UInteger)n {{ q[0].x = 1.0f; }}\n"
            f"+ (void)h:(float *)x count:(UInteger)n {{ if (n > 1) {{ x[n - 1] = 1.0f; }} }}\n@end\n")
def method(use, body="self.x += d;", sign="-", base=" : Struct\n@property float x;", params="(P *)p"):
    """A struct with a method, and a function that uses it."""
    m = f"{sign} (void)moveBy:(float)d;\n- (float)twice;"
    return (f"@interface P{base}\n{m}\n@end\n@interface T\n@bounds(p: n) + (void)f:{params} count:(UInteger)n;\n@end\n"
            f"@implementation P\n{sign} (void)moveBy:(float)d {{ {body} }}\n- (float)twice {{ return self.x * 2.0f; }}\n@end\n"
            f"@implementation T\n+ (void)f:{params} count:(UInteger)n {{ {use} }}\n@end\n")
def drift(old="", new="", layout="@layout(columns)", ptr="P *restrict"):
    """A kernel on structs in columns, with one thing changed."""
    sig = f"+ (void)f:({ptr})p count:(UInteger)n by:(float)d"
    body = "for (UInteger i = 0; i < n; i++) { p[i].x += p[i].v * d; }"
    assert old in body
    return (f"{layout} typedef struct {{ float x, v; int hits; }} P;\n@interface T\n@bounds(p: n) @vectorize(require) {sig};\n@end\n"
            f"@implementation T\n{sig} {{ {body.replace(old, new)} }}\n@end\n")
def in_columns(name):
    """The struct tests again, every struct in columns."""
    text = re.sub(r"(?m)^(@interface \w+ : Struct|typedef struct)", r"@layout(columns)\n\g<0>", (HERE / f"tests/{name}.wyv").read_text())
    expect("@layout" in text)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / f"{name}.wyv"; f.write_text(text); oracle(f)
def text(body, contracts="", more=""):
    """A function on a string and an array of bytes."""
    sig = "+ (void)f:(String)s into:(Byte *)b count:(UInteger)n"
    return (f"@interface T\n{contracts} @bounds(b: n) {sig};\n+ (void)g:(String)t;\n{more}@end\n@implementation T\n{sig} {{ {body} }}\n"
            f"+ (void)g:(String)t {{ return; }}\n@end\n")
def grown(body, before="", inner="[xs addObject:1.0];"):
    """Calls of functions that can grow what they are passed."""
    return ("@interface T\n+ (void)add:(MutableArray<double> *)xs;\n+ (void)both:(MutableArray<double> *)a and:(MutableArray<double> *)b;\n+ (void)count:(MutableDictionary<int> *)d;\n@end\n"
            "@implementation T\n+ (void)add:(MutableArray<double> *)xs { " + inner + " }\n+ (void)both:(MutableArray<double> *)a and:(MutableArray<double> *)b { [a addObject:b[0]]; }\n"
            "+ (void)count:(MutableDictionary<int> *)d { d[@\"n\"] += 1; }\n@end\n"
            "int main(void) { MutableArray<double> *xs = [MutableArray<double> array]; " + before + " " + body + " return 0; }\n")
def calls(body, effect="", bounds="@bounds(x: n, y: n, z: n, c: n)"):
    sig = ("+ (void)f:(float *restrict)x y:(float *restrict)y z:(float *)z "
           "c:(const float *restrict)c count:(UInteger)n")
    g = "+ (void)g:(const float *restrict)x y:(float *restrict)y count:(UInteger)n"
    return f"""@interface T
@effect(reads(x), writes(y)) @bounds(x: n, y: n) {g};
+ (int)k:(int)a;
+ (float)q:(float)a;
{effect} {bounds} {sig};
@end
@implementation T
{g} {{ {loop("y[i] = x[i];")} }}
+ (int)k:(int)a {{ return a - 1; }}
+ (float)q:(float)a {{ return a; }}
{sig} {{ {body} }}
@end
"""

INLINE = {  # name: (source, exit code, WVN code)
  "read ahead":        (src(loop("x[i] = x[i + 1];")), REFUSED, "WVN014"),
  "read behind":       (src(loop("x[i] = x[i - 1];")), REFUSED, "WVN014"),
  "cross statement":   (src(loop("x[i] = s; y[i] = x[i + 1];")), REFUSED, "WVN014"),
  "output dependence": (src(loop("x[i] = s; x[i + 1] = s;")), REFUSED, "WVN014"),
  "invariant write":   (src(loop("x[0] = s;")), REFUSED, "WVN014"),
  "invariant read":    (src(loop("x[i] = x[0];")), REFUSED, "WVN014"),
  "no loop":           (src("x[0] = s;"), REFUSED, "WVN010"),
  "may alias":         (src(loop("x[i] = y[i];"), xq="", yq=""), REFUSED, "WVN012"),
  "may alias, no vectorize": (src(loop("x[i] = y[i];"), contracts="", xq="", yq=""), OK, None),
  "one noalias":       (src(loop("x[i] = y[i];"), xq=""), OK, None),
  "scalar recurrence": (src(loop("x[i] = x[i - 1];"), contracts=""), OK, None),
  "undeclared read":   (src(loop("x[i] = y[i];"), "@effect(writes(x))"), REFUSED, "WVN003"),
  "negative zero":     (src(loop("x[i] = s / 0.0f;")), REFUSED, "WVN071"),
  "bad effect name":   (src(loop("x[i] = s;"), "@effect(writes(q))"), REFUSED, None),
  "effect on scalar":  (src(loop("x[i] = s;"), "@effect(writes(x, s))"), REFUSED, None),
  "huge float":        (src(loop("x[i] = 1e39f;")), REFUSED, None),
  "int as float":      (src(loop("x[i] = 2;")), REFUSED, None),
  "UInteger as float":    (src(loop("x[i] = i;")), REFUSED, None),
  "write to scalar":   (src(loop("s = 1.0f;")), REFUSED, None),
  "width 3":           (src(loop("x[i] = s;"), "@vectorize(require, width: 3)"), REFUSED, None),
  "typo contract":     (src(loop("x[i] = s;"), "@vectorise(require)"), UNSUPPORTED, None),
    "passing: another type":  (grown("[T add:d];", "MutableArray<int> *d = [MutableArray<int> array];"), REFUSED, None),
"passing: fixed length":  (grown("[T add:d];", "Array<double> *d = @[1.0, 2.0];"), REFUSED, None),
"passing: a part":        (grown("[T add:xs + 1];"), REFUSED, None),
"passing: twice":         (grown("[T both:xs and:xs];"), REFUSED, None),
"passing: another pool":  (grown("@autoreleasepool { [T add:xs]; }"), 0, None),
"passing: an array as a dictionary": (grown("[T count:xs];"), REFUSED, None),
"passing: a dictionary as an array": (grown("[T add:d];", "MutableDictionary<double> *d = [MutableDictionary<double> dictionary];"), REFUSED, None),
"passing: another dictionary": (grown("[T count:d];", "MutableDictionary<double> *d = [MutableDictionary<double> dictionary];"), REFUSED, None),
"passing: grown in a pool of its own": (grown("", inner="@autoreleasepool { [xs addObject:1.0]; }"), 0, None),
"passing: restrict":      (grown("").replace("(MutableArray<double> *)xs", "(MutableArray<double> *restrict)xs"), REFUSED, None),
"passing: @effect":       (grown("").replace("+ (void)add:", "@effect(reads(xs)) + (void)add:", 1), UNSUPPORTED, None),
"passing: const":         (grown("").replace("(MutableArray<double> *)xs", "(const MutableArray<double> *)xs"), UNSUPPORTED, None),
"passing: and return an array": ("@interface T\n+ (Array<int> *)f:(MutableArray<int> *)xs;\n@end\n@implementation T\n+ (Array<int> *)f:(MutableArray<int> *)xs { return xs; }\n@end\n", 0, None),
"dictionary: of arrays": ("int main(void) { MutableDictionary<Array> *d = [MutableDictionary<Array> dictionary]; return 0; }", UNSUPPORTED, None),
"dictionary: a number as key": ("int main(void) { MutableDictionary<int> *d = [MutableDictionary<int> dictionary]; d[1] = 2; return 0; }", REFUSED, None),
"dictionary: another type": ("int main(void) { MutableDictionary<int> *d = [MutableDictionary<int> dictionary]; d[@\"a\"] = 2.5; return 0; }", REFUSED, None),
"dictionary: by itself": ("int main(void) { MutableDictionary<int> *d = [MutableDictionary<int> dictionary]; int n = d; return 0; }", REFUSED, None),
"dictionary: no such method": ("int main(void) { MutableDictionary<int> *d = [MutableDictionary<int> dictionary]; [d addObject:1]; return 0; }", REFUSED, None),
"dictionary: another pool": ("int main(void) { MutableDictionary<int> *d = [MutableDictionary<int> dictionary]; @autoreleasepool { d[@\"a\"] = 1; } return 0; }", 0, None),
"dictionary: declared twice": ("int main(void) { MutableDictionary<int> *d = [MutableDictionary<int> dictionary]; MutableDictionary<int> *d = [MutableDictionary<int> dictionary]; return 0; }", REFUSED, None),
"dictionary: the name again": ("int main(void) { MutableDictionary<int> *d = [MutableDictionary<int> dictionary]; int d = 1; return d; }", REFUSED, None),
"sort: const":        ("@interface T\n@bounds(xs: n) + (void)f:(const int *)xs count:(UInteger)n;\n@end\n@implementation T\n+ (void)f:(const int *)xs count:(UInteger)n { [xs sort]; }\n@end\n", REFUSED, None),
"old name: a type":    ("int main(void) { usize i = 0; return (int)i; }", REFUSED, None),
"peak: nothing":      (src(loop("x[i] = s;"), "@peak(0%)"), REFUSED, None),
    "peak: too much":     (src(loop("x[i] = s;"), "@peak(101%)"), REFUSED, None),
    "peak: past the limit": (src(loop("x[i] = s;"), "@limit(n: 100) @peak(50%, at: 101)"), REFUSED, None),
    "peak: two loops":    (src(loop("x[i] = s;") + loop("x[i] = s;"), "@peak(50%)"), UNSUPPORTED, None),
    "peak: a function":   (text("return;", "@peak(50%)"), UNSUPPORTED, None),
  "nested loop":       (src(loop("for (UInteger j = 0; j < n; j++) { x[j] = s; }")), UNSUPPORTED, None),
  "nested loop, one name": (src(loop(loop("x[i] = s;"))), REFUSED, None),
  "bounds: canonical":       (src(loop("x[i] = y[i];"), B), OK, None),
  "bounds: ahead":           (src(loop("x[i] = y[i + 1];"), B), REFUSED, "WVN070"),
  "bounds: ahead, narrowed": (src(bloop("i + 1 < n", "x[i] = y[i + 1];"), B), OK, None),
  "bounds: narrowed by one, reads two": (src(bloop("i + 1 < n", "x[i] = y[i + 2];"), B), REFUSED, "WVN070"),
  "bounds: behind":          (src(loop("x[i] = y[i - 1];"), B), REFUSED, "WVN070"),
  "bounds: behind, later start": (src(bloop("i < n", "x[i] = y[i - 1];", 1), B), OK, None),
  "bounds: constant":        (src("x[0] = s;", B), REFUSED, "WVN070"),
  "bounds: literal loop":    (src(bloop("i < 4", "x[i] = s;"), B), REFUSED, "WVN070"),
  "bounds: write":           (src(loop("x[i + 1] = s;"), B), REFUSED, "WVN070"),
  "bounds: not a length":    (src(loop("x[i] = s;"), "@bounds(x: s)"), REFUSED, "WVN070"),
  "bounds: duplicate":       (src(loop("x[i] = s;"), "@bounds(x: n, x: n)"), REFUSED, None),
  "condition overflow":      (src(bloop("i + 18446744073709551615 < n", "x[i] = s;", 1), ""), REFUSED, None),
  "subscript near 2^64":     (src(loop("x[i] = y[i + 9223372036854775808];"), ""), REFUSED, None),
  "bound near 2^64":         (src(bloop("i < 18446744073709551615", "x[i] = s;"), ""), REFUSED, None),
  "airborne: complete":      (src(loop("x[i] = y[i];"), AIR), OK, None),
  "airborne: no effect":     (src(loop("x[i] = y[i];"), AIR.replace("@effect(reads(y), writes(x))", "")), REFUSED, "WVN080"),
  "airborne: no length":     (src(loop("x[i] = y[i];"), AIR.replace(", y: n", "")), REFUSED, "WVN080"),
  "airborne: no limit":      (src(loop("x[i] = y[i];"), AIR.replace("@limit(n: 64)", "")), REFUSED, "WVN080"),
  "airborne: bare access":   (src("x[0] = s;", AIR.replace("x: n, ", "")), REFUSED, "WVN080"),
  "unknown profile":         (src(loop("x[i] = s;"), "@profile(space)"), REFUSED, None),
  "fn: no length":      (src("while (n > 5) { x[n] = s; }", contracts=""), UNSUPPORTED, None),
  "fn: undeclared write": (src("while (n > 5) { x[n] = s; }", "@bounds(x: n) @effect(reads(x))"), REFUSED, "WVN003"),
  "fn: assign parameter": (src("if (n > 5) { n = 3; }", contracts=""), OK, None),
  "fn: assign loop variable": (src(loop("int a = 1; i = 0;"), contracts=""), REFUSED, "WVN072"),
  "fn: undefined after scope": (src("if (n > 5) { int a = 1; } if (a > 1) { return; }", contracts=""), REFUSED, None),
  "fn: shadowing":      (src("int s = 1;", contracts=""), REFUSED, None),
  "fn: mixed types":    (src("int a = 1; if (a < n) { return; }", contracts=""), OK, None),
  "fn: float index":    (src("while (n > 5) { x[s] = s; }", B), REFUSED, None),
  "fn: huge int":       (src("int a = 2147483648;", contracts=""), REFUSED, None),
  "fn: smallest int":   (src("int a = -2147483648;", contracts=""), OK, None),
  "fn: value from void": (src("return 1;", contracts=""), REFUSED, None),
  "fn: vectorize":      (src("int a = 1;", "@vectorize(require)"), UNSUPPORTED, None),
  "fn: no comparison":  (src("while (n) { return; }", contracts=""), OK, None),
  "fn: missing return": (src("if (n > 5) { return 1; }", contracts="").replace("(void)", "(int)"), REFUSED, None),
  "call: sound":          (calls("[T g:x y:y count:n];"), OK, None),
  "call: aliased":        (calls("[T g:x y:x count:n];"), REFUSED, "WVN050"),
  "call: not noalias":    (calls("[T g:x y:z count:n];"), REFUSED, "WVN050"),
  "call: effect leak":    (calls("[T g:x y:y count:n];", effect="@effect(reads(x))"), REFUSED, "WVN003"),
  "call: no length":      (calls("[T g:x y:y count:n];", bounds="@bounds(x: n)"), UNSUPPORTED, None),
  "call: labels swapped": (calls("[T g:x count:n y:y];"), REFUSED, None),
  "label: a keyword":     (src(loop("x[i] = s;"), contracts="").replace(" s:(float)s", " in:(float)s").replace(" count:", " for:"), OK, None),
  "parameter: a keyword": (src(loop("x[i] = s;"), contracts="").replace("(float)s", "(float)in"), REFUSED, None),
  "call: unknown":        (calls("[T h:x];"), REFUSED, None),
  "call: too few":        (calls("[T g:x y:y];"), REFUSED, None),
  "call: value from void": (calls("int a = [T g:x y:y count:n];"), REFUSED, None),
  "call: wrong type":     (calls("[T g:n y:y count:n];"), REFUSED, None),
  "call: through const":  (calls("[T g:x y:c count:n];"), REFUSED, None),
  "call: in while":       (calls("while ([T k:1] > 0) { return; }"), OK, None),
  "call: beside array":   (calls("float a = x[0] + [T q:1.0f];"), OK, None),
  "call: nested":         (calls("int a = [T k:[T k:2] + 1];"), OK, None),
  "call: discard result": (calls("[T k:2];"), OK, None),
  "buffer: ok":           (src("float b[n]; b[0] = s;", contracts=""), OK, None),
  "buffer: not declared in effect": (src("float b[n]; b[0] = s;", "@effect(reads(x))"), OK, None),
  "buffer: too late":     (src("int a = 1; float b[n];", contracts=""), OK, None),
  "buffer: in a block":   (src("if (n > 1) { float b[n]; }", contracts=""), OK, None),
  "buffer: name taken":   (src("float x[n];", contracts=""), REFUSED, None),
  "buffer: twice":        (src("float b[n]; int b[n];", contracts=""), REFUSED, None),
  "buffer: length from memory": (src("int a[n]; float b[a[0]];", contracts=""), REFUSED, None),
  "buffer: UInteger":        (src("UInteger b[n];", contracts=""), OK, None),
  "buffer: returned":     (src("float b[n]; return b;", contracts="").replace("(void)", "(float)"), REFUSED, None),
  "buffer: passed twice": (calls("float b[n]; [T g:b y:b count:n];"), REFUSED, "WVN050"),
  "buffer: passed on":    (calls("float b[n]; [T g:x y:b count:n];", effect="@effect(reads(x))"), OK, None),
  "fma: kernel":          (src(loop("x[i] = fma(s, y[i], x[i]);")), OK, None),
  "fma: carried":         (src(loop("x[i] = fma(s, x[i - 1], y[i]);")), REFUSED, "WVN014"),
  "fma: zero division":   (src(loop("x[i] = fma(s, y[i], x[i] / 0.0f);")), REFUSED, "WVN071"),
  "fma: two arguments":   (src(loop("x[i] = fma(s, y[i]);")), REFUSED, None),
  "fma: of an int":       (src("int a = 1; x[0] = fma(a, s, s);", "@bounds(x: n)"), REFUSED, None),
  "slice: ok":            (calls("[T g:x + 1 y:y count:n - 1];"), OK, None),
  "slice: still aliased": (calls("[T g:x y:x + n count:1];"), REFUSED, "WVN050"),
  "slice: by a pointer":  (calls("[T g:x + y y:y count:n];"), REFUSED, None),
  "slice: minus":         (calls("[T g:x - 1 y:y count:n];"), REFUSED, None),
  "product: kernel":      (src(loop("x[i] = s;"), "@bounds(x: n * n) @vectorize(require)"), UNSUPPORTED, None),
  "product: function":    (src("x[n * n - 1] = s;", "@bounds(x: n * n)"), OK, None),
  "product: not a length": (src("x[0] = s;", "@bounds(x: n * s)"), REFUSED, None),
  "outer: ok":            (outer(), OK, None),
  "outer: no fma":        (outer("fma(a[p * r + i], b[p * w + j], c[i * s + o + j])", "a[p * r + i] * b[p * w + j] + c[i * s + o + j]"), REFUSED, "WVN081"),
  "outer: starts at one": (outer("i = 0", "i = 1"), REFUSED, "WVN081"),
  "outer: factors swapped": (outer("a[p * r + i], b[p * w + j]", "b[p * w + j], a[p * r + i]"), REFUSED, "WVN081"),
  "outer: other element": (outer("+ o + j] = ", "+ o + i] = "), REFUSED, "WVN081"),
  "outer: may alias":     (outer(c="float *"), REFUSED, "WVN081"),
  "outer: other length":  (outer(bounds="@bounds(a: k * r, b: k * w, c: s * r)"), REFUSED, "WVN081"),
  "outer: one loop":      (src(loop("x[i] = s;"), "@bounds(x: n) @outer(require)"), REFUSED, "WVN081"),
  "scan: ok":             (scan(), OK, None),
  "scan: three tests":    (scan("a[i] != b[i] && a[i] >= c && b[i] < 'z'"), OK, None),
  "scan: a sum":          (scan("(int)a[i] + 1 == 5"), REFUSED, "WVN081"),
  "scan: elsewhere":      (scan("a[i + 1] == c"), REFUSED, "WVN081"),
  "scan: either":         (scan("a[i] == c || b[i] == c"), OK, None),
  "scan: both and either": (scan("(a[i] == c && b[i] == c) || a[i] < 9"), REFUSED, "WVN081"),
  "scan: either, not at once": (scan("a[i] == c || b[i + 1] == c"), REFUSED, "WVN081"),
  "scan: returns more":   (scan(ret="i + 1"), REFUSED, "WVN081"),
  "scan: from the second": (scan(start="1"), REFUSED, "WVN081"),
  "scan: ints":           (scan("a[i] == b[i]").replace("const Byte *", "const int *"), REFUSED, "WVN081"),
  "scan: other length":   (scan().replace("b: n", "b: m"), REFUSED, None),
  "transpose: ok":        (turn(), OK, None),
  "transpose: a copy":    (turn("a[i * w + p]", "a[p * r + i]"), REFUSED, "WVN081"),
  "transpose: scaled":    (turn("a[i * w + p]", "a[i * w + p] * 2.0f"), REFUSED, "WVN081"),
  "transpose: may alias": (turn(b="float *"), REFUSED, "WVN081"),
  "transpose: and outer": (turn().replace("@transpose(require)", "@transpose(require) @outer(require)"), REFUSED, None),
  "outer: no require":    (outer().replace("(require)", "(maybe)"), REFUSED, None),
  "and: of numbers":    (src("if (n && n) { return; }", contracts=""), OK, None),
  "and: as a number":   (src("int a = n > 1 && n < 3;", contracts=""), REFUSED, None),
  "bits: of floats":    (src("float a = s & s;", contracts=""), REFUSED, None),
  "bits: as in C":      (src("int a = 1; if (a & 1 == 0) { return; }", contracts=""), REFUSED, None),
  "cast: wrong type":   (src("int a = (float)n;", contracts=""), REFUSED, None),
  "cast: condition":    (src("int a = (int)(n > 1);", contracts=""), REFUSED, None),
  "cast: implicit":     (src("int a = n;", contracts=""), REFUSED, None),
  "cast: double":       (src("float a = (double)n;", contracts=""), REFUSED, None),
  "struct: ok":           (struct("p[0].x += 1.0f; P a = {1.0f, 2}; a.hits += 1; p[0] = a;"), OK, None),
  "struct: no such field": (struct("p[0].y = 1.0f;"), REFUSED, None),
  "struct: field's type": (struct("p[0].hits = 1.0f;"), REFUSED, None),
  "struct: whole as number": (struct("p[0] = 1.0f;"), REFUSED, None),
  "struct: other struct": (struct("Q a = p[0];"), REFUSED, None),
  "struct: fewer values, and the rest is zero": (struct("P a = {1.0f};"), OK, None), "struct: a value for what is not there": (struct("P a = {.zz = 1.0f};"), REFUSED, None),
  "struct: added":        (struct("P a = p[0]; a += p[0];"), REFUSED, None),
  "struct: name taken":   (struct("P a = p[0]; int a = 1;"), REFUSED, None),
  "struct: const":        (struct("p[0].x = 1.0f;", params="(const P *)p"), REFUSED, None),
  "struct: passed as other": (struct("[T g:p count:n];"), REFUSED, None),
  "struct: passed as floats": (struct("[T h:p count:n];"), REFUSED, None),
  "struct: a field's array": (struct("[T h:p.x count:n];"), REFUSED, None),
  "struct: no length":    (struct("p[0].x = 1.0f;", bounds=""), UNSUPPORTED, None),
  "struct: by value":     (struct("return;", params="(P)p", bounds=""), OK, None),
  "struct: inherits":     (struct("return;", base="Q"), REFUSED, None),
  "struct: field twice":  (struct("return;", fields="float x; int x;"), REFUSED, None),
  "struct: no fields":    ("typedef struct { } P;\nint main(void) { return 0; }\n", REFUSED, None),
  "struct: pointer field": (struct("return;", fields="float *x;"), UNSUPPORTED, None),
  "struct: buffer":       (struct("P b[n]; b[0] = p[0]; [T f:b count:n];"), OK, None),
  "method: ok":           (method("[p[0] moveBy:1.0f]; P a = p[0]; [a moveBy:[a twice]]; p[0] = a;"), OK, None),
  "method: const array":  (method("float a = [p[0] twice];", params="(const P *)p"), OK, None),
  "method: changes const": (method("[p[0] moveBy:1.0f];", params="(const P *)p"), REFUSED, None),
  "method: changes const indirectly": (method("[p[0] moveBy:1.0f];", body="[self moveBy:d]; self.x = d;", params="(const P *)p"), REFUSED, None),
  "method: only asks":    (method("[p[0] moveBy:1.0f];", body="float a = [self twice];", params="(const P *)p"), OK, None),
  "method: unknown":      (method("[p[0] stop];"), REFUSED, None),
  "method: on the array": (method("[p moveBy:1.0f];"), REFUSED, None),
  "method: on the type":  (method("[P moveBy:1.0f];"), REFUSED, None),
  "method: on a number":  (method("float a = 1.0f; [a moveBy:1.0f];"), REFUSED, None),
  "method: no value":     (method("float a = [p[0] moveBy:1.0f];"), REFUSED, None),
  "method: no such field": (method("return;", body="self.y = d;"), REFUSED, None),
  "method: not a struct": (method("return;", base="", body="return;"), REFUSED, None),
  "method: self in +":    (method("return;", sign="+"), REFUSED, None),
  "method: self as name": (method("return;", params="(P *)self").replace("p: n", "self: n"), REFUSED, None),
  "columns: kernel":      (drift(), OK, None),
  "columns: carried":     (drift("i = 0; i < n; i++) { p[i].x += p[i].v", "i = 1; i < n; i++) { p[i].x += p[i - 1].x"), REFUSED, "WVN014"),
  "columns: may alias":   (drift(ptr="P *"), REFUSED, "WVN012"),
  "columns: out of bounds": (drift("p[i].v", "p[i + 1].v"), REFUSED, "WVN070"),
  "columns: int field":   (drift("p[i].x += p[i].v * d", "p[i].hits += 1"), UNSUPPORTED, None),
  "columns: kernel on rows": (drift(layout="@layout(rows)"), UNSUPPORTED, None),
  "layout: unknown":      (drift(layout="@layout(tiles)"), REFUSED, None),
  "layout: no struct":    ("@layout(columns) " + src("return;", contracts=""), REFUSED, None),
  "string: ok":           (text("String a = @\"x\"; if ([a isEqualToString:s] && s[0] == a[0]) { [T g:s]; [T g:@\"y\"]; }"), OK, None),
  "string: written":      (text("s[0] = 'x';"), REFUSED, None),
  "string: renamed":      (text("s = @\"x\";"), REFUSED, None),
  "string: by ==":        (text("if (s == s) { return; }"), REFUSED, None),
  "string: as int":       (text("int a = s[0];"), OK, None),
  "string: as number":    (text("int a = @\"1\";"), REFUSED, None),
  "string: as array":     (text("[T f:s into:s count:n];"), REFUSED, None),
  "string: array as string": (text("[T g:b];"), REFUSED, None),
  "string: of bytes":     (text("String a = [String stringWithBytes:b length:n]; [T g:a];"), OK, None),
  "string: of ints":      (text("String a = [String stringWithBytes:n length:n];"), REFUSED, None),
  "string: no message":   (text("[s shout];"), REFUSED, None),
  "string: message to literal": (text("int a = [@\"12\" intValue];"), OK, None),
  "string: unfinished":   (text("String a = @\"x;"), REFUSED, None),
  "string: bad escape":   (text("String a = @\"\\q\";"), REFUSED, None),
  "string: name taken":   (text("String n = @\"x\";"), REFUSED, None),
  "string: pointer":      (text("return;", more="+ (void)h:(String **)t;\n"), REFUSED, None),
  "string: effect":       (text("b[0] = s[0];", contracts="@effect(writes(b))"), OK, None),
  "pool: ok":           (text("@autoreleasepool { MutableArray<int> *x = [MutableArray arrayWithLength:n]; if (x.count > 0) { x[0] = 1; } }"), OK, None),
    "growing: ok": (text("MutableArray<int> *x = [MutableArray<int> array]; [x addObject:1]; if (x.count == 1) { x[0] = 2; }"), OK, None),
    "growing: in another pool": (text("MutableArray<int> *x = [MutableArray<int> array]; @autoreleasepool { [x addObject:1]; }"), 0, None),
    "growing: length": (text("MutableArray<int> *x = [MutableArray<int> array]; UInteger k = x.length;"), REFUSED, None),
    "growing: count written": (text("MutableArray<int> *x = [MutableArray<int> array]; x.count = 3;"), REFUSED, None),
    "growing: no such message": (text("MutableArray<int> *x = [MutableArray<int> array]; [x insertObject:1];"), REFUSED, None),
    "growing: wrong type": (text("MutableArray<int> *x = [MutableArray<int> array]; [x addObject:1.5f];"), REFUSED, None),
    "growing: gone outside": (text("@autoreleasepool { MutableArray<int> *x = [MutableArray<int> array]; } [x addObject:1];"), REFUSED, None),
  "pool: gone outside": (text("@autoreleasepool { MutableArray<int> *x = [MutableArray arrayWithLength:n]; } x[0] = 1;"), REFUSED, None),
  "pool: returned from inside": (text("return;", more="+ (int *)h:(UInteger)n;\n").replace("@implementation T", "@implementation T\n+ (int *)h:(UInteger)n { @autoreleasepool { MutableArray<int> *x = [MutableArray arrayWithLength:n]; return x; } }"), REFUSED, None),
  "pool: string returned from inside": (text("return;", more="+ (String)h:(String)s;\n").replace("@implementation T", "@implementation T\n+ (String)h:(String)s { @autoreleasepool { return [s stringByAppendingString:s]; } }"), REFUSED, None),
  "return: a buffer":   (text("return;", more="+ (int *)h:(UInteger)n;\n").replace("@implementation T", "@implementation T\n+ (int *)h:(UInteger)n { int x[n]; return x; }"), REFUSED, None),
  "return: a string in a buffer": (text("return;", more="+ (String)h:(UInteger)n;\n").replace("@implementation T", "@implementation T\n+ (String)h:(UInteger)n { Byte x[n]; return [String stringWithBytes:x length:n]; }"), REFUSED, None),
  "return: a buffer by way of a call": (text("return;", more="+ (String)i:(String)s;\n+ (String)h:(UInteger)n;\n").replace("@implementation T", "@implementation T\n+ (String)i:(String)s { return s; }\n+ (String)h:(UInteger)n { Byte x[n]; String a = [String stringWithBytes:x length:n]; String b = [T i:a]; return b; }"), REFUSED, None),
  "return: const":      (text("return;", more="@bounds(x: n) + (int *)h:(const int *)x count:(UInteger)n;\n").replace("@implementation T", "@implementation T\n+ (int *)h:(const int *)x count:(UInteger)n { return x; }"), REFUSED, None),
  "return: other type": (text("return;", more="+ (int *)h:(UInteger)n;\n").replace("@implementation T", "@implementation T\n+ (int *)h:(UInteger)n { MutableArray<float> *x = [MutableArray arrayWithLength:n]; return x; }"), REFUSED, None),
  "return: not every path": (text("return;", more="+ (String)h:(UInteger)n;\n").replace("@implementation T", "@implementation T\n+ (String)h:(UInteger)n { if (n > 1) { return @\"x\"; } }"), REFUSED, None),
  "alloc: other type":  (text("MutableArray<int> *x = [MutableArray<float> arrayWithLength:n];"), REFUSED, None),
  "alloc: as before":   (text("Array<int> *x = [int alloc:n];"), REFUSED, None),
  "alloc: and init":    (text("Array<int> *x = [[int alloc] initWithLength:n];"), REFUSED, None),
  "array: wrong label": (text("Array<int> *x = [Array<int> arrayWithCapacity:n];"), REFUSED, None),
  "array: named as int *": (text("int *x = [MutableArray<int> arrayWithLength:n];"), OK, None),
  "alloc: no array":    (text("int *x = n;"), REFUSED, None),
  "alloc: effect":      (text("MutableArray<int> *x = [MutableArray arrayWithLength:n];", contracts="@effect(reads(b))"), UNSUPPORTED, None),
  "alloc: write to a string": (text("String a = [s stringByAppendingString:s]; a[0] = 1;"), REFUSED, None),
  "alloc: noalias, once shared": (text("MutableArray<int> *x = [MutableArray arrayWithLength:n]; int *y = [T h:x count:n]; [T k:x to:y count:n];",
      more="@bounds(x: n) + (int *)h:(int *)x count:(UInteger)n;\n@bounds(x: n, y: n) + (void)k:(int *restrict)x to:(int *)y count:(UInteger)n;\n").replace("@implementation T",
      "@implementation T\n+ (int *)h:(int *)x count:(UInteger)n { return x; }\n+ (void)k:(int *restrict)x to:(int *)y count:(UInteger)n { return; }"), REFUSED, "WVN050"),
  "alloc: one name, two types": (text("if (n > 1) { MutableArray<int> *x = [MutableArray arrayWithLength:n]; } else { MutableArray<float> *x = [MutableArray arrayWithLength:n]; }"), OK, None),
  "format: ok":         (text("String a = [String stringWithFormat:@\"%@ %d %zu %f %.3f %c %% %d\", s, -1, n, 1.0f, 2.0, b[0], n > 1]; [T g:a];"), OK, None),
  "format: too few":    (text("String a = [String stringWithFormat:@\"%d %d\", 1];"), REFUSED, None),
  "format: too many":   (text("String a = [String stringWithFormat:@\"x\", 1];"), REFUSED, None),
  "format: UInteger as %d": (text("String a = [String stringWithFormat:@\"%d\", n];"), REFUSED, None),
  "format: int as %f":  (text("int i = 1; String a = [String stringWithFormat:@\"%f\", i];"), REFUSED, None),
  "format: number as %@": (text("String a = [String stringWithFormat:@\"%@\", n];"), OK, None),
  "format: string as %zu": (text("String a = [String stringWithFormat:@\"%zu\", s];"), REFUSED, None),
  "format: unknown":    (text("String a = [String stringWithFormat:@\"%s\", s];"), REFUSED, None),
  "format: no literal": (text("String a = [String stringWithFormat:s];"), REFUSED, None),
  "inside: a call": ("int main(void) { return (int)[WYVSystem close:3]; }", REFUSED, None),
  "inside: in a block": ("int main(void) { MutableArray<int> *a = [MutableArray<int> array]; [a sortUsingComparator:^(int x, int y) { return [WYVSystem close:3] > 0; }]; return 0; }", REFUSED, None),
  "inside: by its name": ("int main(void) { return (int)[System close:3]; }", REFUSED, None),
  "inside: by its whole name": ("int main(void) { return (int)[Wyve$System close:3]; }", REFUSED, None),
  "inside: a register": ("int main(void) { [Device write32:1 to:5]; return 0; }", REFUSED, None),
  "names: of one's own": ("@interface WYVKit\n+ (int)f;\n@end\n@implementation WYVKit\n+ (int)f { int WYVLength = 3; return WYVLength; }\n@end\nint main(void) { return [WYVKit f]; }", OK, None),
  "names: like one inside": ("@interface System\n+ (int)close:(int)x;\n@end\n@implementation System\n+ (int)close:(int)x { return x; }\n@end\n@interface Sort\n+ (int)f;\n@end\n@implementation Sort\n+ (int)f { return 1; }\n@end\nint main(void) { Log(@\"%d\", [System close:3]); return [Sort f]; }", OK, None),
  "format: a name of one's own": ("@interface WYVFormat\n@end\n" + text("return;"), OK, None),
  "return: a literal's join": (text("return;", more="+ (String)h:(String)s;\n").replace("@implementation T", "@implementation T\n+ (String)h:(String)s { String x = @\"x\"; return [x stringByAppendingString:s]; }"), OK, None),
  "log: ok":            (text("Log(@\"%@ %d %zu %f %.3f %c %% %d\", s, -1, n, 1.0f, 2.0, b[0], n > 1);"), OK, None),
  "log: too few":       (text("Log(@\"%d %d\", 1);"), REFUSED, None),
  "log: too many":      (text("Log(@\"%d\", 1, 2);"), REFUSED, None),
  "log: UInteger as %d":   (text("Log(@\"%d\", n);"), REFUSED, None),
  "log: int as %f":     (text("int a = 1; Log(@\"%f\", a);"), REFUSED, None),
  "log: number as %@":  (text("Log(@\"%@\", n);"), OK, None),
  "log: string as %d":  (text("Log(@\"%d\", s);"), REFUSED, None),
  "log: byte as %d":    (text("Log(@\"%d\", b[0]);"), REFUSED, None),
  "log: unknown":       (text("Log(@\"%s\", s);"), REFUSED, None),
  "log: lone percent":  (text("Log(@\"100%\");"), REFUSED, None),
  "log: too fine":      (text("Log(@\"%.21f\", 1.0);"), REFUSED, None),
  "log: no literal":    (text("Log(s);"), REFUSED, None),
  "log: effect":        (text("Log(@\"x\");", contracts="@effect(reads(b))"), REFUSED, None),
  "log: NSLog":         (text("NSLog(@\"x\");"), REFUSED, None),
  "log: a name of one's own": ("@interface WYVOutput\n@end\n" + text("return;"), OK, None),
  "log: a constant named like the prelude's own": ("const UInteger at = 3;\nconst UInteger value = 5;\n" + text("Log(@\"%zu\", at + value);"), OK, None),
  "main: alone":        ("int main(void) { Log(@\"x\"); }", OK, None),
  "main: two":          ("int main(void) { return 0; }\nint main(void) { return 0; }", REFUSED, None),
  "main: arguments":    ("int main(int argc) { return 0; }", UNSUPPORTED, None),
  "main: other name":   ("int start(void) { return 0; }", REFUSED, None),
  "main: name taken":   ("@interface WYVProgram\n@end\n" + text("return;"), REFUSED, None),
  "bool: ok":           ("const BOOL Q = YES;\n" + text("BOOL a = n > 1 && Q; a = !a; if (a == NO || a != Q) { b[0] = 1; }"), OK, None),
  "bool: number":       (text("BOOL a = 1;"), REFUSED, None),
  "bool: compared with a number": (text("BOOL a = YES; if (a == 1) { return; }"), REFUSED, None),
  "bool: order":        (text("BOOL a = YES; if (a < NO) { return; }"), REFUSED, None),
  "bool: sum":          (text("BOOL a = YES; a += YES;"), REFUSED, None),
  "bool: as int":       (text("BOOL a = YES; int c = a;"), REFUSED, None),
  "bool: int as condition": (text("int a = 1; if (a) { return; }"), OK, None),
  "bool: C's name":     (text("bool a = YES;"), REFUSED, None),
  "bool: C's true":     (text("BOOL a = true;"), REFUSED, None),
  "string: the language's own": ("@interface String\n@end\n" + text("return;"), REFUSED, None),
  "double: ok":         (src("double a = (double)s * 2.0;", contracts=""), OK, None),
  "double: float literal": (src("double a = 2.0f;", contracts=""), OK, None),
  "float: double literal": (src("float a = 2.0;", contracts=""), REFUSED, None),
  "double: mixed":      (src("double a = 2.0; float b = s * a;", contracts=""), REFUSED, None),
  "double: %":          (src("double a = 2.0 % 1.0;", contracts=""), REFUSED, None),
  "byte: ok":           (src("Byte a = 'x'; if (a == '\\n') { return; }", contracts=""), OK, None),
  "byte: too large":    (src("Byte a = 256;", contracts=""), REFUSED, None),
  "byte: arithmetic":   (src("Byte a = 1; Byte b = a + a;", contracts=""), REFUSED, None),
  "byte: as int":       (src("Byte a = 1; int b = a;", contracts=""), OK, None),
  "byte: bad escape":   (src("Byte a = '\\q';", contracts=""), REFUSED, None),
  "integer: too large": (src("Int64 a = 9223372036854775808;", contracts=""), REFUSED, None),
  "integer: least":     (src("Int64 a = -9223372036854775808;", contracts=""), OK, None),
  "integer: from UInteger": (src("Int64 a = n;", contracts=""), REFUSED, None),
  "C's char":           (src("char a = 1;", contracts=""), REFUSED, None),
  "C's long":           (src("int b = (int)(long)n;", contracts=""), REFUSED, None),
  "pointer: other type": (calls("Byte b[n]; [T g:x y:b count:n];"), REFUSED, None),
  "break: no loop":     (src("break;", contracts=""), REFUSED, None),
  "break: in an if":    (src("while (n > 1) { if (n > 2) { break; } }", contracts=""), OK, None),
  "const: in a kernel": ("const float K = 2.0f;\n" + src(loop("x[i] = K;")), OK, None),
  "const: assigned":    ("const int K = 2;\n" + src("K = 3;", contracts=""), REFUSED, None),
  "const: hidden":      ("const int K = 2;\n" + src("int K = 3;", contracts=""), REFUSED, None),
  "const: as parameter": ("const int n = 2;\n" + src("int a = 3;", contracts=""), REFUSED, None),
  "const: too large":   ("const int K = 2147483648;\n" + src("int a = K;", contracts=""), REFUSED, None),
  "const: wrong type":  ("const int K = 1.0f;\n" + src("int a = K;", contracts=""), REFUSED, None),
  "hex: malformed":     (src("int a = 0xfg;", contracts=""), REFUSED, None),
  "trailing junk":     (src(loop("x[i] = s;")) + "\nx", REFUSED, None),
  "truncated":         (src(loop("x[i] = s;"))[:-20], REFUSED, None),
  "empty":             ("", REFUSED, None),
}

def inline(name):
    text, want, code = INLINE[name]
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "t.wyv"; f.write_text(text)
        rc, out = run(WYVEC, "check", f)
        expect(rc == want, f"exit {rc}, wanted {want}\n{out}")
        expect(code is None or codes(out) == {code}, out)

def saxpy_run():
    rc, out = run(WYVEC, "run", EX / "saxpy.wyv")
    expect(rc == 0, out)
    expect("Saxpy_saxpy_x_y_count_: y[0..3] = 4 5.5 7 8.5  checksum = 789760" in out, out)
    expect("honored by LLVM: width 8" in out and "NOT" not in out, out)

def oracle(path):
    # the prelude is judged where it is what is tested
    rc, out = run(WYVEC, "oracle", path, env={} if path.name in ("output.wyv", "strings.wyv", "pools.wyv", "growing.wyv") else {"WYVE_OWN": "1"})
    expect(rc == 0 and out.count("bit-exact") == 3, out)

# Wrong IR the oracle has to catch: (what, from, to)
SABOTAGE = [
  ("operation", "fmul", "fadd"),
  ("operand", "fadd float %.v1, %.v2", "fadd float %.v1, %.v1"),
  ("first iteration", "[ 0, %.entry ]", "[ 1, %.entry ]"),
  ("one iteration too many", "icmp ult", "icmp ule"),
  ("wrong element", "float, ptr %y, i64 %.i0\n  store", "float, ptr %y, i64 0\n  store"),
  # spelled out, as not every CPU has an instruction to fuse them into
  ("fused rounding", re.compile(r"  (%\.v\d+) = fmul float (\S+), (\S+)\n((?:.*\n)*?)  (%\.v\d+) = fadd float \1, (\S+)"),
   r"\4  \5 = call float @llvm.fma.f32(float \2, float \3, float \6)"),
]
FN_SABOTAGE = [
  ("no index check", re.compile(r"icmp uge i64 %\.r\d+\.0, %n"), "icmp uge i64 0, 1"),
  ("index check off by one", re.compile(r"icmp uge i64 (%\.r\d+\.0), %n"), r"icmp ugt i64 \1, %n"),
  ("wrong result", re.compile(r"ret i64 %\.r\d+\.0"), "ret i64 0"),
  ("wrong comparison", re.compile(r"icmp eq i32 (%\.r\d+\.1, %\.r\d+\.2)"), r"icmp sle i32 \1"),
  ("endless loop", re.compile(r"(add i64 %\.r\d+\.0), 1\n(  store i64 \S+ ptr %\.s\.i64\.i\n)"), r"\1, 0\n\2"),
  # the part that looks at sixteen together
  ("a find among sixteen forgotten", "store i32 1, ptr %.s.i32..found", "store i32 0, ptr %.s.i32..found"),
  ("back to the wrong one of sixteen", re.compile(r"(sub i64 %\.r\d+\.0), 16\n(  store i64 \S+ ptr %\.s\.i64\.i\n)"), r"\1, 8\n\2"),
  ("reads past the end", re.compile(r"(= sub i64 %\S+), 16\n(  store i64 \S+, ptr \S*\.\.last\n)"), r"\1, 0\n\2"),
]
ARITH_SABOTAGE = [
  ("wrapping sum", "@llvm.sadd.with.overflow.i32(i32", "@llvm.uadd.with.overflow.i32(i32"),
  ("unsigned division", "sdiv i32", "udiv i32"),
  ("no zero check", "icmp eq i32 %.r0.1, 0", "icmp eq i32 1, 0"),
  ("signed gcd", "urem i64", "srem i64"),
]
CALL_SABOTAGE = [
  ("no length check on a call", re.compile(r"(%\.g\S+) = icmp ugt i64 .*"), r"\1 = icmp ugt i64 0, 1"),
  ("wrong callee", "call i32 @R_isEven_(", "call i32 @R_isOdd_("),
  ("result dropped", re.compile(r"store i32 (%\.v\d+), ptr"), "store i32 0, ptr"),
  ("arguments swapped", re.compile(r"(call void @R_quicksort_count_from_to_\(ptr %\S+, i64 [^,]+), i64 ([^,]+), i64 ([^)]+)\)"),
   r"\1, i64 \3, i64 \2)"),
]
SLICE_SABOTAGE = [
  ("slice start not checked", re.compile(r"icmp ugt i64 (%\.r\S+), %n\n"), "icmp ugt i64 0, 1\n", "slices"),
  ("slice end not checked", re.compile(r"(%\.g\S+) = icmp ugt i64 .*"), r"\1 = icmp ugt i64 0, 1", "slices"),
  ("slice start ignored", re.compile(r"(%\.a\S+ = getelementptr inbounds float, ptr %x, i64) %\S+"), r"\1 0", "slices"),
  ("product too large wraps", re.compile(r"(%\.k\S+ = select i1) \S+, i64 -1"), r"\1 false, i64 -1", "slices"),
  ("fma rounds twice", re.compile(r"(%\S+) = call float @llvm\.fma\.f32\(float (\S+), float (\S+), float (\S+)\)"),
   r"\1.m = fmul float \2, \3\n  \1 = fadd float \1.m, \4", "matrix"),
  ("rows out of order", "float %a1, float %.v6", "float %a2, float %.v6", "matrix"),
]
EVERYDAY_SABOTAGE = [
  ("shift: sign lost", "= ashr i32", "= lshr i32"),
  ("shift: not checked", re.compile(r"icmp uge i32 (\S+), 32\n"), "icmp uge i32 0, 32\n"),
  ("bits: or for xor", "= xor i64", "= or i64"),
  ("cast: negative index", re.compile(r"icmp slt i32 (\S+), 0\n  br i1 (\S+), label %\.trap"), r"icmp slt i32 0, 0\n  br i1 \2, label %.trap"),
  ("cast: too large for int", re.compile(r"icmp ugt i64 \S+, 2147483647"), "icmp ugt i64 0, 2147483647"),
  ("cast: float too large", re.compile(r"(%\.o\S+) = xor i1 (%\.in\S+), true"), r"\1 = xor i1 true, true"),
  ("cast: size taken as signed", "uitofp i64", "sitofp i64"),
]
TYPES_SABOTAGE = [
  ("types: element too narrow", "getelementptr inbounds i64, ptr %xs", "getelementptr inbounds i32, ptr %xs"),
  ("types: byte with a sign", "icmp uge i8", "icmp sge i8"),
  ("types: byte sign-extended", "zext i8", "sext i8"),
  ("types: 64 bits not checked", re.compile(r"(%\.o\S+) = icmp ne i64 (%\.x\S+), \S+"), r"\1 = icmp ne i64 \2, \2"),
  ("types: double too large", re.compile(r"olt double (\S+), 9223372036854775808\.0"), r"olt double \1, 0x7E37E43C8800759C"),
  ("types: rounds through float", re.compile(r"(%\.r\S+) = sitofp i64 (\S+) to double"), r"\1.f = sitofp i64 \2 to float\n  \1 = fpext float \1.f to double"),
  ("types: buffer too small", "i64 8)", "i64 1)"),
]
STRUCT_SABOTAGE = [
  ("struct: other field", re.compile(r"(ptr %balls, i64 %\.r\d+\.0, i32) 1"), r"\1 0"),
  ("struct: packed", "{ i8, double, i8, i8, i32, i64, float }", "<{ i8, double, i8, i8, i32, i64, float }>"),
  ("struct: buffer too small", re.compile(r"(@calloc\(i64 \S+ i64) 12\)"), r"\1 1)"),
  ("struct: slice by floats", re.compile(r"(%\.a2\.0 = getelementptr inbounds) \{ float, float, i32 \}(.*), i32 0"), r"\1 float\2"),
]
METHOD_SABOTAGE = [
  ("method: not copied back", re.compile(r"(load float, ptr %\.p\S+, align 4\n  store float) (\S+), (ptr %\.s\.float\.b\.x\n)"), r"\1 0.0, \3"),
  ("method: other struct", re.compile(r"(%\.a\d+\.0 = getelementptr inbounds \{ float, float, i32 \}, ptr %balls, i64) %\S+,"), r"\1 0,"),
  ("method: stack not cleared", re.compile(r"store (\[1 x \{ i64, i32 \}\]) zeroinitializer, ptr (%\S+)"), r"store \1 [{ i64, i32 } { i64 7, i32 7 }], ptr \2") ,
]
COLUMN_SABOTAGE = [
  ("columns: other field", "ptr %balls.vx, i64", "ptr %balls.vy, i64"),
  ("columns: fields swapped in a call", re.compile(r"call void @Sky_drift_count_by_\(ptr (\S+), ptr (\S+),"), r"call void @Sky_drift_count_by_(ptr \2, ptr \1,"),
]
STRING_SABOTAGE = [
  ("string: other text", "\\E6\\B3\\A2", "\\E6\\B3\\A3"),
  ("string: part starts elsewhere", re.compile(r"(call i32 @Wyve\$String__intValue\(ptr) %\.a\S+,"), r"\1 %list.bytes,"),
  ("string: end of a part not checked", re.compile(r"(%\.o\S+ = icmp ult i64 \S+), \S+"), r"\1, 0"),
]
# Judged by `scan.c`, which tries every length and place.
SCAN_SABOTAGE = [
  ("scan: past the end", re.compile(r"(%\.e2\.fits = icmp uge i64 \S+), 64"), r"\1, 48"),
  ("scan: past the end, short", "%.some = icmp uge i64 %n, 8", "%.some = icmp uge i64 %n, 7"),
  ("scan: past the end, four", "%.four = icmp uge i64 %n, 4", "%.four = icmp uge i64 %n, 3"),
  ("scan: past the end, two at once", re.compile(r"(%\.f0\.fits = icmp ugt i64 \S+), 32"), r"\1, 24"),
  ("scan: too many without a loop", "%.one = icmp ule i64 %n, 32", "%.one = icmp ule i64 %n, 40"),
  ("scan: before the start", "%.long = icmp uge i64 %n, 16", "%.long = icmp uge i64 %n, 9"),
  ("scan: last ones not seen", "br label %.a1\n", "br label %.none\n"),
  ("scan: some skipped", re.compile(r"(%\.f0\.k2 = add i64 \S+), 32"), r"\1, 33"),
  ("scan: first look skips some", re.compile(r"(%\.e0\.k2 = add i64 \S+), 16"), r"\1, 17"),
  ("scan: signed", "icmp ult <16 x i8>", "icmp slt <16 x i8>"),
  ("scan: one test of two", re.compile(r"(%(\S+)\.h1 = and <16 x i1> %\S+), %\S+"), r"\1, %\2.h0"),
  ("scan: all of them for any", re.compile(r"(\.h2 =) or (<16 x i1>)"), r"\1 and \2"),
  ("join: second part misplaced", re.compile(r"(%\.e\S+ = getelementptr inbounds i8, ptr %\.d\S+, i64) %\S+"), r"\1 0"),
  ("join: too little memory", re.compile(r"@wyve_pool_alloc_raw\(i64 %\.y\S+\)\n"), "@wyve_pool_alloc_raw(i64 1)\n"),
]
import platform
X86 = platform.machine() in ("x86_64", "AMD64")
SCAN_SABOTAGE += [
  ("scan: found one late", re.compile(r"(%\S+\.zeros) = (call i64 @llvm.cttz.i64\(i64 %\S+, i1 true\))"), r"\1.z = \2\n  \1 = xor i64 \1.z, 1"),
  ("same: goes on too far on", "%.i2 = add i64 %.i, 128", "%.i2 = add i64 %.i, 136", "compare"),
  ("same: starts too late", "%.from = sub i64 128, %.past", "%.from = sub i64 160, %.past", "compare"),
  ("same: stops too soon", "%.again = icmp ult i64 %.i2, %.tail", "%.again = icmp ult i64 %.i2, 256", "compare"),
  ("same: the last one not seen", "%.tail = sub i64 %n, 128", "%.tail = sub i64 %n, 129", "compare"),
] if X86 else [  # one bit for each, or four
  ("scan: found one late", re.compile(r"(%\S+\.first = lshr i64 \S+), 2"), r"\1, 1"),
  ("scan: found in the wrong half", re.compile(r"(%\.f0\.none0 = icmp) eq"), r"\1 ne"),
  ("scan: the second half's start", re.compile(r"(%\.f0\.base = select i1 \S+ i64) 16"), r"\1 8"),
  ("scan: handed over too early", "%.until = select i1 %.far, i64 288", "%.until = select i1 %.far, i64 256", "compare"),
  ("scan: the rest misplaced", "%.over.r = add i64 %.over.r0, 256", "%.over.r = add i64 %.over.r0, 224", "compare"),
]
# For CPUs that are not this one, but it holds everywhere: see `Near`.
MASKED_SABOTAGE = [
  ("scan: masked loads for too many", "%.usual = icmp ule i64 %n, 32", "%.usual = icmp ule i64 %n, 40"),
  ("scan: masked, one too many", re.compile(r"(%\.g0\.not = shl i64) -1"), r"\1 -2"),
  ("scan: masked, one not seen", re.compile(r"%\.g0\.low = trunc i64 (\S+) to i32"), r"%.g0.fewer = lshr i64 \1, 1\n  %.g0.low = trunc i64 %.g0.fewer to i32"),
  ("scan: masked, all loaded", re.compile(r"(@llvm.masked.load.v32i8.p0\(ptr \S+, i32 1, <32 x i1>) %\.g0\.k"), r"\1 splat (i1 true)"),
  ("order: a gap between the halves", "%.upto = icmp ule i64 %n, 128", "%.upto = icmp ule i64 %n, 130", "compare"),
  ("order: the later half first", "%.p.soon = icmp ne", "%.p.soon = icmp eq", "compare"),
  ("order: the last 128 begin too soon", "%.t.k = sub i64 %n, 128", "%.t.k = sub i64 %n, 129", "compare"),
  ("order: the first 128 misplaced", "%.q.base = select i1 %.q.soon, i64 0, i64 64", "%.q.base = select i1 %.q.soon, i64 0, i64 32", "compare"),
  ("order: goes on too late", "%.l0.end = add i64 128, 0", "%.l0.end = add i64 128, 32", "compare"),
]
OUTPUT_SABOTAGE = [
  ("print: one byte only", "[ %text.length, %.entry ]", "[ 1, %.entry ]"),
  ("print: elsewhere", "@write(i32 1,", "@write(i32 2,"),
  ("print: digits lost", re.compile(r"udiv i64 (\S+), 100\n"), r"udiv i64 \1, 1000\n"),
]
FLAG_SABOTAGE = [
  ("bool: stored as -1", re.compile(r"zext i1 (\S+) to i8"), r"sext i1 \1 to i8"),
  ("bool: read inverted", re.compile(r"icmp ne i8 (%\.y\S+), 0"), r"icmp eq i8 \1, 0"),
]
GROW_SABOTAGE = [
    ("growing: what was there lost", re.compile(r"(wyve_pool_stretch\(ptr %\.f\S+, i64) %\.g\S+,"), r"\1 0,"),
    ("growing: less memory than said", re.compile(r"(wyve_pool_stretch\(ptr %\.f\S+, i64 %\.g\S+, i64) %\.y\S+,"), r"\1 16,"),
    ("growing: a length made up", re.compile(r"store i64 %\.n(\S+), ptr %\.len\."), r"store i64 99999, ptr %.len."),
]
POOL_SABOTAGE = [
  ("pool: too little allocated", re.compile(r"call ptr @wyve_pool_alloc\(i64 (%\S+)\)"), r"call ptr @wyve_pool_alloc(i64 16)"),
  ("pool: length of a result lost", re.compile(r"store i64 %\.vn(\S+), ptr %\.len\."), r"store i64 99, ptr %.len."),
  ("pool: part returned from its start", re.compile(r"(%\.at\S+ = getelementptr inbounds i8, ptr \S+ i64) \S+"), r"\1 0"),
  ("pool: closed too early", re.compile(r"(  %\.d(\S+) = call \{ptr, ptr\} @wyve_pool_open\(\)\n  store \{ptr, ptr\} %\.d\S+, ptr %\.mark\.0\n)((?:.*\n)*?)(  store ptr %\.d(\S+), ptr %\.ptr\.xs\n)"),
    r"\1\3\4  %.early\5 = load {ptr, ptr}, ptr %.mark.0\n  call void @wyve_pool_close({ptr, ptr} %.early\5)\n"),
]
FAST_SABOTAGE = [
  ("opt: always the sum without a check", re.compile(r"(%\.r\S+) = icmp eq i64 (\S+), 0\n  br i1 \1"), r"\1 = icmp eq i64 \2, 0\n  br i1 true"),
  ("opt: something false assumed", re.compile(r"icmp ule i64 (%\.a\S+), (%\.b\S+)"), r"icmp ult i64 \1, \1"),
]
SME_SABOTAGE = [
  ("sme: wrong tile", "sme.mopa.nxv4f32(i32 0,", "sme.mopa.nxv4f32(i32 1,"),
  ("sme: factors swapped", re.compile(r"(mopa\S+\(i32 0, .*?, .*?), (<vscale x 4 x float> \S+), (<vscale x 4 x float> \S+)\)"), r"\1, \3, \2)"),
  ("sme: writes past the columns", "i64 %columns)\n", "i64 99)\n"),
  ("sme: old block not loaded", re.compile(r"call void @llvm\.aarch64\.sme\.ld1w\.horiz\(.*, i32 0, .*\n"), "\n"),
  ("sme: guard ignored", re.compile(r"br i1 %\.t\d+, label %\.sme"), "br i1 true, label %.sme"),
  ("sme: columns stored as rows", "call void @llvm.aarch64.sme.st1w.vert(", "call void @llvm.aarch64.sme.st1w.horiz("),
  ("sme: last columns left out", re.compile(r"udiv i64 \S+,"), "udiv i64 %k,"),
  ("sme: a step short", re.compile(r"(%\.more\d+ = icmp ult i64 )(\S+), %depth"), r"\1\2, 1"),
]
# the same program for a CPU without a matrix unit
VECTOR_SABOTAGE = [
    ("product on vectors: a row twice", "<16 x i32> <" + ", ".join(["i32 1"] * 16) + ">", "<16 x i32> <" + ", ".join(["i32 0"] * 16) + ">"),
    ("product on vectors: rows not zeroed", "store <16 x float> zeroinitializer, ptr %.za2, align 64", ""),
    ("product on vectors: whole where it is not", ("= and i1 true, ", re.compile(r"= and i1 (%\S+), ")), ("= or i1 true, ", r"= or i1 \1, ")),
    ("product on vectors: a lane too many", re.compile(r"icmp ult <16 x i64> (<[^>]*>), (%\S+)"), r"icmp ule <16 x i64> \1, \2"),
    ("product on vectors: a lane too few", re.compile(r"icmp ult <4 x i64> <i64 0,"), "icmp ult <4 x i64> <i64 1,"),
    ("product on vectors: turned the wrong way", re.compile(r"(= extractelement <4 x float> %\S+, i64) 3"), r"\1 2"),
    ("product on vectors: two roundings", re.compile(r"(%\S+) = call <16 x float> @llvm.fma.v16f32\(<16 x float> (\S+), <16 x float> (\S+), <16 x float> (\S+)\)"), r"\1.m = fmul <16 x float> \2, \3\n  \1 = fadd <16 x float> \1.m, \4"),
]
def vector_catches(what, a, b):
    source, env = HERE / "tests/product.wyv", {"WYVE_SME": "0"}
    with tempfile.TemporaryDirectory() as d:
        rc, ir = run(WYVEC, "build", source, env=env); f = Path(d) / "b.ll"; f.write_text(broken(ir, a, b))
        _, out = run(WYVEC, "oracle", source, "--ir", f, env=env)
        expect("FAILED" in out, f"not caught:\n{out[-1500:]}")

PRODUCT_SABOTAGE = [
    ("product: wrong tile", "sme.mopa.nxv4f32(i32 1,", "sme.mopa.nxv4f32(i32 0,"),
    ("product: tiles not zeroed", "  call void @llvm.aarch64.sme.zero(i32 255)\n", ""),
    ("product: columns stored as rows", "call void @llvm.aarch64.sme.st1w.vert(", "call void @llvm.aarch64.sme.st1w.horiz("),
    ("product: writes past the columns", re.compile(r"(call <vscale x 4 x i1> @llvm.aarch64.sve.whilelo.nxv4i1.i64\(i64 \S+, i64) %n\)"), r"\1 -1)"),
    ("product: too little room", re.compile(r"wyve_pool_alloc_raw\(i64 %\.t\d+\)"), "wyve_pool_alloc_raw(i64 64)"),
    ("product: a step short", re.compile(r"(%\.more\d+ = icmp ult i64 )(\S+), %k"), r"\1\2, 1"),
]
# in the parts that only a wide matrix reaches
WIDE_SABOTAGE = [
    ("product: a thread's rows are the wrong ones", re.compile(r"mul i64 (%\.t), (%\.t\d+)\n"), r"mul i64 0, \2\n"),
    ("product: rows left out between threads", re.compile(r"(store i64 )(%\.t\d+)(, ptr %\.t\d+\n  call void @wyve_team_run)"), r"\g<1>64\3"),
    ("product: third tile wrong", "sme.mopa.nxv4f32(i32 2,", "sme.mopa.nxv4f32(i32 1,"),
    ("product: fourth tile not zeroed", "sme.zero(i32 255)", "sme.zero(i32 119)"),
]
MM_DRIVER = """
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef void F(const float *, const float *, float *, size_t, size_t, size_t);
F Matrix_multiply_by_into_rows_inner_columns_, Matrix_multiplyByRows_by_into_rows_inner_columns_, Matrix_multiplyPlainly_by_into_rows_inner_columns_;
int main(void) {
  size_t s[][3] = {{32,32,32},{64,40,96},{33,7,65},{31,50,17},{70,1,32},{1,90,1},{16,3,48},{550,35,37}};
  int bad = 0;
  for (int q = 0; q < 8; q++) {
    size_t m = s[q][0], k = s[q][1], n = s[q][2];
    float *a = malloc(m*k*4), *b = malloc(k*n*4), *c[3];
    for (size_t i = 0; i < m*k; i++) a[i] = rand() / (float)RAND_MAX - .5f;
    for (size_t i = 0; i < k*n; i++) b[i] = rand() / (float)RAND_MAX - .5f;
    F *f[3] = {Matrix_multiplyPlainly_by_into_rows_inner_columns_, Matrix_multiply_by_into_rows_inner_columns_, Matrix_multiplyByRows_by_into_rows_inner_columns_};
    for (int v = 0; v < 3; v++) { c[v] = malloc(m*n*4); f[v](a, b, c[v], m, k, n); }
    for (int v = 1; v < 3; v++) if (memcmp(c[0], c[v], m*n*4)) { printf("%zux%zux%zu version %d differs\\n", m, k, n, v); bad = 1; }
  }
  return bad;
}
"""
def whole_products():
    """Sizes past what the oracle tries: full blocks, and every kind of edge."""
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); (d / "d.c").write_text(MM_DRIVER)
        rc, out = run(WYVEC, "build", HERE / "tests/matrix.wyv", "-o", d / "m.ll"); expect(rc == 0, out)
        rc, out = run("clang", "-O2", "-Wno-override-module", "-o", d / "d", d / "d.c", d / "m.ll", "-lm"); expect(rc == 0, out)
        rc, out = run(d / "d"); expect(rc == 0, out)
def as_in_c(name, env={}):
    """`&&`, `||`, `!`, `break` and `continue` are rewritten before the core sees
    them, so the oracle cannot judge the rewriting. A C compiler can."""
    with tempfile.TemporaryDirectory() as d:
        d = Path(d)
        rc, out = run(WYVEC, "build", HERE / f"tests/{name}.wyv", "-o", d / "w.ll", env=env); expect(rc == 0, out)
        rc, out = run("clang", "-O2", "-fwrapv", "-ffp-contract=off", "-Wno-override-module", "-o", d / "d", HERE / f"tests/{name}.c", d / "w.ll", "-lm"); expect(rc == 0, out)
        rc, out = run(d / "d"); expect(rc == 0, out)
def math_names():
    """What a program says with `sqrt`, `MIN` and `M_PI`, what it is refused, and where it stops."""
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); f = d / "a.wyv"
        def of(body, top=""):
            f.write_text(top + "int main(void) { " + body + " return 0; }\n"); return run(WYVEC, "run", f)
        for body, want in [('Log(@"%.6f %.2f", M_PI, sqrt(2));', "3.141593 1.41"), ('auto x = MAX(2, 7); Log(@"%d %d", x, INT_MIN);', "7 -2147483648"),
                           ('Integer n = IntegerMax; UInteger u = UIntegerMax; Log(@"%ld %lu", n, u);', "9223372036854775807 18446744073709551615"),
                           ('double d = INFINITY; Log(@"%d", d > DBL_MAX);', "1"), ('int x = -3; Log(@"%d %d", abs(x), MIN(abs(x), 2));', "3 2"),
                           ('int (^MAX)(int, int) = ^(int a, int b) { return a - b; }; Log(@"%d", MAX(5, 3));', "2")]:
            rc, out = of(body); expect(rc == 0 and out.strip() == want, f"{body}: {out}")
        rc, out = of('Log(@"%.1f %.1f", M_PI, HALF);', "const double M_PI = 3.0;\nconst double HALF = M_PI / 2;\n"); expect(rc == 0 and out.strip() == "3.0 1.5", out)
        for body, want in [("double d = 1.5; int x = abs(d);", "`fabs`"), ("UInteger n = 3; UInteger m = abs(n);", "never below 0"), ("int x = max(1, 2);", "write `MAX`"),
                           ("double d = sqrt(1.0, 2.0);", "takes one number"), ("int x = MIN(1);", "takes two numbers"), ("int M_E = 4;", "already defined"), ("int x = sqrt(4.0);", "is not int"),
                           ("BOOL b = MAX(YES, NO);", "no order"), ("double d = 2.0; float x = sqrt(d);", "is not float")]:
            rc, out = of(body); expect(rc != 0 and want in out, f"{body}: {out}")
        for x in "INT_MIN", "INT64_MIN":
            t = "int" if x == "INT_MIN" else "Int64"
            rc, out = of(f"{t} x = {x}; x += (int)[ProcessInfo argumentCount] - 1; {t} y = abs(x);"); expect(rc != 0 and "error:" not in out, out)
def put_into_itself():
    ir = run(WYVEC, "build", HERE / "bench/blood/work.wyv")[1]
    body = lambda name: ir.split(f"@{name}(i32 %n)", 1)[1].split("\n}\n")[0]
    copies = ["Work_fibonacci_" + x for x in ["", ".again", *([".again2", ".again3"] if X86 else []), ""]]
    own = body(copies[0]); expect(own.count(f"call i64 @{copies[1]}(") == 2 and "@Work_fibonacci_(" not in own, own)
    # the same text but for whom it calls: nothing else may change
    for name, calls in zip(copies[1:-1], copies[2:]):
        again = body(name); expect(again.replace(" alwaysinline", "").replace(' "min-legal-vector-width"="0"', "") == own.replace(f"@{copies[1]}(", f"@{calls}("), again)


def asked_once():
    ir = run(WYVEC, "build", HERE / "bench/blood/work.wyv")[1]
    body = ir.split("@Work_collatzBelow_(", 1)[1].split("\n}\n")[0]
    # eight rounds without a check, then one with the wider question, then one as it is written
    expect(body.count("4294967296") == 1 and body.count("shl i64") == 9 and body.count("umul.with.overflow") == 1, body)
    # numbers with a sign: a loop for long lists, with eight rounds, one with a question of its own, and the same again for
    # the last seven, and one for short lists, where eight stand once, after 17 rounds that need no question
    body = ir.split("@Work_sumOf_(", 1)[1].split("\n}\n")[0]
    expect((body.count("68719476736"), body.count(" mul i64"), body.count("smul.with.overflow")) == (2, 36, 3), body)


def inside_programs():
    """Nobody calls the methods of a program from outside, so LLVM need not keep one that it has put in place. Those of a library stay."""
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); f = d / "a.wyv"
        f.write_text("@interface Work : Object\n+ (int)twice:(int)x;\n@end\n@implementation Work\n+ (int)twice:(int)x\n{\n    return x * 2;\n}\n@end\n")
        rc, out = run(WYVEC, "lib", f, "-o", d / "a.o"); expect(rc == 0, out)
        rc, out = run("nm", "-g", d / "a.o"); expect(rc == 0 and "Work_twice_" in out, out)
        f.write_text(f.read_text() + 'int main(void) { Log(@"%d", [Work twice:21]); return 0; }\n')
        # as one piece, and with a piece for each method, where the one that calls it is somewhere else
        for piece, seen in ("", False), ("1", True):
            rc, out = run(WYVEC, "exe", f, "-o", d / "a", env={"WYVE_PIECE": piece, "WYVE_CACHE": ""}); expect(rc == 0, out)
            expect(run(d / "a") == (0, "42\n"), piece)
            rc, out = run("nm", "-g", d / "a"); expect(rc == 0 and ("Work_twice_" in out) == seen, (piece, out))


def signed_once():
    """One question instead of three checks, and the checks where the answer is no, in each form that a CPU may be given."""
    with tempfile.TemporaryDirectory() as d:
        d, seen = Path(d), set()
        for ask in "small", "under", "many":
            rc, ir = run(WYVEC, "build", HERE / "tests/signed.wyv", env={"WYVE_ASK": ask}); expect(rc == 0, ir)
            body = lambda f: ir.split(f"@Signed_{f}(", 1)[1].split("\n}\n")[0]
            expect(body("digit_after_").count("mul i64") == 1 and body("digit_after_").count("smul.with.overflow") == 1, body("digit_after_"))
            expect(" mul i64" not in body("square_"), body("square_"))
            seen.add(body("list_count_from_onto_"))
            (d / "s.ll").write_text(ir); rc, out = run("clang", "-O2", "-w", HERE / "tests/signed.c", d / "s.ll", "-o", d / "s"); expect(rc == 0, out)
            rc, out = run(d / "s"); expect(rc == 0 and ", 0 wrong" in out, f"{ask}: {out}")
            rc, out = run("clang", "-O2", "-w", HERE / "tests/asking.c", d / "s.ll", "-o", d / "a"); expect(rc == 0, out)
            rc, out = run(d / "a"); expect(rc == 0 and ", 0 wrong" in out, f"{ask}: {out}")
        expect(len(seen) == 3, "two of the forms are the same")


def available():
    """`@available` for a CPU: every CPU's way is looked at on this one, and may not mean something else."""
    src = (HERE / "tests/available.wyv").read_text()
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        def says(text, cmd="check", env={}):
            f.write_text(text); return run(WYVEC, cmd, f, env=env)
        def one(cond, a="return x;", b="return x;", more=""): return "@interface A\n+ (int)f:(int)x;\n@end\n@implementation A\n+ (int)f:(int)x\n{\n    if (" + cond + ") { " + a + " } else { " + b + " }\n" + more + "}\n@end\n"
        rc, out = says(src); expect(rc == 0 and "is not proven" in out and "`same:`" not in out, out)
        rc, out = says(src, "oracle"); expect(rc == 0 and all(f"as on {c}: bit-exact" in out for c in ("znver4", "avx512f", "sme2", "apple_m1", "graniterapids")), out)
        # a way that does something else is refused, or caught if it says `tested`
        rc, out = says(one("@available(znver4)", "return x + 1;")); expect(rc == 1 and "error[WVN091]" in out and "a.wyv:7" in out and "@available(znver4, tested)" in out, out)
        rc, out = says(one("@available(znver4, tested)", "return x + 1;")); expect(rc == 0, out)
        rc, out = says(one("@available(znver4, tested)", "return x > 1000000 ? 0 : x;"), "oracle"); expect(rc == 1 and "as on znver4: FAILED" in out, out)
        rc, out = says(one("!@available(znver4, tested)", "return x;", "return x + 1;"), "oracle"); expect(rc == 1 and "as on znver4: FAILED" in out, out)
        rc, out = says(src.replace("n - i >= 4", "n - i >= 3"), "oracle"); expect(rc == 1 and "as on znver4: FAILED" in out and "as on znver3: bit-exact" in out, out)
        # which one is compiled
        body = lambda cpus: says(one("@available(znver4, sme, tested)", "return x + 7;"), "build", {"WYVE_AVAILABLE": cpus})[1].split("@A_f_(", 1)[1].split("\n}\n")[0]
        has = ["i32 7)" in body(c) for c in ("", "znver3", "znver4", "znver5", "sme2", "apple_m3")]
        expect(has == [False, False, True, False, True, False], has)
        # what is wrong on another CPU is found on this one
        for cpu in "znver4", "apple_m4":
            rc, out = says(one(f"@available({cpu}, tested)", "return y;")); expect(rc == 1 and "`y`" in out and f"where the CPU is {cpu}" in out, out)
        # both ways may have a variable of the same name, and one may be used after them
        rc, out = says(one("@available(arm64, tested)", "int r = x; y = r;", "int r = x; y = r;", "    int r = 0; return y + r;\n").replace("{\n    if", "{\n    int y = 0;\n    if"), "oracle"); expect(rc == 0, out)
        for cond, why in [("@available(znver4, *)", "takes no `*` here"), ("@available(macOS 15)", "not for a version of macOS"), ("@available(z80)", "no CPU is called `z80`"),
                          ("@available()", "needs a CPU"), ("@available(tested)", "needs a CPU"), ("@available(znver4) && x > 1", "whole condition"), ("x > 1 && @available(znver4)", "whole condition")]:
            rc, out = says(one(cond)); expect(rc == 1 and why in out, f"{cond}: {out}")
        # a method that the oracle cannot call is not passed over in silence
        rc, out = says("@interface P : Struct\n@property int a;\n@property int b;\n@end\n@interface A\n+ (P)f:(int)x;\n@end\n@implementation A\n+ (P)f:(int)x\n{\n    P p = {x, 1};\n    if (@available(znver4, tested)) { p.b = 1; }\n    return p;\n}\n@end\n", "oracle")
        expect(rc == 1 and "NOT compared" in out, out)
def structs_by_cpu():
    """What LLVM is told about a loop over structs differs with the CPU, and what the loop does never."""
    src, seen = HERE / "bench/blood/work.wyv", {}
    for way in "four", "one", "free":
        rc, ir = run(WYVEC, "build", src, env={"WYVE_SCATTER": way}); expect(rc == 0, ir)
        body = ir.split("@Work_move_count_by_(", 1)[1].split("\n}\n")[0]
        loop = re.search(r"!llvm.loop !(\d+)", body)[1]; marks = re.findall(r"!(\d+)", re.search(rf"^!{loop} = distinct (.*)", ir, re.M)[1])[1:]
        seen[way] = (body, [re.search(rf"^!{m} = (.*)", ir, re.M)[1] for m in marks])
    expect(seen["four"][0] == seen["one"][0] == seen["free"][0], "the code differs")
    said = {k: ["interleave.count\", i32 4" in " ".join(v[1]), "interleave.count\", i32 1" in " ".join(v[1])] for k, v in seen.items()}
    expect(said == {"four": [True, False], "one": [False, True], "free": [False, False]}, said)


def shared_by_threads():
    """What is `Shared` between threads: no step is lost, and what is under `@synchronized` is never seen half done. In one piece and in many."""
    with tempfile.TemporaryDirectory() as d:
        d = Path(d)
        for piece in ("", "1"):
            lib = d / "s.o"; rc, out = run(WYVEC, "lib", HERE / "tests/shared.wyv", "-o", lib, env={"WYVE_PIECE": piece} if piece else {}); expect(rc == 0, out)
            subprocess.run(["clang", "-O1", HERE / "tests/shared.c", lib, "-lm", "-lpthread", "-o", d / "s"], check=True)
            for _ in range(3): rc, out = run(d / "s"); expect((rc, out) == (0, "800000 3200000 0\n"), f"{piece}: {rc} {out}")
        f = d / "t.wyv"; f.write_text("@interface Ticks : Shared\n@property (atomic) UInteger count;\n@end\nint main(void) { [Ticks shared].count += 3; Log(@\"%zu\", [Ticks shared].count); return 0; }\n")
        rc, out = run(WYVEC, "run", f); expect((rc, out) == (0, "3\n"), out)
        for line, note in [("[Ticks shared].count = [Ticks shared].count * 2;", "in between"), ("[Ticks shared].fly = 2;", "")]:
            f.write_text("@interface Ticks : Shared\n@property (atomic) UInteger count;\n@end\nint main(void) { " + line + " return 0; }\n"); rc, out = run(WYVEC, "check", f); expect(rc == 1 and note in out, out)
        f.write_text("int main(void) { [Processor waitForInterrupt]; return 0; }\n"); rc, out = run(WYVEC, "run", f); expect(rc == 1 and "without a system" in out, out)
        f.write_text("@interface Pair : Shared\n@property (atomic) UInt32 a;\n@property (nonatomic) UInteger b;\n@end\nint main(void) { return (int)[Pair shared].b; }\n"); rc, out = run(WYVEC, "check", f); expect(rc == 1 and "is `nonatomic`" in out, out)


def parallel_loops():
    """What several threads do together is what one does, and a loop where that is not shown does not compile."""
    with tempfile.TemporaryDirectory() as d:
        d = Path(d)
        for piece in ("", "1"):
            rc, out = run(WYVEC, "lib", HERE / "tests/parallel.wyv", "-o", d / "p.o", env={"WYVE_PIECE": piece} if piece else {}); expect(rc == 0, out)
            subprocess.run(["clang", "-O1", "-ffp-contract=off", HERE / "tests/parallel.c", d / "p.o", "-lm", "-lpthread", "-o", d / "p"], check=True)
            for threads in ("", "1", "3", "16"):
                rc, out = run(d / "p", env={"WYVE_THREADS": threads} if threads else {}); expect((rc, out) == (0, "same\n"), f"{piece} {threads}: {rc} {out}")
            rc, out = run(d / "p", "overflow"); expect(rc != 0 and "went on" not in out, f"a round that does not fit has to stop all: {rc} {out}")
            for how in ("large", "outside"):
                for n in ("9", "17", "1025", "5000", "1000000"): rc, out = run(d / "p", how, n); expect(rc != 0 and "went on" not in out, f"a sum that is {how} has to stop, of {n}: {rc} {out}")
        f = d / "t.wyv"
        head = ("@interface T\n@bounds(xs: n, ys: n)\n+ (void)f:(int *)xs and:(const int *)ys count:(UInteger)n by:(UInteger)w;\n@bounds(xs: n)\n+ (void)set:(int *)xs count:(UInteger)n;\n@bounds(xs: n)\n+ (int)sum:(const int *)xs count:(UInteger)n;\n+ (int)say:(int)x;\n@end\n"
                "@interface P : CLibrary\n@symbol(\"getpid\")\n+ (int)processID;\n@end\n@implementation T\n+ (void)set:(int *)xs count:(UInteger)n { xs[0] = 1; }\n+ (int)sum:(const int *)xs count:(UInteger)n { return xs[0]; }\n+ (int)say:(int)x { Log(@\"%d\", x); return x; }\n"
                "+ (void)f:(int *)xs and:(const int *)ys count:(UInteger)n by:(UInteger)w\n{\n    [Parallel forCount:n body:^(UInteger i) { BODY }];\n}\n@end\n")
        fine = ["xs[i] = ys[i];", "xs[i] += 1;", "xs[2 * i] = 1; xs[2 * i + 1] = 2;", "xs[i + 5] = ys[n - 1 - i];", "for (UInteger j = 0; j < w; j++) { xs[i * w + j] = 1; }", "UInteger k = i * 4; xs[k + 3] = xs[k];",
                "xs[i] = [T sum:ys count:n];", "for (UInteger j = 0; j < 4; j++) { xs[i * 4 + j] = 1; }", "if (ys[i] > 0) { xs[i] = 1; } else { xs[i] = 2; }"]
        meets = ["xs[0] = 1;", "xs[i + 1] = xs[i];", "xs[(UInteger)ys[i]] = 1;", "xs[i / 2] = 1;", "xs[2 * i] = 1; xs[i] = 2;", "for (UInteger j = 0; j <= w; j++) { xs[i * w + j] = 1; }", "for (UInteger j = 0; j < 5; j++) { xs[i * 4 + j] = 1; }", "xs[i * w] = 1;",
                 "xs[i] = [T sum:xs count:n];", "UInteger k = i; if (ys[i] > 0) { k = 3; } xs[k] = 1;", "UInteger j = 0; while (j < w) { j += 1; xs[i * w + j] = 1; }", "xs[n - i] = 1; xs[i] = 2;", "xs[4 * i] = xs[4 * i + 4];"]
        cannot = [("[T set:xs count:n];", "writes to an array"), ("xs[i] = [T say:1];", "at the same time"), ("Log(@\"x\");", "at the same time"), ("xs[i] = [P processID];", "function of C"), ("n = 2;", "copy of `n`"), ("[Parallel forCount:3 body:^(UInteger j) { }];", "")]
        adds = head.replace("[Parallel forCount:n body:^(UInteger i)", "Int64 s = [Parallel sumInt64Count:n body:^Int64(UInteger i)")
        for body, note in [("return (Int64)ys[i];", ""), ("return (Int64)[T sum:ys count:n];", ""), ("xs[i] = 1; return 1;", "gives a value to add"), ("return (Int64)[T say:1];", "at the same time")]:
            f.write_text(adds.replace("BODY", body)); rc, out = run(WYVEC, "check", f); expect((rc != 0) == bool(note) and note in out, f"{body}: {out}")
        for body in fine: f.write_text(head.replace("BODY", body)); rc, out = run(WYVEC, "check", f); expect(rc == 0, f"{body}: {out}")
        for body in meets: f.write_text(head.replace("BODY", body)); rc, out = run(WYVEC, "check", f); expect(rc == 1 and "may meet in `xs`" in out, f"{body}: {out}")
        for body, note in cannot: f.write_text(head.replace("BODY", body)); rc, out = run(WYVEC, "check", f); expect(rc != 0 and note in out, f"{body}: {out}")


def waits():
    """Tasks that wait at the same time, that are stopped, and what is refused."""
    with tempfile.TemporaryDirectory() as d:
        d = Path(d)
        rc, out = run(WYVEC, "run", HERE / "tests/waits.wyv"); expect((rc, out) == (0, (HERE / "tests/waits.txt").read_text()), out)
        rc, out = run(WYVEC, "run", HERE / "tests/waits_texts.wyv"); expect((rc, out) == (0, (HERE / "tests/waits_texts.txt").read_text()), out)
        # nothing else in it copies the string of a task: the method for that was left out
        rc, out = run(WYVEC, "run", HERE / "tests/waits_deep.wyv"); expect((rc, out) == (0, "45 8 7 6 5 4 3 2 1 end -7 7.5 15\n"), out)
        rc, out = run(WYVEC, "lib", HERE / "tests/waits_many.wyv", "-o", d / "m.o"); expect(rc == 0, out)
        subprocess.run(["clang", "-O1", "-w", HERE / "tests/waits_many.c", d / "m.o", "-lm", "-o", d / "m"], check=True)
        rc, out = run(d / "m"); expect((rc, out) == (0, "same\n"), f"{rc} {out}")
        f = d / "t.wyv"
        head = ("@interface P : Struct\n@property int x;\n@end\n@interface T\n@async\n+ (int)f:(int)n;\n@async\n+ (P)p:(int)n;\n@async\n+ (void)v;\nMORE+ (int)plain:(int)n;\n@end\n@implementation T\n"
                "+ (int)f:(int)n { return n; }\n+ (P)p:(int)n { return (P){n}; }\n+ (void)v { }\nDONE+ (int)plain:(int)n { PLAIN }\n@end\nint main(void) { BODY return 0; }\n")
        def seen(body="", plain="return n;", more="", done=""):
            f.write_text(head.replace("BODY", body).replace("PLAIN", plain).replace("MORE", more).replace("DONE", done)); return run(WYVEC, "check", f)
        for body in ["auto a = [T f:1]; if (await a == 1) { return await a; }", "int xs[3]; xs[0] = await [T f:2]; xs[(UInteger)await [T f:1]] += await [T f:3];", "P q = await [T p:3]; q.x = await [T f:3];",
                     "Async<P> *q = [T p:1]; await q;", "Async<void> *a = [T v]; await a;", "do { await [T v]; } while (NO);", "int x = (await [T p:1]).x;", "@autoreleasepool { await [T v]; }"]:
            rc, out = seen(body); expect(rc == 0, f"{body}: {out}")
        for body, note in [("int a = [T f:1];", "only starts here"), ("[T f:1];", "only starts here"), ("auto a = [T f:1];", "nobody waits for `a`"), ("auto a = [T f:1]; int b = a + await a;", "may still be on its way"),
                           ("auto q = [T p:1]; int x = q.x + (await q).x;", "may still be on its way"), ("int x = await 3;", "is there already"), ("Async<P> *q = [T f:1]; await q;", "this gives an `Async<int> *`"),
                           ("BOOL c = YES; if (c && await [T f:1] == 1) { }", "after `&&`"), ("while (await [T f:1] == 1) { }", "condition of a loop"), ("int x = await [T v];", "gives nothing"), ("[Parallel forCount:3 body:^(UInteger i) { await [T v]; }];", "in a block"), ("[Parallel forCount:3 body:^(UInteger i) { [T v]; }];", "in a block"), ("int await = 3;", "reserved")]:
            rc, out = seen(body); expect(rc != 0 and note in out, f"{body}: {out}")
        for plain in ("return await [T f:n];", "auto a = [T f:n]; return n;"): rc, out = seen(plain=plain); expect(rc == 1 and "only an `@async` method and `main`" in out, out)
        for sig, body, note in [("+ (Array<int> *)s:(int)n", "return @[@1];", "returning"), ("+ (int)s:(int *)n", "return 1;", "passing `n`"), ("- (int)s:(int)n", "return 1;", "with `-`"), ("+ (int)s:(int)n", "if (n > 1) { return 1; }", "not every path"),
                                ("+ (int)s:(int)n", "int xs[2000]; xs[3] = await [T f:n]; return xs[3];", "4096 bytes")]:
            rc, out = seen(more=f"@async\n{sig};\n", done=f"{sig} {{ {body} }}\n"); expect(rc != 0 and note in out, f"{sig} {body}: {out}")


def sweeps():
    """Loops over arrays give what the plain ones give, and stop where those do."""
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); rc, out = run(WYVEC, "lib", HERE / "tests/sweeps.wyv", "-o", d / "s.o"); expect(rc == 0, out)
        subprocess.run(["clang", "-O1", "-w", HERE / "tests/sweeps.c", d / "s.o", "-lm", "-o", d / "s"], check=True)
        rc, out = run(d / "s"); expect((rc, out) == (0, "same, and stopped\n"), f"{rc} {out}")
        # a count from 0 cannot go over, and is still one in 32 bits
        src = d / "count.wyv"
        src.write_text("""@interface C
@bounds(xs: n)
+ (UInteger)over:(int)k in:(const int *)xs count:(UInteger)n;
@end
@implementation C
+ (UInteger)over:(int)k in:(const int *)xs count:(UInteger)n { UInteger s = 0; for (UInteger i = 0; i < n; i++) { if (xs[i] > k) { s += 1; } } return s; }
@end
int main(void)
{
    int xs[1003];
    for (int i = 0; i < 1003; i++) { xs[i] = i % 10; }
    Log(@"%lu %lu %lu", [C over:4 in:xs count:1003], [C over:-1 in:xs count:1003], [C over:2 in:xs count:7]);
    return 0;
}
""")
        rc, out = run(WYVEC, "run", src); expect((rc, out) == (0, "500 1003 4\n"), f"{rc} {out}")
        rc, out = run(WYVEC, "build", src); expect(rc == 0 and "..few." in out, "the count is not in 32 bits")


def without_gather():
    """How a table is read differs with the CPU, and what comes out never."""
    with tempfile.TemporaryDirectory() as d:
        src = Path(d) / "a.wyv"; body = "".join(f"    for (int i = 0; i < 64; i++) {{ out[i] = {f}(xs[i]); }}\n    for (int i = 0; i < 64; i++) {{ Log(@\"%.12f\", out[i]); }}\n" for f in ("exp", "log"))
        src.write_text("int main(void)\n{\n    double xs[64]; double out[64];\n    for (int i = 0; i < 64; i++) { xs[i] = 0.37 * (double)(i + 1); }\n" + body + "    return 0;\n}\n")
        seen = {how: run(WYVEC, "run", src, env={"WYVE_GATHER": how, "WYVE_CPU": "native", "WYVE_CACHE": "0"}) for how in ("no", "yes")}
        expect(seen["no"][0] == 0 and seen["no"] == seen["yes"] and len(seen["no"][1].split()) == 128, seen)


def early_clang():
    """clang is started before the source is checked. It must not leave anything behind when there is nothing to compile."""
    good = (HERE / "bench/blood/work.wyv").read_text()
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); src, lib = d / "a.wyv", d / "a.dylib"
        src.write_text(good); code, out = run(WYVEC, "lib", src, "-o", lib); expect(code == 0, out)
        names = lambda: sorted(l.split()[-1] for l in subprocess.run(["nm", "-g", lib], capture_output=True, text=True).stdout.splitlines() if " T " in l and "Work" in l)
        before, first = lib.read_bytes(), names(); expect(len(first) == 11 or len(first) == 10, first)
        src.write_text(good + "\nx"); code, out = run(WYVEC, "lib", src, "-o", lib)
        expect(code == 1 and "found `x`" in out and lib.read_bytes() == before, f"a wrong source: {out}")
        # stopped from outside while clang waits: by a file that never ends
        lib.unlink(); src.write_text(good); (d / "slow").write_text("#!/bin/sh\nsleep 1\nexec clang \"$@\"\n"); (d / "slow").chmod(0o755)
        p = subprocess.Popen([WYVEC, "lib", src, "-o", lib], env={**os.environ, "WYVE_CLANG": str(d / "slow")}, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        time.sleep(0.004); p.kill(); p.wait(); time.sleep(2.5); expect(not lib.exists(), "a library of nothing")
        # clang is asked how it calls the linker, and not to do it; if it does not say, it links, and nothing changes
        real = os.environ.get("WYVE_CLANG", "clang")
        for how, script in (("asked", f'echo "$*" >> {d}/log'), ("silent", 'for a in "$@"; do [ "$a" = "-###" ] && exit 1; done')):
            (d / how).mkdir(); (d / how / "clang").write_text(f'#!/bin/sh\n{script}\nexec {real} "$@"\n'); (d / how / "clang").chmod(0o755)
            for out in ("a.o", "a.dylib"):
                p = subprocess.run([WYVEC, "lib", src, "-o", out], cwd=d / how, capture_output=True, text=True, env={**os.environ, "WYVE_CACHE": "", "WYVE_CLANG": str(d / how / "clang")}); expect(p.returncode == 0, p.stderr)
        for out in ("a.o", "a.dylib"): expect((d / "asked" / out).read_bytes() == (d / "silent" / out).read_bytes(), f"{out} by the linker itself")
        log = (d / "log").read_text().splitlines(); links = [l for l in log if " -c " not in f" {l} "]
        expect(len(links) == 2 and all("-###" in l for l in links), links)
        # without the early ones, all in one piece
        code, out = run(WYVEC, "build", src, "-o", d / "a.ll"); expect(code == 0, out)
        subprocess.run(["clang", "-w", "-shared", d / "a.ll", "-o", lib, "-lm"], check=True); expect(names() == first, f"{names()} {first}")


def starts_at_once():
    size = os.path.getsize(WYVEC); expect(size < 40e6, f"wyvec is {size / 1e6:.0f} MB")


def few_fields():
    """The loop that writes one field of three is asked to stay as it is; one that writes all is not."""
    src = lambda b: ("typedef struct { float x; float y; int k; } P;\n@interface T\n@bounds(p: n)\n+ (void)f:(P *)p count:(UInteger)n;\n@end\n"
                     f"@implementation T\n+ (void)f:(P *)p count:(UInteger)n {{ for (UInteger i = 0; i < n; i++) {{ {b} }} }}\n@end\n")
    with tempfile.TemporaryDirectory() as d:
        def _write(b): f = Path(d) / "t.wyv"; f.write_text(src(b)); return f
        for body, n in [("p[i].x += p[i].y;", 1), ("p[i].x = 1.0f; p[i].y = 2.0f; p[i].k = 3;", 0), ("if (p[i].k == 0) { p[i].x = 1.0f; }", 0)]:
            got = run(WYVEC, "build", _write(body))[1]; got = len(re.findall(r"^!\d+ = distinct !\{!\d+, !\d+, ", got, re.M)); expect(got == n, f"{body}: {got}")


def scan_catches(what, a, b, name="scan", env={}):
    with tempfile.TemporaryDirectory() as d:
        d = Path(d)
        rc, ir = run(WYVEC, "build", HERE / f"tests/{name}.wyv", env=env); expect(rc == 0, ir)
        (d / "w.ll").write_text(broken(ir, a, b))
        rc, out = run("clang", "-O1", "-Wno-override-module", "-o", d / "d", HERE / f"tests/{name}.c", d / "w.ll", "-lm"); expect(rc == 0, out)
        rc, out = run(d / "d"); expect(rc != 0, "not caught")
def marks_of_64():
    """A bit for each of 64 letters says what a plain loop says, at each length and place, for tests of each kind; `__builtin_ctzll` goes from one to the next."""
    tests = ["a[i] == '\"'", "a[i] == '\"' || a[i] == '\\\\' || a[i] < 32", "a[i] >= 127 || a[i] == c", "a[i] != b[i]", "a[i] <= b[i] || a[i] > 200"]
    names = range(len(tests)); D = "(const Byte *)a and:(const Byte *)b with:(Byte)c count:(UInteger)n"
    made = "".join("@bounds(a: n, b: n)%s\n+ (UInt64)%s%d:%s;\n" % (h, w, k, D) for k in names for h, w in (("", "plain"), (" @scan(require)", "wide"), (" @scan(require, near)", "near")))
    body = lambda t, sign: "{ UInt64 m = 0; for (UInteger i = 0; i < n; i++) { if (%s) { m %s (UInt64)1 << i; } } return m; }" % (t, sign)
    does = "".join("+ (UInt64)%s%d:%s %s\n" % (w, k, D, body(tests[k], sign)) for k in names for w, sign in (("plain", "+="), ("wide", "|="), ("near", "|=")))
    asks = "".join("w = [M plain%d:xs + p and:ys + p with:9 count:n]; bad += [M wide%d:xs + p and:ys + p with:9 count:n] != w ? 1 : 0; bad += [M near%d:xs + p and:ys + p with:9 count:n] != w ? 1 : 0; all += [M bits:w]; " % (k, k, k) for k in names)
    whole = ("@interface M\n" + made + "+ (UInteger)bits:(UInt64)m;\n@end\n@implementation M\n" + does + "+ (UInteger)bits:(UInt64)m { UInteger k = 0, last = 0; while (m != 0) { UInteger at = (UInteger)__builtin_ctzll(m); if (k > 0 && at <= last) { return 1000; } last = at; k += 1; m &= m - 1; } return k; }\n@end\n"
             "int main(void) { Byte xs[200], ys[200]; for (UInteger i = 0; i < 200; i++) { xs[i] = (Byte)((i * 37 + i / 7) % 256); ys[i] = i % 3 == 0 ? xs[i] : (Byte)(i % 251); }\n"
             "    UInteger bad = 0, all = 0; UInt64 w = 0;\n    for (UInteger p = 0; p < 130; p++) { for (UInteger n = 0; n <= 64; n++) { ASKS } }\n    Log(@\"%zu %zu\", bad, all); return 0; }\n").replace("ASKS", asks)
    def expected():
        xs = [(i * 37 + i // 7) % 256 for i in range(200)]; ys = [xs[i] if i % 3 == 0 else i % 251 for i in range(200)]
        of = [lambda a, b: a == 34, lambda a, b: a in (34, 92) or a < 32, lambda a, b: a >= 127 or a == 9, lambda a, b: a != b, lambda a, b: a <= b or a > 200]
        return sum(f(xs[p + i], ys[p + i]) for f in of for p in range(130) for n in range(65) for i in range(n))
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "t.wyv"; f.write_text(whole); rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == f"0 {expected()}\n", out)
        rc, out = run(WYVEC, "build", f); expect(rc == 0 and out.count("bitcast <64 x i1>") >= 2 * len(tests), "not at once")
        for bad in ("a[i + 1] == 3", "a[0] == 3", "i == 3", "a[i] == 3 && a[i] < 9"):
            f.write_text("@interface M\n@bounds(a: n) @scan(require)\n+ (UInt64)m:(const Byte *)a count:(UInteger)n;\n@end\n@implementation M\n+ (UInt64)m:(const Byte *)a count:(UInteger)n %s\n@end\nint main(void) { return 0; }\n" % body(bad, "|="))
            refusal(f, "WVN081")
        # the 65th has no bit, and there is none in 0
        for main, stops in (("Byte xs[65] = {0}; Log(@\"%llu\", [M m:xs count:65]);", False), ("Byte xs[65] = {0}; xs[64] = 3; Log(@\"%llu\", [M m:xs count:65]);", True),
                            ("UInt64 z = 0; Log(@\"%d\", __builtin_ctzll(z));", True), ("Log(@\"%d\", __builtin_ctzll((UInt64)1 << 63));", False)):
            f.write_text("@interface M\n@bounds(a: n) @scan(require)\n+ (UInt64)m:(const Byte *)a count:(UInteger)n;\n@end\n@implementation M\n+ (UInt64)m:(const Byte *)a count:(UInteger)n %s\n@end\nint main(void) { %s return 0; }\n" % (body("a[i] == 3", "|="), main))
            rc, out = run(WYVEC, "run", f); expect((rc not in (0, 1)) == stops, f"{main}: {rc} {out}")

def scan_in_place():
    """Of a program's own scans, those with `near` are put where they are called, and the others are not."""
    rc, ir = run(WYVEC, "build", HERE / "tests/scan.wyv"); expect(rc == 0, ir)
    heads = [l for l in ir.splitlines() if l.startswith("define ") and re.search(r"@\w+_near\w*\(", l) and "Wyve$" not in l]
    others = [l for l in ir.splitlines() if l.startswith("define ") and re.search(r"@\w+_(stopIn|differenceOf)\w*\(", l) and "Wyve$" not in l]
    expect(heads and all(" alwaysinline " in l for l in heads), heads)
    expect(others and not any("alwaysinline" in l for l in others), others)
def packages():
    """Three packages that use the same names for different things."""
    f = HERE / "tests/packages/game/main.wyv"
    for env in ({}, PIECES):
        p = subprocess.run([str(WYVEC), "run", str(f)], capture_output=True, text=True, timeout=60, env={**os.environ, **env})
        expect((p.returncode, p.stdout) == (0, "0.5 3.0 3 8\nmaps on physics 8 9\n1.5 5\n"), p.stdout + p.stderr)
    oracle(f)
    _, ir = run(WYVEC, "build", f)
    expect("World_step_count_by_" in ir and "World_scale_count_by_" not in ir, "what is not used is in the program")
    with tempfile.TemporaryDirectory() as d:
        rc, out = run(WYVEC, "evidence", f, "-o", d); expect(rc == 0, out)
        text = (Path(d) / "evidence.json").read_text(); expect("$" not in text and "Package.wyv" in text, text[:2000])
def wrong_packages():
    def unit(name, one="one", body="return 1;"): return f"@interface {name}\n+ (int){one};\n@end\n@implementation {name}\n+ (int){one} {{ {body} }}\n@end\n"
    def needs(name, *others): return f"@package {name}\n" + "".join(f'@requires {o} at:@"../{o.lower()}"\n' for o in others) + "@end\n"
    base = {"a/Package.wyv": needs("A", "B", "C"), "b/Package.wyv": needs("B"), "c/Package.wyv": needs("C"),
            "a/main.wyv": "@import B;\n" + unit("Mine", body="return [Bee one];"), "b/b.wyv": unit("Bee"), "c/c.wyv": unit("Cee")}
    both = "@import B;\n@import C;\n"
    cases = [  # what is different, the message, the place
        ({}, None, None),
        ({"a/main.wyv": "@import D;\n" + unit("Mine")}, "does not require `D`", "main.wyv:1"),
        ({"a/main.wyv": "@import B\n" + unit("Mine")}, "expected `;`", "main.wyv:2"),
        ({"a/main.wyv": "@import B;\n@import B;\n" + unit("Mine")}, "imported twice", "main.wyv:2"),
        ({"a/main.wyv": "@import A;\n" + unit("Mine")}, "part of `A` itself", "main.wyv:1"),
        # its names would be those of the language's own package
        ({"b/Package.wyv": needs("Wyve")}, "`Wyve` is the language's own name", "Package.wyv:1"),
        ({"a/main.wyv": unit("Mine") + "@import B;\n"}, "before everything else", "main.wyv:7"),
        ({"a/main.wyv": '#import "../b/b.wyv"\n' + unit("Mine")}, "belongs to the package `B`", "main.wyv:1"),
        ({"a/main.wyv": '#import "Package.wyv"\n' + unit("Mine")}, "not a part of the program", "main.wyv:1"),
        ({"a/main.wyv": unit("Mine", body="return [Bee one];"), "a/x.wyv": ""}, "Bee", "main.wyv:5"),
        ({"a/Package.wyv": None}, "needs a `Package.wyv`", "main.wyv:1"),
        ({"a/Package.wyv": "@requires B\n"}, "starts with `@package`", "Package.wyv:1"),
        ({"a/Package.wyv": needs("A", "B", "B")}, "required twice", "Package.wyv:3"),
        ({"a/Package.wyv": needs("A", "B").replace("@end\n", "")}, "expected `@requires` or `@end`", "Package.wyv:3"),
        ({"a/Package.wyv": needs("String", "B")}, "the language's own", "Package.wyv:1"),
        ({"b/Package.wyv": None}, "has no `Package.wyv`", "a/Package.wyv:2"),
        ({"b/Package.wyv": needs("Bees")}, "calls itself `Bees`", "a/Package.wyv:2"),
        ({"b/b.wyv": None}, "has no `.wyv` files", "a/Package.wyv:2"),
        ({"b/b.wyv": unit("Bee", body="return x;")}, "x", "b.wyv:5"),
        ({"b/b.wyv": unit("Bee") + "int main(void) { return 0; }\n"}, "is a program", "b.wyv:7"),
        # a circle, of two and of three
        ({"b/Package.wyv": needs("B", "A"), "b/b.wyv": "@import A;\n" + unit("Bee")}, "cannot import each other", ".wyv:1"),
        ({"b/Package.wyv": needs("B", "C"), "b/b.wyv": "@import C;\n" + unit("Bee"), "c/Package.wyv": needs("C", "A"), "c/c.wyv": "@import A;\n" + unit("Cee")}, "cannot import each other", ".wyv:1"),
        # the same name in two packages: fine until it is used, unless it gets another
        ({"a/main.wyv": both + unit("Mine"), "c/c.wyv": unit("Bee")}, None, None),
        ({"a/main.wyv": both + unit("Mine", body="return [Bee one];"), "c/c.wyv": unit("Bee")}, "`Bee` is both in the package `B` and in the package `C`", "main.wyv:7"),
        ({"a/main.wyv": "@import B;\n@import C (Bee as Sea);\n" + unit("Mine", body="return [Bee one] + [Sea one];"), "c/c.wyv": unit("Bee")}, None, None),
        ({"a/main.wyv": "@import B;\n@import C (Bee as Sea);\n" + unit("Mine")}, "`C` has no `Bee`", "main.wyv:2"),
        # one's own name wins, whatever a package adds
        ({"a/main.wyv": "@import B;\n" + unit("Bee", body="return 2;")}, None, None),
        # what lies in a folder further down is not to be seen from outside, nor what a package imports
        ({"b/in/d.wyv": unit("Dee"), "b/b.wyv": '#import "in/d.wyv"\n' + unit("Bee"), "a/main.wyv": "@import B;\n" + unit("Mine", body="return [Dee one];")}, "`Dee` is in the package `B`", "main.wyv:6"),
        ({"b/Package.wyv": needs("B", "C"), "b/b.wyv": "@import C;\n" + unit("Bee"), "a/main.wyv": "@import B;\n" + unit("Mine", body="return [Cee one];")}, "`Cee` is in the package `C`", "main.wyv:6"),
        # two different packages of one name, each asked for by another
        ({"b/Package.wyv": needs("B").replace("@end", '@requires X at:@"../x1"\n@end'), "b/b.wyv": "@import X;\n" + unit("Bee", body="return [Ex one];"),
          "c/Package.wyv": needs("C").replace("@end", '@requires X at:@"../x2"\n@end'), "c/c.wyv": "@import X;\n" + unit("Cee", body="return [Ex one];"),
          "x1/Package.wyv": needs("X"), "x1/x.wyv": unit("Ex"), "x2/Package.wyv": needs("X"), "x2/x.wyv": unit("Ex", body="return 2;"),
          "a/main.wyv": both + unit("Mine", body="return [Bee one] * 10 + [Cee one];") + "int main(void) { return [Mine one]; }\n"}, 12, None),
        ({"a/Package.wyv": needs("A", "C").replace("@end", '@requires B 1.4 from:@"x.test/b"\n@end')}, "a version like `1.4.0`", "Package.wyv:3"),
        ({"a/Package.wyv": needs("A", "C").replace("@end", '@requires B 1.4.0 from:@"b"\n@end')}, "not an address", "Package.wyv:3"),
        ({"a/Package.wyv": needs("A", "C").replace("@end", '@requires B 1.4.0 from:@"x.test/b"\n@end')}, "`Package.lock` does not have", "Package.wyv:3"),
    ]
    for change, message, place in cases:
        with tempfile.TemporaryDirectory() as d:
            for n, text in (base | change).items():
                if text is not None: (Path(d) / n).parent.mkdir(parents=True, exist_ok=True); (Path(d) / n).write_text(text)
                else: (Path(d) / n).parent.mkdir(parents=True, exist_ok=True)
            main = Path(d) / "a/main.wyv"
            if isinstance(message, int):
                p = subprocess.run([str(WYVEC), "run", str(main)], capture_output=True, text=True, timeout=60)
                expect(p.returncode == message, f"{p.returncode}\n{p.stdout}{p.stderr}"); continue
            rc, out = run(WYVEC, "check", main)
            if message is None: expect(rc == 0, f"{change}\n{out}")
            else: expect(rc in (1, 3) and message in out and place in out and "⟦" not in out and "$" not in out, f"{change}\nwanted {message!r} at {place}\n{out}")
class Fetching:
    """Packages behind addresses, which git is told to look for in a folder here, and a program
    that may ask for them. The user's own git settings and packages are left alone."""
    def __init__(self, d):
        self.d, self.game = Path(d), Path(d) / "game"
        self.env = {"HOME": str(self.d), "WYVE_PACKAGES": str(self.d / "store"), "GIT_CONFIG_NOSYSTEM": "1", "GIT_CONFIG_GLOBAL": "/dev/null",
                    "GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@example.test", "GIT_COMMITTER_NAME": "t", "GIT_COMMITTER_EMAIL": "t@example.test",
                    "GIT_CONFIG_COUNT": "1", "GIT_CONFIG_KEY_0": f"url.file://{self.d}/repos/.insteadOf", "GIT_CONFIG_VALUE_0": "https://"}
        self.game.mkdir(); self.write(self.game, {"Package.wyv": "@package Game\n@end\n", "main.wyv": "int main(void) { return 0; }\n"})
    def write(self, where, files):
        for n, t in files.items():
            f = where / n; f.parent.mkdir(parents=True, exist_ok=True)
            if t is None: f.unlink()
            else: f.write_bytes(t if isinstance(t, bytes) else t.encode())
    def git(self, repo, *a): 
        p = subprocess.run(["git", "-C", str(repo), *a], capture_output=True, text=True, env={**os.environ, **self.env}); expect(p.returncode == 0, p.stderr); return p.stdout
    def publish(self, address, version, files):
        repo = self.d / "repos" / address
        if not repo.exists(): repo.mkdir(parents=True); self.git(repo, "init", "-q")
        self.write(repo, files); self.git(repo, "add", "-A"); self.git(repo, "commit", "-q", "--allow-empty", "-m", "x"); self.git(repo, "tag", "-f", version)
        return repo
    def wyvec(self, *a):
        p = subprocess.run([str(WYVEC), *a], capture_output=True, text=True, cwd=self.game, env={**os.environ, **self.env}, timeout=60)
        return p.returncode, p.stdout + p.stderr
    def main(self, imports, value): (self.game / "main.wyv").write_text(imports + f"int main(void) {{ return {value}; }}\n")
    def read(self, name): return (self.game / name).read_text() if (self.game / name).exists() else None

def unit(name, value, before="", also=""):
    return f"{before}@interface {name}\n+ (int)value;\n@end\n@implementation {name}\n+ (int)value {{ {also}return {value}; }}\n@end\n"
def package(name, *needs): return f"@package {name}\n" + "".join(f'@requires {n} {v} from:@"{a}"\n' for n, v, a in needs) + "@end\n"
A, B, C = "example.test/x/alpha", "example.test/x/beta", "example.test/x/gamma"

def fetching():
    with tempfile.TemporaryDirectory() as d:
        t = Fetching(d)
        t.publish(A, "v1.9.0", {"Package.wyv": package("Alpha"), "a.wyv": unit("Alpha", 9), "README": "hello", "run.sh": "#!/bin/sh"})
        t.publish(A, "v1.10.0", {"a.wyv": unit("Alpha", 10)})
        for tag in ["v1.11.0-beta", "1.12.0", "v1.13", "latest"]: t.git(d + "/repos/" + A, "tag", tag)
        rc, out = t.wyvec("add", A); expect(rc == 0 and "Alpha 1.10.0" in out and "only computes" in out, out)
        expect(f'@requires Alpha 1.10.0 from:@"{A}"' in t.read("Package.wyv"), t.read("Package.wyv"))
        got = sorted(str(p.relative_to(t.d / "store")) for p in (t.d / "store").rglob("*") if p.is_file())
        expect(got == [f"{A}@1.10.0/Package.wyv", f"{A}@1.10.0/a.wyv"], got)
        # the hash is one that others can work out
        folder = t.d / "store" / f"{A}@1.10.0"
        lines = "".join(f"{hashlib.sha256((folder / n).read_bytes()).hexdigest()}  {n}\n" for n in ["Package.wyv", "a.wyv"])
        expect(f"{A} 1.10.0 sha256:{hashlib.sha256(lines.encode()).hexdigest()}\n" in t.read("Package.lock"), t.read("Package.lock"))
        t.main("@import Alpha;\n", "[Alpha value]"); expect(t.wyvec("run", "main.wyv")[0] == 10)
        # an older version on request, and the lock follows
        rc, out = t.wyvec("add", "https://" + A + ".git", "v1.9.0"); expect(rc == 0, out); expect(t.wyvec("run", "main.wyv")[0] == 9)
        expect(t.read("Package.wyv").count("@requires") == 1 and "1.10.0" not in t.read("Package.lock"))
        # what others need comes along, in the highest version that somebody asks for
        t.publish(B, "v0.1.0", {"Package.wyv": package("Beta", ("Alpha", "1.10.0", A)), "b.wyv": unit("Beta", "[Alpha value] * 2", "@import Alpha;\n")})
        rc, out = t.wyvec("add", B); expect(rc == 0 and f"with {A} 1.10.0" in out, out)
        t.main("@import Alpha;\n@import Beta;\n", "[Alpha value] + [Beta value]"); expect(t.wyvec("run", "main.wyv")[0] == 30)
        # another major version is another package
        t.publish(A, "v2.0.0", {"a.wyv": unit("Alpha", 50)})
        t.publish(C, "v1.0.0", {"Package.wyv": package("Gamma", ("Alpha", "2.0.0", A)), "c.wyv": unit("Gamma", "[Alpha value]", "@import Alpha;\n", 'Log(@"c"); ')})
        rc, out = t.wyvec("add", C); expect(rc == 0 and "it can print, and" in out, out)
        t.main("@import Alpha;\n@import Gamma;\n", "[Alpha value] + [Gamma value]"); expect(t.wyvec("run", "main.wyv") == (60, "c\n"))
        # nothing is asked of the network again, and an empty store fills from the lock alone
        shutil.move(t.d / "repos", t.d / "gone"); rc, out = t.wyvec("fetch"); expect(rc == 0 and "fetching" not in out, out); expect(t.wyvec("run", "main.wyv")[0] == 60)
        shutil.rmtree(t.d / "store"); rc, out = t.wyvec("check", "main.wyv"); expect(rc == 1 and "`wyvec fetch`" in out, out)
        shutil.move(t.d / "gone", t.d / "repos"); lock = t.read("Package.lock"); rc, out = t.wyvec("fetch"); expect(rc == 0 and t.read("Package.lock") == lock, out)
        expect(t.wyvec("run", "main.wyv")[0] == 60)

def fetching_tells():
    """What a package can do is read from its code, and what a new version can do besides is said."""
    with tempfile.TemporaryDirectory() as d:
        t = Fetching(d); t.publish(A, "v1.0.0", {"Package.wyv": package("Alpha"), "a.wyv": unit("Alpha", 1)})
        rc, out = t.wyvec("add", A); expect(rc == 0 and "it only computes" in out and "NEW" not in out, out)
        t.publish(A, "v1.1.0", {"a.wyv": unit("Alpha", 1, also='String s = [[String stringWithContentsOfFile:@"x"] valueOr:@""]; if ([s writeToFile:@"y"]) { return 2; } ')})
        rc, out = t.wyvec("add", A); expect(rc == 0 and "it can read files, write files, and do nothing else" in out and "NEW: 1.0.0 could not write files" in out, out)
        t.publish(A, "v1.2.0", {"a.wyv": unit("Alpha", 1, also="String s = [Input readLine]; if (s.length > [ProcessInfo argumentCount]) { return 2; } ")})
        rc, out = t.wyvec("add", A); expect(rc == 0 and "it can read standard input, see the program's arguments, and" in out, out)

def fetching_watches():
    """What is not as it was, or could do harm, is refused, and nothing here changes."""
    with tempfile.TemporaryDirectory() as d:
        t = Fetching(d); good = {"Package.wyv": package("Alpha"), "a.wyv": unit("Alpha", 1)}
        repo = t.publish(A, "v1.0.0", good); rc, out = t.wyvec("add", A); expect(rc == 0, out)
        t.main("@import Alpha;\n", "[Alpha value]"); lock, package_ = t.read("Package.lock"), t.read("Package.wyv")
        def refused(message, *a):
            rc, out = t.wyvec(*a); expect(rc == 1 and message in out, f"{a}: wanted {message!r}\n{out}")
            expect((t.read("Package.lock"), t.read("Package.wyv")) == (lock, package_), "something changed")
            left = [p for p in (t.d / "store").rglob(".*")]; expect(not left, left)
        # a file changed on this machine, or added
        f = t.d / "store" / f"{A}@1.0.0/a.wyv"; f.write_text(unit("Alpha", 2)); refused("is not what `Package.lock` says", "check", "main.wyv"); refused("is not what it was", "fetch")
        f.write_text(good["a.wyv"]); (f.parent / "more.wyv").write_text(""); refused("is not what `Package.lock` says", "check", "main.wyv")
        shutil.rmtree(f.parent)
        # the tag moved
        t.publish(A, "v1.0.0", {"a.wyv": unit("Alpha", 3)}); refused("is not what it was", "fetch"); refused("is not what it was", "add", A)
        t.publish(A, "v1.0.0", good); rc, out = t.wyvec("fetch"); expect(rc == 0, out)
        # addresses that are none
        for bad in ["alpha", "../x/alpha", "-uexample.test/x", "example.test/../x", "ext::sh -c x/y", "example.test/x;y", "localhost/x", "file:///tmp/x", "example.test//x"]: refused("is not an address", "add", bad)
        refused("is not a version", "add", A, "1.0"); refused("git fetch failed", "add", A, "7.0.0"); refused("git ls-remote failed", "add", "example.test/x/none")
        # packages that are not in order
        n = 0
        def bad(message, files, *links):
            nonlocal n; n += 1; a = f"example.test/y/p{n}"
            repo = t.d / "repos" / a; repo.mkdir(parents=True); t.git(repo, "init", "-q")
            for name, to in links: (repo / name).symlink_to(to)
            t.publish(a, "v1.0.0", files); refused(message, "add", a)
        P = {"Package.wyv": package("P"), "p.wyv": unit("P", 1)}
        bad("it has no `Package.wyv`", {"p.wyv": unit("P", 1)}); bad("starts with `@package`", {**P, "Package.wyv": "hello"})
        bad("has no `.wyv` files", {"Package.wyv": package("P")})
        bad("p.wyv:5", {**P, "p.wyv": unit("P", "x")}); bad("not an ordinary file", P, ("link.wyv", "/etc/passwd"))
        bad("a name that is not allowed", {**P, ".hidden/x.wyv": ""}); bad("a name that is not allowed", {**P, "a:b.wyv": ""})
        bad("cannot be read", {**P, "q.wyv": b"\xff\xfe"}); bad("only its author has", {**P, "Package.wyv": '@package P\n@requires Q at:@"../q"\n@end\n'})
        bad("says that it is example.test/z/other", {**P, "Package.wyv": '@package P from:@"example.test/z/other"\n@end\n'})
        bad("already has another `Alpha`", {"Package.wyv": package("Alpha"), "a.wyv": unit("Alpha", 1)})
        # hooks and filters of a repository have no say
        repo = t.publish("example.test/x/hooks", "v1.0.0", {**P, ".gitattributes": "*.wyv filter=bad\n", ".gitconfig": '[filter "bad"]\nsmudge = touch PWNED\n'})
        for h in ["post-checkout", "post-merge", "reference-transaction", "pre-receive", "upload-pack"]:
            f = repo / ".git/hooks" / h; f.parent.mkdir(exist_ok=True)
            if h != "reference-transaction": f.write_text(f"#!/bin/sh\ntouch {t.d}/PWNED\n"); f.chmod(0o755)
        rc, out = t.wyvec("add", "example.test/x/hooks"); expect(rc == 0, out); expect(not list(t.d.rglob("PWNED")), "something ran")
        # a new version that can do more says so
        t.publish(A, "v1.1.0", {"a.wyv": unit("Alpha", 1, also='Log(@"hi"); ')}); rc, out = t.wyvec("add", A); expect(rc == 0 and "NEW: 1.0.0 could not print" in out, out)
        # a lock that somebody wrote
        (t.game / "Package.lock").write_text("example.test/x/alpha 1.1.0 sha256:../../x\n"); rc, out = t.wyvec("check", "main.wyv"); expect(rc == 1 and "line 1 of Package.lock" in out, out)
GAME = "moved 3\n0: 0.50\n1: 1.00\n2: 1.50\n3 below 100\n"
def several_files():
    f = HERE / "tests/import/game.wyv"
    p = subprocess.run([str(WYVEC), "run", str(f)], capture_output=True, text=True, timeout=60)
    expect((p.returncode, p.stdout) == (3, GAME), p.stdout + p.stderr)
    p = subprocess.run([str(WYVEC), "run", "game.wyv"], capture_output=True, text=True, timeout=60, cwd=f.parent)
    expect((p.returncode, p.stdout) == (3, GAME), p.stdout + p.stderr)
    oracle(f)
    with tempfile.TemporaryDirectory() as d:
        rc, out = run(WYVEC, "evidence", f, "-o", d); expect(rc == 0, out)
        e = json.loads((Path(d) / "evidence.json").read_text())
        expect([Path(i["file"]).name for i in e["imports"]] == ["Ball.wyv", "Table.wyv"], e["imports"])
        expect(e["imports"][0]["sha256"] == hashlib.sha256((f.parent / "Ball.wyv").read_bytes()).hexdigest())
        k = next(k for k in e["kernels"] if k["symbol"] == "Table_note_")
        expect(k["file"].endswith("Table.wyv") and k["line"] == 18, k)
def wrong_imports():
    """What is wrong, and in which file and line that is."""
    unit = "@interface {0}\n+ (int){1};\n@end\n@implementation {0}\n+ (int){1} {{ {2} }}\n@end\n"
    ok = unit.format("B", "two", "return 2;")
    use = '#import "b.wyv"\n' + unit.format("A", "one", "return [B two];")
    cases = [  # files, the message, the place
        ({"a": use, "b": ok}, None, None),
        ({"a": use, "b": unit.format("B", "two", "return x;")}, "x", "b.wyv:5"),
        ({"a": use, "b": ok + "\n  $"}, "$", "b.wyv:8"),
        ({"a": use.replace("b.wyv", "c.wyv"), "b": ok}, "there is no file", "a.wyv:1"),
        ({"a": use.replace("b.wyv", "B.wyv"), "b": ok}, "there is no file", "a.wyv:1"),
        ({"a": use.replace("b.wyv", "/b.wyv"), "b": ok}, "not from the root", "a.wyv:1"),
        ({"a": use.replace("b.wyv", "b"), "b": ok}, "not a `.wyv` file", "a.wyv:1"),
        ({"a": use.replace("b.wyv", "a.wyv"), "b": ok}, "import itself", "a.wyv:1"),
        ({"a": '#import "b.wyv"\n' + use, "b": ok}, "imported twice", "a.wyv:2"),
        ({"a": '#import "b.wyv"\n#import "./b.wyv"\n' + ok, "b": ok}, "imported twice", "a.wyv:2"),
        ({"a": ok + '#import "b.wyv"\n', "b": ok}, "before everything else", "a.wyv:7"),
        ({"a": use.replace("#import", "#include"), "b": ok}, "unknown directive", "a.wyv:1"),
        ({"a": use.replace('"', "'"), "b": ok}, "needs a file", "a.wyv:1"),
        ({"a": '#import "b.wyv"\n' + ok, "b": ok}, "duplicate @interface B", "b.wyv:1"),
        ({"a": "const UInteger N = 1;\n" + ok, "b": ok}, None, None),
        # `c` is part of the program, but `a` did not ask for it
        ({"a": use.replace("[B two]", "[C two]"), "b": '#import "c.wyv"\n' + ok, "c": ok.replace("B", "C")}, "`C` is declared in", "a.wyv:6"),
        ({"a": use.replace("[B two]", "K"), "b": '#import "c.wyv"\n' + ok, "c": "const int K = 4;\n" + ok.replace("B", "C")}, "K", "a.wyv:6"),
        ({"a": use.replace("return [B two]", "int K = 1; return K"), "b": '#import "c.wyv"\n' + ok, "c": "const int K = 4;\n" + ok.replace("B", "C")}, None, None),
        ({"a": use, "b": "int main(void) { return 1; }\n" + ok + "int main(void) { return 1; }"}, "two `main`s", "b.wyv:8"),
    ]
    for files, message, place in cases:
        with tempfile.TemporaryDirectory() as d:
            for n, text in files.items(): (Path(d) / f"{n}.wyv").write_text(text)
            rc, out = run(WYVEC, "check", Path(d) / "a.wyv")
            if message is None: expect(rc == 0, f"{files}\n{out}")
            else: expect(rc == 1 and message in out and place in out and "⟦" not in out, f"{files}\nwanted {message!r} at {place}\n{out}")
PIECES = {"WYVE_PIECE": "1", "WYVE_CACHE": ""}
def in_pieces(name):
    """Every function compiled by itself, and the C test of the whole on top."""
    with tempfile.TemporaryDirectory() as d:
        d = Path(d)
        rc, out = run(WYVEC, "lib", HERE / f"tests/{name}.wyv", "-o", d / "w.o", env=PIECES); expect(rc == 0, out)
        rc, out = run("clang", "-O2", "-fwrapv", "-ffp-contract=off", "-o", d / "d", HERE / f"tests/{name}.c", d / "w.o", "-lm"); expect(rc == 0, out)
        rc, out = run(d / "d"); expect(rc == 0, out)
def products_in_pieces():
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); (d / "d.c").write_text(MM_DRIVER)
        rc, out = run(WYVEC, "lib", HERE / "tests/matrix.wyv", "-o", d / "m.o", env=PIECES); expect(rc == 0, out)
        rc, out = run("clang", "-O2", "-o", d / "d", d / "d.c", d / "m.o", "-lm"); expect(rc == 0, out)
        rc, out = run(d / "d"); expect(rc == 0, out)
def headers_agree():
    """What a header declares is what was compiled: clang's own idea of each declaration, against the IR."""
    clean = lambda s: [p.split()[0] for p in s.split(",") if p.strip()]   # the types, without what LLVM is told of them
    clang = os.environ.get("WYVE_CLANG", "clang")
    def one(f):
        """How many it looked at in this file."""
        rc, ir = run(WYVEC, "build", f)
        if rc: return 0
        seen = 0
        with tempfile.TemporaryDirectory() as d:
            d = Path(d)
            rc, out = run(WYVEC, "header", f, "-o", d / "h.h"); expect(rc == 0, f"{f.name}: {out}")
            names = [n for n in re.findall(r"^(?!typedef)\S.*?[ *](\w+)\(.*\);$", (d / "h.h").read_text(), re.M) if not n.startswith("wyve_pool")]
            (d / "h.c").write_text('#include "h.h"\n' + "".join(f"void *use{i} = (void *){n};\n" for i, n in enumerate(names)))
            rc, c = run(clang, "-O0", "-S", "-emit-llvm", "-o", "-", d / "h.c"); expect(rc == 0, f"{f.name}: {c}")
            made = {m[1]: clean(m[2]) for m in re.finditer(r'^define .*?@"?([\w$]+)"?\((.*?)\) ', ir, re.M)}
            for m in re.finditer(r"^declare (.*?) @(\w+)\((.*?)\)", c, re.M):
                expect(made.get(m[2]) == clean(m[3]), f"{f.name}: {m[2]}({clean(m[3])}) is {made.get(m[2])}"); seen += 1
        return seen
    with concurrent.futures.ThreadPoolExecutor(4) as pool: seen = sum(pool.map(one, sorted((HERE / "tests").glob("*.wyv"))))
    expect(seen > 100, seen)

def headers():
    """The header agrees with the object: C and C++ read it, and calls through it work."""
    with tempfile.TemporaryDirectory() as d:
        d = Path(d)
        for name in ["structs", "columns", "strings", "pools", "types", "flags", "scan", "matrix"]:
            rc, out = run(WYVEC, "header", HERE / f"tests/{name}.wyv", "-o", d / f"{name}.h"); expect(rc == 0, out)
            for lang in ["c", "c++"]:
                (d / "t").write_text(f'#include "{name}.h"\n#include "{name}.h"\n')
                rc, out = run("clang", "-x", lang, "-Wall", "-Werror", "-fsyntax-only", d / "t"); expect(rc == 0, out)
        rc, out = run(WYVEC, "lib", HERE / "tests/pools.wyv", "-o", d / "p.o"); expect(rc == 0, out)
        (d / "m.c").write_text('#include "pools.h"\nint main(void) { WYVPool p = wyve_pool_open(); WYVArray_int a = Pools_squaresBelow_(9);\n'
                               "int ok = a.length == 9 && a.data[8] == 64; wyve_pool_close(p); return !ok; }\n")
        rc, out = run("clang", "-Wall", "-Werror", "-o", d / "m", d / "m.c", d / "p.o", "-lm"); expect(rc == 0, out)
        rc, out = run(d / "m"); expect(rc == 0, out)
    # a method that is not in the @interface is for its own file
    rc, out = run(WYVEC, "header", HERE / "tests/private.wyv")
    expect(rc == 0 and "Road_twice_(" in out and "Road_first_of_" not in out and "Road_add_to_" not in out, out)
    rc, out = run(WYVEC, "header", HERE / "tests/hello.wyv"); expect(rc == 0 and "main" not in out and "WYVString_" not in out, out)

def clang_diagnostics():
    f = EX / "invalid/alias-call.wyv"
    rc, out = run(WYVEC, "--diagnostics=clang", "check", f)
    expect(rc == 1 and re.search(rf"(?m)^{re.escape(str(f))}:\d+: error: .* \[WVN050\]$", out) and "-->" not in out, out)
    rc, out = run(WYVEC, "--diagnostics=clang", "check", "no-such.wyv"); expect(rc == 1 and out.startswith("error: wyvec: "), out)

def debugger():
    """`--debug`: the same results, nothing changed without it, and lines and variables where LLDB can be asked."""
    source = HERE / "tests/debugged.wyv"
    with tempfile.TemporaryDirectory() as d:
        d = Path(d).resolve(); shutil.copy(source, d); f = d / "debugged.wyv"
        rc, out = run(WYVEC, "exe", f, "--debug", "-o", d / "p"); expect(rc == 0, out)
        rc, out = run(d / "p"); expect(rc != 0 and out == "4.5 11 4.0\nyvwyvewyve\n", (rc, out))
        rc, ir = run(WYVEC, "build", f, "--program"); expect("!dbg" not in ir and "DILocation" not in ir, "lines without --debug")
        # programs and kernels of all kinds, each as without it
        for name in [*(EX / f"{n}.wyv" for n in ["life", "route", "account", "csvsum"]), HERE / "tests/variables.wyv", HERE / "tests/written.wyv"]:
            rc, out = run(WYVEC, "exe", name, "--debug", "-o", d / "q"); expect(rc == 0, out)
            rc, out = run(WYVEC, "exe", name, "-o", d / "r"); expect(rc == 0, out)
            expect(run(d / "q") == run(d / "r"), name)
        for name in ["saxpy", "align", "stencil", "matmul", "transpose"]:
            rc, out = run(WYVEC, "build", EX / f"{name}.wyv", "--program", "--debug", "-o", d / "k.ll"); expect(rc == 0, out)
            rc, out = run(os.environ.get("CC", "clang"), "-O0", "-Wno-override-module", "-c", d / "k.ll", "-o", d / "k.o"); expect(rc == 0 and "invalid debug info" not in out, out)
        if sys.platform != "darwin" or run("xcrun", "-f", "lldb")[0] != 0: return
        asks = ["b debugged.wyv:10", "b debugged.wyv:22", "b debugged.wyv:29", "b debugged.wyv:47", "b debugged.wyv:50", "run", "p self.x", "p d", "c", "c", "p x[i]", "frame variable x", "breakpoint disable 2", "c", "c", "p total", "p i",
                "breakpoint disable 3", "c", "frame variable b xs whole part", "breakpoint disable 4", "c", "p part", "c", "bt", "up", "p k", "frame variable xs"]
        # after the check has failed, LLDB would wait for more from the keyboard
        (d / "asks").write_text("\n".join([*asks, "quit"]) + "\n")
        out = subprocess.run(["xcrun", "lldb", "-b", "-s", d / "asks", d / "p"], stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=60).stdout
        said = re.findall(r"^\(lldb\) p (.*)\n\(.*\) (.*)$", out, re.M)
        expect(said == [("self.x", "4.5"), ("d", "1.5"), ("x[i]", "2"), ("total", "0"), ("i", "1"), ("part", '"yvwyvewyve"'), ("k", "5")], out)
        # as many elements as there are, a string without what lies behind it, and structs by their names
        for shown in ["(float[]) x = ([0] = 0, [1] = 2, [2] = 0)", "(Ball) b = (x = 4.5, hits = 1)", "(int[]) xs = ([0] = 7)", '(char[]) whole = "wyve"', '(char[]) part = "yv"']:
            expect(shown in out, (shown, out))
        # the check that fails stops on its line, and the way back is known
        expect(re.search(r"frame #1: .*\+\[Work pick:from:\] at debugged.wyv:31\n.*frame #2: .*main at debugged.wyv:52", out), out)

def devices():
    """Registers, and programs without a system: their machine code, and one of them in QEMU where there is one."""
    hello = (EX / "bare/hello.wyv").read_text()
    head, rest = hello[:hello.index("int main")], "UART *uart = [UART at:0x09000000];\n"
    main = lambda body: head + "int main(void)\n{\n" + body + "\nreturn 0;\n}\n"
    with tempfile.TemporaryDirectory() as d:
        d = Path(d)
        def built(text):
            (d / "t.wyv").write_text(text); return run(WYVEC, "build", d / "t.wyv", "--bare", "-o", d / "t.ll")
        for text, words in [
                (main("UART uart = {5};"), "say so with `at:`"), (main("UART uart = [UART new];"), "say so with `at:`"),
                (main(rest + "uart.flags = 1;"), "the device takes no value there"), (hello.replace("self.data = letter", "_flags = letter"), "the device takes no value there"),
                (hello.replace("0x18", "0x19"), "at a multiple"), (hello.replace("0x18", "0x00"), "`flags` is where `data` is"),
                (hello.replace("UInt32 data", "int data"), "other types say nothing of its bits"),
                (head + "@interface P : Struct\n@property UART port;\n@end\n" + "int main(void) { return 0; }", "a device in a struct"),
                (main(rest + 'Log(@"hi");'), "this program prints"), (main(rest + '[uart print:[@"a" stringByAppendingString:@"b"]];'), "memory from a pool")]:
            rc, out = built(text); expect(rc in (REFUSED, UNSUPPORTED) and words in out, (words, out))
        # a type of the program's own goes before the language's
        rc, out = built("@interface Device : Struct\n@property int x;\n@end\nint main(void) { Device d = {3}; return d.x; }"); expect(rc == 0, out)
        rc, out = run(WYVEC, "build", HERE / "tests/devices.wyv", "--bare", "-o", d / "d.ll"); expect(rc == 0, out)
        ir = (d / "d.ll").read_text(); expect(not [l for l in ir.splitlines() if l.startswith("declare") and "@llvm." not in l], ir)
        rc, out = run(os.environ.get("WYVE_CLANG", "clang"), "--target=aarch64-none-elf", "-O2", "-S", "-Wno-override-module", d / "d.ll", "-o", d / "d.s"); expect(rc == 0, out)
        code = (d / "d.s").read_text()
        # the address of the device comes in x0 or is loaded from there, so what is left are the registers' accesses
        for f, reads, writes in [("use_", 2, 0), ("drop_", 1, 0), ("add_", 1, 1), ("small_", 0, 2), ("send_value_", 0, 2)]:
            body = code.split(f"\nWork_{f}:")[1].split(".Lfunc_end")[0]
            got = tuple(len(re.findall(rf"(?m)^\s+{op}b?\s+(?:w|x)\w+, \[", body)) for op in ("ldr", "str"))
            expect(got in ((reads, writes), (reads + 1, writes)), (f, got, body))
        clock = (EX / "bare/clock.wyv").read_text(); up = "ticks.count += 1;"
        for old, new, words in [
                (up, "ticks.count = ticks.count * 2;", "read and then written"), (up, "ticks.count = [ticks count] + 1;", "read and then written"),
                (up, "ticks.count += ticks.count;", "read and then written"), (up, 'Log(@"x");', "this program prints"), ("(atomic)", "(nonatomic)", "`count` is `nonatomic`"),
                ("[clock start];", "[clock start]; [clock clockDidFire];", "is for interrupt 34 to call"), ("[clock start];", "[[Clock at:0x09010000] clockDidFire];", "is for interrupt 34 to call"),
                ("[clock start];", "[Device write32:1 to:5];", "no kernel or function `write32:to:`"), ("[clock start];", "[Shared release:0];", "no kernel or function `release:`"),
                ("Ticks *ticks = [Ticks shared];", "Ticks ticks = {1};", "one `Ticks` for the whole program"), ("clockDidFire", "clockDidFire:(int)x", "without arguments"),
                ("- (void)start;", "@interrupt(34, at: 1)\n- (void)start;", "already calls"), ("@interface UART : Device", "@interface Z\n@interrupt(3, at: 4)\n+ (void)z;\n@end\n@implementation Z\n+ (void)z { }\n@end\n@interface UART : Device", "@interface of a `Device`")]:
            expect(old in clock, old); rc, out = built(clock.replace(old, new)); expect(rc == REFUSED and words in out, (words, out))
        rc, out = run(WYVEC, "exe", EX / "bare/clock.wyv", "-o", d / "x"); expect(rc == REFUSED and "--bare" in out, out)
        rc, out = built(clock); expect(rc == 0, out); ir = (d / "t.ll").read_text()
        expect(re.search(r"i32 34, label %n34\n", ir) and re.search(r"n34:\n.*\n  store i64 151060480", ir) and ir.count("atomicrmw add") == 1, ir)
        bounce = (EX / "bare/bounce.wyv").read_text(); line = "            x = ball.x;\n"
        for old, new, words in [
                ("[uart printDigit:x]", "[uart printDigit:ball.x]", "`x` is `nonatomic`"), ("[uart printDigit:x]", "[uart printDigit:[ball x]]", "`x` is `nonatomic`"), ("    return 0;", "    ball.y = 3;\n    return 0;", "`y` is `nonatomic`"),
                (line, line + "if (x > 9) { return 1; }", "leaving `@synchronized`"), (line, line + "if (x > 9) { break; }", "leaving `@synchronized`"),
                (line, line + "[Processor waitForInterrupt];", "wait for ever"), ("@synchronized (ball)", "@synchronized (uart)", "is no `Shared`")]:
            expect(old in bounce, old); rc, out = built(bounce.replace(old, new)); expect(rc in (REFUSED, UNSUPPORTED) and words in out, (words, out))
        rc, out = built("int main(void) { int x = 1; @synchronized (x) { x = 2; } return x; }"); expect(rc == REFUSED and "there is none" in out, out)
        need = ["qemu-system-aarch64", "ld.lld", "clang"]
        lacks = [t for t in need if not shutil.which(t)]
        expect(not lacks or "boots" not in sys.argv, f"not here: {lacks}")
        if lacks: return
        def boots(ll):
            rc, out = run("clang", "--target=aarch64-none-elf", "-mstrict-align", "-O2", "-ffreestanding", "-nostdlib", "-fuse-ld=lld", "-Wno-override-module", "-T", EX / "bare/virt.ld", EX / "bare/start.S", ll, "-o", d / "t.elf")
            expect(rc == 0, out)
            return run("timeout", "20", "qemu-system-aarch64", "-M", "virt", "-cpu", "cortex-a53", "-nographic", "-nic", "none", "-semihosting", "-kernel", d / "t.elf")
        rc, out = built(hello); expect(rc == 0, out); got = boots(d / "t.ll"); expect(got == (0, "hello from Wyve, and no system below\n"), got)
        rc, out = built(main(rest + "int xs[3] = {1, 2, 3};\nUInteger i = uart.flags + 3;\nreturn xs[i];")); expect(rc == 0, out)
        got = boots(d / "t.ll"); expect(got[0] == 133, got)
        for text, wanted in [(clock, (0, "tick\ntick\ntick\ndone\n")), (clock.replace(up, "ticks.count -= 1;"), (133, "tick\n")), (clock.replace("@interrupt(34", "@interrupt(35"), (133, ""))]:
            rc, out = built(text); expect(rc == 0, out); got = boots(d / "t.ll"); expect(got == wanted, (got, wanted))
        # an interrupt that is made on purpose: under `@synchronized` it has to wait, and without it does not
        force = "    UInteger seen = 0; UInteger a = 0; UInteger b = 0;\n    @synchronized (ball) {\n        a = ball.moves;\n        distributor.pending = 4;\n        for (UInteger i = 0; i < 100000; i++) { b = ball.moves; }\n    }\n    while (ball.moves == 0) { }\n    [uart printDigit:a]; [uart printDigit:b]; [uart printDigit:ball.moves];\n    return 0;\n"
        waits = bounce.replace("@offset(0x822)", "@offset(0x204)\n@property UInt32 pending;\n@offset(0x822)").replace("    [clock start];\n", "").replace("    UInteger seen = 0;\n", force)
        for text, wanted in [(bounce, "1 2\n2 4\n3 6\n"), (waits, "001"), (waits.replace("@synchronized (ball) {", "if (YES) {", 1), "011")]:
            rc, out = built(text); expect(rc == 0, out); got = boots(d / "t.ll"); expect(got == (0, wanted), (got, wanted))
        memory = (EX / "bare/memory.wyv").read_text(); end = "    return 0;\n}\n"; expect(memory.endswith(end), memory[-80:])
        # and one that keeps all it makes stops when there is no more
        for text, wanted in [(memory, (0, "4 words, `be` 2 times\n20700 after 200 turns\n")), (many_kinds(memory), (0, "4 words, `be` 2 times\n20700 after 200 turns\n")), (memory.replace("        @autoreleasepool {", "        {"), (133, "4 words, `be` 2 times\n"))]:
            (d / "t.wyv").write_text(text); rc, out = run(WYVEC, "build", d / "t.wyv", "--bare", "--heap", "-o", d / "t.ll"); expect(rc == 0, out); got = boots(d / "t.ll"); expect(got == wanted, (got, wanted))

def many_kinds(memory):
    """`memory.wyv`, which makes one kind of object, with four more of other sizes, of which one owns two others."""
    kinds = "".join(f"@interface Kind{n} : Object\n" + "".join(f"@property UInt64 p{i};\n" for i in range(n)) + "@end\n@implementation Kind" + f"{n}\n@end\n" for n in (3, 5, 9))
    kinds += "@interface Pair : Object\n@property (strong) Kind3 *a;\n@property (strong) Kind9 *b;\n@end\n@implementation Pair\n@end\n"
    turn = "            all += [Tree sumOf:root] % 10 + xs[turn];\n"; expect(turn in memory, memory)
    more = ("            for (int i = 0; i < 40; i++) {\n                Pair *pair = [[Pair alloc] init]; pair.a = [[Kind3 alloc] init]; pair.b = [[Kind9 alloc] init]; Kind5 *five = [[Kind5 alloc] init];\n"
            "                pair.a.p2 = 1; pair.b.p8 = 2; five.p4 = 3; if (five.p0 != 0 || pair.b.p0 != 0 || pair.a.p0 != 0) { all += 1000; }\n"
            "                all += (int)(pair.a.p2 + pair.b.p8 + five.p4) - 6;\n            }\n")
    return memory.replace("@interface Tree\n", kinds + "@interface Tree\n", 1).replace(turn, turn + more)

def bare_heap():
    """Memory without a system: what hands it out, by itself, and what is refused."""
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); names = {"malloc": "own_malloc", "calloc": "own_calloc", "realloc": "own_realloc", "free_": "own_free", "posix_memalign": "own_posix_memalign"}
        ir = (HERE / "rattle/wyve/src/sources/bare_heap.ll").read_text().replace("define internal", "define").replace("@wyve_bare_free = internal", "@wyve_bare_free =")
        for a, b in names.items(): ir = ir.replace(f"@wyve_bare_{a}(", f"@{b}(")
        (d / "h.ll").write_text(ir + "declare i64 @llvm.umax.i64(i64, i64)\ndeclare {i64, i1} @llvm.umul.with.overflow.i64(i64, i64)\ndeclare void @llvm.memset.p0.i64(ptr, i8, i64, i1)\n"
            "declare void @llvm.memcpy.p0.p0.i64(ptr, ptr, i64, i1)\ndeclare void @llvm.trap()\n")
        rc, out = run(os.environ.get("WYVE_CLANG", "clang"), "-O2", "-Wno-override-module", d / "h.ll", HERE / "tests/bare_heap.c", "-o", d / "h"); expect(rc == 0, out)
        p = subprocess.run([d / "h"], capture_output=True, text=True, timeout=60); expect(p.returncode < 0 and p.stdout == "whole again\n", (p.returncode, p.stdout))
        def built(text, *how): (d / "t.wyv").write_text(text); return run(WYVEC, "build", d / "t.wyv", "--bare", *how, "-o", d / "t.ll")
        memory = (EX / "bare/memory.wyv").read_text(); rc, out = built(memory); expect(rc == REFUSED and "memory from a pool" in out and "makes objects" in out, out)
        rc, out = built(memory, "--heap"); expect(rc == 0, out); ir = (d / "t.ll").read_text()
        left = [w for w in ("thread_local", "threadlocal", "atomicrmw", "align 65536", "i64 65536, i64 1048576", ", -65536", "i64 65472", "chunk = weak global i64 65536", "[256 x", "icmp eq i64 %i, 256", "and i64 %sum, 255") if w in ir]; expect(not left, left)
        expect(not [l for l in ir.splitlines() if l.startswith("declare") and "@llvm." not in l], "C is asked for something")
        expect("[1 x %wyve.kind]" in ir and "strong_(i64 0, i64 32, i64 2)" in ir, "room for more kinds than there are")
        rc, out = built(many_kinds(memory), "--heap"); expect(rc == 0 and "[5 x %wyve.kind]" in (d / "t.ll").read_text(), out)
        rc, out = built(memory.replace("return 0;\n}\n", 'Log(@"x"); return 0;\n}\n'), "--heap"); expect(rc == REFUSED and "this program prints" in out, out)
        clock = (EX / "bare/clock.wyv").read_text(); up = "ticks.count += 1;"; expect(up in clock, clock)
        deep = "@interface Deep\n+ (UInteger)of:(UInteger)n;\n+ (UInteger)below:(UInteger)n;\n@end\n@implementation Deep\n+ (UInteger)of:(UInteger)n { return n > 100 ? n : [Deep below:n] + [Deep below:n + 1]; }\n" \
            '+ (UInteger)below:(UInteger)n { String *s = [String stringWithFormat:@"%zu", n]; return s.length; }\n@end\n'
        rc, out = built(clock, "--heap"); expect(rc == 0, out)
        for text, says in [(clock.replace(up, up + " MutableArray<int> *xs = [MutableArray array]; [xs addObject:3]; ticks.count += xs.count;"), "`clockDidFire` is called by an interrupt and takes memory:"),
                           (deep + clock.replace(up, up + " ticks.count += [Deep of:3];"), "`clockDidFire` is called by an interrupt and takes memory by way of `below:`")]:
            rc, out = built(text, "--heap"); expect(rc == REFUSED and says in out, out)
        # what the program names with `@symbol` is for the linker to find, in assembly or in C that goes with it
        own = '@interface Own : CLibrary\n@symbol("own_stack")\n+ (UInt64)stack;\n@end\nint main(void) { return (int)([Own stack] % 7); }\n'
        rc, out = built(own); expect(rc == 0 and "declare i64 @own_stack()" in (d / "t.ll").read_text(), out)
        # what is `@interruptible` is looked at in the same way, by itself and through others, on a struct, an object and a class
        def stops(how, body, more=""): return more + "@interface T\n@interruptible\n" + how + ";\n@end\n@implementation T\n" + how + " { " + body + " }\n@end\nint main(void) { return 0; }\n"
        makes = '@interface M\n+ (UInteger)of:(UInteger)n;\n@end\n@implementation M\n+ (UInteger)of:(UInteger)n { String *s = [String stringWithFormat:@"%zu", n]; return s.length; }\n@end\n'
        node = "@interface N : Object\n@property int x;\n@interruptible\n- (int)up;\n@end\n@implementation N\n- (int)up { BODY }\n@end\nint main(void) { N *n = [[N alloc] init]; return [n up]; }\n"
        for text, says in [(stops("+ (UInteger)of:(UInteger)n", "return n * 2;"), ""), (stops("+ (UInteger)of:(UInteger)n", "return [M of:n];", makes), "`of:` is `@interruptible` and takes memory"),
                           (stops("+ (UInteger)go:(UInteger)n", "return [M of:n];", makes), "`go:` is `@interruptible` and takes memory by way of `of:`"), (stops("- (UInteger)go:(UInteger)n", "return [M of:n + self.x];", makes).replace("@interface T\n", "@interface T : Struct\n@property UInteger x;\n"), "by way of `of:`"),
                           (node.replace("BODY", "return self.x + 1;"), ""), (node.replace("BODY", "N *m = [[N alloc] init]; return m.x;"), "`up` is `@interruptible` and takes memory"),
                           ("@protocol P\n- (int)v;\n@end\n" + stops("+ (int)of:(id<P>)p", "return [p v];"), "is not one function that can be looked at")]:
            rc, out = built(text, "--heap"); expect((rc == 0) if not says else (rc == REFUSED and says in out), (text, out))
        (d / "t.wyv").write_text(stops("+ (UInteger)of:(UInteger)n", "return n * 2;"))
        for how, wanted in [(["check", d / "t.wyv"], OK), (["build", d / "t.wyv", "-o", d / "t.ll"], 1), (["exe", d / "t.wyv", "-o", d / "t"], 1), (["build", d / "t.wyv", "--target", "wasm32-wasip1", "-o", d / "t.ll"], 1)]:
            rc, out = run(WYVEC, *how); expect(rc == wanted and (rc == OK or "`@interruptible` is for programs without a system" in out), (how, rc, out))
def cortex_m():
    """A Cortex-M0, M3 and M4: interrupts, and memory to take. In QEMU where there is one."""
    at, thumb = EX / "cortex-m", "thumbv7em-none-eabihf"
    # one file, so that what a board has can be changed, too
    def on(name, board): text = (at / f"{name}.wyv").read_text(); line = '#import "mps2.wyv"\n'; expect(line in text, text); return text.replace(line, (at / f"{board}.wyv").read_text())
    clock = on("clock", "mps2"); up = "    ticks.count += 1;\n"; expect(up in clock, clock)
    head = (at / "mps2.wyv").read_text() + "\n"; memory = (EX / "bare/memory.wyv").read_text(); rest = memory[memory.index("@interface Node"):]
    port = "    UART *uart = [UART at:0x09000000];\n"; expect(port in rest, rest); memory = head + rest.replace(port, "    [Port open];\n").replace("[uart print:", "[Port print:")
    # the other types of what is shared, and what waits
    def with_steps(clock): return clock.replace(up, up + "    ticks.few += 2; ticks.few -= 1; ticks.count += 5; ticks.count -= 5; ticks.wide += 4294967296; ticks.wide -= 1;\n    @synchronized (ticks) { ticks.both += 1; }\n").replace(
        "@property (atomic) UInteger count;\n", "@property (atomic) UInteger count;\n@property (atomic) UInt32 few;\n@property (atomic) UInt64 wide;\n@property (nonatomic) UInt32 both;\n").replace(
        '    [Port print:@"done\\n"];\n', '    UInteger both = 0;\n    @synchronized (ticks) { both = ticks.both; }\n    if (ticks.few == 3 && ticks.wide == 12884901885 && both == 3) { [Port print:@"done\\n"]; }\n')
    steps = with_steps(clock); expect(steps.count("both") > 4, steps)
    with tempfile.TemporaryDirectory() as d:
        d = Path(d)
        def built(text, *how): (d / "t.wyv").write_text(text); return run(WYVEC, "build", d / "t.wyv", "--bare", *how, "--target", thumb, "-o", d / "t.ll")
        for text, how in [(clock, []), (steps, []), (memory, ["--heap"])]:
            rc, out = built(text, *how); expect(rc == 0, out); ir = (d / "t.ll").read_text()
            expect(ir.startswith(f'target triple = "{thumb}"\n') and "aarch64" not in ir and "daif" not in ir and "atomic i64" not in ir and not re.search(r"atomicrmw \w+ ptr \S+ i64", ir), "not for this processor")
        # what is shared has room for all of it, and for each `Shared`: what comes after it in memory belongs to somebody else
        room = lambda text: (built(text), int(re.search(r"@wyve_shared = internal global \[(\d+) x i8\]", (d / "t.ll").read_text())[1]))[1]
        two = steps.replace("int main(void)", "@interface More : Shared\n@property (atomic) UInt64 a;\n@property (atomic) UInt64 b;\n@end\nint main(void)", 1).replace("return 0;\n}\n", "More *more = [More shared]; more.b += 1; return 0;\n}\n")
        expect(room(clock) == 8 and room(steps) >= 20 and room(two) == room(steps) + 16, (room(clock), room(steps), room(two)))
        # a Cortex-M3 has the same steps, and a Cortex-M0 none that both reads and writes: LLVM would call a library for what is atomic
        for other in ("thumbv7m-none-eabi", "thumbv6m-none-eabi"):
            for text, how in [(clock, []), (steps, []), (memory, ["--heap"])]:
                rc, out = built(text, *how); expect(rc == 0, out); same = (d / "t.ll").read_text().split("\n", 1)[1]
                rc, out = run(WYVEC, "build", d / "t.wyv", "--bare", *how, "--target", other, "-o", d / "o.ll"); expect(rc == 0, out); first, ir = (d / "o.ll").read_text().split("\n", 1)
                expect(first == f'target triple = "{other}"' and (ir == same) == (other == "thumbv7m-none-eabi" or "atomic" not in same) and (other != "thumbv6m-none-eabi" or "atomic" not in ir), (other, first))
        rc, out = run(WYVEC, "build", d / "t.wyv", "--bare", "--target", "thumbv5-none-eabi", "-o", d / "o.ll"); expect(rc == 2, out)
        rc, out = built(memory); expect(rc == REFUSED and "memory from a pool" in out, out)
        rc, out = built(clock.replace(up, up + "        MutableArray<int> *xs = [MutableArray array]; [xs addObject:3]; ticks.count += xs.count;\n"), "--heap"); expect(rc == REFUSED and "takes memory" in out, out)
        wide = clock.replace("UInteger seen = 0;", "UInteger seen = 0; UInt64 w = 5; seen = w;")
        for how, wanted in [(["--target", thumb], REFUSED), ([], OK)]:
            (d / "t.wyv").write_text(wide); rc, out = run(WYVEC, "check", d / "t.wyv", *how); expect(rc == wanted and (rc == OK or "UInteger is needed here" in out), out)
        lacks = [t for t in ("qemu-system-arm", "llvm-irlink", "clang") if not shutil.which(t)]
        expect(not lacks or "boots" not in sys.argv, f"not here: {lacks}")
        if lacks: return
        def boots(text, how, board, target, cpu, ram=None, machine=None, stack=None):
            """`text` on such a board, with as much memory as the linker script says, or `ram`: what it says, and what QEMU ends with."""
            (d / "t.wyv").write_text(text); rc, out = run(WYVEC, "build", d / "t.wyv", "--bare", *how, "--target", target, "-o", d / "t.ll"); expect(rc == 0, out)
            script = (at / f"{board}.ld").read_text(); line = next(l for l in script.splitlines() if "ram :" in l); (d / "b.ld").write_text(script.replace(line, line[:line.index("LENGTH")] + f"LENGTH = {ram}") if ram else script)
            rc, out = run("clang", f"--target={target}", f"-mcpu={cpu}", "-c", at / "start.S", "-o", d / "start.o"); expect(rc == 0, out)
            rc, out = run("llvm-irlink", d / "t.ll", d / "start.o", "--target", target, "--cpu", cpu, "--link-arg", f"-T{d / 'b.ld'}", "--link-arg", f"-T{at / 'sections.ld'}", *(["--link-arg", f"--defsym=stack_size={stack}"] if stack else []), "-o", d / "t.elf"); expect(rc == 0, out)
            return run("timeout", "20", "qemu-system-arm", "-M", machine, "-nographic", "-semihosting", "-kernel", d / "t.elf")
        ticks = "tick\ntick\ntick\ndone\n"; heap = ["--heap"]
        # 20 KB of memory for the variables, the stack and what `--heap` takes, and 16 KB on the Cortex-M0
        for board, *cpu, machine in [("mps2", "thumbv7m-none-eabi", "cortex-m3", "mps2-an385"), ("microbit", "thumbv6m-none-eabi", "cortex-m0", "microbit"), ("mps2", thumb, "cortex-m4", "mps2-an386")]:
            clock, words, full = (on(n, board) for n in ("clock", "words", "full")); expect("i < 1000000" in full and "@interrupt(8" in clock, board)
            for text, how, wanted in [(clock, [], (0, ticks)), (with_steps(clock), [], (0, ticks)), (clock.replace("@interrupt(8", "@interrupt(9"), [], (133, "")),
                                      (words, heap, (0, "4 words, `be` 2 times\n1225000 after 1000 turns\n")), (full, heap, (133, "filling\n")), (full.replace("i < 1000000", "i < 500"), heap, (0, "filling\nnever here\n"))]:
                got = boots(text, how, board, *cpu, machine=machine); expect(got == wanted, (cpu, got, wanted))
            # the stack is as long as it is asked to be, and what needs more stops, but on a board that takes what is written before its memory
            for stack, wanted in [(2048, (0, ticks))] + [(32, (133, ""))] * (board == "microbit"): got = boots(clock, [], board, *cpu, machine=machine, stack=stack); expect(got == wanted, (cpu, stack, got))
        # QEMU has no STM32F103. Its STM32F205 has the same timer at the same place, and the same serial port at another; and its STM32F100 has
        # the port where it is, but no timers, and 8 KB
        m3 = ("thumbv7m-none-eabi", "cortex-m3"); port = "0x40013800"
        for name, how, wanted in [("clock", [], (0, ticks)), ("words", heap, (0, "4 words, `be` 2 times\n1225000 after 1000 turns\n")), ("full", heap, (133, "filling\n"))]:
            text = on(name, "stm32f103"); expect(text.count(port) == 2, text)
            got = boots(text.replace(port, "0x40011000"), how, "stm32f103", *m3, machine="netduino2"); expect(got == wanted, (name, got, wanted))
        got = boots(on("full", "stm32f103"), heap, "stm32f103", *m3, ram="8K", machine="stm32vldiscovery"); expect(got == (133, "filling\n"), got)
        # memory for objects is taken in pieces that go by the largest one: 512 bytes where all are small, and 4 KB for one of 4,000
        large = words.replace("@interface Node", "@interface Large : Object\n" + "".join(f"@property UInt64 p{i};\n" for i in range(500)) + "@end\n@implementation Large\n@end\n@interface Node", 1).replace(
            "    int all = 0;\n", "    int all = 0;\n    Large *one = [[Large alloc] init]; Large *two = [[Large alloc] init]; one.p499 = 5; two.p0 = 6; all = (int)(one.p499 + two.p0 + one.p0 + two.p499) - 11;\n", 1)
        for text, size in [(words, 512), (large, 4096)]:
            got = boots(text, heap, "mps2", thumb, "cortex-m4", ram="40K", machine="mps2-an386"); expect(got == (0, "4 words, `be` 2 times\n1225000 after 1000 turns\n") and f"i64 {size}, i64 {size - 16})" in (d / "t.ll").read_text(), (size, got))
        kept = memory.replace("        @autoreleasepool {", "        {"); all_of_it = "4 words, `be` 2 times\n20700 after 200 turns\n"
        for text, wanted in [(memory, (0, all_of_it)), (many_kinds(memory), (0, all_of_it)), (kept, (133, "4 words, `be` 2 times\n"))]:
            got = boots(text, heap, "mps2", thumb, "cortex-m4", ram="300K", machine="mps2-an386"); expect(got == wanted, (got, wanted))

def risc_v():
    """A RISC-V: how numbers go to C and back, what is shared, and memory to take. In QEMU where there is one."""
    at, target = EX / "riscv", "riscv64gc-unknown-none-elf"
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); memory = (at / "memory.wyv").read_text(); own = (HERE / "tests/riscv/signs.wyv").read_text()
        def built(text, *how): (d / "t.wyv").write_text(text); rc, out = run(WYVEC, "build", d / "t.wyv", "--bare", *how, "--target", target, "-o", d / "t.ll"); expect(rc == 0, out); return (d / "t.ll").read_text()
        for text, how in [(own, []), (memory, ["--heap"])]:
            ir = built(text, *how); expect(ir.startswith(f'target triple = "{target}"\n') and not [w for w in ("aarch64", "daif", "primask") if w in ir], "not for this target")
            # 32 bits are passed and returned with their sign in the upper half: each head and each call says so
            for l in ir.splitlines():
                if (l.startswith(("define ", "declare ")) or " call " in l) and "@llvm." not in l and " asm " not in l: expect(not re.search(r"\bi32\b", l.replace("signext i32 @", "@").replace("i32 signext", "")), l)
        lacks = [t for t in ("qemu-system-riscv64", "ld.lld", "clang") if not shutil.which(t)]
        expect(not lacks or "boots" not in sys.argv, f"not here: {lacks}")
        if lacks: return
        kept = memory.replace("        @autoreleasepool {", "        {"); expect(kept != memory, memory)
        for text, how, more, wanted in [(own, [], [HERE / "tests/riscv/signs.c"], (0, "yyy\n")), (memory, ["--heap"], [], (0, "4 words, `be` 2 times\n20700 after 200 turns\n")), (kept, ["--heap"], [], (133, "4 words, `be` 2 times\n"))]:
            built(text, *how)
            rc, out = run("clang", "--target=riscv64-unknown-elf", "-march=rv64gc", "-mabi=lp64d", "-mcmodel=medany", "-O2", "-ffreestanding", "-nostdlib", "-fuse-ld=lld", "-Wno-override-module", "-T", at / "virt.ld", at / "start.S", d / "t.ll", *more, "-o", d / "t.elf"); expect(rc == 0, out)
            got = run("timeout", "20", "qemu-system-riscv64", "-M", "virt", "-bios", "none", "-m", "128M", "-nographic", "-kernel", d / "t.elf"); expect(got == wanted, (got, wanted))

def small_os():
    """`examples/os`, on a Cortex-M3 and a Cortex-M0: somebody types into its shell, in QEMU where there is one."""
    at, cortex = EX / "os", EX / "cortex-m"
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); lacks = [t for t in ("qemu-system-arm", "llvm-irlink", "clang") if not shutil.which(t)]
        for board, target, cpu, script, machine in [("board", "thumbv7m-none-eabi", "cortex-m3", "mps2.ld", "mps2-an385"), ("microbit", "thumbv6m-none-eabi", "cortex-m0", "microbit.ld", "microbit")]:
            shutil.copytree(at, d / board); shutil.copy(at / f"{board}.wyv", d / board / "board.wyv")
            if board == "microbit":
                # here the worker fails where interrupts wait, and they must not go on waiting after that
                work = (d / board / "workers.wyv").read_text(); line = "    return few[index];\n"; expect(work.count(line) == 1, work)
                (d / board / "workers.wyv").write_text(work.replace(line, "    UInt32 x = 0;\n    Work *work = [Work shared];\n    @synchronized (work) { x = few[index]; }\n    return x;\n"))
            ll, elf = d / f"{board}.ll", d / f"{board}.elf"
            rc, out = run(WYVEC, "build", d / board / "os.wyv", "--bare", "--heap", "--target", target, "-o", ll); expect(rc == 0, out)
            # a worker can be stopped anywhere, so it may not take memory, by whatever way
            work = (d / board / "workers.wyv").read_text(); line = "    UInt32 found = 0;\n"; expect(work.count(line) == 1 and work.count("@interruptible\n") == 1, work)
            (d / board / "workers.wyv").write_text(work.replace(line, line + '    String *t = [String stringWithFormat:@"%u", end];\n    if (t.length > 90) { found += 1; }\n'))
            rc, out = run(WYVEC, "build", d / board / "os.wyv", "--bare", "--heap", "--target", target, "-o", d / "no.ll"); expect(rc == REFUSED and "`run:` is `@interruptible` and takes memory by way of `primesUpTo:`" in out, out)
            expect(not lacks or "boots" not in sys.argv, f"not here: {lacks}")
            if lacks: continue
            rc, out = run("clang", f"--target={target}", f"-mcpu={cpu}", "-c", cortex / "start.S", "-o", d / "start.o"); expect(rc == 0, out)
            rc, out = run("clang", f"--target={target}", f"-mcpu={cpu}", "-c", at / "switch.S", "-o", d / "switch.o"); expect(rc == 0, out)
            rc, out = run("llvm-irlink", ll, d / "start.o", d / "switch.o", "--target", target, "--cpu", cpu, "--link-arg", f"-T{cortex / script}", "--link-arg", f"-T{cortex / 'sections.ld'}", "-o", elf); expect(rc == 0, out)
            p = subprocess.Popen(["qemu-system-arm", "-M", machine, "-nographic", "-semihosting", "-kernel", str(elf)], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
            stops = threading.Timer(60, p.kill); stops.start(); seen = b""
            def until(words):
                nonlocal seen
                while words not in seen:
                    more = os.read(p.stdout.fileno(), 4096); expect(more, (board, words, seen[-600:])); seen += more
                seen = seen[seen.index(words) + len(words):]
            try:
                until(b"Wyve OS\n> ")
                # what is typed, and what has to come, in this order. `beat` goes on while the others work
                for line, *answers in [("ps", "1 shell "), ("write hello Wyve writes this", "> "), ("ls", "hello 16\n"), ("cat hello", "Wyve writes this\n"), ("write hello again", "> "), ("cat hello", "again\n"),
                                       ("beat", "task 2\n", "beat 5\n", "beat 4\n"), ("ps", "1 shell ", "2 beat "), ("stop 2", "stopped\n"), ("stop 2", "no such task\n"), ("primes 3000", "task 3\n", "430 primes up to 3000\n"),
                                       # a loop without an end, and all the others go on
                                       ("spin", "task 4\n"), ("cat hello", "again\n"), ("primes 20000", "task 5\n", "2262 primes up to 20000\n"), ("spin", "task 6\n"), ("primes 5", "all workers are busy\n"),
                                       ("ps", "1 shell ", "4 spin ", "6 spin "), ("beat", "task 7\n", "beat 5\n", "beat 4\n"), ("stop 4", "stopped\n"), ("primes 3000", "task 8\n", "430 primes up to 3000\n"),
                                       # one that fails ends alone, and its worker is there for the next
                                       ("crash", "task 9\n", "task 9 (crash) has failed at 0x"), ("ps", "1 shell ", "6 spin "), ("beat", "task 10\n", "beat 5\n", "beat 4\n"),
                                       ("dive", "task 11\n", "task 11 (dive) has used up its stack\n"), ("ps", "6 spin "), ("primes 3000", "task 12\n", "430 primes up to 3000\n"),
                                       # the stack of the other worker is next to this one: only a Cortex-M3 can close what is between them
                                       ("stop 6", "stopped\n"), ("spin", "task 13\n"), ("dive", "task 14\n", "task 14 (dive) has used up its stack\n"), *([("ps", "13 spin ")] if board == "board" else []),
                                       ("rm hello", "> "), ("cat hello", "no such file\n"), ("nox\x7f\x7f\x7fuptime", " ms\n"), ("fly", "fly: what is that?"), ("off", "bye\n")]:
                    # no faster than a person who types well: the board keeps eight keys
                    for c in line + "\r": p.stdin.write(c.encode()); p.stdin.flush(); time.sleep(0.01)
                    for a in answers: until(a.encode())
                expect(p.wait(20) == 0, (board, p.returncode))
            finally: stops.cancel(); p.kill(); p.wait(); p.stdin.close(); p.stdout.close()

def clangd_reads():
    """The files that `wyvec clangd` makes; read by clangd where there is one."""
    with tempfile.TemporaryDirectory() as d:
        d = Path(d).resolve() / "a b"; shutil.copytree(HERE / "tests/import", d / "in")
        rc, out = run(WYVEC, "clangd", d); expect(rc == 0, out)
        made = [d / ".clangd", d / ".wyve/compile_flags.txt", d / ".wyve/WyveLanguage.h"]
        expect(all(f.exists() for f in made) and not any(str(d) in f.read_text() for f in made), made)
        made[2].write_text("old"); rc, out = run(WYVEC, "clangd", d); expect(rc == 0 and made[2].read_text() != "old", out)
        tool = shutil.which("clangd")
        if tool:
            words = [tool] + (["--enable-config"] if "Apple" in run(tool, "--version")[1] else [])
            rc, out = run(sys.executable, HERE / "tests/clangd.py", d / "in/game.wyv", "Ball>", *words); expect(rc == 0 and out.split() == ["Ball.wyv", "mistakes:", "0"], out)
        made[0].write_text("Index:\n"); rc, out = run(WYVEC, "clangd", d); expect(rc == 1 and "there already" in out and made[0].read_text() == "Index:\n", out)

def xcode_project():
    """Made anywhere; built and run where there is an Xcode."""
    with tempfile.TemporaryDirectory() as d:
        d = Path(d).resolve() / "a b"; d.mkdir()
        shutil.copy(EX / "saxpy.wyv", d); shutil.copytree(HERE / "tests/import", d / "import")
        def make(name, source): return run(WYVEC, "xcode", d / source, "-o", d / f"{name}.xcodeproj")
        rc, out = make("Sax", "saxpy.wyv"); expect(rc == 0, out)
        rc, out = make("Game", "import/game.wyv"); expect(rc == 0 and not (d / "Game").exists(), out)
        rc, out = make("Sax", "saxpy.wyv"); expect(rc == 1 and "there already" in out, out)
        rc, out = make("Sax.txt/../x", "none.wyv"); expect(rc == 1, out)
        text = (d / "Game.xcodeproj/project.pbxproj").read_text()
        # with `lastKnownFileType`, Xcode's editor shows plain text and finds no definitions
        expect(text.count("explicitFileType = sourcecode.c.objc") == 3, text)
        expect("$(SRCROOT)/import/parts/Table.wyv" in text and "SWIFT_OBJC_BRIDGING_HEADER" not in text, text)
        # what the editor reads: definitions are found, and no error is shown in a .wyv file
        # only the editor's target has them: it would ask another how to read them, and get no answer
        expect("isa = PBXBuildRule" not in text and "isa = PBXShellScriptBuildPhase" in text, text)
        lib = Path("/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/lib/libclang.dylib")
        for name, wanted in [("Game", ["Ball.wyv", "Table.wyv", "game.wyv"]), ("Sax", ["saxpy.wyv"])] if sys.platform == "darwin" else []:
            project = d / f"{name}.xcodeproj"
            args = ["-x", "objective-c", "-w", "-fobjc-runtime=macosx-10.15", "-ferror-limit=1", "-Xclang", "-relocatable-pch", "-isysroot", "", "-include", str(project / "WyveLanguage.h")]
            expect("-ferror-limit=1 -Xclang -relocatable-pch -isysroot" in (project / "project.pbxproj").read_text(), "flags")
            run("xcrun", "clang", *args, "-fsyntax-only", "-index-store-path", d / name / "index", project / "WyveEditor.m")
            records = {f.name.rsplit("-", 1)[0] for f in (d / name / "index").rglob("*.wyv-*")}
            expect(records == set(wanted), records)
            if not lib.exists(): continue
            for f in [d / "saxpy.wyv"] if name == "Sax" else [d / "import/game.wyv", d / "import/Ball.wyv", d / "import/parts/Table.wyv"]:
                rc, out = run(sys.executable, HERE / "tests/editor.py", lib, f, *args); expect(rc == 0 and ".wyv:" not in out, out)
            if name == "Game":
                rc, out = run(sys.executable, HERE / "tests/editor.py", lib, f"{d}/import/game.wyv@Ball>", *args); expect(rc == 0 and "Ball.wyv" in out, out)
            if name == "Game":
                # a loop over numbers or structs is read, with what it goes through and what is in it
                f = d / "loop.wyv"
                f.write_text("typedef struct { int k; } B;\n@interface P : Struct\n@property MutableArray<int> *xs;\n@property MutableArray<B> *bs;\n@end\n@implementation P\n"
                             "- (int)one { return 1; }\n- (int)find:(int)x in:(int)y { return x; }\n- (int)go {\n    int a = 0;\n    for (int q in self.xs) { a += q + [self one]; }\n    for (B b in self.bs) { a += b.k; }\n    return [self find:a in:2];\n}\n@end\n")
                for at, line in [("xs) {", 3), ("q + ", 11), ("one]; }", 7), ("bs) {", 4), ("b.k", 12), ("k; }\n    r", 1), ("find:a", 8)]:
                    rc, out = run(sys.executable, HERE / "tests/editor.py", lib, f"{f}@{at}", *args); expect(rc == 0 and out.strip().endswith(f"loop.wyv {line}"), (at, out))
                # an element is known by what the array holds, and a property by its `_name` too
                f = d / "element.wyv"
                f.write_text("@interface Ball : Struct\n@property double x;\n@property int hits;\n- (void)moveBy:(double)d;\n@end\n@implementation Ball\n- (void)moveBy:(double)d { self.x += d; _hits += 1; }\n@end\n"
                             "@interface Team : Struct\n@property MutableArray<Ball> *balls;\n@end\n@implementation Team\n- (double)first { return self.balls[0].x; }\n- (void)go { [self.balls[0] moveBy:1]; }\n@end\n"
                             "int main(void) {\n    MutableArray<Ball> *some = [MutableArray array];\n    some[0].hits = 2;\n    MutableArray<int> *xs = [MutableArray array];\n    int y = xs[0] + 1;\n    [xs sort];\n    return y;\n}\n")
                for at, line in [("_hits", 3), ("x; }", 2), ("moveBy:1", 4), ("hits = 2", 3), ("some[0]", 17), ("xs[0]", 19), ("y;\n}", 20)]:
                    rc, out = run(sys.executable, HERE / "tests/editor.py", lib, f"{f}@{at}", *args); expect(rc == 0 and out.strip().endswith(f"element.wyv {line}"), (at, out))
                rc, out = run(sys.executable, HERE / "tests/editor.py", lib, f"{f}@sort]", *args); expect(rc == 0 and "WyveLanguage.h" in out, out)
        if not shutil.which("xcodebuild") or run("xcodebuild", "-version")[0] != 0: return
        for name, wanted in [("Sax", "y = [0.0, 3.0, 6.0"), ("Game", "3 below 100")]:
            rc, out = run("xcodebuild", "-project", d / f"{name}.xcodeproj", "-target", name, "-configuration", "Release", f"SYMROOT={d}/b", f"OBJROOT={d}/o", "build")
            expect(rc == 0, out[-3000:])
            rc, out = run(d / f"b/Release/{name}"); expect(wanted in out, out)

def program_in_pieces():
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); got = []
        for env in ({}, PIECES):
            rc, out = run(WYVEC, "exe", HERE / "tests/output.wyv", "-o", d / "p", env=env); expect(rc == 0, out)
            p = subprocess.run([str(d / "p")], capture_output=True, timeout=60); got.append((p.returncode, p.stdout))
        expect(got[0] == got[1] and got[0][0] == 7, got)
        # stopped in one piece, printed in another
        f = d / "t.wyv"
        f.write_text("@interface T\n+ (UInteger)over:(UInteger)n;\n@end\n@implementation T\n+ (UInteger)over:(UInteger)n { UInteger k = n; while (k > 1) { k = k / 2; } return 1 / k; }\n@end\n"
                     'int main(void) { Log(@"before"); UInteger x = [T over:0]; Log(@"%zu", x); return 0; }')
        rc, out = run(WYVEC, "exe", f, "-o", d / "q", env=PIECES); expect(rc == 0, out)
        p = subprocess.run([str(d / "q")], capture_output=True, text=True, timeout=60)
        expect(p.returncode < 0 and p.stdout == "before\n", (p.returncode, p.stdout))
def kept_pieces():
    """Pieces are used again only for the same text, whatever is in the cache."""
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); f = d / "t.wyv"; cache = d / "cache"; env = {"WYVE_PIECE": "1", "WYVE_CACHE": str(cache)}
        names = [chr(97 + i) for i in range(6)]
        def result(last):
            f.write_text("@interface T\n" + "".join(f"+ (int){n}:(int)x;\n" for n in names) + "@end\n@implementation T\n" +
                         "".join(f"+ (int){n}:(int)x {{ return x * 2 + {last if n == 'f' else i}; }}\n" for i, n in enumerate(names)) + "@end\n"
                         "int main(void) { return " + " + ".join(f"[T {n}:1]" for n in names) + "; }")
            rc, out = run(WYVEC, "exe", f, "-o", d / "p", env=env); expect(rc == 0, out)
            return subprocess.run([str(d / "p")]).returncode
        def kept(): return {p: p.stat().st_mtime_ns for p in cache.glob("*.o")}
        expect(result(5) == 27); first = kept(); expect(len(first) > 5, first)
        expect(result(5) == 27 and kept() == first, "compiled again")
        expect(result(9) == 31, "an old piece used"); second = kept()
        expect(0 < len(set(second) - set(first)) < len(first), "all or none compiled again")
        # another text under the name, as if two had the same hash, and an object that is gone
        for p in cache.glob("*.ll"): p.write_text("something else")
        for p in list(cache.glob("*.o"))[:3]: p.unlink()
        expect(result(9) == 31, "took what was not its own")
        for p in cache.glob("*.o"): p.unlink()
        expect(result(9) == 31, "objects gone")
        expect(not list(cache.glob("*.tmp")), "left something behind")
        # more than 2 GB of them, though they take no room on the disk: the oldest go until 1.5 GB are left, and nothing else does
        now = time.time(); own = set(cache.iterdir()); (cache / "packages").mkdir(); (cache / "packages" / "P").write_text("x")
        for i in range(600):
            p = cache / f"old{i:03}.o"
            with open(p, "wb") as o: o.truncate(4 << 20)
            os.utime(p, (now - 100 - i, now - 100 - i))
        expect(result(7) == 29); left = sorted(cache.glob("old*.o"))
        expect(370 < len(left) <= 384 and left[-1].name == f"old{len(left) - 1:03}.o", f"{len(left)} {left[-1:]}")
        expect(all(p.exists() for p in own) and (cache / "packages" / "P").exists(), "took too much")
def optimized():
    """The optimizer finds what it is there for, and nothing where there is nothing."""
    rc, ir = run(WYVEC, "build", HERE / "tests/fast.wyv"); expect(rc == 0, ir)
    def body(name): return re.search(rf"^define [^\n]*@Fast_{name}_\w*\(.*?^}}", ir, re.M | re.S)[0]
    # `i++` is an unsigned addition; the signed one left is that of the checked loop
    for f in ["sum", "sumBytes", "sumScaled"]: expect(" = add i64 " in body(f), f)
    for f in ["partition", "squeeze", "quick"]: expect("@llvm.assume" in body(f), f)
    expect("@llvm.assume" not in body("drift"), "drift")
    # a body without the inner loop, for when that would not run
    for f in ["primesBelow", "sieve"]: expect(", 4294967295" in body(f) and "icmp ult i64 0, 0" in body(f), f)
    # said in the branch that needs it, and not ahead of the test that leads there
    before = body("squeeze").partition("call void @llvm.assume")[0]
    expect(re.search(r" = icmp \w+ i32 ", before), "squeeze: told before it is needed")
def from_the_end():
    """`n - 1 - i` is one question to the machine, whether `i` is below `n`, and stops where one of the two is below 0, also with more in a row."""
    ways = {"n - 1 - i": lambda n, i: [n - 1, n - 1 - i], "n - 1 - 1 - i": lambda n, i: [n - 1, n - 2, n - 2 - i], "n - 1 - 1 - 1 - i": lambda n, i: [n - 1, n - 2, n - 3, n - 3 - i],
            "n - 1 - (i - 1)": lambda n, i: [n - 1, i - 1, n - i], "n - 1 - (n - 1 - i)": lambda n, i: [n - 1, n - 1 - i, i], "n - i - 1 - i": lambda n, i: [n - i, n - i - 1, n - i - 1 - i]}
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); f = d / "t.wyv"; cases = "".join(f"case {k}: r = {e}; break; " for k, e in enumerate(ways))
        f.write_text("int main(int argc, const char *argv[]) { UInteger k = argv[1].length, n = argv[2].length, i = argv[3].length, r = 0; switch ((int)k) { %s default: break; } Log(@\"%%zu\", r); return 0; }" % cases)
        rc, out = run(WYVEC, "exe", f, "-o", d / "p"); expect(rc == 0, out)
        for k, (e, of) in enumerate(ways.items()):
            for n in range(5):
                for i in range(4):
                    steps = of(n, i); rc, out = run(d / "p", "x" * k, "x" * n, "x" * i)
                    expect((rc == 0 and out == f"{steps[-1]}\n") if min(steps) >= 0 else rc not in (0, 1), f"{e} with n = {n} and i = {i}: {rc} {out}")

def program():
    """A whole program: its output, its exit code, and what it says when a check stops it."""
    with tempfile.TemporaryDirectory() as d:
        d = Path(d)
        rc, out = run(WYVEC, "exe", HERE / "tests/output.wyv", "-o", d / "p"); expect(rc == 0, out)
        want = ("-5 -9223372036854775807 18446744073709551615 -1 %\n-0.125000|-0|-0.1|-0.125|-0.12500000000000000|0.100000\n"
                "[x]10\nこんにちは (15) starts with ").encode() + "こんにちは".encode()[:7] + b"\n<1><3><6>a 2 b 12\n\n*\n**\n0.12 0.38 inf done\n"
        for cmd in ([d / "p"], [WYVEC, "run", HERE / "tests/output.wyv"]):
            p = subprocess.run([str(c) for c in cmd], capture_output=True, timeout=100)
            expect(p.returncode == 7 and p.stdout == want, f"exit {p.returncode}\n{p.stdout}\n{p.stderr}")
        f = d / "t.wyv"
        f.write_text('int main(void) { Log(@"before"); UInteger n = 0; Log(@"%zu", 1 / n); }')
        p = subprocess.run([str(WYVEC), "run", str(f)], capture_output=True, text=True, timeout=100)
        expect(p.returncode not in (0, 1) and p.stdout == "before\n" and "run-time checks" in p.stderr, f"exit {p.returncode}\n{p.stdout}{p.stderr}")
        f.write_text(text("return;"))
        rc, out = run(WYVEC, "exe", f, "-o", d / "q"); expect(rc == 1 and "int main(void)" in out, out)
LONG = """
int main(void)
{
    Byte big[200000];
    for (UInteger i = 0; i < 30000; i++) { Log(@"%zu", i); }
    for (UInteger i = 0; i < 200000; i++) { big[i] = 'x'; }
    String all = [String stringWithBytes:big length:200000];
    Log(@"%@", all);
    String exact = [all substringFrom:0 length:65536];
    Print(@"%@", exact);
    Print(@"%@", exact);
    Print(@"end");
    LAST
}
"""
def collected():
    """Output that is collected comes out whole and in order, also before a trap."""
    want = "".join(f"{i}\n" for i in range(30000)) + "x" * 200000 + "\n" + "x" * 131072 + "end"
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); f = d / "t.wyv"
        for last, trap in [("return 3;", False), ("UInteger n = 0; return (int)(1 / n);", True)]:
            f.write_text(LONG.replace("LAST", last))
            rc, out = run(WYVEC, "exe", f, "-o", d / "p"); expect(rc == 0, out)
            p = subprocess.run([str(d / "p")], capture_output=True, text=True, timeout=60)
            expect(p.stdout == want, f"{len(p.stdout)} bytes, not {len(want)}, trap: {trap}")
            expect(p.returncode < 0 if trap else p.returncode == 3, p.returncode)
def on_a_terminal():
    """There nothing waits: what was printed shows while the program still runs."""
    import pty, select
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); f = d / "t.wyv"
        f.write_text('int main(void) { Print(@"now"); UInteger i = 1; while (i != 0) { i = (i * 7 + 1) & 0xffff | 1; } return 0; }')
        rc, out = run(WYVEC, "exe", f, "-o", d / "p"); expect(rc == 0, out)
        ours, theirs = pty.openpty()
        p = subprocess.Popen([str(d / "p")], stdout=theirs)
        try:
            ready, _, _ = select.select([ours], [], [], 30)
            expect(ready and os.read(ours, 10) == b"now", "nothing shown")
            expect(p.poll() is None, "it ended")
        finally:
            p.kill(); p.wait(); os.close(ours); os.close(theirs)
def among_others():
    """Called from C, it prints at once, in turn with C."""
    with tempfile.TemporaryDirectory() as d:
        d = Path(d)
        (d / "m.c").write_text('#include <stdio.h>\nint Say_twice_(int);\nint main(void) { for (int i = 0; i < 3; i++) { printf("c%d", i); fflush(stdout); Say_twice_(i); } }')
        text = (HERE / "tests/output.wyv").read_text()
        (d / "s.wyv").write_text(text[:text.index("int main(void)")])
        rc, out = run(WYVEC, "build", d / "s.wyv", "-o", d / "s.ll"); expect(rc == 0, out)
        rc, out = run("clang", "-O2", "-Wno-override-module", "-o", d / "p", d / "m.c", d / "s.ll"); expect(rc == 0, out)
        rc, out = run(d / "p"); expect(out == "c0<0>c1<1>c2<2>", out)
def without_sme(name="matrix"):
    r = subprocess.run([str(WYVEC), "oracle", str(HERE / f"tests/{name}.wyv")], capture_output=True, text=True, env={**os.environ, "WYVE_SME": "0"})
    expect(r.returncode == 0 and r.stdout.count("bit-exact") == 3, r.stdout + r.stderr)
DIRTY = """
define ptr @dirty(i64 %n) {
  %b = mul i64 %n, 4
  %p = call ptr @malloc(i64 %b)
  call void @llvm.memset.p0.i64(ptr %p, i8 -91, i64 %b, i1 false)
  ret ptr %p
}
declare ptr @malloc(i64)
declare void @llvm.memset.p0.i64(ptr, i8, i64, i1)
"""
def broken(ir, a, b):
    for x, y in zip(*[v if isinstance(v, tuple) else (v,) for v in (a, b)]):
        new = x.sub(y, ir) if isinstance(x, re.Pattern) else ir.replace(x, y)
        expect(new != ir, f"pattern {x!r} no longer in the IR")
        ir = new
    fma = "declare float @llvm.fma.f32(float, float, float)"
    return ir + (DIRTY if "@dirty" in ir else "") + (f"\n{fma}\n" if "@llvm.fma.f32" in ir and fma not in ir else "")

# What a source means is worked out once, for all the ways its IR gets broken.
SABOTAGES, VERDICTS, LOCKS = {}, {}, {}
def judge(source):
    with LOCKS[source]:
        if source not in VERDICTS:
            verdicts, files = {}, {}
            _, ir = run(WYVEC, "build", source)
            with tempfile.TemporaryDirectory() as d:
                for i, (what, a, b) in enumerate(SABOTAGES[source]):
                    try:
                        f = Path(d) / f"{i}.ll"; f.write_text(broken(ir, a, b)); files[what] = f
                    except AssertionError as e: verdicts[what] = str(e)
                _, out = run(WYVEC, "oracle", source, "--ir", *files.values(), env={"WYVE_OWN": "1"})
                for what, f in files.items():
                    verdicts[what] = None if f"oracle {f}: FAILED" in out else f"not caught:\n{out[-1500:]}"
            VERDICTS[source] = verdicts
        return VERDICTS[source]
def sabotage(what, a, b, source=EX / "saxpy.wyv"):
    SABOTAGES.setdefault(source, []).append((what, a, b))
    LOCKS.setdefault(source, threading.Lock())
    def test():
        why = judge(source)[what]
        expect(why is None, why)
    return test

def evidence(airborne):
    text = (HERE / "tests/airborne.wyv").read_text()
    if not airborne: text = text.replace("@profile(airborne)", "")
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); f = d / "k.wyv"; f.write_text(text); (d / "out").mkdir()
        (d / "out/evidence.json").write_text("stale")
        rc, out = run(WYVEC, "evidence", f, "-o", d / "out")
        expect(rc == 0, out)
        e = json.loads((d / "out/evidence.json").read_text())
        for key, path in [("source", f), ("ir", d / "out/kernels.ll"), ("object", d / "out/kernels.o"), ("wyvec", WYVEC)]:
            expect(e[key]["sha256"] == hashlib.sha256(path.read_bytes()).hexdigest(), key)
        claims = e["module"] + [c for k in e["kernels"] for c in k["claims"]]
        for st, n in e["totals"].items(): expect(n == sum(c["status"] == st for c in claims), st)
        # What is not shown has to be said.
        expect(any("LLVM preserves" in c["claim"] and c["status"] == "open" for c in claims))
        if airborne: expect(any(c["claim"] == "kernels.o calls no outside code" for c in claims), str(claims))

def says_version_and_what_it_needs():
    rc, out = run(WYVEC, "--version"); expect(rc == 0 and re.fullmatch(r"wyvec \d+\.\d+\.\d+\n", out), out)
    rc, out = run(WYVEC, "run", EX / "saxpy.wyv", env={"WYVE_CLANG": "no-such-clang"})
    expect(rc == 1 and "cannot run `no-such-clang`" in out and "xcode-select --install" in out, out)
    with tempfile.TemporaryDirectory() as d:
        fake = Path(d) / "clang"
        for says, old in [("Ubuntu clang version 14.0.0-1ubuntu1.1", True), ("Debian clang version 18.1.3", False),
                          ("Apple clang version 16.0.0 (clang-1600.0.26.3)", True), ("Apple clang version 17.0.0", False)]:
            fake.write_text(f'#!/bin/sh\n[ "$1" = --version ] && echo "{says}" && exit 0\necho "no such luck" >&2; exit 1\n'); fake.chmod(0o755)
            rc, out = run(WYVEC, "run", EX / "saxpy.wyv", env={"WYVE_CLANG": str(fake)})
            expect(rc == 1 and (says in out and "needs clang 18" in out) == old and ("no such luck" in out) != old, out)

def selectors():
    """A method is its interface, `+` or `-`, and all its labels, as in Objective-C."""
    good = """@interface A_b
+ (int)c;
@end
@implementation A_b
+ (int)c { return 1; }
@end
@interface A
+ (int)b_c;
@end
@implementation A
+ (int)b_c { return 2; }
@end
@interface P
+ (int)f;
+ (int)f:(int)x;
+ (int)f:(int)x :(int)y;
+ (int)f:(int)x b:(int)y;
+ (int)f:(int)x b:(int)y c:(int)z;
+ (int)a:(int)x f:(int)y;
+ (int)f_b:(int)x;
@end
@implementation P
+ (int)f { return 3; }
+ (int)f:(int)x { return x; }
+ (int)f:(int)x :(int)y { return x - y; }
+ (int)f:(int)x b:(int)y { return x * y; }
+ (int)f:(int)x b:(int)y c:(int)z { return x * y + z; }
+ (int)a:(int)x f:(int)y { return x * 100 + y; }
+ (int)f_b:(int)x { return -x; }
@end
@interface Ball : Struct
@property int hits;
+ (int)size;
- (int)size;
- (int)hits:(int)more;
+ (int)hits:(int)more;
- (int)twice;
@end
@implementation Ball
+ (int)size { return 40; }
- (int)size { return self.hits; }
- (int)hits:(int)more { return self.hits + more; }
+ (int)hits:(int)more { return more; }
- (int)twice { return [self size] + [self hits:0]; }
@end
int main(void) {
    Ball b = {7};
    Log(@"%d %d %d %d %d", [A_b c], [A b_c], [P f], [P f:4], [P f:9 :4]);
    Log(@"%d %d %d %d", [P f:5 b:6], [P f:5 b:6 c:1], [P a:5 f:6], [P f_b:8]);
    Log(@"%d %d %d %d %d", [Ball size], [b size], [b hits:1], [Ball hits:1], [b twice]);
    return 0;
}
"""
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); w = d / "s.wyv"; w.write_text(good)
        rc, out = run(WYVEC, "run", w); expect(rc == 0 and out == "1 2 3 4 5\n30 31 506 -8\n40 7 8 1 14\n", out)
        rc, out = run(WYVEC, "build", w, "-o", d / "s.ll"); ir = (d / "s.ll").read_text()
        for name in ["A_1b_c", "A_b_1c", "P_f", "P_f_", "P_f__", "P_f_b_", "P_f_b_c_", "P_a_f_", "P_f_1b_", "Ball_size", "Ball__size", "Ball_hits_", "Ball__hits_"]:
            expect(re.search(rf"^define [^@]*@{name}\(", ir, re.M), f"no {name}")
        one = "@interface P\n+ (int)f:(int)x b:(int)y;\n%s@end\n@implementation P\n+ (int)f:(int)x b:(int)y { return x; }\n%s@end\nint main(void) { return %s; }\n"
        for more, body, call, said in [
            ("", "", "[P f:1]", "no kernel or function `f:`"),
            ("", "", "[P b:1 f:2]", "no kernel or function `b:f:`"),
            ("", "", "[P f:1 :2]", "no kernel or function `f::`"),
            ("+ (int)f:(float)x b:(int)y;\n", "", "0", "is declared twice"),
            ("", "+ (int)f:(int)x b:(int)y { return y; }\n", "0", "is implemented twice"),
            ("- (int)g;\n", "", "0", "g"),
        ]:
            w.write_text(one % (more, body, call)); rc, out = run(WYVEC, "check", w); expect(rc == 1 and said in out, f"{said}: {out}")
        for call, said in [("[Ball twice]", "is a `-` method"), ("[b five]", "is a `+` method")]:
            w.write_text("@interface Ball : Struct\n@property int hits;\n- (int)twice;\n+ (int)five;\n@end\n@implementation Ball\n- (int)twice { return 2; }\n+ (int)five { return 5; }\n@end\n"
                         "int main(void) { Ball b = {1}; return %s; }\n" % call)
            rc, out = run(WYVEC, "check", w); expect(rc == 1 and said in out, out)

def reading():
    """`Array` parameters: any array may be passed, how much is in it comes along, and nothing changes it."""
    want = "0\n45 60 7 11\n45060 45045\n8 30 1\n3.75\n703 302 703\n11 30 4 2\n"
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); f = d / "t.wyv"
        for piece in ({}, {"WYVE_PIECE": "1"}):
            rc, out = run(WYVEC, "exe", HERE / "tests/reading.wyv", "-o", d / "p", env=piece); expect(rc == 0, out)
            rc, out = run(d / "p"); expect(rc == 0 and out == want, out)
        # from C it is a pointer and a length
        rc, out = run(WYVEC, "build", HERE / "tests/reading.wyv", "-o", d / "r.ll"); expect(rc == 0, out)
        (d / "m.c").write_text("#include <stddef.h>\nint Read_sum_(const int *, size_t);\nint main(void) { int xs[] = {4, 5, 6, 100}; return Read_sum_(xs, 3); }\n")
        ll = (d / "r.ll").read_text(); expect("i32 @Read_sum_(ptr" in ll, "no Read_sum_")
        (d / "l.wyv").write_text((HERE / "tests/reading.wyv").read_text().split("int main(void)")[0])
        rc, out = run(WYVEC, "lib", d / "l.wyv", "-o", d / "l.dylib"); expect(rc == 0, out)
        rc, out = run(os.environ.get("WYVE_CLANG", "clang"), "-o", d / "m", d / "m.c", d / "l.dylib", f"-Wl,-rpath,{d}"); expect(rc == 0, out)
        expect(run(d / "m")[0] == 15, "sum from C")
        ints, names = "+ (void)f:(Array<int> *)xs", "+ (void)f:(Array<String> *)xs"
        for sig, body, main, said in [
            (ints, "xs[0] = 1;", "", "cannot write"), (ints, "xs[0] += 1;", "", "cannot write"),
            (ints, "[xs addObject:1];", "", "`xs` is only read here"), (ints, "[xs removeLastObject];", "", "`xs` is only read here"), (ints, "[xs removeObjectAtIndex:0];", "", "`xs` is only read here"),
            (ints, "[xs sort];", "", "cannot be sorted"), (ints, "[T grow:xs];", "", "needs a `MutableArray<int>`"),
            (names, '[xs addObject:@"a"];', "", "does not change"), (names, "[xs sort];", "", "does not change"), (names, "[T names:xs];", "", "needs an array that can grow"),
            (ints, "", "[T f:3];", "needs an array, by its name"), (ints, "", "Array<float> *a = @[1.0f]; [T f:a];", "does not point at"),
            (names, "", 'Array<String> *a = @[@"x"]; [T names:a];', "needs an array that can grow"),
            ("@bounds(xs: n)\n+ (void)f:(Array<int> *)xs n:(UInteger)n", "", "", "brings its own length"),
            ("+ (void)f:(const Array<int> *)xs", "", "", "leave out the `const`"),
        ]:
            f.write_text(f"@interface T\n{sig};\n+ (void)grow:(MutableArray<int> *)ys;\n+ (void)names:(MutableArray<String> *)ys;\n@end\n@implementation T\n"
                         + sig.split("\n")[-1] + " { " + body + " }\n+ (void)grow:(MutableArray<int> *)ys { [ys addObject:1]; }\n+ (void)names:(MutableArray<String> *)ys { [ys sort]; }\n@end\n"
                         + "int main(void) { " + main + " return 0; }\n")
            rc, out = run(WYVEC, "check", f); expect(rc == 1 and said in out, f"{body or main or sig}: {out}")
        # a read past the end stops the program
        f.write_text("@interface T\n+ (int)at:(UInteger)i of:(Array<int> *)xs;\n@end\n@implementation T\n+ (int)at:(UInteger)i of:(Array<int> *)xs { return xs[i]; }\n@end\n"
                     "int main(void) { MutableArray<int> *a = [MutableArray<int> array]; [a addObject:1]; [a addObject:2]; UInteger at = 0; while (at < 3) { Log(@\"%d\", [T at:at of:a]); at += 1; } return 0; }\n")
        rc, out = run(WYVEC, "run", f); expect(rc not in (0, 1) and out.startswith("1\n2\n") and "run-time checks" in out, f"{rc} {out}")

def grammar():
    """Statements as Objective-C has them: bodies without braces, any `for`, any `switch`, calls beside arrays."""
    rc, out = run(WYVEC, "run", HERE / "tests/grammar.wyv")
    expect(rc == 0 and out == "3 2 9 | 4 7 | 14 18 | 12 25 10 0.125\n307 314 328 | 1 0\n", out)
    rc, out = run(WYVEC, "run", HERE / "tests/places.wyv"); expect(rc == 0 and out == "1 1\n2 2\n2 0\n2 5 10\n2 5 20\n0 5 20\n1\n2 0\n1\n", out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "f.wyv"
        for body, said in [("if (a > 1) int b = 2; return 1;", "put `{ … }` around"), ("switch (a) { case 1: return 1; }", "not every path"), ("switch (a) { case 1: break; default: return 1; }", "not every path"),
                           ("for (;;) { if (a > 1) break; }", "not every path"), ("switch (a) { case 1: case 1: return 1; default: return 2; }", "already above"), ("else return 1;", "without an `if`"), ("continue;", "outside a loop"),
                           ("switch (a) { case 1: continue; default: return 2; } return 1;", "outside a loop"), ("for (int i = 0; i < 3; i++) int b = i; return 1;", "put `{ … }` around")]:
            f.write_text("@interface T\n+ (int)f:(int)a;\n@end\n@implementation T\n+ (int)f:(int)a { " + body + " }\n@end\nint main(void) { return [T f:1]; }\n")
            rc, out = run(WYVEC, "check", f); expect(rc == 1 and said in out, f"{body}: {out}")
    if sys.platform == "darwin":
        for seed in (1, 2, 3): rc, out = run(sys.executable, HERE / "tests/objc.py", WYVEC, seed, 40); expect(rc == 0, out)

def declaring():
    """Numbers, strings and declarations as Objective-C has them."""
    rc, out = run(WYVEC, "run", HERE / "tests/declaring.wyv"); expect(rc == 0 and out == "8 511 0 31\n0.500 1.500 0.250 0.500\none two 3\nab 2\n72 195 83 515 0\n", out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "f.wyv"
        for body, code, said in [
            ("int x = 08;", 1, "octal"), ("int x = 07777777777777777777777777;", 1, "octal literal does not fit"), ("const int x = 1; x = 2;", 1, "`x` is `const`"), ("const int x = 1; x++;", 1, "`x` is `const`"),
            ("const P p = {1, 2}; p.x = 3;", 1, "`p` is `const`"), ("const P p = {1, 2}; P q = {3, 4}; p = q;", 1, "`p` is `const`"), ("const P p = {1, 2}; [p move];", 1, "which is `const`"), ("const int a[2] = {1}; a[0] = 2;", 1, "cannot write"),
            ("int a[2] = {1, 2, 3};", 1, "has room for 2"), ("int a[];", 1, "needs a length"), ("int a[2]; { int a[2]; a[0] = 1; }", 1, "already defined"), ("if (1 > 0) { int a[2]; a[0] = 1; } a[0] = 2;", 1, "where it is not declared"),
            ("Log(@\"a\"); a[0] = 1; int a[2];", 1, "where it is not declared"), ("int n = 3; n++; int a[n];", 3, "has to be known"), ("{ int a[2]; } { int a[3]; }", 3, "another array `a`"), ("static int x = 1;", 1, "`static`"), ("const x = 1;", 1, "after `const`"),
            ("static const int x = 1; Log(@\"%d\", x);", 0, "1"), ("for (int i = 0; i < 2; i++) { int a[W]; a[0] += i; Log(@\"%d\", a[0]); }", 0, "0\n1"),
        ]:
            f.write_text("@interface P : Struct\n@property int x;\n@property int y;\n- (void)move;\n@end\n@implementation P\n- (void)move { self.x += 1; }\n@end\nconst UInteger W = 3;\nint main(void) { " + body + " return 0; }\n")
            rc, out = run(WYVEC, "run", f); expect(rc == code and said in out, f"{body}: {rc} {out}")

def outside():
    """What Objective-C allows outside of methods. The output is that of clang."""
    rc, out = run(WYVEC, "run", HERE / "tests/outside.wyv"); expect(rc == 0 and out == '6 24 -2147483648 -4 24\n0.333333343 -0.166666672 0.30000000000000004\n1 0 1099511627776\n8 9 10 7\n-1 0 98\n42 18446744073709551615\n', out)
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); f = d / "f.wyv"
        for top, said in [
            ("const int a = b; const int b = 1;", "`a` needs `b`, which is declared further down"), ("const int a = a;", "`a` needs its own value"), ("const int a = x;", "`x` is no constant"), ("const int a = [P f];", "known when compiling"),
            ("const int a = 2147483647 + 1;", "`a` does not fit `int`"), ("const int a = 1 << 31;", "`a` does not fit `int`"), ("const int a = 1 << 32;", "a shift by 32"), ("const int a = 1 / 0;", "division by zero"), ("const int a = -2147483648 % -1;", "does not fit"),
            ("const UInteger a = 1 - 2;", "cannot be negative"), ("const Byte a = 255 + 1;", "does not fit `Byte`"), ("const float a = 1.0;", "`a` is a `float`, and this is not one"), ("const float a = 16777217;", "no `float` is exactly"), ("const int a = 1.0;", "`a` is a `int`"), ("const int a = 1, a = 2;", "already defined"),
            ("static int a = 1;", "only a constant"), ("int a = 1;", "only a constant"), ("static int f(int x) { return x; }", "belongs to an @implementation"), ("const Ball s = 1;", "`Ball` is none of these"),
            ("const long a = 1;", "write `Int64`"), ("typedef enum { A };", "no name after"), ("typedef enum { } E;", "no values"), ("enum : long { A };", "an enumeration is of `int`"), ("enum { A = 2147483647, B };", "`B` does not fit `int`"), ("enum { A, A };", "already defined"),
            ("@layout(columns)\n@interface Q\n@end\ntypedef struct { int x; } R;", "@layout goes before"), ("#pragma once", "unknown directive"),
        ]:
            f.write_text(top + "\nint main(void) { return 0; }\n"); rc, out = run(WYVEC, "check", f); expect(rc == 1 and said in out, f"{top}: {rc} {out}")
        # a constant of another file, which may be read later than the one that needs it
        (d / "a.wyv").write_text("const int SIZE = 1 << 5;\nconst int HIDDEN = 1;\n"); (d / "b.wyv").write_text('#import "a.wyv"\nconst int TWICE = SIZE * 2;\n')
        f.write_text('#import "b.wyv"\n#import "a.wyv"\nconst int ALL = TWICE + SIZE;\nint main(void) { Log(@"%d", ALL); return 0; }\n'); rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "96\n", out)
        f.write_text('#import "b.wyv"\nconst int ALL = TWICE + SIZE;\nint main(void) { return 0; }\n'); rc, out = run(WYVEC, "run", f); expect(rc == 1 and "`SIZE` is no constant" in out, out)

def private():
    """Methods that are not in the @interface, other names for types, constant strings. The output is that of clang."""
    rc, out = run(WYVEC, "run", HERE / "tests/private.wyv"); expect(rc == 0 and out == '42 12 13\n3\nwyve wyve []\n', out)
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); f = d / "f.wyv"
        q = lambda head, body, rest="": "@interface Q\n" + head + "\n@end\n" + rest + "@implementation Q\n" + body + "\n@end\nint main(void) { return 0; }\n"
        for text, said in [
            (q("+ (int)f:(const int)x;", "+ (int)f:(const int)x { x += 1; return x; }"), "`x` is `const`"), (q("+ (int)f;", "+ (int)g { return 1; }"), "never implemented"), (q("", "+ (int)g { return 1; }\n+ (int)g { return 2; }"), "implemented twice"),
            (q("+ (int)f:(int)a;", "+ (int)f:(float)b { return 1; }"), "does not match its declaration"), (q("@bounds(a: n)\n+ (int)f:(const int *)a n:(UInteger)n;", "+ (int)f:(const int *)b n:(UInteger)m { return b[m]; }"), None),
            (q("", "", "@interface Q (More)\n@property int x;\n@end\n"), "a category adds no properties"), (q("", "", "@interface Q (More\n@end\n"), "expected `)`"), (q("", "", "@interface R ()\n@end\n"), "no @interface R"),
            ("typedef int A;\ntypedef float A;\n", "`A` is already defined"), ("typedef long A;\n", "`long` differs"), ("typedef int *A;\n", "another name for a pointer"), ('const String N = 3;\n', "`N` is a `String`"), ('const String N = @"a"; const int M = N;\n', "`M` is a `int`"),
        ]:
            f.write_text(text); rc, out = run(WYVEC, "check", f); expect((rc in (1, 3) and said in out) if said else rc == 0, f"{text}: {rc} {out}")
        (d / "a.wyv").write_text("typedef int Meters;\n@interface Q\n+ (Meters)f;\n@end\n@implementation Q\n+ (int)f { return [self g]; }\n+ (int)g { return 7; }\n@end\n")
        for call, code, said in [("f", 0, "7"), ("g", 1, "only its own file can call it")]:
            f.write_text('#import "a.wyv"\nint main(void) { Meters m = [Q %s]; Log(@"%%d", m); return 0; }\n' % call); rc, out = run(WYVEC, "run", f); expect(rc == code and said in out, out)
        rc, out = run(WYVEC, "run", HERE / "tests/choice.wyv"); expect(rc == 0 and out == "72 31 10\n", out)
        rc, out = run(WYVEC, "run", HERE / "tests/each.wyv"); expect(rc == 0 and out == "1 a,b\n2 a,b\na\nb\n(0) 0 (1) 0 1 4 9 (4) 0 1 4 9 16 25 36 49 64 (9) a,b\n", out)
        f.write_text('const String N = @"héy";\nint main(void) { UInteger s = N.length; for (Byte c in N) s += 1; if (N[0] == 104) s += 100; if ([N isEqualToString:@"héy"]) s += 1000; Log(@"%zu", s); return 0; }\n')
        rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "1108\n", out)

def widening():
    """A value gets a wider type without a cast, as in C and with the results of C."""
    rc, out = run(WYVEC, "run", HERE / "tests/widening.wyv"); expect(rc == 0 and out == '3.00000000000000000 0.00000000000000000 3.50000000000000000 1.10000002384185791 1.21000003814697266 1.000000 -2.000000\n14 5000000007 7\n11.00000023841857910 1 0 1\n14.00000000000000000 5000000007 0.400000 2.000000\n3 198 99.000000 1\n1.000000 2.000000 9\n3 4 9\n3.000000 0.33333333333333331 5.000000 0.000000 3.000000 20000000000\n1.000000 4.500000\n', out)
    rc, out = run(sys.executable, HERE / "tests/widening.py", WYVEC, 1, 200); expect(rc == 0, out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "f.wyv"
        for body, says in [("float g = a;", "`a` is int, but float"), ("float g = d;", "`d` is double"), ("int g = l;", "`l` is Int64"), ("int g = u;", "but int is needed"), ("u = u + a;", "`a` is int"), ("if (u > -1) a = 1;", "never below 0"), ("int g = 1.5;", "not int"), ("a += 1.5;", "not int"),
                           ("double g = b;", "`b` is BOOL"), ("double g = l;", "`l` is Int64"), ("float g = 16777217;", "no `float` is exactly 16777217"), ("Byte g = c + 1;", "`(Byte)(…)`"), ("xs[a - 9] = 1;", None), ('Log(@"%d", xs[a]);', None)]:
            f.write_text("int main(void) { int a = 7; UInteger u = 3; double d = 2.5; Int64 l = 9; int xs[4]; BOOL b = YES; Byte c = 65; " + body + " return 0; }\n")
            rc, out = run(WYVEC, "run", f); expect((rc == 1 and says in out) if says else rc not in (0, 1), f"{body}: {rc} {out}")

def formats():
    """Widths, flags and hexadecimal numbers in formats, against C's `printf`."""
    for seed in (1, 2): rc, out = run(sys.executable, HERE / "tests/formats.py", WYVEC, seed, 1200); expect(rc == 0, out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "f.wyv"
        for body, code, said in [('Log(@"%5d|%x|%5d|%-4d|", 3, 255, 1 < 2, 7);', 0, "    3|ff|    1|7   |"), ('Log(@"%5@|%-3@|%2@|%4@|", @"a", @"bc", @"long", @"");', 0, "    a|bc |long|    |"), ('String *s = [String stringWithFormat:@"%4@|%-4@|%1@|%2@", @"ab", @"cd", @"efg", @""]; Log(@"%@|%6@", s, s);', 0, "  ab|cd  |efg|  |  ab|cd  |efg|  "),
                                 ('Log(@"%05@", @"a");', 1, "`%@` takes a width and `-`"), ('Log(@"%5@", 3);', 0, "    3"), ('Log(@"%g %g %.3g|%8g|%-8g|%08.2g|%+g", 0.1f, 1e6, 2.0 / 3.0, 1.5, 1.5, -1.5, 3.0);', 0, "0.1 1e+06 0.667|     1.5|1.5     |-00001.5|+3"),
                                 ('Log(@"%g", 3);', 1, "`%.6g` needs a `float`"), ('Log(@"%.21g", 1.0);', 1, "at most 20 digits"), ('Log(@"%1000d", 1);', 1, "at most 999 wide"), ('Log(@"%-05q", 1);', 1, "unknown `%-05q`"),
                                 ('Log(@"%5d", 1.0);', 1, "`%5d` needs an `int`"), ('Log(@"%05x", 1.0);', 1, "`%05x` needs a whole number"), ('Log(@"%-+8.3f", 1);', 1, "`%-+8.3f` needs a `float`"), ('Log(@"%5%");', 1, "unknown"), ('@autoreleasepool { String s = [String stringWithFormat:@"%05d|%-3c|%+.1f|%x", -7, (Byte)122, 2.5, -1]; Log(@"%@ %zu", s, s.length); }', 0, "-0007|z  |+2.5|ffffffff 23"), ('@autoreleasepool { String s = [String stringWithFormat:@"%05x", 1.0]; Log(@"%@", s); }', 1, "`%05x` needs a whole number")]:
            f.write_text("int main(void) { " + body + " return 0; }\n"); rc, out = run(WYVEC, "run", f); expect(rc == code and said in out, f"{body}: {rc} {out}")

def limits():
    """What has no type of its own gets one that it fits, on both sides."""
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "l.wyv"
        f.write_text("const BOOL big = IntegerMax > 0;\nint main(void) {\n    BOOL c = big; Integer a = c ? IntegerMax : 0; UInteger u = c ? UIntegerMax : 0; Byte b = c ? 3 : 4; Log(@\"%d %zu %d\", a, u, (int)b);\n"
            + "".join(f'    if ({e}) {{ Print(@"1"); }} else {{ Print(@"0"); }}\n' for e in ["IntegerMax > 0", "UIntegerMax > 0", "INT64_MAX == 0", "0 > IntegerMin", "5000000000 > 3", "IntegerMax / 2 > 0", "MAX(IntegerMax, 0) > 0", "INT_MIN < 0", "IntegerMax - 1"]) + "    return 0;\n}\n")
        rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "9223372036854775807 18446744073709551615 3\n110111111", out)
        f.write_text("int main(void) { if (UIntegerMax > -1) { return 1; } return 0; }\n"); rc, out = run(WYVEC, "check", f); expect(rc == 1 and "does not fit" in out, out)

def accessors():
    """`getter=` and `setter=` name methods; the words for objects that count are read where a value does the same, and else it says why not."""
    rc, out = run(WYVEC, "run", HERE / "tests/accessors.wyv"); expect(rc == 0 and out == "1 1 hi hi 0\n1 1 1\n0 3\n102 2\n", out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for held, says in [("(nonatomic, retain) String *s", None), ("(strong) B b", None), ("(copy) B b", None), ("(retain) B b", None), ("(retain, strong) String *s", None), ("(retain, copy) String *s", "either `copy` or `strong`"),
                           ("(strong) int n", "no meaning here"), ("(strong) BOOL n", "no meaning here"), ("(class) int n", "a class has no properties"), ("(weak) B b", "nothing here becomes `nil`"), ("(atomic) int n", "is for what is `Shared`"),
                           ("(readonly, setter=x:) int n", "`readonly`, so it has no setter"), ("(getter=x) Array<int> *n", "of an array or a dictionary"), ("(getter=x) int n, m", "of one property"), ("(getter=) int n", "the name of a method")]:
            f.write_text("@interface B : Struct\n@property int k;\n@end\n@interface A : Struct\n@property " + held + ";\n@end\nint main(void) { A a = [A new]; return 0; }\n")
            rc, out = run(WYVEC, "check", f); expect(rc == 0 if says is None else rc in (1, 3) and says in out, f"{held}: {rc} {out}")
        for body, says in [("__block int n = 1;", "any other gets a copy"), ("__weak B b;", "leave it out"), ("__strong String *s = @\"a\";", "leave it out"), ("B b; [b retain];", "memory is given back by itself"), ("B b; [b dealloc];", "memory is given back by itself")]:
            f.write_text("@interface B : Struct\n@property int k;\n@end\n" + in_main(body)); rc, out = run(WYVEC, "check", f); expect(rc == 1 and says in out, f"{body}: {rc} {out}")

def elements():
    """Several arrays in one declaration, a choice between strings that goes into an array, a byte of a string in an array, and calls in subscripts."""
    rc, out = run(WYVEC, "run", HERE / "tests/elements.wyv"); expect(rc == 0 and out == '<1><2><5> 5 5 5 5\n<2> 7 7\nzw SEVEN 2 4 3\nbfz d\n2 one\n5 5\n<4> 9\nout\n', out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "e.wyv"
        for body, code, says in [('Array<String *> *n = @[@"abc"]; Byte b = n[0][3];', 133, ""), ('Array<String *> *n = @[@"abc"]; n[0][1] = 97;', 1, "takes one subscript"), ("Array<int> *n = @[1]; int b = n[0][0];", 1, "takes one subscript"),
                                 ("Array<int> *a = @[1], b = @[2];", 1, "expected `;`, found `,`"), ("int i = -1; int xs[2]; xs[i] += abs(-3) + [@\"4\" intValue];", 133, "")]:
            f.write_text(in_main(body)); rc, out = run(WYVEC, "run", f); expect(rc not in (0, 1, 3) if code == 133 else rc == code and says in out, f"{body}: {rc} {out}")

def array_parts():
    """`subarrayWithRange:` makes an array of its own and stops the program past the end; `isEqualToArray:` compares lengths and elements."""
    rc, out = run(WYVEC, "run", HERE / "tests/subarrays.wyv"); expect(rc == 0 and out == '2 2 3 0 3 9 6 3\nbb-c\n1 8\n3 1 0\n1 1 0\n2 1 1\n1\nb c y y\n', out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "p.wyv"
        for body, says in [("Array<int> *b = [a subarrayWithRange:MakeRange(3, 2)];", None), ("Array<int> *b = [a subarrayWithRange:MakeRange(5, 0)];", None), ("Array<int> *b = [a subarrayWithRange:MakeRange(UIntegerMax, 2)];", None),
                           ("Array<double> *d = @[1.0]; BOOL k = [a isEqualToArray:d];", "one is an array of `int`"),
                           ("Array<B> *d = @[]; BOOL k = [d isEqualToArray:d];", "a struct has no equality")]:
            f.write_text("typedef struct { int k; } B;\n" + in_main("Array<int> *a = @[1, 2, 3, 4]; " + body)); rc, out = run(WYVEC, "run", f); expect(rc not in (0, 1, 3) if says is None else rc in (1, 3) and says in out, f"{body}: {rc} {out}")
        f.write_text(in_main('Array<int> *a = @[1, 2, 3, 4]; Log(@"%zu", [a subarrayWithRange:MakeRange(1, 2)].count);')); rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "2\n", out)
        # what is returned says of what type the numbers are
        f.write_text("@interface T : Struct\n@property String *text;\n@property UInteger at;\n- (Byte)next;\n@end\n@implementation T\n- (Byte)next { return self.at < 3 ? [self.text characterAtIndex:self.at] : 0; }\n@end\n" + in_main('T t = {@"abc", 1}; Log(@"%c", [t next]);')); rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "b\n", out)

SELF_AND_BLOCKS = """@interface B : Struct
@property int x;
- (void)each:(void (^)(int))f;
- (void)go;
- (void)up;
@end
@interface C : Struct
@property int x;
- (void)each:(void (^)(int))f;
@end
@interface T
+ (B)one;
@end
@implementation B
- (void)each:(void (^)(int))f { f(self.x); }
- (void)up { self.x += 1; }
- (void)go { BODY }
@end
@implementation C
- (void)each:(void (^)(int))f { f(self.x + 1); }
@end
@implementation T
+ (B)one { return (B){1}; }
@end
int main(void) { MAIN return 0; }
"""
def blocks_and_self():
    """`-` methods take blocks, a block reads a copy of `self`, blocks return strings and structs, and `self` is passed by its value."""
    rc, out = run(WYVEC, "run", HERE / "tests/owned_blocks.wyv"); expect(rc == 0 and out == '3 6 3 6 6 9 \n5 69\n15 4\n105 100\n4203 10\n18 100 200 1500 \n5 many many \n2\n2 1 \n4 made 12\na- -b- -c-3 6 8\n', out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "b.wyv"; none = "^(int i) { }"; says = '^(int i) { Print(@"%d", i); }'
        for body, main, code, want in [("[self each:^(int i) { self.x = i; }];", "", 1, "copy of `self`"), ("[self each:^(int i) { _x += i; }];", "", 1, "copy of `self`"), ("[self each:^(int i) { [self up]; }];", "", 1, "copy of `self`"),
                                       ("", "B b; [b each:3];", 1, "needs a block"), ("", f"B b; [b up:{none}];", 1, "takes no block"), ("", f"B b; C c = {{4}}; [c each:{says}]; [b each:{says}];", 0, "50"),
                                       ("", f"[[T one] each:{none}];", 1, "more than one type"), ("", "B b; [b each:^(int i, int j) { }];", 1, "this block is a"), ("", f"[B each:{none}];", 1, "takes no block")]:
            f.write_text(SELF_AND_BLOCKS.replace("BODY", body).replace("MAIN", main)); rc, out = run(WYVEC, "run", f); expect(rc == code and want in out, f"{body}{main}: {rc} {out}")

def reading_dictionaries():
    """A method takes a `Dictionary` that it only reads, also one that can change where it is from; and `indexesSortedByValue` of strings."""
    rc, out = run(WYVEC, "run", HERE / "tests/reading_dictionaries.wyv"); expect(rc == 0 and out == '3 11 133 215\nex\nin\n9\n14\n5\n4\n0\n4= 6=fig 5=pea 1=pear 3=pear 2=plum \n', out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "d.wyv"; head = "@interface T\n+ (int)read:(Dictionary<int> *)d;\n+ (void)change:(MutableDictionary<int> *)d;\n@end\n@implementation T\n+ (int)read:(Dictionary<int> *)d { BODY return (int)d.count; }\n+ (void)change:(MutableDictionary<int> *)d { }\n@end\n"
        for body, main, says in [('d[@"a"] = 1;', "", "`d` does not change"), ("[d removeAllObjects];", "", "`d` does not change"), ("[T change:d];", "", "needs an array that can grow"), ("", "[T change:e];", "needs an array that can grow"), ("", "[T read:e];", None)]:
            f.write_text(head.replace("BODY", body) + in_main('Dictionary<int> *e = @{@"a": 1}; ' + main)); rc, out = run(WYVEC, "check", f); expect(rc == 0 if says is None else rc == 1 and says in out, f"{body}{main}: {rc} {out}")

def constant_arrays():
    """Arrays of numbers and strings outside of methods are a part of the program: a method that reads one fills nothing."""
    rc, out = run(WYVEC, "run", HERE / "tests/constant_arrays.wyv"); expect(rc == 0 and out == '28 0 3 212\na häh 0 3\n<a><><häh>x4\n0.5 1.0 -2.5 0.0 01 200 -9223372036854775807 1.5\n90 31 a||häh Tue\n6\n', out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "c.wyv"
        f.write_text('static String *const names[] = {@"alpha", @"beta"};\nconst double halves[4] = {0.5, 1};\n@interface T\n+ (UInteger)name:(int)i;\n+ (double)half:(int)i;\n@end\n@implementation T\n+ (UInteger)name:(int)i { return names[i].length; }\n+ (double)half:(int)i { return halves[i]; }\n@end\n' + in_main(""))
        rc, out = run(WYVEC, "build", f); expect(rc == 0, out)
        for data in ["@T_name_names.keys = private unnamed_addr constant [9 x i8]", "@T_name_names.ends = private unnamed_addr constant [24 x i8]", "@T_half_halves = private unnamed_addr constant [32 x i8]"]: expect(data in out, data)
        for head, body, says in [("const int a[] = {1};\nconst int a[] = {2};", "", "already defined"), ("const int a[2] = {1, 2, 3};", "", "has room for 2"), ("int a[] = {1};", "", "only a constant"), ("const int a[3];", "", "needs what is in it"),
                                 ('static String *const a[1] = {@"a", @"b"};', "", "has room for 1"), ("const int a[] = {1};", "a[0] = 3;", "cannot write through `const`"), ('static String *const a[] = {@"a"};', 'a[0] = @"b";', "does not change"), ("const Byte a[] = {300};", "int b = a[0];", "does not fit `Byte`")]:
            f.write_text(head + "\n" + in_main(body)); rc, out = run(WYVEC, "check", f); expect(rc == 1 and says in out, f"{head} {body}: {rc} {out}")

def rows_everywhere():
    """A row of `int xs[2][3]` or of an array of arrays is passed on, sorted, and found by a call; `main` takes its arguments; and a block reads what is `auto`."""
    source = HERE / "tests/rows_everywhere.wyv"; rc, out = run(WYVEC, "run", source); expect(rc == 0 and out == '1 1 1\n15 9 6 0\n4 9 321 2\n1 0 6\n2 7 2\n16 11\n3 2 64\n13.5\n', out)
    head = source.read_text().split("int main(")[0]; start = "int i = 1; int cells[2][3] = {{1, 2, 3}, {4, 5, 6}}; Array<Array<int> *> *still = @[@[1], @[5, 6]]; "
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "r.wyv"
        for body, says in [("[T sum:cells[i] count:4];", None), ("[T sum:cells[2] count:1];", "past the end"), ("i = 2; [T sum:cells[i] count:1];", None), ("[T sum:still[0] count:2];", None), ("int x = still[[T find:0]][0] + [T find:3];", "put its result in a variable first"),
                           ("auto q = [T find:1] > 1 ? cells[0][0] : 3; int (^f)(int) = ^(int x) { return x + q; };", "where `auto` stands for the type")]:
            f.write_text(head + in_main(start + body)); rc, out = run(WYVEC, "run", f); expect(rc not in (0, 1, 3) if says is None else rc in (1, 3) and says in out, f"{body}: {rc} {out}")
        f.write_text('int main(int count, char **all) { for (String *a in all) { Print(@"%d%@ ", count, a); } return 0; }\n'); exe = Path(d) / "m"
        rc, out = run(WYVEC, "exe", f, "-o", exe); expect(rc == 0, out); rc, out = run(exe, "one", "", "two words"); expect(rc == 0 and out.endswith(" 4one 4 4two words "), out)

def uint32s():
    """`UInt32`: 0 to 4294967295 with checks as for any whole number, wider beside others, 4 bytes in memory and `uint32_t` for C."""
    source = HERE / "tests/uint32.wyv"; rc, out = run(WYVEC, "run", source); expect(rc == 0 and out == '4000000000 4000000000 4000000000 ee6b2800 4000000000 4000000000 4000000000.0 4000000000.0\n3999999997 1333333333 1 250000000 0 4000000001\n1610612736 0 221\n1110 01\n3999999999 9\n4000000000 3\n3 3 4000000000 200\n4294967295 4294967295\n4000000003 4f9f2cab\n0 2 5 7 4000000000 4294967295 1382494551.5\n4294967295 1 2\n4000000000 1 b\n4000000000 3999999999 4000000000 4000000004\n3000000001\n4000000000 2\n4000000003\n3999999999\nthree\nyes\n4000000000 ee6b2800|  4000000000|3   |\n0\nbig seven many 102\n2 1 0\n', out)
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); f = d / "u.wyv"; start = "UInt32 a = 4000000000; UInt32 z = 0; int i = -1; Int64 w = 4294967296; Byte c = 3; float s = 4294967296.0f; "
        # `~a` is what C has, also in the middle of something and as an argument
        f.write_text(in_main(start + 'UInt32 g = 7; UInt32 x = ~a; Log(@"%u %u %u %u %u %u", x, ~z, ~a & g, (a & g) ^ (~a & g), g + (~a & 255), ~(a | g)); x = ~x; Log(@"%u", x);'))
        rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "294967295 4294967295 7 7 262 294967288\n4000000000\n", out)
        for body, says in [("UInt32 x = a + a;", None), ("UInt32 x = z - 1;", None), ("UInt32 x = a * 2;", None), ("UInt32 x = a / z;", None), ("UInt32 x = a % z;", None), ("UInt32 x = a >> 32;", None), ("UInt32 x = (UInt32)i;", None), ("UInt32 x = (UInt32)w;", None),
                           ("int x = (int)a;", None), ("Byte x = (Byte)a;", None), ("UInt32 x = (UInt32)s;", None), ("UInt32 x = (UInt32)-1.0;", None), ("UInt32 x = -1;", "never below 0"), ("UInt32 x = 4294967296;", "does not fit `UInt32`"),
                           ("UInt32 x = i;", "needed here"), ("int x = a;", "needed here"), ("UInt32 x = w;", "needed here"), ("float x = a;", "needed here"), ("UInt32 x = abs(a);", "never below 0"), ("UInt32 x = a + i;", "needed here"), ("UInt32 x = c; x += 1; UInt64 y = x; Int64 v = x; double u = x;", "")]:
            f.write_text(in_main(start + body)); rc, out = run(WYVEC, "run", f); expect(rc not in (0, 1, 3) if says is None else rc == 0 if says == "" else rc == 1 and says in out, f"{body}: {rc} {out}")
        rc, out = run(WYVEC, "header", source); expect(rc == 0 and "uint32_t T_add_to_(uint32_t a, uint32_t b)" in out, out)
        # against C, through the header
        rc, out = run(WYVEC, "header", source, "-o", d / "u.h"); expect(rc == 0, out)
        rc, out = run(WYVEC, "lib", source, "-o", d / "u.o"); expect(rc == 0, out)
        (d / "m.c").write_text('#include <stdio.h>\n#include "u.h"\nint main(void) { uint32_t xs[9], ys[9]; for (uint32_t i = 0; i < 9; i++) xs[i] = 2147483639u + i; T_twice_to_count_(xs, ys, 9); int bad = T_add_to_(4000000000u, 294967295u) != 4294967295u; for (int i = 0; i < 9; i++) bad += ys[i] != xs[i] * 2; printf("%d\\n", bad); }\n')
        rc, out = run(os.environ.get("WYVE_CLANG", "clang"), d / "m.c", d / "u.o", "-o", d / "m"); expect(rc == 0, out); rc, out = run(d / "m"); expect(rc == 0 and out == "0\n", out)

def forgotten_cases():
    """A `switch` over the names of an enumeration has all of them or a `default`, also in a block and with names from another file."""
    head = '#import "Kinds.wyv"\ntypedef enum : int { ColorRed, ColorBlue } Color;\nenum { WIDTH = 3, HEIGHT = 4 };\n@interface T\n+ (void)each:(void (^)(int))f;\n@end\n@implementation T\n+ (void)each:(void (^)(int))f { f(1); }\n@end\n'
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); (d / "Kinds.wyv").write_text("typedef enum : int { KindA, KindB, KindC = 7, KindLast = KindC } Kind;\ntypedef enum { A0, A1, A2, A3, A4, A5, A6, A7, A8 } Many;\n"); f = d / "s.wyv"
        for body, says in [("switch (k) { case KindA: break; }", "nothing for `KindB` and `KindC`: add a `case`, or a `default`"), ("switch (k) { case KindA: break; case KindB: break; }", "nothing for `KindC`:"), ("switch (k) { case A1: break; }", "`A0`, `A2`, `A3`, `A4`, `A5` and 3 more"),
                           ("switch (k) { case KindA: switch (c) { case ColorRed: break; } break; case KindB: break; case KindC: break; }", "nothing for `ColorBlue`"), ("[T each:^(int i) { switch (i) { case KindA: break; case KindB: break; } }];", "nothing for `KindC`"),
                           ("switch (k) { case KindA: case KindB: case KindLast: break; }", None), ("switch (k) { case KindA: break; default: break; }", None), ("switch (c) { case ColorRed: { int x = 3; break; } case ColorBlue: break; }", None),
                           ("switch (k) { case 0: break; case KindB: break; }", None), ("switch (k) { case 7: break; }", None), ("switch (k) { case WIDTH: break; }", None)]:
            f.write_text(head + in_main("Kind k = KindA; Color c = ColorRed; " + body)); rc, out = run(WYVEC, "check", f); expect(rc == 0 if says is None else rc == 1 and says in out, f"{body}: {rc} {out}")

def nearest_floats():
    """`floatValue` rounds once: right between two floats, the digits that a `double` has no room for decide. Against C's `strtof`."""
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); f = d / "f.wyv"; f.write_text("@interface F\n+ (float)number:(String *)text;\n@end\n@implementation F\n+ (float)number:(String *)text { return [text floatValue]; }\n@end\n")
        lib = d / ("f.dylib" if sys.platform == "darwin" else "f.so"); rc, out = run(WYVEC, "lib", f, "-o", lib); expect(rc == 0, out)
        rc, out = run(sys.executable, HERE / "tests/floats.py", lib, 60000); expect(rc == 0, out)

def rounded_once():
    """`%g` and `%.16g` round the number itself: not one that was rounded before, and to no fewer digits below a power of ten. Against C's."""
    r = random.Random(612); v = [float(m + f"e{e}") for e in range(-20, 24) for m in ("9.999999999999999", "9.99999999999999", "9.9999995", "9.9999999999999991", "1.0000000000000002", "9.5", "4.9999999999999996")]
    v += [9474.66966, 94717250.232, 650.03571675, 999.9996, 0.99996, 1e-5, 1e22, 1e23]
    v += [float(f"{r.randrange(10 ** (k - 1), 10 ** k)}e{r.randrange(-25, 25) - k}") for k in range(1, 18) for _ in range(120)]
    v += [-x for x in v[:400]]; forms = "%.17g %.16g %.15g %g %.3g %.1g %.3f"
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "g.wyv"; f.write_text("static const double v[] = {" + ", ".join(map(repr, v)) + "};\nint main(void)\n{\n    for (int i = 0; i < "
            + f"{len(v)}; i++) {{ double x = v[i]; Log(@\"{forms}\", x, x, x, x, x, x, x); }}\n    return 0;\n}}\n")
        rc, out = run(WYVEC, "run", f); expect(rc == 0, out[:600])
    lines = out.splitlines(); expect(len(lines) == len(v), len(lines))
    wrong = [(x, a, forms % ((x,) * 7)) for x, a in zip(v, lines) if a != forms % ((x,) * 7)]; expect(not wrong, wrong[:5])

def switches_as_in_c():
    """Made up at random: a `break`, a `continue` or a `return` anywhere in a case, cases that go on in the next one, one in another, and loops in one."""
    r = random.Random(25)
    def stmts(d, loop):
        out = []
        for _ in range(r.randrange(1, 4)):
            k = r.random()
            if k < .4: out.append(f"x = (x * {r.randrange(2, 9)} + {r.randrange(99)}) % 1009;")
            elif k < .65: out.append(f"if (x % {r.randrange(2, 6)} == {r.randrange(2)}) {{ {' '.join(stmts(d + 1, loop))} {r.choice(['break;', 'break;', 'continue;', 'return x;', ''])} }}")
            elif k < .75: out.append(f"if (x > {r.randrange(1000)}) {{ {r.choice(['break;', 'x += 7;'])} }} else {{ {r.choice(['continue;', 'break;', 'x += 1;'])} }}")
            elif k < .85 and d < 2: out.append(a_switch(d + 1))
            elif d < 2: out.append(f"for (int k{d} = 0; k{d} < 3; k{d}++) {{ {' '.join(stmts(d + 1, True))} }}")
        return out or ["x += 1;"]
    def a_switch(d):
        labels = r.sample(range(12), r.randrange(2, 9)); cases = []; falls = r.random() < .3
        while labels:
            here = [labels.pop() for _ in range(min(len(labels), r.choice([1, 1, 1, 2, 3])))]
            cases.append((" ".join(f"case {n}:" for n in here), stmts(d, True)))
        if r.random() < .8: cases.insert(r.randrange(len(cases) + 1), ("default:", stmts(d, True)))
        return f"switch (x % 12) {{ " + " ".join(f"{c} {' '.join(b)} {'' if falls and r.random() < .5 else r.choice(['break;', 'break;', 'break;', 'continue;'])}" for c, b in cases) + " }"
    bodies = [f"for (int i = 0; i < 40; i++) {{ x = (x + i) % 1009; {a_switch(0)} x += 1; }} return x;" for _ in range(60)]
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); (d / "s.c").write_text("#include <stdio.h>\n" + "".join(f"static int f{i}(int x) {{ {b} }}\n" for i, b in enumerate(bodies))
            + "int main(void) {\n" + "".join(f"for (int s = 0; s < 30; s++) printf(\"{i} %d\\n\", f{i}(s));\n" for i in range(len(bodies))) + "}\n")
        (d / "s.wyv").write_text("@interface S\n" + "".join(f"+ (int)f{i}:(int)x;\n" for i in range(len(bodies))) + "@end\n@implementation S\n" + "".join(f"+ (int)f{i}:(int)x\n{{ {b} }}\n" for i, b in enumerate(bodies))
            + "@end\nint main(void)\n{\n" + "".join(f"for (int s = 0; s < 30; s++) {{ Log(@\"{i} %d\", [S f{i}:s]); }}\n" for i in range(len(bodies))) + "return 0;\n}\n")
        rc, out = run("clang", "-O1", "-w", "-o", d / "c", d / "s.c"); expect(rc == 0, out[:400]); rc, right = run(d / "c"); expect(rc == 0, rc)
        for how in [], ["--release"]:
            rc, out = run(WYVEC, "exe", d / "s.wyv", *([] if how else ["--quick"]), "-o", d / "w"); expect(rc == 0, out[:600])
            rc, out = run(d / "w"); expect(rc == 0 and out == right, next(((a, b) for a, b in zip(out.splitlines(), right.splitlines()) if a != b), rc))

def property_count():
    """A struct or an object may have a property `count`: of an array of them `xs.count` still is how many there are."""
    for how in ["--quick"], []:
        rc, out = run(WYVEC, "run", HERE / "tests/property_count.wyv", *how); expect(rc == 0 and out == PROPERTY_COUNT, out)
PROPERTY_COUNT = """19 103 290 19
10 3210 changed more 3 9
2 5 2
2 5 2
1 1 7 q
o0 0 3
o1 1 3
o2 2 3
1 in h 2 6
"""

def together():
    """`self` can be in the array that a method changes, with a `strong` string and through several calls; and elsewhere, in another pool."""
    rc, out = run(WYVEC, "run", HERE / "tests/together.wyv"); expect(rc == 0 and out == TOGETHER, out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "t.wyv"; f.write_text(APART); rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "a\ninner 3\nlong enough 9\nlong enough 9\n", out)
TOGETHER = 'long enough 12345\nlong enough 12345\nlong enough 12345\nlong enough 12345\nlong enough 12345\nlong enough 12345\na\na\na\na\n'
APART = """@interface P : Struct
@property (strong) String *s;
- (void)f:(MutableArray<P> *)ps;
@end
@implementation P
- (void)f:(MutableArray<P> *)ps { ps[0].s = [String stringWithFormat:@"long enough %d", 9]; Log(@"%@", self.s); }
@end
int main(void) {
    P p = {@"a"}; MutableArray<P> *ps = [MutableArray array]; [ps addObject:p]; [p f:ps];
    @autoreleasepool { P in = {[String stringWithFormat:@"inner %d", 3]}; [in f:ps]; }
    Log(@"%@", ps[0].s);
    @autoreleasepool { MutableArray<P> *own = [MutableArray array]; [own addObject:p]; own[0].s = ps[0].s; Log(@"%@", own[0].s); }
    return 0;
}
"""

def tiny_literals():
    """Tiny numbers are rounded once, as those that are read while the program runs, and no exponent is too much."""
    tiny = ["4.e-39", "9.1e-42", "1.4e-45", "7.1e-46", "2.2250738585072011e-308", "8.44e-323", "2.5e-324", "1e-99999999999999999999", "0e99999999999999999999"]
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "l.wyv"
        f.write_text("int main(void) {\n" + "".join(f'    Log(@"%d%d", {x} == [@"{x}" doubleValue], {x}f == (float)[@"{x}" doubleValue]);\n' for x in tiny) + "    return 0;\n}\n")
        rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "11\n" * len(tiny), out)
        for x, says in [("1e99999999999999999999", "a `double`"), ("1e99999999999999999999f", "a 32-bit float"), ("1.7976931348623159e308", "a `double`"), ("3.4028236e38f", "a 32-bit float")]:
            f.write_text(f"int main(void) {{ Log(@\"%f\", {x}); return 0; }}\n")
            rc, out = run(WYVEC, "check", f); expect(rc == 1 and f"does not fit {says}" in out, out)

def loop_metadata():
    """LLVM 24 refuses `!{!"llvm.loop.vectorize.enable", i1 true}`; the name alone suits every version."""
    rc, ir = run(WYVEC, "build", EX / "saxpy.wyv"); expect(rc == 0, ir)
    expect('!{!"llvm.loop.vectorize.enable"}' in ir and 'enable", i1' not in ir, ir)

def evidence_validated():
    """validation.json counts only for the very files it is about, and a refusal is a failure."""
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); v = d / "validation.json"
        def go(kernel=None, exact={}, **change):
            if kernel is not None:
                sha = lambda f: {"sha256": hashlib.sha256((d / f).read_bytes()).hexdigest()}
                v.write_text(json.dumps({"ir": sha("kernels.ll"), "object": sha("kernels.o"), "kernels": {"Saxpy_saxpy_x_y_count_": {"obj": kernel, "exact-obj": exact}}, **change}))
            rc, out = run(WYVEC, "evidence", EX / "saxpy.wyv", "-o", d)
            f = d / "evidence.json"
            return rc, out, json.loads(f.read_text()) if f.exists() else None
        rc, out, e = go(); expect(rc == 0 and e["totals"]["validated"] == 0, out)
        rc, out, e = go({"correct": [0, 33], "undecided": [67]}); expect(rc == 0 and e["totals"]["validated"] == 1, out)
        claims = e["kernels"][0]["claims"]
        expect(any(c["status"] == "validated" and "lengths 0, 33," in c["claim"] and "rounding is not" in c["claim"] for c in claims), str(claims))
        expect(any(c["status"] == "open" and "lengths 67," in c["claim"] for c in claims), str(claims))
        expect(any("LLVM preserves" in c["claim"] and c["status"] == "open" for c in e["module"]))
        rc, out, e = go({"correct": [0], "refused": [33]}); expect(rc == 1 and e["totals"]["failed"] == 1, out)
        rc, out, e = go({"correct": [0]}, {"correct": [1], "undecided": [3]}); expect(rc == 0 and e["totals"]["validated"] == 2, out)
        expect(any("lengths 1," in c["claim"] and "rounding and all" in c["claim"] for c in e["kernels"][0]["claims"]), str(e["kernels"][0]["claims"]))
        rc, out, e = go({"correct": [0]}, {"refused": [1]}); expect(rc == 1 and e["totals"]["failed"] == 1, out)
        for part in ("ir", "object"):
            rc, out, e = go({"correct": [0]}, **{part: {"sha256": "0" * 64}})
            expect(rc == 0 and e["totals"]["validated"] == 0 and "other files" in out, out)
        v.write_text("{"); rc, out, e = go(); expect(rc == 1 and e is None and "cannot read" in out, out)

def evidence_failure():
    """A compiler that fails leaves no evidence behind, not even old evidence."""
    with tempfile.TemporaryDirectory() as d:
        (Path(d) / "evidence.json").write_text("stale")
        p = subprocess.run([str(WYVEC), "evidence", str(EX / "saxpy.wyv"), "-o", d], capture_output=True,
                           text=True, env={**os.environ, "WYVE_CLANG": "false"}, timeout=60)
        expect(p.returncode == 1 and not (Path(d) / "evidence.json").exists(), p.stdout + p.stderr)

def false_noalias():
    """Overlapping runs have to be real: a `noalias` nobody promised must show."""
    f = HERE / "tests/overlap.wyv"
    _, ir = run(WYVEC, "build", f)
    expect(ir.count("ptr nocapture") == 3, ir)
    with tempfile.TemporaryDirectory() as d:
        bad = Path(d) / "bad.ll"; bad.write_text(ir.replace("ptr nocapture", "ptr noalias nocapture"))
        rc, out = run(WYVEC, "oracle", f, "--ir", bad)
        expect(rc == 1 and "overlapping" in out, out)

def frees_everywhere():
    """Every way out of a function frees each of its buffers."""
    _, ir = run(WYVEC, "build", HERE / "tests/buffers.wyv")
    seen = 0
    for body in re.findall(r"^define .*?^}", ir, re.S | re.M):
        owned = re.findall(r"%(\S+) = call ptr @calloc", body)
        for before in re.split(r"\n  ret ", body)[:-1]:
            tail = before.splitlines()[-len(owned):] if owned else []
            expect(sorted(tail) == sorted(f"  call void @free(ptr %{b})" for b in owned), body)
            seen += len(owned)
    expect(seen > 5)

def asked_first():
    """To ask whether something can be read takes nothing out of it: a pipe has its first letter only once."""
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"; f.write_text("""int main(int argc, char **argv) {
    String *path = ProcessInfo.arguments[1]; BOOL can = [File isReadableFileAtPath:path]; Result<String *> *all = [String stringWithContentsOfFile:path];
    Log(@"%d %d %@", can, all.ok, all.ok ? all.value : @"-"); return 0;
}
"""); rc, out = run(WYVEC, "exe", f, "-o", Path(d) / "a"); expect(rc == 0, out)
        said = lambda how: subprocess.run(["bash", "-c", how], cwd=d, capture_output=True, text=True, timeout=30).stdout
        expect(said("./a <(printf '{abc}')") == "1 1 {abc}\n", said("./a <(printf '{abc}')"))
        expect(said("./a .; ./a none; printf x > one; ./a one") == "0 0 -\n0 0 -\n1 1 x\n", "a folder, nothing, and a file")

def files():
    """Files, standard input and arguments: against Python, and where things go wrong."""
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); exe = d / "p"
        # in one piece, and with each function compiled by itself
        for piece in ("", "1"):
            rc, out = run(WYVEC, "exe", HERE / "tests/files.wyv", "-o", exe, env={"WYVE_PIECE": piece} if piece else {}); expect(rc == 0, out)
            def go(*a, stdin=b"", cwd=d):
                p = subprocess.run([str(exe), *a], input=stdin, capture_output=True, timeout=60, cwd=cwd); return p.returncode, p.stdout, p.stderr
            for size in (0, 1, 127, 65535, 65536, 65537, 3000001):
                data = bytes((i * i + 7 * i) % 251 for i in range(size)); (d / "in").write_bytes(data)
                rc, out, _ = go("copy", "in", "out")
                expect(rc == 0 and out == b"%d bytes, %d lines\n" % (size, data.count(b"\n")) and (d / "out").read_bytes() == data, (size, rc, out))
            # what has no size to ask for: a pipe with a name
            os.mkfifo(d / "pipe") if not (d / "pipe").exists() else None
            # one writer at a time: a second that opens it early is read as part of the first
            for sent in (b"one\n", b"t" * 200000):
                writer = threading.Thread(target=(d / "pipe").write_bytes, args=(sent,)); writer.start()
                rc, out, _ = go("open", "pipe"); writer.join(); expect(rc == 0 and out == sent + b"\n", (len(out), out[:50]))
            # what is not there, is a folder, may not be read, or has no such name
            (d / "folder").mkdir(exist_ok=True); (d / "secret").exists() or (d / "secret").write_text("x"); (d / "secret").chmod(0)
            for bad in ("none", "folder", "", "x" * 5000) + (("secret",) if os.getuid() else ()):
                rc, out, _ = go("copy", bad, "out"); expect(rc == 1 and out.startswith(b"cannot read"), (bad[:9], rc, out))
                rc, out, err = go("open", bad); expect(rc == 5 and err == b"" and out == b"", (bad[:9], rc, out, err))
            rc, out, _ = go("copy", "in", "folder"); expect(rc == 2 and out.endswith(b"cannot write folder\n"), out)
            # what was printed is in the file before what is written there by name
            (d / "log").write_bytes(b"")
            with open(d / "log", "ab") as log: expect(subprocess.run([str(exe), "append", "log", "added "], stdout=log, cwd=d, timeout=60).returncode == 0)
            expect((d / "log").read_bytes() == b"one added two\n", (d / "log").read_bytes())
            expect(go("append", "new", "x")[0] == 0 and (d / "new").read_bytes() == b"x" and go("append", "folder", "x")[0] == 3); (d / "new").unlink()
            # input: a line at a time, answered before the next one is there
            p = subprocess.Popen([str(exe), "numbers"], stdin=subprocess.PIPE, stdout=subprocess.PIPE)
            for n, want in ((4, b"4\n"), (38, b"42\n")): p.stdin.write(b"%d\n" % n); p.stdin.flush(); expect(p.stdout.readline() == want)
            p.stdin.close(); expect(p.wait(30) == 0)
            for text_ in (b"", b"\n", b"no end", b"a\nb\n\nc", b"l" * 1000 + b"\n" + b"r" * 100000):
                first, rest = (text_[:text_.index(b"\n") + 1], text_[text_.index(b"\n") + 1:]) if b"\n" in text_ else (text_, b"")
                rc, out, _ = go("input", stdin=text_); expect(rc == 0 and out == b"%d|%s|0" % (len(first), rest), (text_[:20], out[:50]))
            expect(go()[:2] == (9, b"what?\n")); expect(go("a", "", "b c", "波")[1] == "[a][][b c][波]".encode())
            rc, out, err = go("copy", "in"); expect(rc not in (0, 1) and b"cannot find that argument" in err, (rc, err))
        rc, out = run(WYVEC, "oracle", HERE / "tests/files.wyv", env={"WYVE_OWN": "1"}); expect(rc == 0 and "not run" in out, out)

def syntax():
    """Arrays of strings. The other new forms are held against C, by `syntax.wyv: as in C`."""
    text = """9 the the-quick-brown-fox-jumps-over-the-lazy-dog
brown, dog, fox, jumps, lazy, over, quick, the, zebra (53)
010000000
brown:5 dog:3 fox:3 jumps:5 lazy:4 over:4 quick:5 the:3 zebra:5 
[a][b,][c,] 3 1 1
80213 2 0 29
12534 5 111 5
"""
    rc, out = run(WYVEC, "run", HERE / "tests/syntax.wyv"); expect(rc == 0 and out == text, out)
    # splitting, sorting and joining, against Python
    import random
    r = random.Random(3)
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); source = """@interface S
+ (void)run:(String)text by:(String)by;
@end
@implementation S
+ (void)run:(String)text by:(String)by
{
    MutableArray<String> *parts = [text componentsSeparatedByString:by];
    Log(@"%zu", parts.count);
    Log(@"%@", [parts componentsJoinedByString:@"|"]);
    [parts sort];
    Log(@"%@", [parts componentsJoinedByString:@"|"]);
}
@end
"""
        cases = [("".join(r.choice("ab,;") for _ in range(r.randrange(40))), r.choice([",", ";", "ab", ",,", "aba", "z"])) for _ in range(300)]
        (d / "s.wyv").write_text(source + "int main(void) { " + " ".join(f'[S run:@"{a}" by:@"{b}"];' for a, b in cases) + " return 0; }\n")
        want = "".join(f"{len(p)}\n{'|'.join(p)}\n{'|'.join(sorted(p))}\n" for p in (a.split(b) for a, b in cases))
        rc, out = run(WYVEC, "run", d / "s.wyv"); expect(rc == 0 and out == want, out[:300])

def literals():
    rc, out = run(WYVEC, "run", HERE / "tests/literals.wyv")
    expect(rc == 0 and out == "Tokyo Osaka 京都 3\nTokyo,a,b 3\ntea=2.50 rice=3.25 milk=2.00 3\n3180 30 3 2 0 0\n"
           "2 3 5 7 11 13 17 19 23 29 31 37 41 43 47 12 5 28\n2 3 0\n47 3\n", out)
    # a line more above changes nothing but line numbers, so what was compiled is used again
    with tempfile.TemporaryDirectory() as d:
        text = (HERE / "tests/syntax.wyv").read_text(); ll = []
        for t in (text, "\n\n" + text): (Path(d) / "a.wyv").write_text(t); ll.append(run(WYVEC, "build", Path(d) / "a.wyv")[1])
        expect(ll[0] == ll[1], "line numbers are in the code")

def blocks():
    rc, out = run(WYVEC, "run", HERE / "tests/blocks.wyv")
    balls = sorted(((i * 7 % 5, i * 13 % 11) for i in range(40)), key=lambda b: (-b[1], b[0]))
    expect(rc == 0 and out == "".join(f"{v}/{k} " for k, v in balls) + "\n80 50 90 70 4 2\n<80 of 4><50 of 4><90 of 4><70 of 4>\n", out)

    # a count that runs behind the index of a loop over structs is told to LLVM, which drops its checks
    ll = run(WYVEC, "build", HERE / "tests/blocks.wyv")[1]
    part = next(f for f in ll.split("\ndefine ") if "@Wyve$Order_BallMost_" in f.split("(")[0])
    expect("call void @llvm.assume(" in part, "nothing is said about the count")
    # what compares one whole number of each is sorted by that; anything else is not
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for order, keyed in [("return a.k < b.k ? -1 : a.k > b.k ? 1 : 0;", True), ("return a.k * 2 + a.j > b.k * 2 + b.j ? -1 : a.k * 2 + a.j < b.k * 2 + b.j ? 1 : 0;", True),
                             ("int x = a.k & 7; int y = b.k & 7; return x < y ? -1 : x == y ? 0 : 1;", True), ("return a.k < b.j ? -1 : a.k > b.j ? 1 : 0;", False),
                             ("return a.k < b.k ? -1 : a.j > b.j ? 1 : 0;", False), ("return a.k < b.k ? -1 : 1;", False), ("return a.x < b.x ? -1 : a.x > b.x ? 1 : 0;", False),
                             ("return a.k + t < b.k + t ? -1 : a.k + t > b.k + t ? 1 : 0;", False), ("return a.k < a.k ? -1 : a.k > a.k ? 1 : 0;", False)]:
            f.write_text("typedef struct { int k; int j; float x; } P;\n@interface T\n@bounds(ps: n)\n+ (void)go:(P *)ps count:(UInteger)n with:(int)t;\n@end\n@implementation T\n"
                         "+ (void)go:(P *)ps count:(UInteger)n with:(int)t { [ps sortUsingComparator:^(P a, P b) { " + order + " }]; }\n@end\n")
            rc, ll = run(WYVEC, "build", f); expect(rc == 0 and ("PKeyed" in ll) == keyed, f"{order}: {ll[:200] if rc else keyed}")

SENT = """@interface Speaker : Struct
@property (nonatomic) float gain;
- (float)play:(float)x;
@end
@implementation Speaker
- (float)play:(float)x { return self.gain * x; }
@end
@interface Relay
+ (float)forward:(float (^)(Speaker))what to:(Speaker)to;
@end
@implementation Relay
+ (float)forward:(float (^)(Speaker))what to:(Speaker)to { return what(to); }
@end
@interface Bus
+ (float)both:(float)x left:(Speaker)left right:(Speaker)right;
@end
@implementation Bus
+ (float)both:(float)x left:(Speaker)left right:(Speaker)right {
    float (^what)(Speaker) = ^(Speaker to) { return [to play:x]; };
    return [Relay forward:what to:left] + [Relay forward:what to:right];
}
@end
"""

def made_for_blocks():
    """What is made for a block is not seen outside, so nothing of it stays once it is in place; pieces still find it in each other."""
    clang = os.environ.get("WYVE_CLANG", "clang")
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); f = d / "s.wyv"; f.write_text(SENT); ll = d / "s.ll"
        rc, out = run(WYVEC, "build", f, "-o", ll); expect(rc == 0, out)
        heads = re.findall(r"^define [^\n]*", ll.read_text(), re.M); made = [h for h in heads if "$" in h.split("(")[0]]
        expect(len(made) >= 2 and all(h.startswith("define internal ") for h in made), made)
        expect(sum(h.startswith("define internal ") for h in heads) == len(made), heads)
        rc, out = run(clang, "-O2", "-S", "-emit-llvm", "-Wno-override-module", "-o", "-", ll); expect(rc == 0, out)
        left = re.findall(r"^define [^@]*@([^(]*)\(", out, re.M); expect(sorted(left) == ["Bus_both_left_right_", "Speaker__play_"], left)
        # the oracle still calls each of them by itself, and `evidence` tries the very object that it hands out
        for more in ([], ["--ir", ll]): rc, out = run(WYVEC, "oracle", f, *more); expect(rc == 0, f"{more}: {out}")
        rc, out = run(WYVEC, "evidence", f, "-o", d / "out"); expect(rc == 0, out)
        f.write_text(SENT + 'int main(void) { Speaker a = {2.0f}; Speaker b = {3.0f}; Log(@"%.1f", [Bus both:4.0f left:a right:b]); return 0; }\n')
        for piece in ({}, {"WYVE_PIECE": "1", "WYVE_CACHE": ""}):
            exe = d / "s"; rc, out = run(WYVEC, "exe", f, "-o", exe, env=piece); expect(rc == 0, f"{piece}: {out}")
            rc, out = run(exe); expect(rc == 0 and out == "20.0\n", f"{piece}: {rc} {out}")

PLAYER = "@protocol Player\n- (float)play:(float)x;\n@end\n"
SPEAKER = "@interface Speaker : Struct <Player>\n@property float gain;\n@end\n@implementation Speaker\n- (float)play:(float)x { return x * _gain; }\n- (float)own { return 1; }\n@end\n"
def bus(body, ty="id<Player>"): return f"@interface Bus\n+ (float)send:(float)x to:({ty})to;\n@end\n@implementation Bus\n+ (float)send:(float)x to:({ty})to {{ {body} }}\n@end\n"
NO_PLAYERS = {
    "missing": (PLAYER + "@interface Speaker : Struct <Player>\n@property float gain;\n@end\n@implementation Speaker\n- (float)plays:(float)x { return x * _gain; }\n- (float)own { return 1; }\n@end\n" + bus("return [to play:x];"), 1, 'has no `- play:`'),
    "other type": (PLAYER + "@interface Speaker : Struct <Player>\n@property float gain;\n@end\n@implementation Speaker\n- (float)play:(int)x { return x * _gain; }\n- (float)own { return 1; }\n@end\n" + bus("return [to play:x];"), 1, 'with other types'),
    "returns other": (PLAYER + "@interface Speaker : Struct <Player>\n@property float gain;\n@end\n@implementation Speaker\n- (int)play:(float)x { return x * _gain; }\n- (float)own { return 1; }\n@end\n" + bus("return [to play:x];"), 1, 'with other types'),
    "not declared": (PLAYER + SPEAKER + bus("return [to own];"), 1, 'has no `- own`'),
    "not declared dot": (PLAYER + SPEAKER + bus("return to.own;"), 1, 'has no `- own`'),
    "field": (PLAYER + SPEAKER + bus("return to.gain;"), 1, 'has no `- gain`'),
    "field in block": (PLAYER + SPEAKER + bus("float (^f)(float) = ^(float y) { return to.gain; }; return f(x);"), 1, 'has no `- gain`'),
    "copy": (PLAYER + SPEAKER + bus("Speaker s = to; return 0;"), 1, 'all that is known of `to`'),
    "auto": (PLAYER + SPEAKER + bus("auto s = to; return 0;"), 1, 'all that is known of `to`'),
    "set": (PLAYER + SPEAKER + bus("to.gain = 2; return 0;"), 1, 'cannot be changed'),
    "does not name it": (PLAYER + SPEAKER + "typedef struct { float a; } T;\n" + bus("return [to play:x];") + "int main(void) { Speaker s = {2.0f}; T t = {1.0f}; [Bus send:1.0f to:t]; return 0; }\n", 1, '`T` does not say that it is a `Player`'),
    "number": (PLAYER + SPEAKER + bus("return [to play:x];") + "int main(void) { Speaker s = {2.0f}; [Bus send:1.0f to:3]; return 0; }\n", 1, 'a number is no `Player`'),
    "string": (PLAYER + SPEAKER + bus("return [to play:x];") + "int main(void) { Speaker s = {2.0f}; [Bus send:1.0f to:@\"a\"]; return 0; }\n", 1, '`String` does not say'),
    "several": (PLAYER + SPEAKER + bus("return [to play:x];") + "int main(void) { Speaker s = {2.0f}; MutableArray<Speaker> *a = [MutableArray array]; [Bus send:1.0f to:a]; return 0; }\n", 1, 'holds several'),
    "no such protocol": (SPEAKER + "int main(void) { Speaker s = {2.0f};  return 0; }\n", 1, 'there is no `@protocol Player`'),
    "no such protocol 2": ("@interface Speaker : Struct\n@property float gain;\n@end\n@implementation Speaker\n- (float)play:(float)x { return x * _gain; }\n- (float)own { return 1; }\n@end\n" + bus("return [to play:x];"), 1, 'there is no `@protocol Player`'),
    "no struct": (PLAYER + "@interface X <Player>\n@end\n", 1, 'only a struct or an object can be a `Player`'),
    "twice": (PLAYER + PLAYER + SPEAKER + bus("return [to play:x];"), 1, 'already defined'),
    "name of a struct": (PLAYER + "@interface Player : Struct \n@property float gain;\n@end\n@implementation Player\n- (float)play:(float)x { return x * _gain; }\n- (float)own { return 1; }\n@end\n", 1, 'already a protocol'),
    "variable": (PLAYER + SPEAKER + "int main(void) { Speaker s = {2.0f}; id<Player> p = s; return 0; }\n", 1, 'no object is a `Player`'),
    "array": (PLAYER + SPEAKER + "int main(void) { Speaker s = {2.0f}; MutableArray<id<Player>> *p = [MutableArray array]; return 0; }\n", 1, 'an `id<Player>` can be a parameter'),
    "star": (PLAYER + SPEAKER + bus("return 0;", "id<Player> *"), 1, 'has no `*`'),
    "two": (PLAYER + SPEAKER + bus("return 0;", "id<Player, Player>"), 3, 'more than one protocol'),
    "returned": (PLAYER + SPEAKER + "@interface Y\n+ (id<Player>)y;\n@end\n", 1, 'no object is a `Player`'),
    "property": (PLAYER + SPEAKER + "@interface Y : Struct\n@property id<Player> y;\n@end\n", 3, 'an `id<…>` in a struct'),
    "optional": ("@protocol Q\n@optional\n@property int x;\n@end\n", 3, 'a property that is `@optional`'),
    "plus": ("@protocol Q\n+ (void)x;\n@end\n", 3, '`+` method in a protocol'),
    "vectorize": ("@protocol Q\n@vectorize(require)\n- (void)x;\n@end\n", 1, 'is up to each type'),
    "mistake inside": (PLAYER + SPEAKER + bus("return y;") + "int main(void) { Speaker s = {2.0f};  return 0; }\n", 1, '`y` is not defined'),
    "other protocol": (PLAYER + "@protocol Q\n- (int)q;\n@end\n" + SPEAKER + "@interface Z\n+ (int)z:(id<Q>)a;\n@end\n@implementation Z\n+ (int)z:(id<Q>)a { return [a q]; }\n@end\n" + bus("return [Z z:to];") + "int main(void) { Speaker s = {2.0f};  return 0; }\n", 1, '`id<Player>` does not say that it is a `Q`'),
    "unused, no type": (PLAYER + bus("return [to nope];"), 1, 'has no `- nope`'),
    "not implemented": (PLAYER + SPEAKER + "@interface Bus\n+ (float)send:(float)x to:(id<Player>)to;\n@end\n@implementation Bus\n@end\nint main(void) { Speaker s = {2.0f};  return 0; }\n", 1, '`send:to:` is declared in @interface Bus but never implemented'),
    "bounds differ": ("@protocol Q\n@bounds(a: n)\n- (int)q:(const int *)a count:(UInteger)n and:(UInteger)m;\n@end\n@interface T : Struct <Q>\n@property int k;\n@bounds(a: m)\n- (int)q:(const int *)a count:(UInteger)n and:(UInteger)m;\n@end\n@implementation T\n- (int)q:(const int *)a count:(UInteger)n and:(UInteger)m { return 1; }\n@end\n", 1, 'with other promises'),
    'no property': ('@protocol Named\n@property (readonly) int id2;\n@end\n@interface S : Struct <Named>\n@property int k;\n@end\n@implementation S\n\n@end\nint main(void) { return 0; }\n', 1, 'has no `- id2`'),
    'other type': ('@protocol Named\n@property (readonly) int id2;\n@end\n@interface S : Struct <Named>\n@property float id2;\n@end\n@implementation S\n\n@end\nint main(void) { return 0; }\n', 1, 'has no `- id2`'),
    'readonly': ('@protocol Named\n@property int id2;\n@end\n@interface S : Struct <Named>\n@property (readonly) int id2;\n@end\n@implementation S\n\n@end\nint main(void) { return 0; }\n', 1, 'is `readonly`'),
    'no setter': ('@protocol Named\n@property int id2;\n@end\n@interface S : Struct <Named>\n@property int k;\n@end\n@implementation S\n- (int)id2 { return 1; }\n@end\nint main(void) { return 0; }\n', 1, 'has no `- setId2:`'),
    'struct in itself': ('@interface A : Struct\n@property int k;\n@property A a;\n@end\nint main(void) { A a = {1}; Log(@"%d", a.k); return 0; }\n', 1, 'a `A` cannot be inside itself: `A` has one as `a`'),
    'async struct in itself': ('@interface A : Struct\n@property A a;\n@end\n@interface T\n@async\n+ (A)of:(int)n;\n@end\n@implementation T\n+ (A)of:(int)n { A a; return a; }\n@end\nint main(void) { return 0; }\n', 1, 'a `A` cannot be inside itself: `A` has one as `a`'),
    'structs in each other': ('@interface A : Struct\n@property int k;\n@property B b;\n@end\n@interface B : Struct\n@property A a;\n@end\nint main(void) { A a = [A new]; Log(@"%d", a.k); return 0; }\n', 1, 'a `A` cannot be inside itself: `B` has one as `a`'),
    'circle': ('@protocol A <B>\n@end\n@protocol B <A>\n@end\n@interface S : Struct <A>\n@property int id2;\n@end\n@implementation S\n\n@end\nint main(void) { return 0; }\n', 1, 'takes in itself'),
    'no parent': ('@protocol A <Nope>\n@end\n@interface S : Struct <A>\n@property int id2;\n@end\n@implementation S\n\n@end\nint main(void) { return 0; }\n', 1, 'there is no `@protocol Nope`'),
    "parent's method": ('@protocol Named\n@property (readonly) int id2;\n@end\n@protocol B <Named>\n- (int)b;\n@end\n@interface S : Struct <B>\n@property int id2;\n@end\n@implementation S\n\n@end\nint main(void) { return 0; }\n', 1, 'has no `- b`'),
    'parents differ': ('@protocol Named\n@property (readonly) int id2;\n@end\n@protocol B <Named>\n- (float)id2;\n@end\n@interface S : Struct <B>\n@property int id2;\n@end\n@implementation S\n\n@end\nint main(void) { return 0; }\n', 1, 'with other types'),
    'category of none': ('@protocol Named\n@property (readonly) int id2;\n@end\n@interface X\n@end\n@implementation X\n@end\n@interface X (Y) <Named>\n@end\nint main(void) { return 0; }\n', 1, 'only a struct or an object can be a `Named`'),
    'array': ('@protocol A\n@property Array<int> *xs;\n@end\nint main(void) { return 0; }\n', 3, 'as a property in a protocol'),
    'getter': ('@protocol A\n@property (getter=isOn) BOOL on;\n@end\nint main(void) { return 0; }\n', 3, 'in a protocol'),
    'set it': ('@protocol Named\n@property int id2;\n@end\n@interface S : Struct <Named>\n@property int id2;\n@end\n@implementation S\n\n@end\n@interface T\n+ (void)t:(id<Named>)a;\n@end\n@implementation T\n+ (void)t:(id<Named>)a { a.id2 = 3; }\n@end\nint main(void) { return 0; }\n', 1, 'cannot be changed here'),
    'set by message': ('@protocol Named\n@property int id2;\n@end\n@interface S : Struct <Named>\n@property int id2;\n@end\n@implementation S\n\n@end\n@interface T\n+ (void)t:(id<Named>)a;\n@end\n@implementation T\n+ (void)t:(id<Named>)a { [a setId2:3]; }\n@end\nint main(void) { return 0; }\n', 1, 'has no `- setId2:`'),
    'twice': ('@protocol A\n@property int a;\n- (int)a;\n@end\nint main(void) { return 0; }\n', 1, 'is twice in the protocol'),
}
def protocols():
    """A method with an `id<Player>` is there for each type that is one; what it says is held to the protocol."""
    want = "8.0 4.5\n3.5 3.0\nspeaker\ntape\n3.0 3.0\n2.0\n1.0\n1.0 5.0\n12\n12.0 0.5\n3.5 3.5 2.5\n7.0\n"
    rc, out = run(WYVEC, "run", HERE / "tests/protocols.wyv"); expect(rc == 0 and out == want, out)
    rc, out = run(WYVEC, "run", HERE / "tests/protocols_more.wyv"); expect(rc == 0 and out == "left 4\n12.0\nside B 6\n5.5\ndot 3\n348\n", out)
    rc, out = run(WYVEC, "run", HERE / "tests/protocols_objects.wyv"); expect(rc == 0 and out == "15 200 6\n2 20\ndiesel\nelectric\nbadge\ndiesel\ncar\n335\n35\n3 50\n", out)
    clang = os.environ.get("WYVE_CLANG", "clang")
    with tempfile.TemporaryDirectory() as d:
        d = Path(d)
        rc, out = run(WYVEC, "exe", HERE / "tests/protocols.wyv", "-o", d / "p", env={"WYVE_PIECE": "1", "WYVE_CACHE": ""}); expect(rc == 0, out)
        rc, out = run(d / "p"); expect(rc == 0 and out == want, out)
        def refused(k):
            code, code_rc, says = NO_PLAYERS[k]; f = d / (re.sub(r"\W", "_", k) + ".wyv"); f.write_text(code)
            rc, out = run(WYVEC, "check", f); expect(rc == code_rc and says in out and "$" not in out, f"{k}: {rc} {out}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(refused, NO_PLAYERS))
        # no more is done than where each type is called by itself
        both = "@interface Both\n+ (float)of:(float)x a:(Speaker)a b:(Tape)b;\n@end\n@implementation Both\n+ (float)of:(float)x a:(Speaker)a b:(Tape)b { return CODE; }\n@end\n"
        tape = SPEAKER.replace("Speaker", "Tape").replace("x * _gain", "x + _gain"); bodies = []
        for code in ("[Bus send:x to:a] + [Bus send:x to:b]", "[a play:x] + [b play:x]"):
            f = d / "s.wyv"; f.write_text(PLAYER + SPEAKER + tape + bus("return [to play:x];") + both.replace("CODE", code))
            rc, out = run(WYVEC, "build", f, "-o", d / "s.ll"); expect(rc == 0, out)
            rc, out = run(clang, "-O2", "-S", "-emit-llvm", "-Wno-override-module", "-o", "-", d / "s.ll"); expect(rc == 0, out)
            left = re.findall(r"^define [^@]*@([^(]*)\(", out, re.M); expect(not [n for n in left if "$" in n], left)
            bodies.append(re.search(r"^define [^\n]*@Both_of_a_b_\(.*?^}", out, re.M | re.S)[0])
        expect("call" not in bodies[0] and re.sub(r"%[\w.]+", "%", bodies[0]) == re.sub(r"%[\w.]+", "%", bodies[1]), "\n".join(bodies))
        # the protocol and what uses it in one file, the type in another
        (d / "bus.wyv").write_text(PLAYER + bus("return [to play:x];"))
        f = d / "main.wyv"; f.write_text('#import "bus.wyv"\n' + SPEAKER + 'int main(void) { Speaker s = {2.0f}; Log(@"%.1f", [Bus send:4.0f to:s]); return 0; }\n')
        rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "8.0\n", out)
        rc, out = run(WYVEC, "header", f); expect(rc == 0 and "Speaker__play_(" in out and "Bus_" not in out, out)
        # and in a package, under another name here
        for n in ("lib", "app"): (d / n).mkdir()
        (d / "lib/Package.wyv").write_text('@package Sound from:@"github.com/you/sound"\n@end\n'); (d / "lib/Bus.wyv").write_text(PLAYER + tape + bus("return [to play:x];"))
        (d / "app/Package.wyv").write_text('@package App from:@"github.com/you/app"\n@requires Sound at:@"../lib"\n@end\n')
        f = d / "app/main.wyv"; f.write_text("@import Sound (Player as Loud);\n" + SPEAKER.replace("Speaker", "My_Speaker").replace("<Player>", "<Loud>")
            + 'int main(void) { My_Speaker s = {2.0f}; Tape t = {1.0f}; Log(@"%.1f %.1f", [Bus send:4.0f to:s], [Bus send:4.0f to:t]); return 0; }\n')
        rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "8.0 5.0\n", out)

def passing():
    rc, out = run(WYVEC, "run", HERE / "tests/passing.wyv")
    expect(rc == 0 and out.endswith("the=9 very=3 wall=3 while=3 with=3 | 3 19 19\n66905 958677 4343188 49\n"), out)
    with tempfile.TemporaryDirectory() as d:
        # the callers of the other module's functions, each compiled by itself
        rc, out = run(WYVEC, "exe", HERE / "tests/passing.wyv", "-o", Path(d) / "p", env={"WYVE_PIECE": "1"}); expect(rc == 0, out)
        rc, out = run(Path(d) / "p"); expect(rc == 0 and out.endswith("66905 958677 4343188 49\n"), out)
        f = Path(d) / "f.wyv"; f.write_text(grown("[T add:xs]; [T both:xs and:ys]; Log(@\"%zu %zu\", xs.count, ys.count);", "MutableArray<double> *ys = [MutableArray<double> array]; [T add:ys];"))
        rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "2 1\n", out)

def returning():
    rc, out = run(WYVEC, "run", HERE / "tests/returning.wyv")
    expect(rc == 0 and out == "20 14.0 14\n0 1 2 2 3 4 4 5 6 6 7 8 8 9 10 10 11 12 12 13 6.0\n", out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for code, want in RETURNED:
            f.write_text(BOX + "+ (int)g { " + code + " }\n@end\nint main(void) { Log(@\"%d\", [T g]); return 0; }\n")
            rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == want, f"{code}: {out[:300]}")

NAMED = '3 [Ann|Lee] red 3\n9 [波|] red 3\n0 [No|Body] blue 2\n2 [No|Body] odd 2\n2 [No|Body] even 2\n3 [Ann|Lee] red 3\n9 [Twin|] red 4\n2 [No|Body] even 2\n70 144\nBea ee Bea Lee Ann\nred red 1\nZed 3\nLee\ne 1\nLee!\nBea!\nLee!\nLee Lee\nblue/No\neven/No\neven/No\nodd/No\nred/Ann\nred/Ann\nred/Twin\nred/波\nTwin 9\n[] 0\ngold red 波\nred 24\neven 4\nodd 2\nblue 0\nred 3.0\nAnn,Ann,No,No,No,No,Twin,波 Ann\nTwinred red\n波red red\nAnnred red\n1 Bea ee\n'
# so many parts, as each of these is a program that is compiled
NAMED_PARTS = 8
CHANCE_PARTS = 4

def named_by_chance(k):
    sys.path.insert(0, str(HERE / "tests")); from random_named import program
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for seed in range(k, 40, NAMED_PARTS):
            text, want = program(seed); f.write_text(text)
            rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == want, f"seed {seed}: {out[:600]}")

def strings_passed_on():
    """A loop that only reads the strings of its elements, and passes them on, takes no memory for them."""
    src = """typedef struct { int kind; String *text; } Tok;
@interface T
+ (BOOL)has:(String *)word;
+ (int)uses:(Array<Tok> *)ts;
@end
@implementation T
+ (BOOL)has:(String *)word { return [word isEqualToString:@"x"]; }
+ (int)uses:(Array<Tok> *)ts
{
    int n = 0;
    for (Tok t in ts) { n += t.kind; if (t.kind == 1 && [T has:t.text]) { return -1; } }
    return n;
}
@end
int main(void)
{
    MutableArray<Tok> *ts = [MutableArray array]; for (int i = 0; i < 1000; i++) { [ts addObject:(Tok){i % 2, @"some longer text for this"}]; }
    int n = 0; for (int i = 0; i < 8000; i++) { n += [T uses:ts]; }
    Log(@"%d", n); return 0;
}
"""
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"; f.write_text(src); rc, out = run(WYVEC, "exe", f, "-o", f"{d}/a"); expect(rc == 0, out)
        # a copy of each string would come to 100 MB and more
        status, most, out = most_of(f"{d}/a"); expect(status == 0 and out == "4000000\n" and most < 20, (status, out, f"{most:.0f} MB"))

def named_uses(k):
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for code, want in WITH_NAME[k::NAMED_PARTS]:
            f.write_text("typedef struct { String name; int n; } P;\nint main(void)\n{\n    @autoreleasepool { P p = {@\"abc\", 1}; " + code + " }\n    return 0;\n}\n")
            rc, out = run(WYVEC, "run", f); expect((rc != 0 and want[1:] in out) if want.startswith("!") else (rc == 0 and out == want), f"{code}: {out[:400]}")

def named():
    for env in ({}, PIECES):
        rc, out = run(WYVEC, "run", HERE / "tests/named.wyv", env=env); expect(rc == 0 and out == NAMED, out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        f.write_text('typedef struct { String name; int n; } P;\nint main(void)\n{\n    int first[2]; first[0] = 4; P p = {@"abc", 1}; @autoreleasepool { P q = p; q.name = @"d"; p.n += first[0]; }\n    p.name = [p.name stringByAppendingString:@"!"];\n    Log(@"%@ %d", p.name, p.n);\n    return 0;\n}\n')
        rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "abc! 5\n", out)      # `main` needs no pool for it
        # sorted by name: short ones, long ones, with one start, with zeros and other bytes, and in order already
        r = random.Random(5)
        exe = Path(d) / "sort"; f.write_text(SORT_NAMES); rc, out = run(WYVEC, "exe", f, "-o", exe); expect(rc == 0, out)
        for n in (0, 1, 24, 25, 26, 64, 300, 3000):
            for least, most, start, letters in ((0, 6, b"", b"ab\x00\xff"), (1, 12, b"", b"abcdefghijklmnop\xe6"), (20, 40, b"", b"abcdefgh"), (0, 9, b"customer-", b"xyz"), (3, 3, b"", bytes(range(97, 123)))):
                names = [start + bytes(r.choice(letters) for _ in range(r.randint(least, most))) for _ in range(n)]
                if r.random() < .2: names.sort()
                (Path(d) / "in").write_bytes(b"".join(x + b"\n" for x in names))
                p = subprocess.run([exe, Path(d) / "in"], capture_output=True, timeout=60)
                want = b"".join(x + b" %d\n" % i for x, i in sorted(((x, i) for i, x in enumerate(names)), key=lambda e: e[0]))
                expect(p.returncode == 0 and p.stdout == want, f"{n} names of {least} to {most} after {start}: {p.stderr[:200]}")
SORT_NAMES = """typedef struct { int n; String name; } P;
int main(void)
{
    @autoreleasepool {
        String text = [[String stringWithContentsOfFile:[ProcessInfo argumentAtIndex:1]] valueOr:@""];
        MutableArray<P> *ps = [MutableArray<P> array];
        UInteger start = 0;
        for (UInteger i = 0; i < text.length; i++) {
            if (text[i] == '\\n') { [ps addObject:(P){(int)ps.count, [text substringFrom:start length:i - start]}]; start = i + 1; }
        }
        [ps sortUsingComparator:^(P a, P b) { return [a.name compare:b.name]; }];
        for (P p in ps) { Log(@"%@ %d", p.name, p.n); }
    }
    return 0;
}
"""
# what is done with `p`, and what it prints, or `!` and what it says instead
WITH_NAME = [('Log(@"%c%c", p.name[0], p.name[2]);', "ac\n"), ('UInteger i = 3; Log(@"%c", p.name[i]);', "!stopped by one of its run-time checks"),
    ('p.name = @""; Log(@"[%@] %zu", p.name, p.name.length);', "[] 0\n"), ('p.name = [p.name substringFrom:1 length:1]; Log(@"%@", p.name);', "b\n"), ('p.name = [p.name substringFrom:1 length:3];', "!stopped by"),
    ('while (p.name.length < 9) { p.name = [p.name stringByAppendingString:p.name]; } Log(@"%@", p.name);', "abcabcabcabc\n"),
    ('P *q = p;', "!error"), ('p.name += @"b";', "!a string has no `+`"), ('p.name = 5;', "!a string is needed here"), ('P q = {3, 1};', "!a string is needed here"), ('int k = p.name;', "!a string"), ('if (p.name == p.name) { }', "!a string"),
    ('p.name.length = 3;', "!the length of a string"), ('@autoreleasepool { p.name = @"b"; } Log(@"%@", p.name);', "b\n"), ('@autoreleasepool { P q = p; q.name = @"b"; p.n = q.n + 1; Log(@"%@ %@ %d", p.name, q.name, p.n); }', "abc b 2\n"),
    ('MutableDictionary<int> *d = [MutableDictionary<int> dictionary]; d[p.name] = 4; d[p.name] += p.n; Log(@"%d", d[p.name]);', "5\n")]

TABLES = '3 16.75 1 0\n[] 0.0 0 0.0 3\nred: red! 5.00 -2..4 3\nblue: blue! 2.25 -2..4 20\ngreen: green! 10.00 -1..2 1\npink: Pink 0.00 0..0 0\ncopy: copy 4.50 7..8 2\nblue copy green pink red 1.67\n1 1 0 []\n34|12,34|  1|,34 |1\n<12><34>\n'
def tables():
    for env in ({}, PIECES):
        rc, out = run(WYVEC, "run", HERE / "tests/tables.wyv", env=env); expect(rc == 0 and out == TABLES, out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for code, want in WITH_TABLE:
            f.write_text("@interface P : Struct\n@property int n;\n@property String s;\n- (int)next;\n- (int)twice;\n@end\n@implementation P\n- (int)next { self.n++; return self.n; }\n- (int)twice { return self.n * 2; }\n@end\nint main(void)\n{\n    MutableDictionary<P> *d = [MutableDictionary<P> dictionary]; d[@\"a\"].n = 4;\n    " + code + "\n    return 0;\n}\n")
            rc, out = run(WYVEC, "run", f); expect((rc != 0 and want[1:] in out) if want.startswith("!") else (rc == 0 and out == want), f"{code}: {out[:400]}")
WITH_TABLE = [('Log(@"%d %d %zu", [d[@"a"] twice], [d[@"b"] twice], d.count);', "8 0 1\n"), ('BOOL b = d.count > 9 && [d[@"a"] next] == 1;', "!in a statement of its own"), ('[d[@"b"] next]; Log(@"%d %zu", d[@"b"].n, d.count);', "1 2\n"),
    ('d[@"a"] += 1;', "!has no `+`"), ('d[@"a"].s += @"x";', "!a string has no `+`"), ('d[@"a"].m = 1;', "!no field `m`"), ('d[@"a"] = 3;', "!error"), ('d[@"a"].n = @"x";', "!error"), ('d[@"b"].n = (int)d.count; Log(@"%d", d[@"b"].n);', "1\n"),
    ('d[@"b"].n = 3; for (String key in d) { Print(@"%@=%d ", key, d[key].n); } Log(@"");', "a=4 b=3 \n"),
    ('Array<UInteger> *o = [d indexesSortedByValue];', "!no order of their own"), ('d[d[@"a"].s].n = d[@"a"].n + d[@"zz"].n; Log(@"%d %d", d[@""].n, [d containsKey:@"zz"]);', "4 0\n"),
    ('d[@"a"] = d[@"none"]; Log(@"%d", d[@"a"].n);', "0\n"), ('@autoreleasepool { d[@"new"].n = 1; } Log(@"%d", d[@"new"].n);', "1\n"), ('Log(@"%d %.1f %d", [@" \t-12x" intValue], [@"  2.5" doubleValue], [@"" intValue]);', "-12 2.5 0\n"),
    ('Log(@"%@", [@"abc" substringToIndex:4]);', "!stopped by"), ('Log(@"%@", [@"abc" substringFromIndex:4]);', "!stopped by"), ('Log(@"[%@][%@][%@]", [@"abc" substringFromIndex:3], [@" \\t\\n" stringByTrimmingWhitespace], [@"a b" stringByTrimmingWhitespace]);', "[][][a b]\n"),
    ('Log(@"%zu %d", [@"abc" substringToIndex:2].length, [@"a=5" substringFromIndex:2].length == 1);', "2 1\n"), ('for (String x in [@"" componentsSeparatedByString:@","]) { Print(@"<%@>", x); } Log(@"");', "<>\n")]

VARIABLES = 'a\nbcd 3 c\ncdbcd bcd\ncdbcd-5\nnone\nthe longest xxx plus minus zero\nbin file 3 0\np99 new\np99? p99?! p99? \nhi\n'
def integers():
    # the names for whole numbers that stand for another mix with it, and a message uses one name
    rc, out = run(WYVEC, "run", HERE / "tests/integers.wyv"); expect(rc == 0 and out == "-14 8 7\n4 -3 2\n", out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for code, want in [("int a = 1; UInteger b = a;", "UInteger is needed here"), ("Integer a = 1; UInteger b = a;", "UInteger is needed here"),
                           ("Int32 a = 2147483648;", "int"), ("int UInteger = 1;", "UInt64")]:
            f.write_text("int main(void) { " + code + " return 0; }\n")
            rc, out = run(WYVEC, "check", f); expect(rc == 1 and want in out, code + ": " + out)

def exponential():
    rc, out = run(WYVEC, "run", HERE / "tests/exp.wyv"); expect(rc == 0 and out == "1.0000 2.7183 0.0821\n", out)
    rc, out = run(WYVEC, "run", EX / "sigmoid.wyv"); expect(rc == 0 and "honored by LLVM: width 8" in out and "0.5 0.622459 0.731059 0.817574" in out, out)
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); rc, out = run(WYVEC, "lib", HERE / "tests/exp.wyv", "-o", d / "a.o"); expect(rc == 0, out)
        # a kernel and a function agree in every bit; neither is far from what C's exp of a double says
        (d / "m.c").write_text("""#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
void Exp_all_into_count_(const float*, float*, size_t); float Exp_one_(float);
int main(void) { static float x[4096], y[4096]; double worst = 0;
  for (uint64_t u = 0; u <= 0xffffffffull;) { int k = 0; for (; k < 4096 && u <= 0xffffffffull; u += 997) { uint32_t v = u; memcpy(&x[k++], &v, 4); }
    Exp_all_into_count_(x, y, k);
    for (int i = 0; i < k; i++) { float o = Exp_one_(x[i]); if (x[i] != x[i]) { if (y[i] == y[i] || o == o) return 1; continue; }
      if (memcmp(&o, &y[i], 4)) return 2; double e = exp(x[i]); float f = (float)e; if (isinf(f) || f == 0) { if (y[i] != f) return 3; continue; }
      int ex; frexp(e, &ex); if (ex < -125) ex = -125; double off = fabs(y[i] - e) / ldexp(1, ex - 24); if (off > worst) worst = off; } }
  printf("%.2f\\n", worst); return worst < 1.7 ? 0 : 4; }\n""")
        rc, out = run("clang", "-O2", "-o", d / "m", d / "m.c", d / "a.o", "-lm"); expect(rc == 0, out)
        rc, out = run(d / "m"); expect(rc == 0, f"{rc}: {out}")
        kernel = lambda body: "@interface T\n@vectorize(require)\n+ (void)f:(const float *restrict)x y:(float *restrict)y count:(UInteger)n;\n@end\n@implementation T\n+ (void)f:(const float *restrict)x y:(float *restrict)y count:(UInteger)n { for (UInteger i = 0; i < n; i++) { " + body + " } }\n@end\n"
        for code, want in [(kernel("float e = x[i]; float d = e * e; y[i] = d + e;"), None), (kernel("float e = 2.0f; y[i] = x[i]; y[i] += e;"), None),
                           (kernel("float e = x[i]; y[i] = 1.0f; y[i] = e;"), "apply to kernels"), (kernel("float e = x[i]; e = 1.0f; y[i] = e;"), "apply to kernels"),
                           (kernel("y[i] = exp(x[i], 1.0f);"), "`exp` takes one number"), (kernel("y[i] = tanh(x[i]);"), "apply to kernels"), (kernel("y[i] = cosh(x[i]);"), "apply to kernels"), (kernel("y[i] = lgamma(x[i]);"), "`lgamma` is not a block"),
                           ("int main(void) { double (^f)(double) = ^(double x) { return sin(x) * 2.0; }; Log(@\"%.3f %.3f\", f(1.0), [Math exp:1.0f]); return 0; }\n", None),
                           ("int main(void) { double d = exp(1.0); Log(@\"%.4f %.3f\", d, pow(2, 0.5)); return 0; }\n", None)]:
            (d / "b.wyv").write_text(code); rc, out = run(WYVEC, "check", d / "b.wyv"); expect((rc == 0) if want is None else (rc != 0 and want in out), code + out)

def in_lanes():
    """The order of the sums is the one that is written down, for any length, and there is a loop on vectors."""
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); text = (EX / "reduce.wyv").read_text()
        for lanes, change in [(64, ""), (8, "width: 4, interleave: 2"), (1, "width: 1, interleave: 1"), (256, "width: 64, interleave: 4")]:
            (d / "a.wyv").write_text(text.replace("width: 16, interleave: 4", change) if change else text)
            rc, out = run(WYVEC, "lib", d / "a.wyv", "-o", d / "a.o"); expect(rc == 0, out)
            (d / "m.c").write_text("#include <stddef.h>\n#include <string.h>\nfloat Reduce_sum_count_(const float*, size_t);\n#define L " + str(lanes) + """
float order(const float* x, size_t n) { float s[L] = {0}, r = 0; size_t i = 0; for (; n - i >= L; i += L) for (int j = 0; j < L; j++) s[j] += x[i + j];
  for (int h = L / 2; h; h /= 2) for (int j = 0; j < h; j++) s[j] += s[j + h]; r += s[0]; for (; i < n; i++) r += x[i]; return r; }
int main(void) { static float x[1100]; unsigned h = 7; for (int i = 0; i < 1100; i++) { h = h * 1103515245 + 12345; x[i] = (float)(int)h * (i % 7 ? 1e-9f : 1e3f); }
  for (size_t n = 0; n < 1000; n++) { float a = Reduce_sum_count_(x + n % 5, n), b = order(x + n % 5, n); if (memcmp(&a, &b, 4)) return 1; } return 0; }\n""")
            rc, out = run("clang", "-O1", "-ffp-contract=off", "-o", d / "m", d / "m.c", d / "a.o"); expect(rc == 0, out)
            rc, out = run(d / "m"); expect(rc == 0, f"{lanes} lanes: another order")
        rc, out = run(WYVEC, "why", EX / "reduce.wyv"); expect("loops on vectors" in out, out)
        for old, new, want in [("acc += x[i]", "acc = x[i]", "has none"), ("acc += x[i]", "acc += x[i] * acc", "has none"), ("reassoc)", "fast)", "@fp(fast)"), ("i = 0; i < n", "i = 1; i < n", "does not go from 0"), ("width: 16", "width: 1024", "at most 1024")]:
            expect(old in text, old); (d / "b.wyv").write_text(text.replace(old, new)); rc, out = run(WYVEC, "check", d / "b.wyv"); expect(rc != 0 and want in out, out)

def aligned():
    text = (EX / "align.wyv").read_text()
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); (d / "a.wyv").write_text(text)
        rc, out = run(WYVEC, "header", d / "a.wyv"); expect(rc == 0 and "`x` has to begin at a multiple of 64 bytes, or the call traps." in out, out)
        rc, out = run(WYVEC, "lib", d / "a.wyv", "-o", d / "a.o"); expect(rc == 0, out)
        # both where they should be; then each a little further on
        (d / "m.c").write_text("#include <stddef.h>\n#include <stdlib.h>\nvoid Align_scale_x_dst_count_(float, const float*, float*, size_t);\n"
            "int main(int argc, char** argv) { static _Alignas(64) float x[128], y[128]; for (int i = 0; i < 128; i++) x[i] = i;\n"
            " int a = atoi(argv[1]), b = atoi(argv[2]); Align_scale_x_dst_count_(2.0f, x + a, y + b, 100); return y[b + 50] == 2.0f * (a + 50) && y[b + 100] == 0 ? 0 : 9; }\n")
        rc, out = run("clang", "-O2", "-o", d / "m", d / "m.c", d / "a.o"); expect(rc == 0, out)
        for a, b, fine in [(0, 0, True), (16, 0, True), (0, 16, True), (1, 0, False), (0, 1, False), (8, 8, False), (4, 12, False)]:
            rc, out = run(d / "m", str(a), str(b)); expect((rc == 0) if fine else rc not in (0, 9), f"{a} {b}: {rc}")
        for old, new, want in [("@align(x: 64", "@align(x: 48", "power of two"), ("@align(x: 64", "@align(a: 64", "applies to arrays only"), ("@align(x: 64", "@align(q: 64", "applies to arrays only"),
                               ("(const float *restrict)x", "(@align(64) const float *restrict)x", "goes before the method"), ("(const float *restrict)x", "(@noalias const float *)x", "write `restrict`"),
                               ("(float)a", "(float restrict)a", "applies to pointers only")]:
            expect(old in text, old); (d / "b.wyv").write_text(text.replace(old, new)); rc, out = run(WYVEC, "check", d / "b.wyv"); expect(rc == 1 and want in out, out)

CATEGORY = {"has it": ("String", "- (UInteger)indexOf:(Byte)b", "return 1;", "is a method that every `String` has already"), "no type": ("Q", "- (int)a", "return 1;", "no @interface Q"),
    "an array": ("Array", "- (int)a", "return 1;", "only `String` can be given more"), "files": ("File", "+ (int)a", "return 1;", "only `String` can be given more"),
    "a string changes": ("String", "- (void)a", "self = @\"b\";", "cannot assign to parameter `self`"), "missing": ("String", "- (int)a", None, "in @interface String but never implemented"),
    "readonly": ("B", "- (void)a", "self.x = 2;", "is `readonly`"), "fine": ("B", "- (int)a", "_x = 2; return self.x;", None), "fine, a string": ("String", "- (UInteger)a", "return self.length;", None)}
def categories():
    rc, out = run(WYVEC, "run", HERE / "tests/category.wyv"); expect(rc == 0 and out == "5 2 6\n8 103 7\n4 0 1\nnever nevernever yes 1\n", out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for k, (type, sig, body, want) in CATEGORY.items():
            f.write_text("@interface B : Struct\n@property (readonly) int x;\n@end\n" + f"@interface {type} (More)\n{sig};\n@end\n"
                         + (f"@implementation {type} (More)\n{sig} {{ {body} }}\n@end\n" if body else "") + "int main(void) { return 0; }\n")
            rc, out = run(WYVEC, "check", f); expect((rc == 0) if want is None else (rc != 0 and want in out), k + ": " + out)
        # in a file of its own
        (Path(d) / "Words.wyv").write_text("@interface String (Words)\n- (UInteger)half;\n@end\nconst UInteger TWO = 2;\n@implementation String (Words)\n- (UInteger)half { return self.length / TWO; }\n@end\n")
        f.write_text('#import "Words.wyv"\nint main(void) { String *s = @"abcdef"; Log(@"%zu", [s half]); return 0; }\n')
        rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "3\n", out)

LOCKED = "typedef struct { int a; int b; } Pair;\n@interface A : Struct\n@property (readonly) int x;\n@property (readonly) Pair p;\n@property (readonly, copy) String *s;\n@property int y;\n- (void)go;\n@end\n@implementation A\n- (void)go { %s }\n@end\n@interface T\n+ (void)each:(Array<int> *)xs do:(void (^)(int x))f;\n+ (void)on:(A *)as count:(UInteger)n;\n@end\n@implementation T\n+ (void)each:(Array<int> *)xs do:(void (^)(int x))f { for (int x in xs) { f(x); } }\n+ (void)on:(A *)as count:(UInteger)n { %s }\n@end\nint main(void) { Pair p0 = {2, 3}; A a = {1, p0, @\"s\", 4}; %s return 0; }\n"
OWNED = [("","","a.x = 2;","is `readonly`"),("","","a.x += 2;","is `readonly`"),("","","a.x++;","is `readonly`"),("","","a.p.a = 2;","is `readonly`"),("","","a.p = p0;","is `readonly`"),("",'','a.s = @"t";',"is `readonly`"),
    ("","as[0].x = 1;","","is `readonly`"),("","","if (a.y > 1) { while (a.y > 2) { a.x = 2; a.y = 0; } }","is `readonly`"),("self.x = 2;","","","is `readonly`"),("","","MutableArray<A> *b = [MutableArray<A> array]; [b addObject:a]; b[0].x = 1;","is `readonly`"),
    ("","",'MutableDictionary<A> *d = [MutableDictionary<A> dictionary]; d[@"a"] = a; d[@"a"].x = 1;',"is `readonly`"),("","","A b[2]; b[1].x = 1;","is `readonly`"),("","","for (int i = 0; i < 2; i++) { A c = a; c.x = 1; }","is `readonly`"),
    ("","","Array<int> *k = @[1]; [T each:k do:^(int x) { Pair p1 = {2, 3}; A c = {1, p1, @\"s\", 4}; c.x = x; }];","is `readonly`"),
    ("","","a.y = 2; A b = a; b = a; { Pair q = a.p; q.a = 1; }",None),("_x = 2; _p.a = 1; _s = @\"q\"; _y = _x + self.y; _x++;","","",None),("_z = 2;","","","is not defined"),("","","_x = 2;","is not defined"),
    ("","","int y = a.x; Log(@\"%d %d %@\", a.x, a.p.a, a.s);",None)]
def owned():
    rc, out = run(WYVEC, "run", HERE / "tests/owned.wyv"); expect(rc == 0 and out == "1 0 -20 b c 120 988 8\n-5 -15 120 1 302\n-20\n", out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for method, other, body, want in OWNED:
            f.write_text(LOCKED % (method, other, body)); rc, out = run(WYVEC, "check", f)
            expect(rc == (1 if want else 0) and (want or "") in out, f"{method} {other} {body}: {out}")

REFUSALS = {"#define N 3": "there is no `#define`", "#ifdef X": "there is no `#ifdef`", "extern const int K;": "there is no `extern`", "struct S { int a; };": "typedef struct"}
def written():
    """What Objective-C lets one write in more than one way, and words for what is not here."""
    rc, out = run(WYVEC, "run", HERE / "tests/written.wyv")
    expect(rc == 0 and out == "1 2.5 in 3 1\n0 0.0 named 7 0||9 6.0\n4 8 9 d 6\nz none one yes 9 9\n5 5 97 3 40 3.25 0\n3 265 1099511627776 3\n", out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for code, want in [*((k + "\n", v) for k, v in REFUSALS.items()), (in_main("int i = 0; int k = i++;"), "a line of its own"), (in_main("int i = 0; int k = ++i;"), "a line of its own"),
                           (in_main("int i = 0; int k = sizeof(i);"), "there is no `sizeof`"), (in_main("int i = 0; f(&i);"), "has an address"), (in_main("goto end;"), "there is no `goto`"),
                           (in_main("@try { }"), "there are no exceptions"), (in_main("int a = 3x;"), "malformed number"), (in_main("int a = 3uuu;"), "malformed number"),
                           (in_main("MutableArray<int> *a = [MutableArray<float> new];"), "holds `int`"), (in_main("MutableDictionary<int, int> *a = [MutableDictionary<int> new];"), "needs `[MutableDictionary<int, int> dictionary]`")]:
            f.write_text(code); rc, out = run(WYVEC, "check", f); expect(rc == 1 and want in out, code + out)

WORDED = "oneone one [] 3\na=oneone b=one c= p=oneone! oneone=oneone 22\none n 1 0\noneone 6 1\n+++\noneone,one,,oneone,oneone!,+++\n40 1/0 1/289 1/1521\ny z 波 y z\n2\ns\nyes no yes 2\n0 []\n"
def worded():
    """Dictionaries of strings, and what is said of mistakes with them: by the names that a program has."""
    rc, out = run(WYVEC, "run", HERE / "tests/worded.wyv"); expect(rc == 0 and out == WORDED, out)
    before = "@interface T\n+ (void)f:(MutableDictionary<int> *)d;\n+ (void)g:(MutableDictionary<String *> *)d;\n@end\n@implementation T\n+ (void)f:(MutableDictionary<int> *)d { }\n+ (void)g:(MutableDictionary<String *> *)d { }\n@end\n"
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for code, want in [('[T g:d]; Log(@"%zu", d.count);', None), ('d[@"a"] = 1;', "a string here is"), ('d[@"a"] += @"b";', "a string has no `+`"), ('int k = d[@"a"];', "is a string"), ("[T f:d];", "`d` holds `String *`"), ("[T g:n];", "do not fit"),
                           ("[d addObject:@\"a\"];", "a dictionary of strings has"), ("[d indexesSortedByValue];", "give it a name first"), ('@autoreleasepool { d[@"a"] = @"b"; }', None),
                           ('Dictionary<String *> *c = @{@"a": @"b"}; c[@"a"] = @"c";', "`c` does not change"), ('for (String *k in d) d[k] = @"x";', "cannot change while"), ('d[@"a"].is = @"b";', "has no field `is`"), ('int k = d[@"a"].foo;', "has no field `foo`"), ('n[@"a"] = d[@"a"];', "is a string")]:
            f.write_text(before + in_main("MutableDictionary<String *> *d = [MutableDictionary dictionary]; MutableDictionary<int> *n = [MutableDictionary dictionary]; " + code))
            rc, out = run(WYVEC, "check", f); expect(rc == 0 if want is None else rc in (REFUSED, UNSUPPORTED) and want in out and "$" not in out, code + out)

STAYING = "zebra zebra ple [,apple,mango,zebra,é]\né zebra [,apple,mango,XX,zebra] 5\napple ########\nq [########,zz]\n[] 0\n27 39 15\nfirst 2 0 4 3 second\nk6=47 k0=49 k1=51 k2=23 k3=24 k4=25 k5=26 7\nAB BC zzC\n4 [b] [] []\n"
def staying():
    """A string stays as it is when what it was taken from is sorted, emptied and filled again."""
    rc, out = run(WYVEC, "run", HERE / "tests/staying.wyv"); expect(rc == 0 and out == STAYING, out)

HANDING = "one b? none 3\nnew onenew? 7 1\n5 n\nonenew?\n20 added [] 20\nfirst,z,ond/\nx 1 of 1x 2 of 2 2 x\nx y! y! w!\nfirst x first 1\nq 1 of 3\n... 8\n"
GROWING = "@interface T\n+ (%s)f:(MutableArray<int> *)xs;\n@end\n@implementation T\n+ (%s)f:(MutableArray<int> *)xs { %s }\n@end\n"
def handing():
    """A method that can make an array longer returns a string, in all the places where one can stand."""
    rc, out = run(WYVEC, "run", HERE / "tests/handing.wyv"); expect(rc == 0 and out == HANDING, out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for ret, body, code, want in [("String *", "return 1;", "", "a string is needed"), ("String *", "return;", "", "returns a string"), ("String *", "[xs addObject:1];", "", "not every path"),
                                      ("String *", 'return @"a";', "int k = [T f:xs];", "is a string"), ("String *", 'return @"a";', "if ([T f:xs]) return 1;", "is a string")]:
            f.write_text(GROWING % (ret, ret, body) + in_main(XS + " [T f:xs]; " + code)); rc, out = run(WYVEC, "check", f); expect(rc in (REFUSED, UNSUPPORTED) and want in out and "$" not in out, body + code + out)

ASKED = "0 0.0 0 [t] 0 0 [] 0\n01110\n2 yes\n<0><3>three\neven\n3 2 1 3\n110001 001101|110001 001101|010110 010110|110001 001101|\n110001 001101|110001 001101|001101 110001|\n110001 001101|110001 001101|110001 001101|\n<-1>6 1\n"
def asked():
    """A number as a condition, variables without a value, and an `int` beside a `UInteger`, compared as the numbers they are."""
    rc, out = run(WYVEC, "run", HERE / "tests/asked.wyv"); expect(rc == 0 and out == ASKED, out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        head = "int i = -1; UInteger u = 1; MutableArray<int> *xs = [MutableArray array]; [xs addObject:4]; "
        for body, says in [("const int a;", "`a` is `const`, and needs a value"), ("const int a = 1, b;", "`b` is `const`"), ("MutableArray<int> *a;", "`a` needs an array"), ("int a b;", "expected `=`, `,` or `;`"),
                           ('String *s; if (s) { }', "is a string"), ("BOOL b = i;", "but BOOL is needed"), ("if (u == -1) { }", "never below 0"), ("if (gone) { }", "`gone` is not defined"), ("u = i + u;", "`i` is int"),
                           # the other side is worked out all the same, and stops the program
                           ("if (i < u / (u - 1)) { }", None), ("if (u / (u - 1) > i) { }", None)]:
            f.write_text(in_main(head + body)); rc, out = run(WYVEC, "run", f)
            expect((rc == 1 and says in out) if says else rc not in (0, 1), f"{body}: {rc} {out}")

COUNTED = "0 0 9\n0 0 7 3\n0 1 2 3 4 5 2 5 8 12\n2 66.0 11 -1 -1\n010-1\n"
def counting():
    """An `int` that counts is a UInteger inside. What is printed, and what stops the program, is as if it were not."""
    source = (HERE / "tests/counting.wyv").read_text()
    # the same loops, in a form that is left alone
    plain = re.sub(r"for \(int ([ij]) = ([^;]*); [ij] < ([^;]*); [ij]\+\+\)", r"for (int \1 = \2; !(\1 >= \3); \1++)", source); expect(plain != source, plain)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for text in (source, plain):
            f.write_text(text); rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == COUNTED, out)
            for n in (2 ** 31, 2 ** 31 + 1, 2 ** 32):
                f.write_text(text.replace("[C from:2147483647]", f"[C from:{n}]")); rc, out = run(WYVEC, "run", f); expect(rc not in (0, 1) and "9\n0 0 7" not in out, f"{n}: {rc} {out}")
        ir = run(WYVEC, "build", HERE / "tests/counting.wyv")[1].split("@C_sum_n_(", 1)[1].split("\n}\n")[0]
        expect("sadd.with.overflow.i32" not in ir, ir)

STARTED = "7 7 3 5 d none e\n0 0 9 7 6\n<3><0><5>8 0.5 1 6\n200.0 200 200 2 10 8 8 stst 2 3 3\n"
IN_INIT = [("", "Ball *b = [[Ball alloc] init];", "`b` is the `Ball` itself"), ("", "Ball b = [Ball alloc];", "goes with an `init`"), ("", "Ball b = [[Ball alloc] moved];", "comes an `init`"),
    ("- (instancetype)initWithX:(int)x { return nil; }", "", "there is no `nil`"), ("- (instancetype)initWithX:(int)x { self = [super initWithX:x]; return self; }", "", "all that `super` has is `init`"),
    ("@synthesize x = y;", "", "by no other name"), ("@synthesize y;", "", "no property `y`"), ("", "int a; if (a = 3) { }", "`==` compares"), ("", 'String *s; s = s ?: @"";', "is a string"),
    ("", "int a, xs[2][2]; a = xs[[Ball one]][0] = 3;", "worked out twice"), ("", "int a = 3 = 4;", "can be given a value"), ("", "Ball b = [[Ball alloc] initWithY:3];", "initWithY:"),
    # an `init` that only its own file knows is run all the same
    ("- (instancetype)init { _x = 4; return self; }", "Ball b = [Ball new], c = [[Ball alloc] init]; if (b.x + c.x == 8) return 5;", None)]
def init():
    rc, out = run(WYVEC, "run", HERE / "tests/init.wyv"); expect(rc == 0 and out == STARTED, out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for method, body, says in IN_INIT:
            f.write_text("@interface Ball : Struct\n@property int x;\n+ (int)one;\n@end\n@implementation Ball\n+ (int)one { return 1; }\n" + method + "\n@end\n" + in_main(body)); rc, out = run(WYVEC, "run", f)
            expect((rc != 0 and says in out) if says else rc == 5, f"{method} {body}: {rc} {out}")

GRIDS = "15 7 4 5 6 0\n<1><2>7 25\n3.0 4 18 2\n1 1 z z 5 7 16\n98 97 195\n4 5 11 9\n4 0.5 w 0 4 8 8 4\n"
IN_GRID = [("g[0][n + 1] = 1;", None), ("g[n][0] = 1;", None), ("g[1][n - 3] = 1;", None), ("n = g[0][n + 2];", None), ("g[0][3] = 1;", "past the end: there are 3"), ("n = g[2][0];", "past the end: there are 2"),
    ("n = g[1];", "takes 2 subscripts"), ("g[1] = 3;", "takes 2 subscripts"), ("g[0][1][0] = 3;", "takes 2 subscripts, not 3"), ("n = (int)g.count;", "no `count`"), ("n = v[1][1];", "takes one subscript"),
    ("int k[2][2] = {{1, 2, 3}};", "past the end: there are 2"), ("int k[2][2] = {1, 2, 3, 4};", "braces of its own"), ("int k[][2];", "all of its lengths"), ("int k[2][0];", "is 0"),
    ("int (^f)(int) = ^(int i) { return g[i][n + 1]; }; n = f(0);", None), ("int (^f)(int) = ^(int i) { return g[i]; };", "takes 2 subscripts"), ("int (^f)(int);", "needs its block here"), ("int (^f)(int) = 3;", "needs a block"), ("int (^f)(int) = n;", "needs a block"),
    ("int (^f)(int) = ^(int i) { return i; }; f = ^(int i) { return 2; };", "keeps the block"), ("int (^f)(int) = ^(int i, int j) { return i; };", "where a `^(int)` is expected"),
    ("int (^f)(int) = ^(int i) { n = i; return i; };", "gets a copy of `n`"), ("int (^n)(int) = ^(int i) { return i; };", "already defined"), ("int (^f)(int) = ^(int i) { return f(i); };", "`f` is not a block"),
    ("__auto_type q = gone;", "type of `q` is not clear")]
def grids():
    rc, out = run(WYVEC, "run", HERE / "tests/grids.wyv"); expect(rc == 0 and out == GRIDS, out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for body, says in IN_GRID:
            f.write_text(in_main("int n = 2, v[3], g[2][3]; " + body)); rc, out = run(WYVEC, "run", f)
            expect((rc == 1 and says in out) if says else rc not in (0, 1), f"{body}: {rc} {out}")

ROWS = "2:7,8, 3:1,8,9, 2:7,8, 0: 2:3,4, 3:0,1,2, 6 58058\n5 8 4 8\n7 8 100 198 4\n3 6 5 100\na|bc|d|x|yz|bc 2 xyz abcd\n4 6 p q 7\n3.0 101 9\n"
IN_ROWS = [("n = rows[1][0];", None), ("n = rows[0][n + 1];", None), ("n = rows[n - 2][0];", None), ("[rows addObject:xs]; n = rows[0][2];", None), ("Array<int> *row = rows[0]; n = row[n + 1];", None), ("rows[1] = xs;", None),
    ("[rows removeAllObjects]; n = rows[0][0];", None), ("rows[0][0] = 3;", "does not change"), ("n = rows[0];", "cannot be used like this"), ("n = rows;", "cannot be used like this"), ("[rows addObject:3];", "a row is an array"),
    ("[rows addObject:rows[0][0]];", "a row is an array"), ("[rows addObject:@[1.5]];", "is not int"), ("[rows sort];", "there is no `sort`"), ("n = rows[0][0][0];", "two subscripts at most"),
    ("for (Array<int> *row in rows) { [rows addObject:row]; }", "`rows` cannot change"),
    ("Array<Array<int> *> *r = @[@[1]]; [r addObject:xs];", "`r` does not change"), ("Array<double> *row = rows[0];", "is to hold `double`"), ("int (^f)(int) = ^(int i) { return rows[0][i]; }; n = f(2);", None), ("int (^f)(int) = ^(int i) { [rows addObject:@[1]]; return i; };", "in a block"), ("int (^f)(int) = ^(int i) { rows[0] = @[1]; return i; };", "in a block"),
    ("Array<Array<Array<Array<int> *> *> *> *m = @[];", "arrays more than three deep"), ("n = [T f:@[1, 2]];", "give this array a name first"),
    ("n = [T raw:rows[0] n:3];", None), ("[T put:rows[0] n:2];", "takes no row")]
GROWN = "14/0/39 13/1/37 13/2/38 780\n21 21 22 50 10 8\n4 4 1 2 0 1 2 14 14 9\n6 3 1 2 138\n7 7 1\n3 4 5 7\n5 5 50 new s7 10\n"
IN_GROWN = [("m[0][2] = 1;", None), ("m[0][n - 2] = 1;", None), ("[m[1] addObject:1];", None), ("[m[0] removeLastObject]; [m[0] removeLastObject]; [m[0] removeLastObject];", None), ("[m[0] removeLastObject]; n = m[0][1];", None),
    ("Array<int> *r = m[0]; [r addObject:9];", "there is no `addObject:`"), ("Array<int> *r = m[0]; r[0] = 9;", "`r` is a row that does not change"), ("MutableArray<int> *r = m[0]; [m removeAllObjects];", "`r` is a row of `m`"),
    ("MutableArray<int> *r = m[0]; m[0] = @[1];", "`r` is a row of `m`"), ("MutableArray<int> *r = m[0]; [T grow:m];", "could take rows out of `m`"), ("for (Array<int> *r in m) { [m removeLastObject]; }", "`r` is a row of `m`"),
    ("[T grow:rows];", "those of `rows` do not change"), ("MutableArray<int> *c = rows[0];", "the rows of `rows` do not change"), ("[rows[0] addObject:3];", "a row of `rows` does not change"),
    ("[m[0] shuffle];", "there is no `shuffle`"), ("Array<MutableArray<int> *> *w = @[@[1]];", "rows that can change in an array that does not")]
def grown_rows():
    rc, out = run(WYVEC, "run", HERE / "tests/growrows.wyv"); expect(rc == 0 and out == GROWN, out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        head = "@interface T\n+ (void)grow:(MutableArray<MutableArray<int> *> *)m;\n@end\n@implementation T\n+ (void)grow:(MutableArray<MutableArray<int> *> *)m { [m[0] addObject:1]; }\n@end\n"
        for body, says in IN_GROWN:
            f.write_text(in_main("int n = 1; MutableArray<int> *xs = [@[7, 8] mutableCopy]; MutableArray<Array<int> *> *rows = [MutableArray array]; [rows addObject:xs]; "
                                 "MutableArray<MutableArray<int> *> *m = [MutableArray array]; [m addObject:xs]; " + body, head)); rc, out = run(WYVEC, "run", f)
            expect((rc in (1, 3) and says in out) if says else rc not in (0, 1, 3), f"{body}: {rc} {out}")

def adding():
    """Loops that add to an array that is a property keep its parts in variables: the same comes out, whatever else they do."""
    rc, out = run(WYVEC, "run", HERE / "tests/adding.wyv"); expect(rc == 0 and out == 'all 100 594350\ntwo 100 35 100 203050 476733 5.5\nmore 140 140 977000 778372\nsome 19 464359\nin 66 3 0 233007\nasks 35 942960\ncopies 40 44 640989\nself 100 147 147 278582\nagain 100 594350\npools 130 200534\n', out)
    rc, ll = run(WYVEC, "build", HERE / "tests/adding.wyv"); expect(rc == 0 and len(re.findall(r"%\S*\.room\d+\S* = alloca", ll)) >= 8, "no loop keeps them apart")

def keeping():
    """Strings that a property's array or dictionary keeps, added whole: of all lengths, of the text that has to grow for them, and replaced by longer ones."""
    rc, out = run(WYVEC, "run", HERE / "tests/keeping.wyv"); expect(rc == 0 and out == "7 980341\n596278 901618\n243565 220890\n0 233781\n", out)

def seeking():
    """Loops that look for something look at sixteen elements together, and give what they gave: at each place of each length, and what they read past the end stops the program only if it was not found before."""
    rc, out = run(WYVEC, "run", HERE / "tests/seeking.wyv"); expect(rc != 0 and out.startswith('489328 876313 123647 70\n231365 90 1\n199580 -1 1 0\n0 29 46 0\n39 -1 20\n0 0 1558\n') and "stopped by one of its run-time checks" in out, out)
    rc, ll = run(WYVEC, "build", HERE / "tests/seeking.wyv"); expect(rc == 0 and ll.count(".found = alloca") == 8, "not every search is seen as one")

def seeking_sums():
    """Loops that do something with each element until they find what ends them: they look ahead, and do the rest for what they passed. One that writes to where it looks does not."""
    rc, out = run(WYVEC, "run", HERE / "tests/seeking_sums.wyv"); expect(rc != 0 and out.startswith('542967 541603 27162 -200031 643534 76864 966296 3.690063\n43 17 -72\n1234567 42 0\n5049 4950 570\n') and "stopped by one of its run-time checks" in out, out)
    rc, ll = run(WYVEC, "build", HERE / "tests/seeking_sums.wyv"); expect(rc == 0 and ll.count(".found = alloca") == 9, "not every search is seen as one")
    expect(".found" not in ll.split("@Until_copy_count_what_(", 1)[1].split("\n}\n")[0], "it looks past what it writes")

def still():
    """Loops in loops over `int`s take several at once also with what the outer one counts. What only a branch works out stays there."""
    rc, out = run(WYVEC, "run", HERE / "tests/still.wyv"); expect(rc != 0 and out.startswith('452814\n915985\n490054 0 2\n158\n') and "stopped by one of its run-time checks" in out, out)
    rc, ll = run(WYVEC, "build", HERE / "tests/still.wyv"); expect(rc == 0)
    ways = {f: ".fine = alloca" in ll.split(f"@Still_{f}(", 1)[1].split("\n}\n")[0] for f in ("more_count_rounds_", "scaled_count_by_and_", "rows_count_by_", "weighted_count_rounds_", "now_count_big_")}
    expect(all(ways.pop(f) for f in list(ways)[:4]) and not any(ways.values()), str(ways))

def signs():
    """Whether a number that is known fits on top of others is asked of their signs on x86, and of the largest elsewhere. Both, on any machine."""
    for ask in ("plain", "small"):
        rc, out = run(WYVEC, "oracle", HERE / "tests/signs.wyv", env={"WYVE_ASK": ask}); expect(rc == 0, f"{ask}: {out}")
        rc, ll = run(WYVEC, "build", HERE / "tests/signs.wyv", env={"WYVE_ASK": ask}); expect(rc == 0 and bool(re.search(r"\.most\.\d+ = alloca", ll.split("@D_a_count_(", 1)[1].split("\n}\n")[0])) == (ask == "small"), ask)

def adding_until():
    """Loops that add to an array that is a property and may return: the array is whole by then."""
    rc, out = run(WYVEC, "run", HERE / "tests/adding_until.wyv"); expect(rc == 0 and out == '-1 785055 785055\n-1 868009 100\n111651 111651\n0\n303 722182\n1304\n2322 968398 275 23\n0 974881\n51 of 50\nnone 151\n', out)
    rc, ll = run(WYVEC, "build", HERE / "tests/adding_until.wyv"); expect(rc == 0 and len(re.findall(r"%\S*\.room\d+\S* = alloca", ll)) == 7, "not every loop keeps them apart")

def adding_structs():
    """Loops that add structs to an array that is a property, and to arrays of several types at once, which was refused for a while."""
    rc, out = run(WYVEC, "run", HERE / "tests/adding_structs.wyv"); expect(rc == 0 and out == '7 7 225 0 292513 7\n220 219 216853 962 863081 418926\n163073 245852 85574 438665 587630 998475\n909943 232878 598266 449871 130413 467218\n', out)
    rc, ll = run(WYVEC, "build", HERE / "tests/adding_structs.wyv"); expect(rc == 0)
    more = re.search(r"\ndefine [^\n]*@Wyve\$Rooms_moreBall_to_into_\(.*?\n}\n", ll, re.S)[0]; expect("i1 true)" in more and "i1 false)" not in more, "it moves them")

def adding_many():
    """Whole arrays of structs are added many at once, with nothing asked for each. What it prints was worked out in Python."""
    f = HERE / "tests/adding_many.wyv"
    rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == '0: 88 1 0 1, 0 1 0\n8: 4075929 82 58 45, 1645344 38 8\n16: 14776874 247 58 153, 12465882 97 57\n24: 116294929 870 626 325, 43332792 159 167\n32: 579042141 2527 2772 561, 102793341 214 348\n', out)
    rc, ll = run(WYVEC, "build", f); expect(rc == 0 and "@Wyve$Rooms_layBall_to_count_(" in ll, "one after the other")

def stretching():
    """What a function grows is made longer where it is if nothing else leads to it, wherever that function is called from. `s` is another name."""
    ways = lambda ll: set(re.findall(r"@wyve_pool_stretch\(ptr %\S+, i64 %\S+, i64 %\S+, i1 (\w+)\)", ll.split("@G_more_(", 1)[1].split("\n}\n")[0]))
    f = HERE / "tests/stretching.wyv"
    rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "abc 203 90 120\n", out)
    rc, ll = run(WYVEC, "build", f); expect(rc == 0 and ways(ll) == {"false"}, f"with another name: {ways(ll)}")
    with tempfile.TemporaryDirectory() as d:
        g = Path(d) / "one.wyv"; g.write_text(f.read_text().replace("    String *s = t;\n", "").replace("%@ %d %d %d\", s, ", "%d %d %d\", "))
        rc, out = run(WYVEC, "run", g); expect(rc == 0 and out == "203 90 120\n", out)
        rc, ll = run(WYVEC, "build", g); expect(rc == 0 and ways(ll) == {"true"}, f"with one name: {ways(ll)}")

def beside():
    """A call that passes a pool by two names goes to a second copy of what makes its arrays longer. The first one still makes them longer where they are."""
    f = HERE / "tests/beside.wyv"
    said = "8016240 50 77 161\n42951702 100 305 714\n153890783 150 835 2112\n430353136 200 1969 5261\n1061944966 250 4311 11973\n"
    rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == said, out)
    rc, ll = run(WYVEC, "build", f); expect(rc == 0, ll[:300])
    ways = lambda name: set(re.findall(r"@wyve_pool_stretch\([^)]*, i1 (\w+)\)", re.search(r"\ndefine [^\n]*@" + re.escape(f"Wyve$Rooms_moreWyve$Int64_to_into_{name}(") + r".*?\n}\n", ll, re.S)[0]))
    expect(ways("") == {"true"} and ways("$beside") == {"false"}, f"{ways('')} {ways('$beside')}")

def chosen_at_start():
    """A program for any x86 looks at its start whether there are masked loads, and compares 8 to 32 bytes with them if so. The oracle has both ways, by the machine it is on."""
    if platform.machine() not in ("x86_64", "AMD64"): return
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "s.wyv"
        f.write_text("@interface T\n+ (int)a:(String *)a b:(String *)b;\n@end\n@implementation T\n+ (int)a:(String *)a b:(String *)b { return (int)[a compare:b]; }\n@end\n")
        rc, ll = run(WYVEC, "build", f, env={"WYVE_CPU": ""}); expect(rc == 0 and "orderShort_.masked(" in ll and "@__cpu_model = external" in ll, ll[:300])
        rc, out = run(WYVEC, "build", f, "--bare", "-o", Path(d) / "b.ll"); expect(rc == 0 and "__cpu_model" not in (Path(d) / "b.ll").read_text(), out)
        rc, out = run(WYVEC, "oracle", f, env={"WYVE_CPU": ""}); expect(rc == 0, out)

def any_width():
    """On x86 a function that only reads one field of each struct says that it needs no vectors of 64 bytes, and so does what is put into it. One that writes fields does not."""
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "w.wyv"
        f.write_text("@interface Spot : Struct\n@property int x;\n@property int y;\n@end\n@interface T\n@bounds(ps: n)\n+ (int)sum:(const Spot *)ps count:(UInteger)n;\n@bounds(ps: n)\n+ (void)mix:(Spot *)ps count:(UInteger)n;\n@end\n@implementation T\n"
            "+ (int)sum:(const Spot *)ps count:(UInteger)n { int s = 0; for (UInteger i = 0; i < n; i++) { s += ps[i].x; } return s; }\n"
            "+ (void)mix:(Spot *)ps count:(UInteger)n { for (UInteger i = 0; i < n; i++) { ps[i].x = ps[i].x ^ ps[i].y; } }\n@end\n")
        rc, ll = run(WYVEC, "build", f); expect(rc == 0, ll[:300])
        said = lambda name: '"min-legal-vector-width"="0"' in re.search(r"^define .*@T_" + name + ".*", ll, re.M)[0]
        expect(said("sum") == X86 and not said("mix"), ll[:300])
        expect(all(('"min-legal-vector-width"="0"' in h) == X86 for h in re.findall(r"^define .* alwaysinline .*", ll, re.M)), ll[:300])

def around():
    """What a block sees of arrays with several lengths, of arrays of arrays, and of their rows."""
    rc, out = run(WYVEC, "run", HERE / "tests/around.wyv"); expect(rc == 0 and out == "12 24\n7 9 10\n3.5\n45 55 6\n46 3437\n180\n129\n3 4\n64\n", out)

def rows():
    rc, out = run(WYVEC, "run", HERE / "tests/rows.wyv"); expect(rc == 0 and out == ROWS, out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        head = "@interface T\n@bounds(p: n) + (int)raw:(const int *)p n:(UInteger)n;\n@bounds(p: n) + (void)put:(int *)p n:(UInteger)n;\n@end\n@implementation T\n+ (int)raw:(const int *)p n:(UInteger)n { return p[0]; }\n+ (void)put:(int *)p n:(UInteger)n { p[0] = 1; }\n@end\n"
        for body, says in IN_ROWS:
            f.write_text(in_main("int n = 1; MutableArray<int> *xs = [@[7, 8] mutableCopy]; MutableArray<Array<int> *> *rows = [MutableArray array]; [rows addObject:xs]; " + body, head)); rc, out = run(WYVEC, "run", f)
            expect((rc in (1, 3) and says in out) if says else rc not in (0, 1, 3), f"{body}: {rc} {out}")

# forms that are worse than what they stand for, and the issue that says so
BEHIND = {"Property": 391}
def forms_cost():
    """What Objective-C lets one write costs no more than the plain loop: no call, no memory and no vectors lost. This looks at what LLVM has made of the two."""
    with tempfile.TemporaryDirectory() as d:
        ll, opt = Path(d) / "f.ll", Path(d) / "o.ll"
        rc, out = run(WYVEC, "build", HERE / "tests/forms.wyv", "-o", ll); expect(rc == 0, out)
        # as `wyvec` has it compiled
        level = re.findall(r'"([^"]+)"', re.search(r"const LEVEL: .*? = \[(.*?)\];", (HERE / "rattle/wyvec/main.rt").read_text()).group(1))
        rc, out = run(os.environ.get("WYVE_CLANG", "clang"), *level, "-S", "-emit-llvm", "-Wno-override-module", "-o", opt, ll); expect(rc == 0, out)
        made = {n: b for n, b in re.findall(r'^define [^\n]*@"?F_(\w+?)_(?:count_)?"?\(.*?\{\n(.*?)^\}', opt.read_text(), re.S | re.M)}
    names = [n[3:] for n in made if n.startswith("new")]; expect(len(names) == 16 and all("plain" + n in made for n in names), sorted(made))
    calls = lambda b: {c for c in re.findall(r'\bcall [^\n]*?([@%][\w."$]+)\(', b) if not c.startswith("@llvm.")}
    vectors = lambda b: bool(re.search(r"<\d+ x (?:i\d+|float|double)>", b))
    for n in names:
        new, plain = made["new" + n], made["plain" + n]; lost = []
        if any(c.startswith("%") for c in calls(new)): lost.append("calls through a pointer")
        if calls(new) - calls(plain): lost.append(f"calls {calls(new) - calls(plain)}")
        if vectors(plain) and not vectors(new): lost.append("is not on vectors")
        if n in BEHIND: expect(lost, f"{n} is as good as the plain form now: take it out of BEHIND, and close #{BEHIND[n]}")
        else: expect(not lost, f"{n}: {', '.join(lost)}")
    expect(sum(vectors(made["plain" + n]) for n in names) >= 6, "the plain forms are not on vectors either")

def clang_reads():
    """Xcode reads .wyv files with clang. It may complain of types, since Wyve holds objects as values; the syntax has to be Objective-C's."""
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); rc, out = run(WYVEC, "xcode", EX / "life.wyv", "-o", d / "L.xcodeproj"); expect(rc == 0, out)
        made = (d / "L.xcodeproj/WyveLanguage.h").read_text()
        header = d / "h.h"; header.write_text(made.replace("#error Nothing is wrong here", ""))
        def wrong(f):
            """The errors in syntax, by line. So is a word clang does not know with another after it: `let x = 3;`."""
            rc, out = run(os.environ.get("WYVE_CLANG", "clang"), "-x", "objective-c", "-fblocks", "-w", "-fobjc-runtime=macosx-10.15", "-include", header, "-fsyntax-only", "-ferror-limit=0",
                "-fno-color-diagnostics", "-fno-caret-diagnostics", "-fdiagnostics-show-category=name", f)
            expect("fatal error" not in out and ("error:" in out or rc == 0), out)
            lines = f.read_text().split("\n"); bad = []
            for l in out.splitlines():
                m = re.match(r"(.*?):(\d+):(\d+): (?:fatal )?error: ", l)
                if not m: continue
                here = lines[int(m[2]) - 1][max(int(m[3]) - 2, 0):] if m[1] == str(f) else ""
                if re.search(r"\[[^\]]*(Parse|Lexical or Preprocessor) Issue\]$", l) or "type specifier missing" in l or re.search("undeclared|unknown type name", l) and re.match(r"[^\w\[]?\w+ +\w", here): bad.append(l)
            return bad
        # the check itself: a wrong type is let through, and what is not Objective-C is not
        for body, found in [("int x = 3; int *p = x;", False), ("Array<int> *xs = 0;", False), ("let x = 3;", True), ("var int x = 3;", True), ("int x = 3 as int;", True), ("int x = nowhere;", False), ("for x in 3 { }", True)]:
            (d / "t.wyv").write_text(in_main(body)); expect(bool(wrong(d / "t.wyv")) == found, f"{body}: {wrong(d / 't.wyv')}")
        shutil.copytree(EX, d / "examples"); shutil.copytree(HERE / "tests", d / "tests")
        files = sorted([*(d / "examples").glob("*.wyv"), *(d / "tests").glob("*.wyv"), *(d / "tests/import").rglob("*.wyv")]); expect(len(files) > 80, len(files))
        bad = [l.replace(f"{d}/", "") for f in files for l in wrong(f)]; expect(not bad, "not Objective-C's syntax:\n" + "\n".join(bad[:20]))

def either_returns():
    """`if (a || b) { return … }` is two tests that return, so what holds after them is seen; `b` is asked only where `a` is not."""
    src = """@interface G
@bounds(xs: n)
+ (int)at:(const int *)xs count:(UInteger)n from:(UInteger)i;
@bounds(xs: n)
+ (int)two:(const int *)xs count:(UInteger)n from:(UInteger)i;
@end
@implementation G
+ (int)at:(const int *)xs count:(UInteger)n from:(UInteger)i { if (i >= n || xs[i] == 0) { return -1; } return xs[i]; }
+ (int)two:(const int *)xs count:(UInteger)n from:(UInteger)i { if (n < 2 || i > n - 2) { return 0; } return xs[i] + xs[i + 1]; }
@end
int main(void)
{
    MutableArray<int> *xs = [MutableArray array]; [xs addObject:5]; [xs addObject:0]; [xs addObject:7];
    Log(@"%d %d %d %d", [G at:xs count:xs.count from:0], [G at:xs count:xs.count from:1], [G at:xs count:xs.count from:2], [G at:xs count:xs.count from:3]);
    Log(@"%d %d %d %d", [G two:xs count:xs.count from:0], [G two:xs count:xs.count from:1], [G two:xs count:xs.count from:2], [G two:xs count:1 from:0]);
    return 0;
}
"""
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "g.wyv"; f.write_text(src); rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "5 -1 7 -1\n5 7 0 0\n", f"{rc} {out}")
        rc, ir = run(WYVEC, "build", f, env={"WYVE_CACHE": "0"}); expect(rc == 0, ir)
        for name in ("G_at", "G_two"):
            body = re.search(rf"^define[^\n]*@{name}_count_\w*\(.*?^}}", ir, re.M | re.S)[0]; expect("alloca i1" not in body, f"{name}: the condition is kept in a variable")

def said_otherwise():
    """One meaning in several words is one loop: what is fast must not hang on how it is spelled."""
    ways = {
        "first": "Byte c = text[i]; if (c == ',') { sum += value; value = 0; } else { value = value * 10 + (Int64)c - 48; }",
        "twice": "if (text[i] == ',') { sum += value; value = 0; } else { value = value * 10 + (Int64)text[i] - 48; }",
        "turned": "Byte c = text[i]; if (c != ',') { value = value * 10 + (Int64)c - 48; } else { sum += value; value = 0; }",
        "inner": "Byte c = text[i]; if (c == ',') { sum += value; value = 0; } else { value = value * 10 + ((Int64)c - 48); }",
        "digit": "Byte c = text[i]; if (c == ',') { sum += value; value = 0; } else { int digit = c - 48; value = value * 10 + (Int64)digit; }",
        "goesOn": "Byte c = text[i]; if (c == ',') { sum += value; value = 0; continue; } value = value * 10 + (Int64)c - 48;",
        "ahead": "Byte c = text[i]; if (c == ',') { sum = sum + value; value = 0; continue; } else { } value = 10 * value + (Int64)c - 48;",
    }
    sig = lambda w: f"@bounds(text: n)\n+ (Int64){w}:(const Byte *)text count:(UInteger)n;\n"
    body = lambda w: f"+ (Int64){w}:(const Byte *)text count:(UInteger)n\n{{ Int64 sum = 0; Int64 value = 0; for (UInteger i = 0; i < n; i++) {{ {ways[w]} }} return sum + value; }}\n"
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "s.wyv"; f.write_text("@interface S\n" + "".join(map(sig, ways)) + "@end\n@implementation S\n" + "".join(map(body, ways)) + "@end\n")
        rc, ir = run(WYVEC, "build", f, env={"WYVE_CACHE": "0"}); expect(rc == 0, ir)
        size = {w: len(re.findall(r"^\.L", re.search(rf"^define[^\n]*@S_{w}_count_\(.*?^}}", ir, re.M | re.S)[0], re.M)) for w in ways}
        # eight rounds at once are many blocks; one after the other they are about ten
        expect(size["first"] > 100, size); slow = [w for w in ways if size[w] < size["first"] / 2]; expect(not slow, f"one round at a time: {slow}, {size}")
        oracle(f)
        # on the x86 that were measured, a few 64-bit numbers are read as if they were small, and again if they were not
        of = lambda how: re.search(r"^define[^\n]*@S_first_count_\(.*?^}", run(WYVEC, "build", f, env={"WYVE_CACHE": "0", "WYVE_ASK": how})[1], re.M | re.S)[0]
        expect([".late" in of(how) for how in ("small", "under", "many")] == [False, True, True], "for which CPUs")
        rc, out = run(WYVEC, "oracle", f, env={"WYVE_ASK": "many", "WYVE_OWN": "1"}); expect(rc == 0 and out.count("bit-exact") == 3, out)
        for text, sum_ in [("12,922337203685477580,5", "922337203685477597"), ("9223372036854775807", None), ("12,92233720368547758070,5", None)]:
            f.write_text("@interface S\n+ (Int64)sum:(String *)text;\n@end\n@implementation S\n+ (Int64)sum:(String *)text\n{\n    Int64 sum = 0; Int64 value = 0;\n    for (UInteger i = 0; i < text.length; i++) { " + ways["first"] + " }\n    return sum + value;\n}\n@end\n"
                f'int main(void) {{ Log(@"%d", [S sum:@"{text}"]); return 0; }}\n')
            for how in "small", "many":
                p = subprocess.run([str(WYVEC), "run", str(f)], capture_output=True, text=True, timeout=60, env={**os.environ, "WYVE_ASK": how}); expect((p.returncode == 0) == (sum_ is not None) and p.stdout == (f"{sum_}\n" if sum_ else ""), f"{how} {text}: {p.returncode} {p.stdout}{p.stderr}")
        # with `int` there is one question after the loop. It sends the program back to where all is checked
        f.write_text("""@interface S
@bounds(text: n)
+ (int)most:(const Byte *)text count:(UInteger)n;
@bounds(xs: n)
+ (int)mixed:(const int *)xs count:(UInteger)n;
@bounds(xs: n)
+ (int)leaps:(const int *)xs count:(UInteger)n;
@bounds(xs: n)
+ (int)pairs:(const int *)xs count:(UInteger)n;
@end
@implementation S
+ (int)most:(const Byte *)text count:(UInteger)n
{
    int most = 0; int value = 0;
    for (UInteger i = 0; i < n; i++) {
        Byte c = text[i];
        if (c == ',') { if (value > most) { most = value; } value = 0; } else { value = value * 10 + (int)c - 48; }
    }
    return MAX(most, value);
}
+ (int)mixed:(const int *)xs count:(UInteger)n
{
    int a = 1; int b = 0;
    for (UInteger i = 0; i < n; i++) { a = a * 3 + xs[i] - b; b = b + 1; if (a > 1000 || a < -1000) { a = a - xs[i] * 2 - 7; } }
    return a;
}
+ (int)leaps:(const int *)xs count:(UInteger)n
{
    int a = 1; int b = 0;
    UInteger i = 0;
    while (i < n) { a = a * 3 + xs[i] - b; b = b + 1; if (a < 0) { i = i + (UInteger)(b & 1); } i++; }
    return a;
}
+ (int)pairs:(const int *)xs count:(UInteger)n
{
    int a = 1; int b = 0;
    for (UInteger i = 0; i < n; i += 2) { a = a * 3 + xs[i] - b; b = b + 1; if (a > 1000 || a < -1000) { a = a - xs[i] * 2 - 7; } }
    return a;
}
@end
""")
        rc, ir = run(WYVEC, "build", f, env={"WYVE_CACHE": "0"}); expect(rc == 0, ir)
        turns = re.search(r"^define[^\n]*@S_leaps_count_\(.*?^}", ir, re.M | re.S)[0]; expect(".late" not in turns, "with a wrong `a` it might never end")
        body = re.search(r"^define[^\n]*@S_most_count_\(.*?^}", ir, re.M | re.S)[0]; expect(".late" in body and ".was.value" in body and body.count("!unpredictable") >= 2 and 'asm ""' in body, body[:1500])
        oracle(f)
        for text, fits in [("12,2147483590,5", True), ("12,2147483600,5", False), ("99999999999999999999", False), ("7,21474836480,1", False)]:
            f.write_text("@interface S\n+ (int)most:(String *)text;\n@end\n@implementation S\n+ (int)most:(String *)text\n{\n    int most = 0; int value = 0;\n    for (UInteger i = 0; i < text.length; i++) {\n        Byte c = text[i];\n"
                "        if (c == ',') { if (value > most) { most = value; } value = 0; } else { value = value * 10 + (int)c - 48; }\n    }\n    return MAX(most, value);\n}\n@end\n"
                f'int main(void) {{ Log(@"%d", [S most:@"{text}"]); return 0; }}\n')
            p = subprocess.run([str(WYVEC), "run", str(f)], capture_output=True, text=True, timeout=60); expect((p.returncode == 0) == fits and p.stdout == ("2147483590\n" if fits else ""), f"{text}: {p.returncode} {p.stdout}")

def foreign():
    """Functions of C: what may be declared, and that a program can call the system by itself."""
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "t.wyv"
        lib = lambda body: "@interface POSIX : CLibrary\n" + body + "\n@end\n"
        write = '@symbol("write")\n@bounds(bytes: count)\n+ (Int64)file:(int)file write:(const Byte *)bytes count:(UInteger)count;'
        f.write_text(lib(write) + "int main(void) { Byte xs[] = {72, 105, 10}; return [POSIX file:1 write:xs count:3] == 3 ? 0 : 1; }\n")
        p = subprocess.run([str(WYVEC), "run", str(f)], capture_output=True, text=True, timeout=60); expect((p.returncode, p.stdout) == (0, "Hi\n"), p.stdout + p.stderr)
        # wyvec's own printing calls the same function of C
        f.write_text(lib(write) + 'int main(void) { Byte xs[] = {72, 105, 10}; [POSIX file:1 write:xs count:3]; Log(@"and"); return 0; }\n')
        p = subprocess.run([str(WYVEC), "run", str(f)], capture_output=True, text=True, timeout=60); expect((p.returncode, p.stdout) == (0, "Hi\nand\n"), p.stdout + p.stderr)
        for body, note in [("+ (int)f;", "which function of C is"), ('@symbol("f")\n+ (void)f:(const int *)xs count:(UInteger)n;', "how long has `xs` to be?"), ('@symbol("f")\n- (int)f;', "has no `self`"),
                           ('@symbol("f")\n+ (int)f:(Ball)s;', "other than a number"), ('@symbol("f")\n+ (int *)f;', "but a number"), ('@symbol("a b")\n+ (int)f;', "no name of a function"),
                           ('@symbol("main")\n+ (int)f;', "belongs to the program"), ('@symbol("f")\n@effect(reads(xs))\n@bounds(xs: n)\n+ (int)f:(const int *)xs count:(UInteger)n;', "nobody here can check"),
                           ('@symbol(f)\n+ (int)f;', "takes the name of a function"), ("@property int x;", "has no properties")]:
            f.write_text(lib(body) + "int main(void) { return 0; }\n"); rc, out = run(WYVEC, "check", f); expect(rc != OK and note in out, f"{body}: {out}")
        f.write_text(lib('@symbol("getpid")\n+ (int)f;') + "@implementation POSIX\n+ (int)f { return 1; }\n@end\nint main(void) { return 0; }\n"); rc, out = run(WYVEC, "check", f); expect(rc == REFUSED and "up to C" in out, out)
        f.write_text('@interface A\n@symbol("getpid")\n+ (int)f;\n@end\n@implementation A\n+ (int)f { return 1; }\n@end\n'); rc, out = run(WYVEC, "check", f); expect(rc == REFUSED and "on `CLibrary`" in out, out)

def objects_of_c():
    """What C made is closed once, on every way out, and nothing can reach it after that. The C side counts, and stops at a mistake."""
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); subprocess.run(["clang", "-O1", "-c", HERE / "tests/things.c", "-o", d / "things.o"], check=True); subprocess.run(["ar", "rcs", d / "libthings.a", d / "things.o"], check=True)
        env = {**os.environ, "LIBRARY_PATH": str(d)}; exe = d / "p"
        def made(source):
            p = subprocess.run([str(WYVEC), "exe", str(source), "-o", str(exe)], capture_output=True, text=True, env=env); expect(p.returncode == 0, p.stdout + p.stderr)
            return subprocess.run([str(exe)], capture_output=True, text=True, timeout=60)
        p = made(HERE / "tests/things.wyv")
        want = """-1 early 0: 1, 0 open
-3 -2 early 1: 203, 0 open
-6 -7 -8 -5 -4 early 2: 0, 0 open
-11 -12 -10 -9 early 3: 12, 0 open
-13 text: 日本
-14 stayed -15 
0
none
-16 two, and none is ``
-17 18 0, 1 open
0 4
-18 """
        # each side keeps what it prints for itself, so only the order of its own counts
        mine = lambda t: re.sub(r"-\d+ ", "", t); theirs = lambda t: re.findall(r"-\d+ ", t)
        expect(p.returncode == 0 and mine(p.stdout) == mine(want) and theirs(p.stdout) == theirs(want), p.stdout + p.stderr)
        f = d / "e.wyv"; head = "\n".join((HERE / "tests/things.wyv").read_text().split("@interface Ways")[0].splitlines()) + "\nint main(void)\n{\n    Thing *t = [Thing makeOrFail:%s];\n    %s\n    return 0;\n}\n"
        for fails, line, stops in [("YES", 'Log(@"%d", [t name]);', True), ("NO", 'Log(@"%d", [t name]);', False), ("NO", 'Byte xs[] = {65, 0, 66}; Log(@"%d", [Things lengthOf:[String stringWithBytes:xs length:3]]);', True)]:
            f.write_text(head % (fails, line)); p = made(f); expect((p.returncode != 0) == stops, f"{line}: {p.returncode} {p.stdout}")
        for line, note in [("Thing *b = t;", "both would close it"), ("[Ways nameOf:[Thing makeOrFail:NO]];", ""), ("[Things both:t and:[Thing makeOrFail:NO]];", "give a variable"), ("int x = (int)t;", "but not copied"), ("[t dealloc];", "by itself"),
                           ("int x = 1; int y = &x;", "has an address"), ("while ([Things open:@\"a\" into:&t] == 0) { }", "condition of a loop"), ("Thing a;", "write `Thing *a`"), ("[t fly];", "declares no `- fly`"), ("int x = t.size;", "only C knows"),
                           ("[Things both:t and:3];", "takes a `Thing`"), ("[Thing makeOrFail:NO];", "give it a name"), ("int *p;", "needs an array to name")]:
            f.write_text(head % ("NO", line)); rc, out = run(WYVEC, "check", f); expect(rc != OK and note in out, f"{line}: {out}")
        # and with a library that is not ours, where there is one
        (d / "s.c").write_text("int sqlite3_libversion_number(void); int main(void) { return sqlite3_libversion_number() == 0; }")
        if subprocess.run(["clang", d / "s.c", "-lsqlite3", "-o", d / "s"], capture_output=True).returncode == 0:
            rc, out = run(WYVEC, "exe", EX / "notes.wyv", "-o", d / "notes"); expect(rc == 0, out)
            expect(run(d / "notes", d / "n.db", "buy milk", "日本") == (0, "1. buy milk\n2. 日本\n"), "two notes"); expect(run(d / "notes", d / "n.db", "it's 3") == (0, "1. buy milk\n2. 日本\n3. it's 3\n"), "three")
        for source, note in [('@interface D : CObject\n@symbol("x")\n- (int)use;\n@end\n', "which function of C closes"), ('@interface D : CObject\n@property int x;\n@end\n', "has no properties"), ('@interface L : CLibrary\n@link("-x")\n@symbol("f")\n+ (int)f;\n@end\n', "no name of a library"),
                             ('@interface D : CObject\n@symbol("x")\n- (void)dealloc;\n@end\n@interface S : Struct\n@property D *d;\n@end\n', "")]:
            f.write_text(source + "int main(void) { return 0; }\n"); rc, out = run(WYVEC, "check", f); expect(rc != OK and note in out, f"{source}: {out}")


def hints():
    """`__builtin_unpredictable` and `__builtin_expect` reach the jump, and change no result."""
    f = HERE / "tests/hints.wyv"
    p = subprocess.run([str(WYVEC), "run", str(f)], capture_output=True, text=True, timeout=60); expect((p.returncode, p.stdout) == (0, "30 206 6 22\n"), p.stdout + p.stderr)
    oracle(f)
    rc, ir = run(WYVEC, "build", f); expect(rc == 0, ir)
    def said(name):
        body = re.search(r"^define [^\n]*@Hints_" + name + r"_?\w*\(.*?^}", ir, re.M | re.S)[0]
        return [l for l in body.split("\n") if l.startswith("  br i1") and ("!unpredictable" in l or "2000" in l)]
    for name, n, what in [("picked", 1, "!unpredictable !{}"), ("seldom", 1, "i32 1, i32 2000}"), ("mostly", 1, "i32 2000, i32 1}"), ("both", 2, "!unpredictable !{}"), ("number", 1, "!unpredictable !{}")]:
        got = said(name); expect(len(got) == n and all(l.endswith(what) for l in got), f"{name}: {got}")
    # LLVM takes the words for what they are, or it would drop them without one
    with tempfile.TemporaryDirectory() as d:
        (Path(d) / "h.ll").write_text(ir); rc, out = run("clang", "-O2", "-Wno-override-module", "-S", "-emit-llvm", "-o", "-", Path(d) / "h.ll"); expect(rc == 0 and "!unpredictable" in out and '"branch_weights"' in out, out[-600:])
    for body, note in [("BOOL b = __builtin_unpredictable(1 < 2);", "whole condition"), ("int a = 0; if (a == 0 && __builtin_expect(a < 2, NO)) { a = 1; }", "whole condition"),
                       ("int a = 0; while (__builtin_expect(a < 2, YES)) { a += 1; }", "whole condition"), ("int a = 0; if (!__builtin_expect(a < 2, YES)) { a = 1; }", "whole condition"),
                       ("int a = 0; if (__builtin_expect(a, 2)) { a = 1; }", "`YES` or `NO`"), ("int a = 0; if (__builtin_unpredictable(a, 2)) { a = 1; }", "takes one")]:
        with tempfile.TemporaryDirectory() as d:
            (Path(d) / "t.wyv").write_text(in_main(body)); rc, out = run(WYVEC, "check", Path(d) / "t.wyv"); expect(rc == REFUSED and note in out, f"{body}: {out}")

def late_prelude():
    """The bodies of prelude.wyv and math.wyv are cut out by the lines of their braces, and nothing asks whether they write to `self`."""
    text = "".join((HERE / f"rattle/wyve/src/sources/{f}.wyv").read_text() for f in ("prelude", "math", "math_tables"))
    whole = re.findall(r"(?m)^[-+] \(.*\n\{\n(?:.*\n)*?\}$", text); one = re.findall(r"(?m)^[-+] \([^;\n]*\{.*\}$", text)
    heads = re.findall(r"(?m)^[-+] \([^;\n]*$", text); expect(len(heads) == len(whole) > 50, f"{len(heads)} methods, but {len(whole)} bodies")
    bad = [b.split("\n")[0] for b in whole + one if re.search(r"\bself(\.\w+|\[[^\]]*\])*\s*([-+*/|&^]|<<|>>)?=[^=]", b)]; expect(not bad, bad)

def plain_prelude():
    """The compiler reads its own text without looking for these words (`tokens` in lex.rt)."""
    for f in (HERE / "rattle/wyve/src/sources").glob("*.wyv"):
        found = re.findall(r"\b(?:instancetype|id|_?_?non[nN]ull|_?_?nullable|_Nonnull|_Nullable)\b", re.sub(r"//.*", "", f.read_text())); expect(not found, f"{f.name}: {found}")

IN_AUTO = [("const auto x = 3; x = 4;", "`x` is `const`"), ("auto x;", "expected"), ("auto q = gone;", "type of `q` is not clear"), ("int auto = 3;", "expected a variable name"),
    ("for (auto x in @[@1, @2]) { }", "the type has to be written"), ("auto const x = 3; x = 4;", "`x` is `const`"),
    ("int v[2] = {1, 2}; for (const int x in v) { x = 3; }", "`x` is `const`"), ("int v[2] = {1, 2}; for (const auto x in v) { x += 3; }", "`x` is `const`")]
def autos():
    """`auto` as in C23: in a declaration, with `const`, and in both kinds of loops."""
    rc, out = run(WYVEC, "run", HERE / "tests/auto.wyv"); expect(rc == 0 and out == "3 0.5 5000000001 10 0.50 wyve\n32\n1\n2\na\nbc\na 1\nbc 2\n", out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for body, says in IN_AUTO:
            f.write_text(in_main(body)); rc, out = run(WYVEC, "check", f); expect(rc == 1 and says in out, f"{body}: {out}")

OLD_NAMES = {'WYVString *s = @"a";': "write `String`", 'WYVLog(@"a");': "write `Log`", "WYVUInteger n = 1;": "write `UInteger`", "typedef WYV_ENUM(int, A) { X };": "typedef enum : int",
    "WYV_ASSUME_NONNULL_BEGIN": "take this line out", "UInteger n = -1;": "does not fit `UInteger`", "Byte b = 300;": "does not fit `Byte`", "String *s = 3;": "[String stringWithBytes:"}
def names():
    """The language's names have nothing before them. Inside the compiler they do, and no message may show it."""
    rc, out = run(WYVEC, "run", HERE / "tests/names.wyv"); expect(rc == 0 and out == "7 b 1 8 5 3\n", out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for body, says in OLD_NAMES.items():
            f.write_text(in_main(body)); rc, out = run(WYVEC, "check", f); expect(rc == 1 and says in out and "WYVS" not in out and "WYVU" not in out and "WYVB" not in out, out)
        f.write_text(in_main('Log(@"a");')); rc, out = run(WYVEC, "why", f); expect(rc == 0 and "int main(void): a function" in out and "WYV" not in out, out)
        rc, out = run(WYVEC, "why", HERE / "tests/category.wyv"); expect(rc == 0 and "-[String twice]: a function" in out and "WYVS" not in out, out)
        f.write_text("@interface String\n@end\n" + in_main("")); rc, out = run(WYVEC, "check", f); expect(rc == 1, out)
        # the script that moves older sources over
        f.write_text('WYV_ASSUME_NONNULL_BEGIN\ntypedef WYV_ENUM(int, Color) { Red, Green };\nint main(void) { WYVByte q = \'"\'; WYVString *s = @"WYVString \\" WYVByte"; WYVLog(@"%@ %d %d", s, (int)q, Green); return 0; }\n')
        rc, out = run(WYVEC, "run", HERE / "tools/drop_prefix.wyv", "--", f); expect(rc == 0, out)
        rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == 'WYVString " WYVByte 34 1\n', f.read_text() + out)
        both = "@interface File\n@end\n" + in_main('BOOL b = [WYVFile isReadableFileAtPath:@"a"];'); f.write_text(both)
        rc, out = run(WYVEC, "run", HERE / "tools/drop_prefix.wyv", "--", f); expect(rc == 1 and "called File" in out and f.read_text() == both, out)

TOTALS = '2147483648 2147483648 258 0\n2305843011361177599 2305843011361177599 -2305843009213693693 2305843009213693951\n2305843011361177600 2305843011361177600 -2305843009213693694 2305843009213693952\n-2305843007066210304 -2305843007066210304 2305843009213694210 -2305843009213693952\n-2305843007066210305 -2305843007066210305 2305843009213694211 -2305843009213693953\n9223372036854775805 9223372036854775805 -9223372034707291899 9223372034707292157\n-9223372032559808513 -9223372032559808513 9223372034707292419 -9223372034707292161\n23622320127 17\n'
# one more than there is room for, at the first element and at the last
OVER = [("of", "[1, 0]", "9223372036854775807"), ("named", "[1, 0]", "9223372036854775807"), ("of", "[0, -1]", "-9223372036854775807 - 1"), ("of", "[2147483647, 1]", "9223372034707292160"),
    ("ofBytes", "[(Byte)0, (Byte)1]", "9223372036854775807")]
def totals():
    rc, out = run(WYVEC, "run", HERE / "tests/totals.wyv"); expect(rc == 0 and out == TOTALS, out)
    source = (HERE / "tests/totals.wyv").read_text().split("int main(void)")[0]
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for name, xs, start in OVER:
            f.write_text(source + in_main(f'Array<{"Byte" if "Bytes" in name else "int"}> *xs = @{xs}; Int64 s = {start}; Log(@"%ld", [Totals {name}:xs from:s]);'))
            rc, out = run(WYVEC, "run", f); expect(rc not in (0, 1) and "stopped" in out, f"{name} {xs} {start}: {rc} {out}")

ROWS_AT = '179\n15\n1289\n6689 7\n32 2\n-49\n6891\n7891 3\n72 6 6\na bc \n'
def rows_at():
    rc, out = run(WYVEC, "run", HERE / "tests/rowsat.wyv"); expect(rc == 0 and out == ROWS_AT, out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        # the program stops where it would without a name for the row, and only there
        for body, said in [("for (UInteger j = 0; j < rows[i].count; j++) { s += rows[i][j]; }", "a"), ("for (UInteger j = 5; j < rows[i].count; j++) { }", "a"),
                           ('for (UInteger j = 0; j <= rows[0].count; j++) { Print(@"%d", rows[0][j]); }', "a12"), ("UInteger n = 0; while (n > 0 && n < rows[i].count) { n++; }", "aend")]:
            f.write_text(in_main('MutableArray<Array<int> *> *rows = [MutableArray array]; [rows addObject:@[1, 2]]; int s = 0; UInteger i = 1; Print(@"a"); ' + body + ' Print(@"end");'))
            rc, out = run(WYVEC, "run", f); expect((rc == 0) == (said == "aend") and out.startswith(said) and ("end" in out) == (rc == 0), f"{body}: {rc} {out}")

def fixed():
    rc, out = run(WYVEC, "run", HERE / "tests/fixed.wyv"); expect(rc == 0 and out == "3 7 4\n4 7 1 20\n3 0 4 9\n1 2\n", out)
    said = "is an `Array`, which does not change"
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for body, want in [("x[0] = 3;", said), ("x[0] += 3;", said), ("x[0]++;", said), ("[x sort];", said), ("[T put:x count:2];", said), ("[x addObject:1];", ""),
                           ("void (^g)(void) = ^{ x[0] = 2; }; g();", "`const`"), ("Array<int> *y = [T two]; y[0] = 1;", said),
                           ("Array<B> *y = @[[B new]]; y[0].k = 1;", said), ("Array<B> *y = @[[B new]]; B b = [B new]; y[0] = b;", said),
                           ("Array<int> *y = [Array arrayWithLength:2];", "nothing could fill"), ("Array<int> *y = [Array<int> arrayWithLength:2];", "nothing could fill"),
                           ("int *y = [MutableArray arrayWithLength:2];", "an array of what?"), ("MutableArray<String *> *y = [MutableArray arrayWithLength:2];", "starts with a length")]:
            f.write_text("@interface B : Struct\n@property int k;\n@end\n@interface T\n+ (Array<int> *)two;\n@bounds(p: n)\n+ (void)put:(int *)p count:(UInteger)n;\n@end\n"
                         "@implementation T\n+ (Array<int> *)two { return [T two]; }\n+ (void)put:(int *)p count:(UInteger)n { }\n@end\n"
                         "int main(void) { Array<int> *x = @[1, 2]; " + body + " return 0; }\n")
            rc, out = run(WYVEC, "check", f); expect(rc in (1, 3) and want in out and "WYV" not in out, f"{body}: {rc} {out}")

HELD = """typedef struct { int k; float f; } B;
@interface P : Struct
@property Array<int> *xs;
@property int n;
@end
@interface Q : Struct
@property Array<B> *bs;
@property Array<double> *ds;
@property P p;
@property String *s;
@end
@interface P ()
- (int)at:(UInteger)i;
- (void)twice;
- (Array<int> *)all;
+ (Array<int> *)up:(int)n;
+ (int)sum:(Array<int> *)a;
+ (void)fill:(MutableArray<P> *)ps;
+ (void)c:(int *)p;
- (String *)words;
@end
@implementation P
- (int)at:(UInteger)i { return self.xs[i]; }
- (void)twice { MutableArray<int> *m = [MutableArray array]; for (int x in self.xs) { [m addObject:x * 2]; } self.xs = m; }
- (Array<int> *)all { return self.xs; }
+ (Array<int> *)up:(int)n { MutableArray<int> *m = [MutableArray array]; for (int i = 0; i < n; i++) { [m addObject:i]; } return m; }
+ (int)sum:(Array<int> *)a { int s = 0; for (int x in a) { s += x; } return s; }
+ (void)fill:(MutableArray<P> *)ps { for (int i = 0; i < 3; i++) { P p = [P new]; p.xs = [P up:i + 1]; [ps addObject:p]; } }
+ (void)c:(int *)p { }
- (String *)words { return [String stringWithFormat:@"%zu", self.xs.count]; }
@end
int main(void) { P a = [P new]; a.xs = @[5, 6, 7]; MutableArray<P> *ps = [MutableArray array]; [ps addObject:a]; Q q = [Q new]; MAIN return 0; }
"""
WITH_HELD = [
    ('B b = {4, 1.0f}; Array<B> *l = @[b, b]; q.bs = l; MutableArray<Q> *qs = [MutableArray array]; [qs addObject:q]; B c = qs[0].bs[1]; MutableArray<B> *m = [MutableArray array]; [m addObject:qs[0].bs[0]]; m[0] = qs[0].bs[1]; Log(@"%d %d", c.k, m[0].k);', '4 4'),
    ('Log(@"%d", [a at:2]);', '7'),
    ('Log(@"%d", [a at:3]);', '!stopped'),
    ('Log(@"%d", a.xs[3]);', '!stopped'),
    ('UInteger i = 3; Log(@"%d", ps[0].xs[i]);', '!stopped'),
    ('P z = [P new]; Log(@"%d", z.xs[0]);', '!stopped'),
    ('[a twice]; Log(@"%d %d", a.xs[0], ps[0].xs[0]);', '10 5'),
    ('[ps[0] twice]; Log(@"%d %d", a.xs[0], ps[0].xs[0]);', '5 10'),
    ('a.xs = [P up:4]; Log(@"%d", [P sum:a.xs]);', '6'),
    ('Log(@"%d", [P sum:ps[0].xs]);', '18'),
    ('a.xs = a.xs; Log(@"%d", [P sum:a.xs]);', '18'),
    ('ps[0].xs = a.xs; Log(@"%d", [P sum:ps[0].xs]);', '18'),
    ('[P fill:ps]; int s = 0; for (P p in ps) { for (int x in p.xs) { s += x; } } Log(@"%zu %d", ps.count, s);', '4 22'),
    ('q.bs = @[[B new]]; Log(@"%zu %d", q.bs.count, q.bs[0].k);', '1 0'),
    ('B b = {3, 1.5f}; q.bs = @[b, b]; b.k = 9; Log(@"%d %.1f", q.bs[1].k, q.bs[0].f);', '3 1.5'),
    ('B b = {3, 1.5f}; q.bs = @[b, b]; B c = q.bs[1]; Log(@"%d", c.k);', '3'),
    ('B b = {3, 1.5f}; q.bs = @[b, b]; int s = 0; for (B c in q.bs) { s += c.k; } Log(@"%d", s);', '6'),
    ('q.ds = @[1.5, 2.5]; Log(@"%.1f", q.ds[0] + q.ds[1]);', '4.0'),
    ('q.p = a; Log(@"%d", q.p.xs[1]);', '6'),
    ('q.p.xs = @[1]; Log(@"%d %d", q.p.xs[0], a.xs[0]);', '1 5'),
    ('Q r = q; r.p = a; r.ds = @[2.0]; q = r; Log(@"%zu %zu", q.ds.count, q.p.xs.count);', '1 3'),
    ('P b = {@[1, 2], 3}; Log(@"%d", b.n);', '!name first'),
    ('Array<int> *l = @[1, 2]; P b = {l, 3}; Log(@"%d %d", b.xs[1], b.n);', '2 3'),
    ('P b = {.n = 3}; Log(@"%zu %d", b.xs.count, b.n);', '0 3'),
    ('MutableArray<int> *m = [a.xs mutableCopy]; [m addObject:1]; Log(@"%zu %zu", m.count, a.xs.count);', '4 3'),
    ('MutableArray<int> *m = [MutableArray array]; [m addObjectsFromArray:a.xs]; Log(@"%zu", m.count);', '3'),
    ('a.xs[0] = 1;', '!does not change'),
    ('[a.xs addObject:1];', '!does not change'),
    ('ps[0].xs[0] = 1;', '!does not change'),
    ('[ps[0].xs addObject:1];', '!does not change'),
    ('a.xs.count = 1;', '!does not change'),
    ('q.bs[0].k = 1;', '!does not change'),
    ('[a.xs sort];', '!does not change'),
    ('a.xs = 3;', '!is needed here'),
    ('a.xs = @"x";', '!is needed here'),
    ('Array<double> *l = @[1.0]; a.xs = l;', '!error'),
    ('a.xs = [P new];', '!is needed here'),
    ('[P c:a.xs];', '!may write through'),
    ('Log(@"%d", [P with].xs[0]);', '!error'),
    ('@autoreleasepool { Log(@"%d", [P sum:a.xs]); }', '18'),
    ('@autoreleasepool { a.xs = @[1]; } Log(@"%d %zu", a.xs[0], a.xs.count);', '1 1'),
    ('@autoreleasepool { P b = a; b.xs = @[1, 2]; Log(@"%d %d", b.xs[1], a.xs[1]); }', '2 6'),
    ('Array<int> *l = a.xs; a.xs = @[1]; Log(@"%d %zu", l[0], l.count);', '5 3'),
    ('Array<int> *l = a.xs; l[0] = 1;', '!does not change'),
    ('Array<int> *l = a.xs; Array<int> *k = l; Log(@"%d", k[1]);', '6'),
    ('Array<int> *l = ps[0].xs; for (int x in l) { Print(@"%d ", x); }', '5 6 7'),
    ('for (int x in ps[0].xs) { Print(@"%d ", x); }', '5 6 7'),
    ('for (UInteger i = 0; i < a.xs.count; i++) { Print(@"%d ", a.xs[i]); }', '5 6 7'),
    ('for (int x in a.xs) { a.xs = @[1]; Print(@"%d ", x); }', '5 6 7'),
    ('int (^g)(int) = ^(int i) { return a.xs[(UInteger)i]; }; Log(@"%d", g(1));', '6'),
    ('Array<int> *l = a.xs; int (^g)(int) = ^(int i) { return l[(UInteger)i]; }; Log(@"%d", g(1));', '6'),
    ('MutableDictionary<P> *d = [MutableDictionary dictionary]; d[@"a"] = a; P b = d[@"a"]; P c = d[@"b"]; Log(@"%d %zu", b.xs[1], c.xs.count);', '6 0'),
    ('MutableDictionary<P> *d = [MutableDictionary dictionary]; d[@"a"].xs = @[4]; P b = d[@"a"]; Log(@"%d", b.xs[0]);', '4'),
    ('Array<int> *l = [a all]; Log(@"%d", l[1]);', '6'),
    ('Log(@"%@", [a words]);', '3'),
    ('P b = a.n == 0 ? a : ps[0]; Log(@"%d", b.xs[0]);', '5'),
    ('[ps removeLastObject]; Log(@"%zu", ps.count);', '0'),
    ('[ps sortUsingComparator:^(P x, P y) { return x.xs[0] - y.xs[0]; }]; Log(@"%d", ps[0].xs[0]);', '5'),
    ('MutableDictionary<P> *d = [MutableDictionary dictionary]; P b = d[@"a"]; b.xs = @[4]; d[@"a"] = b; for (String *k in d) { P c = d[k]; Print(@"%d", c.xs[0]); }', '4'),
    ('Array<int> *axs = @[9]; for (int x in a.xs) { for (int y in axs) { Print(@"%d", x * y); } }', '455463'),
    ('for (int x in a.xs) { for (int y in a.xs) { if (x < y) { Print(@"%d%d ", x, y); } } }', '56 57 67'),
    ('for (int x in a.xs) { Print(@"%d", x); } for (int x in a.xs) { Print(@"%d", x); }', '567567'),
    ('for (UInteger i = 0; i < a.xs.count; i++) { a.xs = @[1, 2]; Print(@"%d ", a.xs[i]); }', '1 2'),
    ('for (UInteger i = 0; i < a.xs.count; i++) { [a twice]; Print(@"%d ", a.xs[i]); }', '10 24 56'),
    ('int i = 0; while (i < a.xs.count) { Print(@"%d ", a.xs[i]); i += 2; }', '5 7'),
    ('for (UInteger i = 0; i <= a.xs.count; i++) { Print(@"%d ", a.xs[i]); }', '!stopped'),
    ('for (UInteger i = 0; i < a.xs.count; i++) { for (UInteger j = 0; j < a.xs.count; j++) { Print(@"%d", a.xs[i] - a.xs[j]); } }', '0-1-210-1210'),
    ('Array<int> *l = a.xs; void (^g)(void) = ^{ for (int x in l) { Print(@"%d", x); } }; a.xs = @[]; g();', '567'),
    ('void (^g)(void) = ^{ for (int x in a.xs) { Print(@"%d", x); } }; a.xs = @[]; g();', '567'),
    ('@autoreleasepool { for (int x in a.xs) { Print(@"%d", x); } P b = [P new]; b.xs = a.xs; b.xs = @[4]; Print(@"%d", b.xs[0]); }', '5674'),
    ('B b = {3, 1.5f}; q.bs = @[b, b]; float s = 0; for (UInteger i = 0; i < q.bs.count; i++) { s += q.bs[i].f; } Log(@"%.1f", s);', '3.0'),
    ('q.p = a; for (int x in q.p.xs) { Print(@"%d", x); }', '567'),
    ('P z = [P new]; for (int x in z.xs) { Print(@"%d", x); } Print(@".");', '.'),
    ('q.p = a; for (UInteger i = 0; i < q.p.xs.count; i++) { [q.p twice]; Print(@"%d ", q.p.xs[i]); }', '10 24 56'),
    ('UInteger i = 0; while (i < a.xs.count) { P b = a; [b twice]; Print(@"%d ", a.xs[i]); i++; if (i == 2) { a = b; } }', '5 6 14'),
    ('for (UInteger i = 0; i < a.xs.count; i++) { q.p = a; q.p.xs = @[1]; Print(@"%d ", a.xs[i]); }', '5 6 7'),
    ('Array<int> *l = a.xs; for (UInteger i = 0; i < l.count; i++) { for (int x in l) { Print(@"%d", x * l[i]); } }', '253035303642354249'),
]
HELD_SAYS = '0\n3 5 7 12\n12 12\n3 4 0\n3 4 5 10 11 2 11 made\n3 21\n'
def held_uses(k):
    """An array as a property: what each use gives, and what is refused. `!` begins what an error says; `!stopped` is a run-time check."""
    with tempfile.TemporaryDirectory() as d:
        def one(k):
            (body, want), f = WITH_HELD[k // 2], Path(d) / f"a{k}.wyv"
            f.write_text((HELD.replace("@property Array<", "@property (strong) Array<") if k % 2 else HELD).replace("MAIN", body)); rc, out = run(WYVEC, "run", f)
            expect((rc != 0 and want[1:] in out and "WYV" not in out) if want.startswith("!") else (rc == 0 and out.strip() == want.strip()), f"{body}: {rc} {out[:400]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(k, 2 * len(WITH_HELD), CHANCE_PARTS)))

def held_ways(k):
    with tempfile.TemporaryDirectory() as d:
        # a method that gives the struct a new array, and returns a string: with and without strings in the struct
        ways = ['String *s = [a grow]; Log(@"%@ %zu", s, a.xs.count);', 'Log(@"%@ %zu", [a grow], (UInteger)3);', 'P b = [P new]; Log(@"%@ %zu", [b grow], b.xs.count);',
                'MutableArray<P> *ps = [MutableArray array]; [ps addObject:a]; String *s = [ps[0] grow]; Log(@"%@ %zu", s, ps[0].xs.count);',
                'if ([[a grow] length] > 0) { Log(@"%@ %zu", [[a grow] stringByAppendingString:@""], a.xs.count); }']
        all = []
        for more in ["", "@property String *t;\n"]:
            sets = 'self.t = @"tt"; ' if more else ""
            for value, said in [('@"grown"', "grown"), ('[String stringWithFormat:@"%zu", _xs.count]', "3"), ("[self name]", "me")] + ([("self.t", "tt")] if more else []):
                all += [(more, sets, value, said, way) for way in ways]
        def one(j):
            (more, sets, value, said, way), f = all[j], Path(d) / f"w{j}.wyv"
            f.write_text(f"@interface P : Struct\n@property Array<int> *xs;\n{more}- (String *)grow;\n- (String *)name;\n@end\n@implementation P\n"
                         f"- (String *)grow {{ self.xs = @[1, 2, 3]; {sets}return {value}; }}\n- (String *)name {{ return @\"me\"; }}\n@end\n" + in_main("P a = [P new]; " + way))
            rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == f"{said} 3\n", f"{more}{value} {way}: {rc} {out[:300]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(k, len(all), CHANCE_PARTS)))

def held():
    """The ways to hold it, each type of element, and methods that give the struct another one."""
    rc, out = run(WYVEC, "run", HERE / "tests/held.wyv"); expect(rc == 0 and out == HELD_SAYS, out)
    with tempfile.TemporaryDirectory() as d:
        for how, want in [("strong", None), ("copy", None), ("nonatomic, strong", None), ("copy, strong", "either `copy` or `strong`")]:
            f = Path(d) / "how.wyv"; f.write_text(f"@interface P : Struct\n@property ({how}) Array<int> *xs;\n@end\n" + in_main("P a = [P new];")); rc, out = run(WYVEC, "check", f)
            expect(rc == REFUSED and want in out if want else rc == 0, (how, out))
        f.write_text("@interface P : Struct\n@property (strong) MutableArray<int> *xs;\n@end\n" + in_main("P a = [P new];")); rc, out = run(WYVEC, "check", f)
        expect(rc == REFUSED and "would be one array in two structs" in out, out)
        # each by itself: nothing else in the program asks for what the library has for it
        f = Path(d) / "alone.wyv"
        for kind, value, shown in [("int", "@[1, 2]", "%d"), ("Byte", "@[1, 2]", "%d"), ("BOOL", "@[NO, YES]", "%d"), ("double", "@[1.0, 2.0]", "%.0f"), ("UInteger", "@[1, 2]", "%zu"), ("Int64", "@[1, 2]", "%lld"), ("float", "@[1.0f, 2.0f]", "%.0f")]:
            f.write_text(f"@interface P : Struct\n@property Array<{kind}> *xs;\n@end\n" + in_main(f'P a = [P new]; a.xs = {value}; P b = a; b.xs = a.xs; Print(@"%zu {shown}", b.xs.count, {"b.xs[1] ? 1 : 0" if kind == "BOOL" else "(int)b.xs[1]" if kind == "Byte" else "b.xs[1]"});'))
            rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == ("2 1" if kind == "BOOL" else "2 2"), f"{kind}: {rc} {out[:300]}")
        f.write_text("typedef struct { int k; } B;\n@interface P : Struct\n@property Array<B> *bs;\n@end\n" + in_main('P a = [P new]; B b = {4}; a.bs = @[b]; Print(@"%d", a.bs[0].k);'))
        rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "4", f"structs: {rc} {out[:300]}")

MOVABLE = """typedef struct { int k; float f; } B;
@interface P : Struct
@property MutableArray<int> *xs;
@property int n;
@end
@interface Q : Struct
@property MutableArray<B> *bs;
@property MutableArray<double> *ds;
@property P p;
@property String *s;
@end
@interface P ()
- (int)at:(UInteger)i;
- (void)twice;
- (Array<int> *)all;
- (void)add:(int)x;
- (int)both:(P)o;
+ (int)take:(P)p;
+ (P)same:(P)p;
+ (P)fresh;
+ (int)change:(MutableArray<P> *)ps with:(P)p;
+ (Array<int> *)up:(int)n;
+ (int)sum:(Array<int> *)a;
+ (void)fill:(MutableArray<P> *)ps;
+ (void)c:(int *)p;
- (String *)words;
@end
@implementation P
- (int)at:(UInteger)i { return self.xs[i]; }
- (void)twice { MutableArray<int> *m = [MutableArray array]; for (int x in self.xs) { [m addObject:x * 2]; } self.xs = m; }
- (Array<int> *)all { return self.xs; }
+ (Array<int> *)up:(int)n { MutableArray<int> *m = [MutableArray array]; for (int i = 0; i < n; i++) { [m addObject:i]; } return m; }
+ (int)sum:(Array<int> *)a { int s = 0; for (int x in a) { s += x; } return s; }
+ (void)fill:(MutableArray<P> *)ps { for (int i = 0; i < 3; i++) { P p = [P new]; p.xs = [P up:i + 1]; [ps addObject:p]; } }
+ (void)c:(int *)p { }
- (void)add:(int)x { [self.xs addObject:x]; }
- (int)both:(P)o { [self.xs addObject:8]; self.xs[0] = 100; return o.xs[0] * 10 + (int)o.xs.count; }
+ (int)take:(P)p { return [P sum:p.xs]; }
+ (P)same:(P)p { return p; }
+ (P)fresh { P p = [P new]; [p.xs addObject:1]; return p; }
+ (int)change:(MutableArray<P> *)ps with:(P)p { ps[0].xs[0] = 50; return p.xs[0]; }
- (String *)words { return [String stringWithFormat:@"%zu", self.xs.count]; }
@end
int main(void) { P a = [P new]; a.xs = @[5, 6, 7]; MutableArray<P> *ps = [MutableArray array]; [ps addObject:a]; Q q = [Q new]; MAIN return 0; }
"""
WITH_MOVABLE = [
    ('B b = {4, 1.0f}; [q.bs addObject:b]; [q.ds addObject:1.0]; Q r = [Q new]; r = q; q.bs[0].k = 9; q.ds[0] = 5.0; MutableArray<Q> *qs = [MutableArray array]; [qs addObject:r]; r.bs[0].k = 7; r.ds[0] = 6.0; Log(@"%d %.0f %d %.0f", qs[0].bs[0].k, qs[0].ds[0], r.bs[0].k, r.ds[0]);', '4 1 7 6'),
    ('B b = {4, 1.0f}; Array<B> *l = @[b, b]; q.bs = l; MutableArray<Q> *qs = [MutableArray array]; [qs addObject:q]; B c = qs[0].bs[1]; MutableArray<B> *m = [MutableArray array]; [m addObject:qs[0].bs[0]]; m[0] = qs[0].bs[1]; Log(@"%d %d", c.k, m[0].k);', '4 4'),
    ('B b = {4, 1.0f}; [q.bs addObject:b]; MutableArray<Q> *qs = [MutableArray array]; [qs addObject:q]; Array<B> *l = qs[0].bs; qs[0].bs[0].k = 6; Log(@"%zu %d", l.count, l[0].k);', '1 4'),
    ('B b = {4, 1.0f}; [q.bs addObject:b]; for (B c in q.bs) { [q.bs addObject:c]; } Log(@"%zu %d", q.bs.count, q.bs[1].k);', '2 4'),
    ('Array<int> *l = a.xs; [a.xs addObject:1]; Log(@"%zu %zu %zu", l.count, l.length, a.xs.count);', '3 3 4'),
    ('Array<int> *l = a.xs; [a.xs removeAllObjects]; int s = 0; for (UInteger i = 0; i < l.count; i++) { s += l[i]; } for (int x in l) { s += x; } Log(@"%d %d", s, [P sum:l]);', '36 18'),
    ('Array<int> *l = ps[0].xs; [ps[0] add:1]; Log(@"%zu %d", [l count], l[2]);', '3 7'),
    ('Array<int> *l = a.xs; a.xs[0] = 1; int (^g)(void) = ^{ return l[0] + (int)l.count; }; Log(@"%d", g());', '8'),
    ('Array<B> *l = q.bs; B b = {4, 1.0f}; [q.bs addObject:b]; Array<B> *k = q.bs; q.bs[0].k = 5; Log(@"%zu %zu %d", l.count, k.count, k[0].k);', '0 1 4'),
    ('[a.xs addObject:8]; Log(@"%zu %d %zu", a.xs.count, a.xs[3], ps[0].xs.count);', '4 8 3'),
    ('a.xs[0] = 1; Log(@"%d %d", a.xs[0], ps[0].xs[0]);', '1 5'),
    ('a.xs[0] += 10; a.xs[1]++; Log(@"%d %d", a.xs[0], a.xs[1]);', '15 7'),
    ('ps[0].xs[0] = 1; ps[0].xs[1] += 4; Log(@"%d %d %d", a.xs[0], ps[0].xs[0], ps[0].xs[1]);', '5 1 10'),
    ('[ps[0].xs addObject:9]; Log(@"%zu %d %zu", ps[0].xs.count, ps[0].xs[3], a.xs.count);', '4 9 3'),
    ('[a.xs removeLastObject]; [a.xs addObject:3]; Log(@"%zu %d %d", a.xs.count, a.xs[2], ps[0].xs[2]);', '3 3 7'),
    ('[a.xs removeAllObjects]; Print(@"%zu %zu ", a.xs.count, ps[0].xs.count); [a.xs addObject:1]; Log(@"%d", a.xs[0]);', '0 3 1'),
    ('[a.xs removeAllObjects]; [a.xs removeLastObject];', '!stopped'),
    ('a.xs[3] = 1;', '!stopped'),
    ('ps[0].xs[3] = 1;', '!stopped'),
    ('P b = a; [b.xs addObject:1]; b.xs[0] = 9; Log(@"%zu %d %zu %d", a.xs.count, a.xs[0], b.xs.count, b.xs[0]);', '3 5 4 9'),
    ('P b = a; a.xs[0] = 9; Log(@"%d %d", a.xs[0], b.xs[0]);', '9 5'),
    ('P b = a; [a twice]; Log(@"%d %d", a.xs[0], b.xs[0]);', '10 5'),
    ('P b = a; [b add:4]; Log(@"%zu %zu", a.xs.count, b.xs.count);', '3 4'),
    ('P b = ps[0]; ps[0].xs[0] = 1; Log(@"%d %d", b.xs[0], ps[0].xs[0]);', '5 1'),
    ('P b = ps[0]; [ps[0] add:1]; [b add:2]; Log(@"%d %d", b.xs[3], ps[0].xs[3]);', '2 1'),
    ('P b = [P same:a]; b.xs[0] = 1; Log(@"%d %d", a.xs[0], b.xs[0]);', '5 1'),
    ('P b = [P fresh]; P c = [P fresh]; b.xs[0] = 3; Log(@"%d %d", b.xs[0], c.xs[0]);', '3 1'),
    ('[ps addObject:a]; [ps addObject:ps[0]]; ps[2].xs[0] = 1; Log(@"%d %d %d %d", a.xs[0], ps[0].xs[0], ps[1].xs[0], ps[2].xs[0]);', '5 5 5 1'),
    ('[ps addObject:a]; ps[1] = ps[0]; ps[1].xs[1] = 0; Log(@"%d %d", ps[0].xs[1], ps[1].xs[1]);', '6 0'),
    ('b[0] = a;', '!error'),
    ('P b[2]; b[0] = a; b[1] = b[0]; b[1].xs[0] = 1; Log(@"%d %d %d", a.xs[0], b[0].xs[0], b[1].xs[0]);', '5 5 1'),
    ('MutableArray<P> *qs = [ps mutableCopy]; qs[0].xs[0] = 1; Log(@"%d %d", ps[0].xs[0], qs[0].xs[0]);', '5 1'),
    ('Array<P> *qs = @[a, a]; a.xs[0] = 1; Log(@"%d %d", qs[0].xs[0], qs[1].xs[0]);', '5 5'),
    ('q.p = a; q.p.xs[0] = 1; Q r = q; [r.p.xs addObject:4]; Log(@"%d %d %zu %zu", a.xs[0], q.p.xs[0], q.p.xs.count, r.p.xs.count);', '5 1 3 4'),
    ('P b = q.p; [b.xs addObject:1]; Log(@"%zu %zu", q.p.xs.count, b.xs.count);', '0 1'),
    ('q.p = a; [q.p twice]; a = q.p; a.xs[0] = 0; Log(@"%d %d", q.p.xs[0], a.xs[0]);', '10 0'),
    ('Log(@"%d %zu", [a both:a], a.xs.count);', '53 4'),
    ('Log(@"%d %d", [P change:ps with:ps[0]], ps[0].xs[0]);', '5 50'),
    ('Log(@"%d", [P take:a]);', '18'),
    ('P b = a.n == 0 ? a : ps[0]; b.xs[0] = 1; Log(@"%d %d", a.xs[0], b.xs[0]);', '5 1'),
    ('P b; b = a; b.xs[0] = 1; Log(@"%d %d", a.xs[0], b.xs[0]);', '5 1'),
    ('a = a; a.xs[0] = 1; Log(@"%d %zu", a.xs[0], a.xs.count);', '1 3'),
    ('a.xs = a.xs; a.xs[0] = 1; Log(@"%d", a.xs[0]);', '1'),
    ('ps[0].xs = a.xs; ps[0].xs[0] = 1; Log(@"%d %d", a.xs[0], ps[0].xs[0]);', '5 1'),
    ('MutableArray<int> *m = [@[1, 2] mutableCopy]; a.xs = m; m[0] = 9; a.xs[1] = 7; Log(@"%d %d %d", a.xs[0], a.xs[1], m[1]);', '1 7 2'),
    ('a.xs = [MutableArray array]; Log(@"%zu", a.xs.count);', '0'),
    ('a.xs = [[MutableArray alloc] init]; Log(@"%zu", a.xs.count);', '0'),
    ('a.xs = [MutableArray<int> arrayWithLength:2]; a.xs[1] = 3; Log(@"%zu %d", a.xs.count, a.xs[0] + a.xs[1]);', '2 3'),
    ('a.xs = [ps[0].xs mutableCopy]; a.xs[0] = 1; Log(@"%d %d", a.xs[0], ps[0].xs[0]);', '1 5'),
    ('a.xs = nil;', '!`@[]` empties it'),
    ('a.xs = @[]; [a.xs addObject:2]; Log(@"%d", a.xs[0]);', '2'),
    ('[a.xs addObjectsFromArray:ps[0].xs]; Log(@"%zu %d", a.xs.count, a.xs[5]);', '6 7'),
    ('[a.xs addObjectsFromArray:a.xs]; Log(@"%zu %d", a.xs.count, a.xs[5]);', '6 7'),
    ('Array<int> *l = @[1, 2]; [a.xs addObjectsFromArray:l]; Log(@"%zu %d", a.xs.count, a.xs[4]);', '5 2'),
    ('for (int i = 0; i < 1000; i++) { [a.xs addObject:i]; [ps[0].xs addObject:-i]; } int s = 0; for (int x in a.xs) { s += x; } for (int x in ps[0].xs) { s += x; } Log(@"%zu %d", a.xs.count, s);', '1003 36'),
    ('for (int i = 0; i < 100; i++) { P b = a; b.xs[0] = i; [b.xs addObject:i]; [ps addObject:b]; } int s = 0; for (P p in ps) { s += p.xs[0]; } Log(@"%d %d %zu", s, a.xs[0], ps[50].xs.count);', '4955 5 4'),
    ('for (P p in ps) { p.xs[0] = 1; [p.xs addObject:3]; Print(@"%zu ", p.xs.count); } Log(@"%d %zu", ps[0].xs[0], ps[0].xs.count);', '4 5 3'),
    ('for (P p in ps) { ps[0].xs[0] = 1; Log(@"%d %d", p.xs[0], ps[0].xs[0]); }', '5 1'),
    ('for (P p in ps) { a = p; } a.xs[0] = 2; Log(@"%d %d", ps[0].xs[0], a.xs[0]);', '5 2'),
    ('for (int x in a.xs) { [a.xs addObject:x]; } Log(@"%zu", a.xs.count);', '6'),
    ('for (int x in a.xs) { a.xs[1] = 0; Print(@"%d ", x); }', '5 6 7'),
    ('for (int x in a.xs) { a.n += x; } Log(@"%d", a.n);', '18'),
    ('for (UInteger i = 0; i < a.xs.count; i++) { a.xs[i] *= 2; } Log(@"%d %d", a.xs[2], ps[0].xs[2]);', '14 7'),
    ('for (UInteger i = 0; i < a.xs.count; i++) { if (a.xs[i] == 6) { [a.xs addObject:1]; } Print(@"%d ", a.xs[i]); }', '5 6 7 1'),
    ('UInteger k = 0; while (a.xs.count > 0) { [a.xs removeLastObject]; k++; } Log(@"%zu", k);', '3'),
    ('Array<int> *l = a.xs; a.xs[0] = 1; Log(@"%d %d", l[0], a.xs[0]);', '5 1'),
    ('Array<int> *l = a.xs; [a twice]; Log(@"%d %d", l[0], a.xs[0]);', '5 10'),
    ('Array<int> *l = a.xs; Log(@"%d", l[0]);', '5'),
    ('Array<int> *l = a.xs; l[0] = 1;', '!does not change'),
    ('MutableArray<int> *m = a.xs; [m addObject:4]; m[0] = 1; Log(@"%zu %d %zu", a.xs.count, a.xs[0], m.count);', '4 1 4'),
    ('MutableArray<int> *m = a.xs; for (int x in m) { Print(@"%d", x); }', '567'),
    ('MutableArray<int> *m = [a.xs mutableCopy]; m[0] = 1; [m sort]; a.xs = m; Log(@"%d %d", a.xs[0], ps[0].xs[0]);', '1 5'),
    ('a.xs = @[3, 1, 2]; [a.xs sort]; Log(@"%d %d %d", a.xs[0], a.xs[2], ps[0].xs[0]);', '1 3 5'),
    ('int (^g)(void) = ^{ return a.xs[0]; }; a.xs[0] = 1; Log(@"%d", g());', '5'),
    ('void (^g)(void) = ^{ [a.xs addObject:1]; }; g();', '!error'),
    ('MutableDictionary<P> *d = [MutableDictionary dictionary]; d[@"a"] = a; a.xs[0] = 1; P b = d[@"a"]; b.xs[1] = 2; P c = d[@"a"]; Log(@"%d %d", c.xs[0], c.xs[1]);', '5 6'),
    ('MutableDictionary<P> *d = [MutableDictionary dictionary]; d[@"a"] = a; d[@"b"] = d[@"a"]; P b = d[@"b"]; [b add:1]; d[@"b"] = b; P c = d[@"a"]; P e = d[@"b"]; Log(@"%zu %zu", c.xs.count, e.xs.count);', '3 4'),
    ('[ps addObject:a]; ps[1].xs[0] = 1; [ps sortUsingComparator:^(P x, P y) { return x.xs[0] - y.xs[0]; }]; ps[0].xs[0] = 7; Log(@"%d %d %d", ps[0].xs[0], ps[1].xs[0], a.xs[0]);', '7 5 5'),
    ('@autoreleasepool { P b = a; [b.xs addObject:1]; b.xs[0] = 2; Log(@"%zu %d %zu %d", b.xs.count, b.xs[0], a.xs.count, a.xs[0]); }', '4 2 3 5'),
    ('@autoreleasepool { [a.xs addObject:1]; } Log(@"%zu", a.xs.count);', '4'),
    ('B b = {1, 2.0f}; [q.bs addObject:b]; [q.bs addObject:b]; q.bs[1].k = 5; q.bs[1].f += 1.0f; B c = q.bs[1]; Log(@"%d %d %.1f %d", q.bs[0].k, q.bs[1].k, c.f, b.k);', '1 5 3.0 1'),
    ('B b = {1, 2.0f}; [q.bs addObject:b]; q.bs[0] = b; Q r = q; r.bs[0].k = 7; Log(@"%d %d", q.bs[0].k, r.bs[0].k);', '1 7'),
    ('[q.ds addObject:1.5]; q.ds[0] *= 2.0; Log(@"%.1f", q.ds[0]);', '3.0'),
    ('P b = a, c = b; c.xs[0] = 1; Log(@"%d %d %d", a.xs[0], b.xs[0], c.xs[0]);', '5 5 1'),
    ('P b; P c; c = b = a; c.xs[0] = 1; Log(@"%d %d %d", a.xs[0], b.xs[0], c.xs[0]);', '5 5 1'),
    ('MutableArray<int> *l = [@[1, 2] mutableCopy]; P b = {l, 3}; l[0] = 9; Log(@"%d %d", b.xs[0], b.n);', '1 3'),
    ('Array<int> *l = [a all]; a.xs[0] = 1; Log(@"%d", l[0]);', '5'),
    ('[a.xs removeLastObject]; P b = a; [b.xs addObject:1]; [a.xs addObject:2]; Log(@"%d %d", a.xs[2], b.xs[2]);', '2 1'),
    ('UInteger i = 0; [ps[i].xs addObject:4]; i = 1; Log(@"%zu", ps[0].xs.count);', '4'),
    ('MutableArray<int> *m = a.xs; a.xs = @[1]; [m addObject:4];', '!by another name'),
    ('MutableArray<int> *m = ps[0].xs; [m addObject:4]; Log(@"%zu %zu", ps[0].xs.count, a.xs.count);', '4 3'),
    ('MutableArray<int> *m = a.xs; [m removeLastObject]; for (UInteger i = 0; i < m.count; i++) { m[i] += 1; } Log(@"%d %d %zu", a.xs[0], ps[0].xs[0], a.xs.count);', '6 5 2'),
    ('a.xs = [ps[0].xs copy]; a.xs[0] = 1; Log(@"%d %d", a.xs[0], ps[0].xs[0]);', '1 5'),
    ('a.xs = [[MutableArray alloc] initWithCapacity:4]; [a.xs addObject:1]; Log(@"%zu", a.xs.count);', '1'),
    ('Array<int> *l = a.xs; [a add:1]; l[0] = 1;', '!does not change'),
]
MOVABLE_SAYS = '45 85 9 8\n1 5 7 46\n99 144\n9 10 9\n'
def movable():
    """A MutableArray as a property: a copy of a struct has one of its own, wherever it is made."""
    rc, out = run(WYVEC, "run", HERE / "tests/movable.wyv"); expect(rc == 0 and out == MOVABLE_SAYS, out)
    with tempfile.TemporaryDirectory() as d:
        def one(k):
            (body, want), f = WITH_MOVABLE[k], Path(d) / f"a{k}.wyv"; f.write_text(MOVABLE.replace("MAIN", body)); rc, out = run(WYVEC, "run", f)
            expect((rc != 0 and want[1:] in out and "WYV" not in out) if want.startswith("!") else (rc == 0 and out.strip() == want.strip()), f"{body}: {rc} {out[:400]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(len(WITH_MOVABLE))))

def movable_by_chance(k):
    sys.path.insert(0, str(HERE / "tests")); from random_held import program
    with tempfile.TemporaryDirectory() as d:
        def random_one(seed):
            text, want = program(seed); f = Path(d) / f"r{seed}.wyv"; f.write_text(text); rc, out = run(WYVEC, "run", f)
            expect(rc == 0 and out == want, f"seed {seed}: {rc} {out[:600]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(random_one, range(k, 40, CHANCE_PARTS)))

OUTER_POOLS = '1 1\n100 4950\n4951 9900\n3 12\n100 2450\n8 36\n21 21 210\n9 36\n9 8 0.5\nb\nn7 1 4\np29 30 435\n2 x 9 6\n-0-0 -1-1\n2 2\n50 4\n60 v0 v59\no other\n3\n4 8\n2 3\n'
def pools_by_chance(k):
    """These take a second or two each to compile, so they are not run beside each other."""
    sys.path.insert(0, str(HERE / "tests")); from random_pools import program
    with tempfile.TemporaryDirectory() as d:
        for seed in range(k, 60, CHANCE_PARTS):
            text, want = program(seed); f = Path(d) / f"r{seed}.wyv"; f.write_text(text); rc, out = run(WYVEC, "run", f)
            expect(rc == 0 and out == want, f"seed {seed}: {rc} {out[:600]}")

def outer_pools():
    """What grows in a pool inside the one it is from moves out when that closes, however it is left."""
    rc, out = run(WYVEC, "run", HERE / "tests/outer_pools.wyv"); expect(rc == 0 and out == OUTER_POOLS, out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"; f.write_text(in_main("String *s = @\"\"; @autoreleasepool { s = [@\"a\" stringByAppendingString:@\"b\"]; }")); rc, out = run(WYVEC, "check", f)
        expect(rc == UNSUPPORTED and "from inside this @autoreleasepool" in out, out)
        # a pool in which nothing from outside grows is as before
        for body, moves in [("[xs addObject:1];", True), ('Log(@"%zu", xs.count);', False), ("MutableArray<int> *t = [MutableArray array]; [t addObject:1];", False)]:
            f.write_text(in_main("MutableArray<int> *xs = [MutableArray array]; @autoreleasepool { " + body + " }")); rc, ir = run(WYVEC, "build", f)
            expect(rc == 0 and ("wyve_pool_aside" in ir) == moves, (body, rc, len(ir)))

FOUNDATION = '''7 5 [World] [Hello]
Bye, World
in order
-9223372036854775808 -9223372036854775808
9223372036854775807 9223372036854775807
9223372036854775807 9223372036854775807
-9223372036854775808 -9223372036854775808
-42 -42
7 7
0 0
0 0
2.50 101000
/a/b.txt: [b.txt] [txt] [/a/b] [/a] [/a/b.txt/q]
/a/b/: [b] [] [/a/b] [/a] [/a/b/q]
/: [/] [] [/] [/] [/q]
: [] [] [] [] [q]
.x: [.x] [] [.x] [] [.x/q]
a.: [a.] [] [a.] [] [a./q]
b.tar.gz: [b.tar.gz] [gz] [b.tar] [] [b.tar.gz/q]
a/.b/c: [c] [] [a/.b/c] [a/.b] [a/.b/c/q]
'''
TEXTS = "1 0 1 0\nTHE CAT AND THE OTHER CAT, é the cat and the other cat, é\nTc\n[The dog and the other dog, é]\n[The  and the other , é]\n[aaaaaa]\n[The cat and the other cat, é] [] []\nann__lee ANN__LEE 1\n"
def texts():
    rc, out = run(WYVEC, "run", HERE / "tests/texts.wyv"); expect(rc == 0 and out == TEXTS, out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"; f.write_text(in_main('String *s = @"abc"; Log(@"%c", [s characterAtIndex:s.length]);')); rc, out = run(WYVEC, "run", f); expect(rc not in (0, 1), out)
        # against Python, by chance
        import random; r = random.Random(7); lines, want = [], []
        for _ in range(60):
            s, a, b = ("".join(r.choice("abAB ") for _ in range(r.randint(lo, hi))) for lo, hi in ((0, 40), (1, 3), (0, 4)))
            lines.append(f'Log(@"%@|%@|%@|%d", [@"{s}" stringByReplacingOccurrencesOfString:@"{a}" withString:@"{b}"], [@"{s}" uppercaseString], [@"{s}" lowercaseString], [@"{s}" containsString:@"{a}"]);')
            want.append(f"{s.replace(a, b)}|{s.upper()}|{s.lower()}|{int(a in s)}")
        f.write_text(in_main(" ".join(lines))); rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "\n".join(want) + "\n", out[:600])

OWNED_STRINGS = "hello world world hello world changed\nchanged nged\nchanged\nchanged\n7 zz\n\nr0\nr1\nr2 4 111\n"
def owned_strings():
    """A string as a property: the same is printed whether each struct has its own, or copies of the struct share it."""
    sys.path.insert(0, str(HERE / "tests")); from random_strings import program, shared
    with tempfile.TemporaryDirectory() as d:
        def one(k):
            text = program(k) if k >= 0 else (HERE / "tests/owned_strings.wyv").read_text(); said = []
            for how in (text, shared(text)):
                f = Path(d) / f"a{k}{len(said)}.wyv"; f.write_text(how); rc, out = run(WYVEC, "run", f); expect(rc == 0, (k, rc, out[:400])); said.append(out)
            expect(said[0] == said[1] and (k >= 0 or said[0] == OWNED_STRINGS), (k, said[0][:500], said[1][:500]))
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(-1, 30)))
        f = Path(d) / "a.wyv"
        f.write_text("@interface P : Struct\n@property String *s;\n@end\n@interface T\n+ (int)f:(P)p;\n@end\n@implementation T\n+ (int)f:(const P)p { p.s = @\"a\"; return 1; }\n@end\n" + in_main("P p = [P new]; [T f:p];"))
        rc, out = run(WYVEC, "check", f); expect(rc == REFUSED and "`p` is `const`" in out, out)

def most_of(exe):
    """How a program ends, the most memory it had, in MB, and what it prints. On Linux that counts what the one had that started it, and
    this file is large: so a small Python does that."""
    small = "import os, subprocess, sys; p = subprocess.Popen(sys.argv[1:]); _, status, used = os.wait4(p.pid, 0); p.returncode = status; print(status, used.ru_maxrss, file=sys.stderr)"
    p = subprocess.run([sys.executable, "-I", "-c", small, str(exe)], capture_output=True, text=True); status, used = p.stderr.split()[-2:]
    return int(status), int(used) * (1 if sys.platform == "darwin" else 1024) / 1e6, p.stdout

REPLACED = ["p.xs = w; sum += p.xs[0];", "ps[0].xs = w; sum += ps[0].xs[0];", "p.xs = @[i, 2, 3]; sum += p.xs[0] - i + 1;", "p.xs = @[]; [p.xs addObject:1]; [p.xs addObject:i]; sum += p.xs[0];",
    "if (i % 2 == 0) { p.xs = w; } else { p.xs = @[1]; } sum += p.xs[0];", "P q = p; q.n = i; p = q; p.xs = w; sum += p.xs[0];", "p.xs[0] = 1; ps[0] = p; sum += ps[0].xs[0];", "p = [p with:i]; p.xs[0] = 1; sum += p.xs[0];",
    "p.ys = @[1, i]; sum += p.ys[0];", "p.ys = w; ps[0] = p; sum += ps[0].ys[0];", "P q = p; if (i % 2 == 0) { q.ys = w; } else { q.ys = p.xs; } p = q; sum += p.ys[0];",
    "p.s = [String stringWithFormat:@\"%d\", i]; sum += p.s.length > 0 ? 1 : 0;", "ps[0].s = @\"abc\"; p.s = [ps[0].s substringFromIndex:1]; sum += (int)p.s.length - 1;",
    # an array that is emptied and filled again: the places of what was in it are used again
    "[ps removeAllObjects]; P q = [P new]; q.s = @\"abc\"; q.ys = w; [ps addObject:q]; sum += (int)ps.count;", "[ps removeLastObject]; [ps addObject:p]; [ps addObject:p]; [ps removeLastObject]; sum += (int)ps.count;",
    "[ps removeAllObjects]; P q = p; q.s = @\"abcdefgh\"; [ps addObject:q]; ps[0] = q; sum += (int)ps[0].s.length - 7;"]
def replaced():
    """A property that gets another array again and again needs no more memory for it, in main and in a method."""
    with tempfile.TemporaryDirectory() as d:
        def one(k):
            f, e = Path(d) / f"a{k}.wyv", Path(d) / f"a{k}"
            loop = "for (int i = 0; i < 2000000; i++) { @autoreleasepool { " + REPLACED[k] + " } }"
            f.write_text("@interface P : Struct\n@property MutableArray<int> *xs;\n@property Array<int> *ys;\n@property String *s;\n@property int n;\n@end\n@interface P ()\n- (P)with:(int)i;\n- (int)run;\n@end\n@implementation P\n"
                "- (P)with:(int)i { P q = self; q.xs[0] = i; return q; }\n- (int)run { P p = self; int sum = 0; MutableArray<P> *ps = [MutableArray array]; [ps addObject:p]; "
                "MutableArray<int> *w = [@[1, 2, 3] mutableCopy]; " + loop.replace("p = [p with:i]", "p = [self with:i]") + " return sum; }\n@end\n"
                "int main(void) { P p = [P new]; p.xs = @[1, 2, 3]; MutableArray<P> *ps = [MutableArray array]; [ps addObject:p]; MutableArray<int> *w = [@[1, 2, 3] mutableCopy]; int sum = 0; "
                + loop + ' Log(@"%d %d", sum, [p run]); return 0; }\n')
            rc, out = run(WYVEC, "exe", f, "-o", e); expect(rc == 0, (REPLACED[k], out))
            status, most, out = most_of(e)
            # each new place would come to 160 MB and more
            expect(status == 0 and out == "2000000 2000000\n" and most < 100, (REPLACED[k], status, out, f"{most:.0f} MB"))
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(len(REPLACED))))

def starred():
    rc, out = run(WYVEC, "run", HERE / "tests/starred.wyv"); expect(rc == 0 and out == "list three one one 8 ab 6 end\n", out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for code, want in [("@interface P : Struct\n@property (copy) int x;\n@end\n", "`copy` has no meaning here"),
                           ("static String *const N = @\"a\";\nint main(void) { N = @\"b\"; return 0; }\n", "`N` is `const`"),
                           ("int main(void) { String *const s = @\"a\"; s = @\"b\"; return 0; }\n", "`s` is `const`")]:
            f.write_text(code); rc, out = run(WYVEC, "check", f); expect(rc == 1 and want in out, code + out)

def variables():
    for env in ({}, PIECES):
        rc, out = run(WYVEC, "run", HERE / "tests/variables.wyv", env=env); expect(rc == 0 and out == VARIABLES, out)
    sys.path.insert(0, str(HERE / "tests")); from random_variables import program
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for seed in range(1000, 1020):
            text, want = program(seed); f.write_text(text)
            rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == want, f"seed {seed}: {out[:600]}")
        for code, want in WITH_VARIABLE:
            f.write_text("@interface T\n+ (String)f:(String)p;\n@end\n@implementation T\n+ (String)f:(String)p { " + (code[2:] if code.startswith("f:") else "return p;") + " }\n@end\nint main(void)\n{\n    String s = @\"abc\"; " + ("Log(@\"%@\", [T f:s]);" if code.startswith("f:") else code) + "\n    return 0;\n}\n")
            rc, out = run(WYVEC, "run", f); expect((rc != 0 and want[1:] in out) if want.startswith("!") else (rc == 0 and out == want), f"{code}: {out[:400]}")
WITH_VARIABLE = [('s = @"x"; Log(@"%@", s);', "x\n"), ('s += @"x";', "!a string has no `+`"), ('s = 3;', "!error"), ('s.length = 2;', "!error"), ('s = [s substringFromIndex:4];', "!stopped by"),
    ('@autoreleasepool { s = @"x"; }', "!inside this @autoreleasepool"), ('@autoreleasepool { String t = s; t = [t stringByAppendingString:s]; Log(@"%@", t); }', "abcabc\n"), ('f:p = @"x"; return p;', "!cannot assign to parameter `p`"),
    ('f:String t = p; t = [t substringFromIndex:1]; return t;', "bc\n"), ('f:String t = @"one"; if (p.length > 2) { t = @"two"; } return t;', "two\n"), ('f:Byte b[4]; b[0] = 65; String t = p; t = [String stringWithBytes:b length:1]; return t;', "!freed on return")]

# what each program in examples/ prints; the kernels alone run on sample data
EXAMPLES = {"matmul": "58 64\n139 154\n", "transpose": "1 4\n2 5\n3 6\n", "activation": "0.0 0.0 0.0 0.5 3.0 \n-1.0 -0.5 0.0 0.5 1.0 \n", "pipeline": "6 12 18 24 \n",
    "bitwise": "227 240\n3 14 0 15 \n", "types": "3.50 6.25\n0 2 3\n2147483648 A 1\n2147483647 1073741823.5\n",
    "account": "Ann has 700, Ben has 300\nover the limit\ndone\nAnn has 100, Ann has 101\n", "route": "Airport > Bridge > Castle > East Gate\nFair: no way\n",
    "life": "".join(f"step {4 * k}\n" + "".join("".join("#" if (i - k, j - k) in {(0, 1), (1, 2), (2, 0), (2, 1), (2, 2)} else "." for j in range(8)) + "\n" for i in range(6)) for k in range(3))}
KERNELS = ["align", "bounds", "reduce", "saxpy", "sigmoid", "stencil", "tuned"]
WAITING = []        # for what the language does not have yet
def examples():
    """Every example does what it says: a new one has to be put into one of the lists."""
    there = {f.stem for f in EX.glob("*.wyv")}; known = {*EXAMPLES, *KERNELS, *WAITING, "checked", "csvsum", "notes"}
    expect(there == known, f"not in both: {there ^ known}")
    for name, want in EXAMPLES.items(): rc, out = run(WYVEC, "run", EX / f"{name}.wyv"); expect(rc == 0 and out == want, f"{name}: {out[:400]}")
    rc, out = run(WYVEC, "run", EX / "checked.wyv"); expect(rc != 0 and out.startswith("7\n") and "run-time checks" in out, out)
    for name in KERNELS: rc, out = run(WYVEC, "check", EX / f"{name}.wyv"); expect(rc == 0, f"{name}: {out[:400]}")
    for name in WAITING: rc, out = run(WYVEC, "check", EX / f"{name}.wyv"); expect(rc == UNSUPPORTED, f"{name} compiles now: move it out of WAITING")
    for f in sorted((EX / "planned").glob("*.wyv")): rc, out = run(WYVEC, "check", f); expect(rc == UNSUPPORTED, f"{f.stem} is no longer refused as unsupported: if it compiles, move it to examples/. {out[:300]}")

def nested():
    rc, out = run(WYVEC, "run", HERE / "tests/nested.wyv")
    expect(rc == 0 and out == "2.00 9.00 2.00 1.00 1\n3.00 4 26.0\n0/0 1/1 2/2 3/3 4/4 4 3 2 1 0 6\n", out)
    # the same in columns; and whatever comes first in the file
    with tempfile.TemporaryDirectory() as d:
        text = (HERE / "tests/nested.wyv").read_text(); f = Path(d) / "a.wyv"
        f.write_text(re.sub(r"(?m)^(@interface (Ball|Team) )", r"@layout(columns)\n\1", text))
        rc, got = run(WYVEC, "run", f); expect(rc == 0 and got == out, got[:300])
        f.write_text(IN.replace("INNER", "").replace("MAIN", "[bs[1].a hit]; B b = bs[1]; [b.a hit]; b.n = b.a.k; bs[2] = b; Log(@\"%d %d\", bs[1].a.k, bs[2].n);"))
        rc, got = run(WYVEC, "run", f); expect(rc == 0 and got == "1 2\n", got[:300])
        f.write_text(IN.replace("INNER", "").replace("MAIN", "[bs[3].a hit];")); rc, got = run(WYVEC, "run", f); expect(rc != 0 and "run-time check" in got, got[:300])

IN = """typedef struct { A a; int n; } B;
@interface A : Struct
@property float x;
@property int k;
- (void)hit;
@end
@interface T
@bounds(xs: n)
+ (void)all:(A *)xs count:(UInteger)n;
@bounds(bs: n)
+ (void)look:(const B *)bs count:(UInteger)n;
@end
@implementation A
- (void)hit { self.k += 1; }
@end
@implementation T
+ (void)all:(A *)xs count:(UInteger)n { }
+ (void)look:(const B *)bs count:(UInteger)n { INNER }
@end
int main(void) { MutableArray<B> *bs = [MutableArray arrayWithLength:3]; MAIN return 0; }
"""

BOX = """@interface B : Struct
@property float x;
@property int k;
- (float)half;
- (B)next;
@end
@interface T
+ (B)b:(int)k;
+ (int)g;
@end
@implementation B
- (float)half { return self.x * 0.5f; }
- (B)next { return (B){self.x + 1.0f, self.k + 1}; }
@end
@implementation T
+ (B)b:(int)k { return (B){(float)k, k}; }
"""
RETURNED = [("return [T b:8].k;", "8\n"), ("return [[[T b:5] next] next].k;", "7\n"), ("float x = [[T b:5] next].x * 1.0f; return (int)x;", "6\n"),
    ("return [T b:3].k > 2 ? [T b:3].k : 0;", "3\n"), ("if ([T b:3].k == 3 && [[T b:3] half] == 1.5f) { return 1; } return 0;", "1\n"),
    ("B b = [T b:0]; while ([b next].k < 5) { b = [b next]; } return b.k;", "4\n"),
    ("MutableArray<B> *bs = [MutableArray arrayWithLength:3]; bs[1] = [T b:9]; return bs[1].k;", "9\n"),
    ("MutableArray<B> *bs = [MutableArray<B> array]; [bs addObject:[T b:5]]; [bs addObject:(B){1.0f, 2}]; return bs[0].k;", "5\n"),
    ("Array<B> *bs = @[[T b:4], (B){1.0f, 2}]; return bs[0].k + bs[1].k;", "6\n"),
    ('Log(@"%.1f %d", [T b:2].x, [T b:3].k); return 0;', "2.0 3\n0\n")]

def data():
    """Numbers and sorting against Python, dictionaries, and a tool that uses all of it."""
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); rc, out = run(WYVEC, "lib", HERE / "tests/data.wyv", "-o", d / "data.dylib"); expect(rc == 0, out)
        rc, out = run(sys.executable, HERE / "tests/data.py", d / "data.dylib", 7, 5); expect(rc == 0, out)
        shutil.copy(HERE / "tests/data.wyv", d); (d / "m.wyv").write_text('#import "data.wyv"\nint main(void) { int n = [Data words:@"the cat and the dog and the bird"]; int k = [Data kinds]; Log(@"%d %d %d", n, k, [Data grown:5000]); return 0; }')
        rc, out = run(WYVEC, "run", d / "m.wyv")
        expect(rc == 0 and out == "and=2 bird=1 cat=1 dog=1 the=3 \ncat dog bird and the \n3.000000 -6.000000 0.000000 x -15\n1 0.000000 1.000000 2\n3 2 1876\n", out)
        rc, out = run(WYVEC, "exe", EX / "csvsum.wyv", "-o", d / "csvsum"); expect(rc == 0, out)
        import random
        r = random.Random(5); names = [f"n{i}" for i in range(3000)] + ['"Tokyo, Japan"', "大阪", ""]
        for end in ("\n", "\r\n"):
            (d / "t.csv").write_text("id,region,note,amount" + end + "".join(f'{i},{r.choice(names)},"a, b",{r.random() * 1000 - 300:.2f}{end}' for i in range(20000)), newline="")
            a, b = run(d / "csvsum", d / "t.csv", "region", "amount"), run(sys.executable, HERE / "tests/csvsum.py", d / "t.csv", "region", "amount")
            expect(a[0] == 0 and a == b, a[1][:300] + "\n--\n" + b[1][:300])
        expect(run(d / "csvsum", d / "t.csv", "region", "none") == (1, "there is no column none\n"))

def why():
    """`why` names the checks that LLVM left in, and only those."""
    rc, out = run(WYVEC, "why", HERE / "tests/fast.wyv")
    expect(rc == 0 and "+[Fast sum:count:from:]: a function. 3 checks written, 2 shown to be idle and gone, 1 left; 2 loops on vectors\n  stays  line 31: `sum + xs[i]` fits `Int64`" in out, out)
    expect("gone " not in out, out)
    rc, one = run(WYVEC, "why", HERE / "tests/fast.wyv", "partition")
    expect(rc == 0 and one.count("  gone   ") == 4 and "stays" not in one and "[Fast sum:" not in one, one)
    rc, out = run(WYVEC, "why", HERE / "tests/find.wyv")
    expect(rc == 0 and "+[Mix saxpy:x:y:count:]: a kernel." in out and "`x` overlaps no other array" in out, out)
    rc, out = run(WYVEC, "why", HERE / "tests/packages/game/main.wyv")
    expect(rc == 0 and "Helper.wyv: `x * 2` fits `int`" in out, out)
    rc, out = run(WYVEC, "why", HERE / "tests/find.wyv", "nosuch"); expect(rc == 1 and "there is +[Mix indexOf:in:count:]" in out, out)

def why_knows():
    """What `why` marks goes through every pass that the program does: these need the ones after the first."""
    for f in [HERE / "bench/blood/work.wyv"] + [HERE / f"tests/{n}.wyv" for n in ("counting", "everyday", "functions", "grammar", "signed", "small", "syntax")]:
        rc, out = run(WYVEC, "why", f); expect(rc == 0 and " checks written" in out, f"{f}: {out}")

def why_agrees():
    """The checks that `why` calls gone are not in the object file: a function with none left has no trap."""
    with tempfile.TemporaryDirectory() as d:
        for name in ("fast", "find", "growing"):
            _, out = run(WYVEC, "why", HERE / f"tests/{name}.wyv")
            left = {f"{m[1]}_{m[2].replace(':', '_')}": int(m[3])
                    for m in re.finditer(r"^\+\[(\w+) ([^\]]*)\]: a function\. .* (\d+) left", out, re.M)}
            ll, opt = Path(d) / "a.ll", Path(d) / "o.ll"
            expect(run(WYVEC, "build", HERE / f"tests/{name}.wyv", "-o", ll)[0] == 0)
            clang = os.environ.get("WYVE_CLANG", "clang")
            expect(run(clang, "-O2", "-S", "-emit-llvm", "-Wno-override-module", "-o", opt, ll)[0] == 0)
            bodies = dict(re.findall(r"^define [^@]*@(\w+)\(.*?\{\n(.*?)^\}", opt.read_text(), re.M | re.S))
            seen = 0
            for f, n in left.items():
                if f in bodies:
                    seen += 1
                    expect((n > 0) == ("trap" in bodies[f]), f"{name}: {f} has {n} left\n{bodies[f]}")
            expect(seen >= 1, f"{name}: {list(left)} {list(bodies)}")

def differences():
    """`diff` fails for what got worse, and only then."""
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); f, g = d / "f.wyv", d / "g.wyv"
        base = """@interface T
@effect(reads(xs)) @bounds(xs: n)
+ (int)largest:(const int *)xs count:(UInteger)n;
@effect(reads(x), writes(y)) @bounds(x: n, y: n) @vectorize(require)
+ (void)copy:(const float *restrict)x to:(float *restrict)y count:(UInteger)n;
@end
@implementation T
+ (int)largest:(const int *)xs count:(UInteger)n
{
    int best = 0;
    for (UInteger i = 0; i < n; i++) { if (xs[i] > best) { best = xs[i]; } }
    return best;
}
+ (void)copy:(const float *restrict)x to:(float *restrict)y count:(UInteger)n
{
    for (UInteger i = 0; i < n; i++) { y[i] = x[i]; }
}
@end
"""
        def against(old, new, worse, *said):
            f.write_text(old); g.write_text(new)
            rc, out = run(WYVEC, "diff", g, f)
            expect(rc == (1 if worse else 0) and ("WORSE" in out) == worse, out)
            for s in said: expect(s in out, out)
        moved = base.replace("@implementation T\n", "@implementation T\n\n// a comment\n\n")
        added = base.replace("best = xs[i]; }", "best = xs[i] + 1; }")
        against(base, base, False, "nothing got worse"); against(base, moved, False, "nothing got worse")
        against(base, added, True, "a check is new, and stays: line 11: `xs[i] + 1` fits `int`", "ran on vectors, and now 0")
        against(added, base, False, "better  +[T largest:count:]: 1 check less")
        against(base, base.replace(" @vectorize(require)", ""), True, "no longer asks for @vectorize")
        against(base, base.replace("+ (int)largest:(const int *)xs", "+ (int)largest:(const int *restrict)xs"), True, "one thing more, that `xs` overlaps")
        against(base, base.replace("y[i] = x[i]; }", "y[i] = x[i]; }\n    return;").replace(" @vectorize(require)", ""), True, "was a kernel")
        # against a commit, run from elsewhere
        git = lambda *a: expect(subprocess.run(["git", "-C", str(d), "-c", "user.name=t", "-c", "user.email=t@example.com", *a], capture_output=True).returncode == 0, a)
        (d / "sub").mkdir(); h = d / "sub/h.wyv"; h.write_text('#import "../part.wyv"\n' + base)
        (d / "part.wyv").write_text("@interface P\n+ (int)one;\n@end\n@implementation P\n+ (int)one { return 1; }\n@end\n")
        git("init", "-q"); git("add", "."); git("commit", "-qm", "x")
        rc, out = run(WYVEC, "diff", h); expect(rc == 0 and "nothing got worse since HEAD" in out, out)
        h.write_text('#import "../part.wyv"\n' + added); rc, out = run(WYVEC, "diff", h, "HEAD"); expect(rc == 1 and "WORSE" in out, out)
        # 2: there is nothing to compare
        for bad in ("nosuch", "--output=x"):
            rc, out = run(WYVEC, "diff", h, bad); expect(rc == 2 and "WORSE" not in out, out)
        (d / "new.wyv").write_text(base); rc, out = run(WYVEC, "diff", d / "new.wyv"); expect(rc == 2 and "HEAD has no" in out, out)

def peak():
    """The counts are exact; the speeds only have to make sense, on any machine."""
    rc, out = run(WYVEC, "peak", EX / "saxpy.wyv")
    expect(rc == 0, out)
    expect("2 loads, 1 stores, 2 float operations per vector" in out, out)
    ceiling, now = (float(re.search(rf"{k}\D*?(?:\d+ elements)?\s+([\d.]+) elements per cycle", out)[1])
                    for k in ("ceiling for the mix", "now,"))
    expect(0 < now < ceiling * 1.15, out)
    _, out = run(WYVEC, "peak", HERE / "tests/mixed.wyv")
    expect("skipped" in out, out)

def goals():
    """A goal that any machine meets, and one that memory makes impossible."""
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "k.wyv"; text = (EX / "saxpy.wyv").read_text()
        def goal(g): f.write_text(text.replace("@vectorize(", f"{g}\n@vectorize("))
        goal("@peak(5%)"); rc, out = run(WYVEC, "peak", f); expect(rc == 0 and "WVN" not in out, out)
        rc, out = run(WYVEC, "check", f); expect(rc == 0 and "only `wyvec peak` measures it" in out, out)
        goal("@peak(100%, at: 8000000)"); rc, out = run(WYVEC, "peak", f)
        expect(rc == 1 and "error[WVN090]" in out and "asks for 100%" in out and "8000000 elements" in out and "first-level cache" in out, out)
        f.write_text((HERE / "tests/product.wyv").read_text().replace("@product(require)", "@product(require)\n@peak(5%, at: 300)"))
        rc, out = run(WYVEC, "peak", f, env={"WYVE_SME": "0"}); expect(rc == 1 and "no such unit" in out, out)
        if "sme.mopa" in run(WYVEC, "build", f)[1]:
            rc, out = run(WYVEC, "peak", f); expect(rc == 0 and "a product of 300 by 300" in out, out)

def example(path):
    """Files in invalid/ are refused, with the code their header names if it comes to that; no other
    file is. Either may use a contract that is not there yet, which is said by name."""
    rc, out = run(WYVEC, "check", path)
    if path.parent.name != "invalid": return expect(rc in (OK, UNSUPPORTED), out)
    expect(rc in (REFUSED, UNSUPPORTED), out)
    named = re.search(r"WVN\d{3}", path.read_text())
    if rc == REFUSED and named: expect(codes(out) == {named[0]}, out)

def in_main(body, before=""): return f"{before}int main(void) {{ {body} return 0; }}\n"
XS = "MutableArray<int> *xs = [MutableArray<int> array];"
WS = "MutableArray<String> *ws = [MutableArray<String> array];"
CUT = 'Array<String> *ws = [@"a b" componentsSeparatedByString:@" "];'
SYNTAX = {
    "two defaults": "int x = 0; switch (x) { default: break; default: break; }",
    "the same case twice": "int x = 0; switch (x) { case 1: break; case 1: break; }",
    "a case without switch": "case 1: return 0;",
    "switch on a double": "double x = 0.0; switch (x) { case 1: break; }",
    "in no array": "int n = 3; for (int x in n) { }",
    "in an array of another type": XS + " for (BOOL x in xs) { }",
    "in: adding": XS + " for (int x in xs) { [xs addObject:x]; }",
    "in: removing": XS + " for (int x in xs) { [xs removeLastObject]; }",
    "in: sorting": XS + " for (int x in xs) { [xs sort]; }",
    "in: adding strings": WS + " for (String w in ws) { [ws addObject:w]; }",
    "in: setting a key": "MutableDictionary<int> *d = [MutableDictionary<int> dictionary]; for (String k in d) { d[k] = 1; }",
    "cut strings, adding": CUT + ' [ws addObject:@"c"];',
    "cut strings, sorting": CUT + " [ws sort];",
    "adding to a string": WS + ' ws[0] += @"c";',
    "a number among strings": WS + " [ws addObject:1];",
    "adding from another type": XS + " MutableArray<double> *ds = [MutableArray<double> array]; [xs addObjectsFromArray:ds];",
    "?: of two types": "int x = 1 > 0 ? 1 : 2.5;",
    "?: on a string": "int x = @\"a\" ? 1 : 2;",
    "do without while": "int x = 0; do { x++; }",
    "a comment without end": "/* no end",
    "changing a counter": "for (UInteger i = 0; i < 9; i++) { i += 1; }",
    "a boxed string": "Array<int> *xs = @[@\"a\"];",
    "a literal that can change": "MutableArray<int> *xs = @[1];",
    "a literal of another type": "Array<int> *xs = @[1.5];",
    "a string among numbers": 'Array<int> *xs = @[@"a"];',
    "an array of itself": "Array<int> *xs = @[xs[0]];",
    "a literal without a name": "int n = @[1, 2][0];",
    "a key twice": 'Dictionary<int> *d = @{@"a": 1, @"a": 2};',
    "a dictionary that can change": 'MutableDictionary<int> *d = @{@"a": 1};',
    "changing a constant dictionary": 'Dictionary<int> *d = @{@"a": 1}; d[@"b"] = 2;',
    "emptying a constant dictionary": 'Dictionary<int> *d = @{@"a": 1}; [d removeAllObjects];',
    "adding to constant strings": 'Array<String> *ws = @[@"a"]; [ws addObject:@"b"];',
    "the length of a number": "int n = 3; int m = (int)[n length];",
}
for k, v in SYNTAX.items(): INLINE["syntax: " + k] = (in_main(v), REFUSED, None)
for k, v in {"twice": ": int { X, X } A;", "of double": ": double { X } A;", "a constant's name": ": int { LIMIT } A;", "without a name": ": int { X };",
             "too big": ": int { X = 2147483647, Y } A;", "the type twice": ": int { X } A; typedef enum : int { Y } A;"}.items():
    INLINE["enumeration: " + k] = (in_main("", f"const int LIMIT = 3;\ntypedef enum {v}\n"), REFUSED, None)
INLINE["syntax: in: passing it on"] = ("@interface T\n+ (void)add:(MutableArray<int> *)a;\n@end\n@implementation T\n+ (void)add:(MutableArray<int> *)a { [a addObject:1]; }\n@end\n"
                                       + in_main(XS + " for (int x in xs) { [T add:xs]; }"), REFUSED, None)
for k, body, want in [("a method that is there", "[self g]", OK), ("a method that is not", "[self h]", REFUSED), ("a method of a struct", "[self x]", REFUSED)]:
    INLINE["self: " + k] = ("@interface P : Struct\n@property int a;\n- (int)x;\n@end\n@interface T\n+ (int)f;\n+ (int)g;\n@end\n@implementation P\n- (int)x { return self.a; }\n@end\n"
                            "@implementation T\n+ (int)f { return " + body + "; }\n+ (int)g { return 1; }\n@end\n", want, None)
BLOCK = "@interface B : Struct\n@property int k;\n@property float v;\n- (int)get;\n- (void)zero;\n@end\n@interface T\n+ (int)on:(int)x do:(int (^)(int x))f;\n+ (void)run:(void (^)(void))f;\n+ (int)of:(B)b;\n@end\n@implementation B\n- (int)get { return self.k; }\n- (void)zero { self.k = 0; }\n@end\n@implementation T\n+ (int)on:(int)x do:(int (^)(int x))f { %s }\n+ (void)run:(void (^)(void))f { f(); }\n+ (int)of:(B)b { %s }\n@end\nint main(void) { %s return 0; }\n"
def with_block(main,on="return f(x);",of="return b.k;"): return BLOCK % (on,of,main)
THREE = "MutableArray<int> *xs = [@[3, 1, 2] mutableCopy]; "
BLOCKS = {
    "ok": with_block('int n = [T on:3 do:^(int x) { return x + 1; }]; Log(@"%d", n);'),
    "empty": with_block('[T run:^{ Log(@"hi"); }];'),
    "two args": with_block("[T on:3 do:^(int x, int y) { return x; }];"),
    "wrong type": with_block("[T on:3 do:^(float x) { return 1; }];"),
    "returns wrong": with_block("[T on:3 do:^(int x) { return 1.5; }];"),
    "returns nothing": with_block("[T on:3 do:^(int x) { }];"),
    "void returns": with_block("[T run:^{ return 1; }];"),
    "changes a copy": with_block("int s = 0; [T run:^{ s += 1; }];"),
    "no block": with_block("[T on:3 do:4];"),
    "undefined name": with_block("[T on:3 do:^(int x) { return y; }];"),
    "block to none": with_block("[T of:^(int x) { return x; }];"),
    "kept": with_block("int (^f)(int) = ^(int x) { return x; };"),
    "stored": with_block("int n = ^(int x) { return x; };"),
    "returned": with_block("",on="return f;"),
    "called with two": with_block("[T on:3 do:^(int x) { return x; }];",on="return f(x, x);"),
    "called no block": with_block("",on="return x(1);"),
    "call what is not": with_block("int n = strlen(3);"),
    "not used": with_block("",on="return nothing;"),
    "value: changes": with_block("",of="b.k = 1; return 1;"),
    "value: changed by method": with_block("",of="[b zero]; return 1;"),
    "value: another": with_block("int n = [T of:3];"),
    "value: array": with_block("MutableArray<B> *bs = [MutableArray arrayWithLength:2]; int n = [T of:bs];"),
    "value: element": with_block('B b = {4, 1.0f}; Array<B> *bs = @[b, b]; int n = [T of:bs[1]]; Log(@"%d", n);'),
    "value: past": with_block('MutableArray<B> *bs = [MutableArray arrayWithLength:2]; int n = [T of:bs[2]];'),
    "sort: bool": with_block(THREE + "[xs sortUsingComparator:^(int a, int b) { return a < b; }];"),
    "sort: type": with_block(THREE + "[xs sortUsingComparator:^(float a, float b) { return 0; }];"),
    "sort: strings": with_block('MutableArray<String> *ws = [@[@"b", @"a"] mutableCopy]; [ws sortUsingComparator:^(String a, String b) { return [a compare:b]; }];'),
    "sort: itself grows": with_block(THREE + "[xs sortUsingComparator:^(int a, int b) { [xs addObject:1]; return a - b; }];"),
    "sort: reads itself": with_block(THREE + '[xs sortUsingComparator:^(int a, int b) { return xs.count == 3 ? a - b : 0; }]; Log(@"%d %d", xs[0], xs[2]);'),
    "walk and sort": with_block(THREE + "for (int x in xs) { [xs sort]; }"),
    "walk and sort by": with_block(THREE + "for (int x in xs) { [xs sortUsingComparator:^(int a, int b) { return a % 7 - b % 7; }]; }"),
    "walk and grow": with_block(THREE + "for (int x in xs) { [T run:^{ [xs addObject:1]; }]; }"),
    "syntax error": with_block("[T run:^{ int 3; }];"),
    "unclosed": with_block("[T run:^{ ")[:-20],
}
for k, code in {"number": "int n = [T b:1]; return n;", "sum": "return [T b:1] + 1;", "no field": "return [T b:1].z;", "field of a number": "return [T g].z;",
                "made of what it has not": "B b = (B){.zz = 1}; return b.k;", "no such struct": "B b = (D){1}; return b.k;", "too much": "return [T b:1];"}.items():
    INLINE["returned struct: " + k] = (BOX + "+ (int)g { " + code + " }\n@end\n", REFUSED, None)
for k, code in {"another struct": "C c = {1.0f, 1}; return c;", "nothing": "return;", "a number": "return 1.0f;", "falls off": "if (k > 0) { return (B){1.0f, 1}; }"}.items():
    INLINE["returning: " + k] = ("typedef struct { float x; int k; } C;\n" + BOX.replace("return (B){(float)k, k};", code) + "+ (int)g { return 1; }\n@end\n", REFUSED, None)
for k, (inner, code) in {"flat list": ("", "B b = {1.0f, 2, 3};"), "wrong type": ("", "B b = {(B){(A){1.0f, 2}, 3}, 3};"), "as a number": ("", "int k = bs[0].a;"), "no field": ("", "int k = bs[0].a.z;"),
                         "const": ("[bs[0].a hit];", ""), "as an array": ("", "[T all:bs.a count:3];")}.items():
    INLINE["nested: " + k] = (IN.replace("INNER", inner).replace("MAIN", code), UNSUPPORTED if k == "as an array" else REFUSED, None)
T_USES = "@interface T\n+ (float)f:(P)p;\n@end\n@implementation T\n+ (float)f:(P)p { return p.x; }\n@end\n"
for k, (code, how) in {"property": ("@interface P : Struct\n@property (nonatomic, assign) float x, y;\n@end\n", OK), "typedef": ("typedef struct { float x; } P;\n", OK), "typedef, tagged": ("typedef struct P { float x; } P;\n", OK),
                     "in columns": ("@layout(columns)\ntypedef struct { float x; } P;\n", OK), "braces": ("@interface P : Struct { float x; }\n@end\n", REFUSED), "no properties": ("@interface P : Struct\n@end\n", REFUSED),
                     "property of no struct": ("@interface P\n@property float x;\n@end\n", REFUSED), "strong": ("@interface P : Struct\n@property (strong) float x;\n@end\n", REFUSED),
                     "readonly columns": ("@layout(columns)\n@interface P : Struct\n@property (readonly) float x;\n@end\n", UNSUPPORTED), "twice": ("typedef struct { float x; } P;\ntypedef struct { float x; } P;\n", REFUSED),
                     "field twice": ("typedef struct { float x; int x; } P;\n", REFUSED), "property with a contract": ("@interface P : Struct\n@bounds(x: n)\n@property float x;\n@end\n", UNSUPPORTED)}.items():
    INLINE["struct: " + k] = (code + T_USES, how, None)
INLINE["nested: in itself"] = ("typedef struct { B b; } A;\ntypedef struct { int k; A a; } B;\nint main(void) { return 0; }\n", REFUSED, None)
INLINE["returning: no such type"] = ("@interface T\n+ (Bal)b;\n@end\n@implementation T\n+ (Bal)b { return 1; }\n@end\n", REFUSED, None)
for k, v in BLOCKS.items(): INLINE["block: " + k] = (v, OK if k in ['ok', 'kept', 'empty', 'value: element', 'value: past', 'value: changes', 'value: changed by method', 'sort: reads itself', 'sort: strings'] else REFUSED, None)
INLINE["syntax: switches in a case"] = (in_main("int a = 1; switch (a) { case 1: switch (a + 1) { case 2: do { do { a = 5; } while (NO); } while (NO); return 0; default: return 8; } default: a = 2; }"), OK, None)
INLINE["syntax: a loop in a case"] = (in_main("int x = 0; switch (x) { case 0: while (x < 3) { x++; if (x == 2) { break; } } break; default: x = 9; }"), OK, None)
tests = {"saxpy runs": saxpy_run, "marks of 64": marks_of_64, "counted from the end": from_the_end, "evidence: airborne": lambda: evidence(True),
         "evidence: plain": lambda: evidence(False), "evidence: failure": evidence_failure, "evidence: validated": evidence_validated, "loop metadata": loop_metadata, "literals: tiny and huge": tiny_literals, "selectors": selectors, "reading": reading, "grammar": grammar, "declaring": declaring, "private": private, "outside": outside, "widening": widening, "formats": formats, "version, and no clang": says_version_and_what_it_needs,
         "oracle catches: false noalias": false_noalias,
         "buffers are freed": frees_everywhere, "files, input, arguments": files, "asked before it is read": asked_first, "data": data, "passing": passing, "around a block": around, "chosen at the start": chosen_at_start, "adding in loops": adding, "longer where it is": stretching, "whole arrays of structs": adding_many, "two names for a pool": beside, "keeping strings": keeping, "adding structs in loops": adding_structs, "adding until it returns": adding_until, "seeking": seeking, "signs": signs, "what stays the same": still, "oracle: still.wyv": lambda: oracle(HERE / "tests/still.wyv"), "seeking, and adding up": seeking_sums, "oracle: seeking_sums.wyv": lambda: oracle(HERE / "tests/seeking_sums.wyv"), "oracle: seeking.wyv": lambda: oracle(HERE / "tests/seeking.wyv"), "oracle: adding_until.wyv": lambda: oracle(HERE / "tests/adding_until.wyv"), "oracle: adding_structs.wyv": lambda: oracle(HERE / "tests/adding_structs.wyv"), "oracle: keeping.wyv": lambda: oracle(HERE / "tests/keeping.wyv"), "oracle: stretching.wyv": lambda: oracle(HERE / "tests/stretching.wyv"), "oracle: adding.wyv": lambda: oracle(HERE / "tests/adding.wyv"), "oracle: around.wyv": lambda: oracle(HERE / "tests/around.wyv"), "oracle: protocols_more.wyv": lambda: oracle(HERE / "tests/protocols_more.wyv"), "protocols": protocols, "oracle: protocols.wyv": lambda: oracle(HERE / "tests/protocols.wyv"), "made for blocks": made_for_blocks, "returning": returning, "nested": nested, "examples": examples, "names of integers": integers, "strings with a star": starred, "other ways to write it": written, "categories": categories, "sums in lanes": in_lanes, "exp": exponential, "align": aligned, "properties of its own": owned, "string variables": variables, "dictionaries of structs": tables, "strings in structs": named, "syntax": syntax, "literals": literals, "blocks": blocks, "why": why, "why knows every pass": why_knows, "why: the machine agrees": why_agrees, "diff": differences, "peak: saxpy": peak, "peak: goals": goals, "program": program, "output: collected": collected, "output: on a terminal": on_a_terminal, "output: among others": among_others, "optimized": optimized}
for n in INLINE: tests[f"check: {n}"] = lambda n=n: inline(n)
for f, c in [("dependence", "WVN014"), ("bounds-unprovable", "WVN070"), ("effect-violation", "WVN003"), ("div-by-zero", "WVN071"),
             ("loop-var-mutation", "WVN072"), ("literal-overflow", None)]:
    tests[f"refuses {f}"] = lambda f=f, c=c: refusal(EX / f"invalid/{f}.wyv", c)
for p in [EX / "saxpy.wyv", HERE / "tests/two_widths.wyv", HERE / "tests/set_apart.wyv", EX / "tuned.wyv", EX / "bounds.wyv", EX / "stencil.wyv", HERE / "tests/airborne.wyv", HERE / "tests/overlap.wyv", HERE / "tests/signed.wyv", HERE / "tests/lanes.wyv", HERE / "tests/written.wyv", HERE / "tests/exp.wyv", EX / "sigmoid.wyv", HERE / "tests/hello.wyv", HERE / "tests/data.wyv", HERE / "tests/syntax.wyv", HERE / "tests/literals.wyv", HERE / "tests/blocks.wyv", HERE / "tests/passing.wyv", HERE / "tests/returning.wyv", HERE / "tests/nested.wyv", HERE / "tests/output.wyv", HERE / "tests/flags.wyv", HERE / "tests/fast.wyv", HERE / "tests/product.wyv", HERE / "tests/growing.wyv", HERE / "tests/pools.wyv", HERE / "tests/scan.wyv", HERE / "tests/matrix.wyv", HERE / "tests/slices.wyv", HERE / "tests/everyday.wyv", HERE / "tests/types.wyv", HERE / "tests/structs.wyv", HERE / "tests/methods.wyv", HERE / "tests/columns.wyv", HERE / "tests/strings.wyv", HERE / "tests/find.wyv", HERE / "tests/functions.wyv", HERE / "tests/calls.wyv", HERE / "tests/buffers.wyv", HERE / "tests/mixed.wyv"]:
    tests[f"oracle: {p.name}"] = lambda p=p: oracle(p)
for s in SABOTAGE: tests[f"oracle catches: {s[0]}"] = sabotage(*s)
for s in FN_SABOTAGE:
    # An unchecked index is invisible unless the loop overruns; make it overrun.
    f = HERE / ("tests/overrun.wyv" if "index" in s[0] else "tests/find.wyv")
    tests[f"oracle catches: {s[0]}"] = sabotage(*s, f)
for s in ARITH_SABOTAGE:
    tests[f"oracle catches: {s[0]}"] = sabotage(*s, HERE / "tests/functions.wyv")
for s in CALL_SABOTAGE:
    tests[f"oracle catches: {s[0]}"] = sabotage(*s, HERE / "tests/calls.wyv")
for s in [("buffer not zeroed", re.compile(r"call ptr @calloc\(i64 (%\S+), i64 4\)"), r"call ptr @dirty(i64 \1)"),
          ("buffer too small", re.compile(r"(%\.n\.tmp = add i64 \S+), 0"), r"\1, -1")]:
    tests[f"oracle catches: {s[0]}"] = sabotage(*s, HERE / "tests/buffers.wyv")
for name in ["syntax", "bits", "blocks", "sorting", "returning", "nested", "everyday", "types", "structs", "methods", "strings", "flags", "output", "format", "pools", "growing", "scan", "product"]: tests[f"{name}.wyv: as in C"] = lambda name=name: as_in_c(name)
tests["products of all shapes"] = whole_products
def small_products():
    """Products of a few rows and columns have a form of their own, with and without a matrix unit: the same bits as the loops, and nothing outside."""
    clang = os.environ.get("WYVE_CLANG", "clang")
    with tempfile.TemporaryDirectory() as d:
        for cpu in ("", "native"):
            ll = Path(d) / f"p{cpu}.ll"; rc, out = run(WYVEC, "build", HERE / "tests/product.wyv", "-o", ll, env={"WYVE_CPU": cpu}); expect(rc == 0 and ".small(" in ll.read_text(), out)
            rc, out = run(clang, "-O2", *(["-march=native"] if cpu and platform.machine() == "x86_64" else []), "-Wno-override-module", "-o", Path(d) / "p", HERE / "tests/small_products.c", ll, "-lm", "-lpthread"); expect(rc == 0, out)
            rc, out = run(Path(d) / "p"); expect(rc == 0 and out == "5488 products\n", f"{cpu}: {rc} {out}")
tests["small products"] = small_products
tests["oracle: small.wyv"] = lambda: oracle(HERE / "tests/small.wyv")
tests["hints about jumps"] = hints
tests["said otherwise"] = said_otherwise
tests["without gather"] = without_gather
tests["shared by threads"] = shared_by_threads
tests["parallel loops"] = parallel_loops
tests["work that waits"] = waits
def one_step(name, runs):
    # where the machine has the instruction, it is what is taken; on x86 it is only tested
    for how in ("pairs", "small", "plain"):
        with tempfile.TemporaryDirectory() as d:
            d = Path(d); env = {"WYVE_ASK": how, "WYVE_CACHE": "0"}
            rc, ll = run(WYVEC, "build", HERE / f"tests/{name}.wyv", env=env); expect(rc == 0 and ("call i64 @wyve_few_" in ll) == (runs and how == "pairs"), ll[:2000])
            rc, out = run(WYVEC, "lib", HERE / f"tests/{name}.wyv", "-o", d / "s.o", env=env); expect(rc == 0, out)
            subprocess.run(["clang", "-O1", "-w", HERE / f"tests/{name}.c", d / "s.o", "-lm", "-o", d / "s"], check=True)
            p = subprocess.run([d / "s"], capture_output=True, text=True, timeout=120); expect(p.stdout == "0 wrong, enough of both\n", p.stdout + p.stderr)
        rc, out = run(WYVEC, "oracle", HERE / f"tests/{name}.wyv", env={"WYVE_ASK": how, "WYVE_OWN": "1"}); expect(rc == 0 and out.count("bit-exact") == 3, out)

def room_to_spare():
    """An array that grows has room behind its last element. A loop that asks once before all rounds has to ask for the elements, not for the room."""
    fits = lambda v: -2**31 <= v < 2**31
    rem = lambda a, b: abs(a) % b * (1 if a >= 0 else -1)
    def want(what, n, count, k, at, big):
        xs = [i * 7919 % 1000 - 500 for i in range(400)]
        if at >= 0: xs[at] = big
        out, said = list(range(count)), []
        if what == 0:
            if n > count or not all(fits(x * 3) and fits(x * 3 + 1) for x in xs[:n]): return None
            out[:n] = [x * 3 + 1 for x in xs[:n]]
        elif what == 1:
            if n and n + k > count: return None
            for i in range(n): out[i + k] = out[i] + 1
        elif what == 2:
            if n > count or not all(fits(sum(xs[:i])) for i in range(n + 1)): return None
            said = [sum(xs[:n])]
        elif what == 4:
            rows = [xs[i * k:i * k + k] for i in range(n)]
            if k and n * k > count or n > len(out) or not all(fits(sum(r[:i])) for r in rows for i in range(k + 1)): return None
            out[:n] = [sum(r) for r in rows]
        elif what == 5:
            if n > max(count, 1): return None
            said = [xs.index(max(xs[:n])) if n else 0]
        else:
            if n > max(count, 1): return None
            said = [sum(xs[i + 1] < xs[i] for i in range(n - 1))]
        h = 0
        for x in out: h = rem(h * 31 + rem(x, 1000), 1000003)
        return "".join(f"{v}\n" for v in [*said, h])
    r = random.Random(7); cases = []
    for _ in range(400):
        n = r.choice([0, 1, 15, 16, 17, 31, 33, 47, 79, 80, 81, 100, 127, 128, 129, 200, 255]); what, k = r.randrange(6), r.choice([0, 1, 2, 16, 40])
        if what == 4: k = r.choice([1, 3, 4, 7]); n //= k
        count = max(0, min(300, (n * k if what == 4 else n + (k if what == 1 else 0)) + r.choice([0, 0, 0, 1, 5, 45, -1, -1, -3])))
        cases.append((what, n, count, k, r.choice([-1, -1, -1, max(n - 1, 0), n, r.randrange(400)]), r.choice([715827882, 715827883, 2**31 - 1, -715827882, -715827883, -2**31])))
    for how in ("pairs", "small", "plain"):
        with tempfile.TemporaryDirectory() as d:
            env = {"WYVE_ASK": how, "WYVE_CACHE": "0"}
            if how == "pairs":
                ll = Path(d) / "r.ll"; rc, out = run(WYVEC, "build", HERE / "tests/room_to_spare.wyv", "--program", "-o", ll, env=env)
                expect(rc == 0 and "call i64 @wyve_packed_" in ll.read_text(), out)
            rc, out = run(WYVEC, "exe", HERE / "tests/room_to_spare.wyv", "-o", Path(d) / "r", env=env); expect(rc == 0, out)
            stops = 0
            with concurrent.futures.ThreadPoolExecutor(4) as pool: got = list(pool.map(lambda c: run(Path(d) / "r", *map(str, c)), cases))
            for c, (rc, out) in zip(cases, got):
                w = want(*c); stops += w is None
                expect(rc != 0 if w is None else (rc == 0 and out == w), f"{how} {c}: {rc} {out!r}, not {w!r}")
            expect(80 < stops < 250, f"{stops} stops")

tests |= {"loops over arrays": sweeps, "room to spare": room_to_spare, "sums in one step": lambda: one_step("one_step", True), "more sums": lambda: one_step("more_sums", True), "sums of some": lambda: one_step("some_sums", False), "other whole numbers": lambda: one_step("other_numbers", True), "loops by other steps": lambda: one_step("other_steps", True), "side by side": lambda: one_step("side_by_side", True), "halving": lambda: one_step("halving", False), "numbers with a point as whole ones": lambda: one_step("cut_floats", False), "what always fits": lambda: one_step("known_ranges", False), "long numbers, sized once": lambda: one_step("sized_long", False), "sums of long numbers": lambda: one_step("long_rows", False), "what the last rounds stored": lambda: one_step("carried", False), "places by numbers with a sign": lambda: one_step("signed_places", False), "steps that are marked": lambda: one_step("marked", True), "loops in loops, sized once": lambda: one_step("sized_once", True), "stores where a test says so": lambda: one_step("kept_stores", False), "loops in loops, asked once": lambda: one_step("known_nests", False), "short loops in loops": lambda: one_step("written_out", True), "numbers that follow the place": lambda: one_step("following", False), "vectors of any width": any_width, "places that are bounded": lambda: one_step("bounded", False), "other places": lambda: one_step("other_places", True), "loops over rows": lambda: one_step("nests", True), "where the largest is": lambda: one_step("where_largest", False), "where the largest of others is": lambda: one_step("where_largest_others", False), "oracle: sweeps.wyv": lambda: oracle(HERE / "tests/sweeps.wyv")}
NODES = """8 nodes, 4 deep, 60 is there
no 65
80 over 50, 50 below 80
70 1
20
still 80
80, and 20 left
10 below 20
10 below none
77 76
1102530
"""

def objects():
    """Trees, lists, what is weak, and what goes when."""
    rc, out = run(WYVEC, "run", HERE / "tests/nodes.wyv"); expect((rc, out) == (0, NODES), out)

WORDS_OF_TREE = """and 1
brown 1
dog 1
fox 2
jumps 1
lazy 1
over 1
quick 1
runs 1
the 3
3 o 1 0
fox foxes <foxes!> 1
foxes 3 FOXES
1 0 -1
14588890
"""

def had_at_once():
    """An object that a `strong` property gets on every way is not noted when it is made, and any other is."""
    head = "@interface N : Object\n@property int key;\n@property (strong) N *next;\n@end\n@implementation N\n@end\nint main(void)\n{\n    N *a = [[N alloc] init];\n    for (int i = 0; i < 9; i++) {\n        @autoreleasepool {\n"
    ways = {
        "N *m = [[N alloc] init]; m.key = i; a.next = m;": 1,
        "a.next = [[N alloc] init];": 1,
        "N *m = [[N alloc] init]; if (i > 3) { a.next = m; } else { a.next.next = m; }": 1,
        "N *m = [[N alloc] init]; if (i > 3) { a.next = m; }": 2,
        "N *m = [[N alloc] init]; if (i > 3) { break; } a.next = m;": 2,
        "N *m = [[N alloc] init]; m = a; a.next = m;": 2,
        "N *m = [[N alloc] init]; m.next = a;": 2,
    }
    with tempfile.TemporaryDirectory() as d:
        src = Path(d) / "a.wyv"
        for way, notes in ways.items():
            src.write_text(head + f"            {way}\n        }}\n    }}\n    return 0;\n}}\n")
            rc, out = run(WYVEC, "build", src); main = out[out.index("@WYVProgram_main"):]; main = main[:main.index("\n}\n")]
            expect(rc == 0 and main.count("@Wyve$Heap_note_(") == notes, f"{way}: {main.count('@Wyve$Heap_note_(')}")

def strings_of_objects():
    """Each object has its own strings, and they go with it."""
    with tempfile.TemporaryDirectory() as d:
        exe = Path(d) / "a"; rc, out = run(WYVEC, "exe", HERE / "tests/words.wyv", "-o", exe); expect(rc == 0, out)
        rc, out = run(exe); expect((rc, out) == (0, WORDS_OF_TREE), out)
        if sys.platform == "darwin":
            most = subprocess.run(["/usr/bin/time", "-l", exe], capture_output=True, text=True).stderr
            expect(int(re.search(r"(\d+)  maximum resident", most)[1]) < 20_000_000, most)

def links_model():
    """What `links.wyv` prints, with a count of owners for each."""
    class Item:
        def __init__(self, id): self.id, self.x, self.y, self.z, self.n = id, None, None, None, 0
    a, w, out = [None] * 12, [None] * 12, []
    seed = seen = 0; seed = 12345; dead = set()
    def lose(i):
        if i is None: return
        i.n -= 1
        if i.n == 0:
            dead.add(i.id); lose(i.x); lose(i.y)
    def put(get, set_, v):
        if v is not None: v.n += 1
        old = get(); set_(v); return old
    there = lambda i: i if i is not None and i.id not in dead else None
    num = lambda i: i.id if there(i) else 0
    for i in range(1, 60001):
        seed = (seed * 1103515245 + 12345) % 2**31; r = seed // 65536
        op, s, t = r % 12, r // 12 % 12, r // 144 % 12; lost = []
        def slot(k, v):
            if v is not None: v.n += 1
            lost.append(a[k]); a[k] = v
        def prop(o, f, v):
            if v is not None: v.n += 1
            lost.append(getattr(o, f)); setattr(o, f, v)
        if op < 3: slot(s, Item(i))
        elif op == 3: slot(s, a[t])
        elif op == 4: slot(s, None)
        elif op == 5 and a[s]: prop(a[s], "x", a[t])
        elif op == 6 and a[s]: prop(a[s], "y", a[t])
        elif op == 7 and a[s]: a[s].z = a[t]
        elif op == 8: w[s] = a[t]
        elif op == 9 and a[t]: slot(s, a[t].x)
        elif op == 10: was = a[s]; slot(s, a[t]); slot(t, was)
        elif op == 11 and a[s]: prop(a[s], "x", None)
        for o in lost: lose(o)
        for k in range(12):
            here = num(a[k]) + 3 * num(w[k])
            if a[k]: here += 5 * num(a[k].z) + 7 * num(a[k].x)
            seen = (seen * 31 + here) % 4294967291
        if i % 6000 == 0: out.append(f"{seen}\n")
    return "".join(out)

def links():
    """What is weak is empty just when nobody has it any more, whatever is given to whom."""
    rc, out = run(WYVEC, "run", HERE / "tests/links.wyv"); expect((rc, out) == (0, links_model()), out)

def queue_memory():
    """What is made and dropped again and again takes no more memory, whether or not it was made in the pool."""
    src = """@interface Link : Object
@property int value;
@property (strong) Link *next;
@end
@implementation Link
@end
int main(void)
{
    Link *first = [[Link alloc] init];
    Link *last = first;
    Link *head = [[Link alloc] init];
    head.next = first;
    Int64 sum = 0;
    for (int i = 1; i <= 5000000; i++) {
        @autoreleasepool {
            Link *l = [[Link alloc] init];
            l.value = i;
            last.next = l;
            last = l;
            head.next = head.next.next;
            sum += (Int64)head.next.value;
        }
    }
    Log(@"%lld", sum);
    return 0;
}
"""
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); (d / "a.wyv").write_text(src)
        rc, out = run(WYVEC, "exe", d / "a.wyv", "-o", d / "a"); expect(rc == 0, out)
        # 5 million of them are 160 MB
        rc, out = run("sh", "-c", f"ulimit -v 100000 2>/dev/null; {d / 'a'}" if sys.platform == "linux" else str(d / "a")); expect((rc, out) == (0, "12500002500000\n"), f"{rc} {out}")
        if sys.platform == "darwin":
            most = subprocess.run(["/usr/bin/time", "-l", d / "a"], capture_output=True, text=True).stderr
            expect(int(re.search(r"(\d+)  maximum resident", most)[1]) < 40_000_000, most)

OBJECT_REFUSALS = [
    ("Node n = [[Node alloc] init];", "is an object: write `Node *n"),
    ("Node *n = [[Leaf alloc] init];", "this is a `Leaf`, and not a `Node`"),
    ("Node *n = [[Node alloc] init]; n.left = [[Leaf alloc] init];", "this is a `Leaf`, and not a `Node`"),
    ("Node *n = [[Node alloc] init]; n.size = 3;", "has no property `size`"),
    ("Node *n = [[Node alloc] init]; n.total = 3;", "is `readonly`"),
    ("Node *n = [[Node alloc] init]; [n grow];", "`grow`"),
    ("Node *n = [[Node alloc] init]; int k = n + 1;", "an object"),
    ("Node *n = [[Node alloc] init]; Leaf *l = [[Leaf alloc] init]; if (n == l) { return 1; }", "same type"),
]

def objects_refused():
    """What an object is not, is said."""
    head = "@interface Leaf : Object\n@end\n@implementation Leaf\n@end\n@interface Node : Object\n@property int key;\n@property (readonly) int total;\n@property (strong) Node *left;\n@end\n@implementation Node\n@end\n"
    with tempfile.TemporaryDirectory() as d:
        src = Path(d) / "a.wyv"
        for body, want in OBJECT_REFUSALS:
            src.write_text(head + "int main(void) { " + body + " return 0; }\n")
            rc, out = run(WYVEC, "check", src); expect(rc == 1 and want in out, f"{body}: {out}")
        src.write_text(head.replace("@implementation Node\n", "@implementation Node\n- (int)total { return 3; }\n") + "int main(void) { return 0; }\n")
        rc, out = run(WYVEC, "check", src); expect(rc != 0 and "a method `total` for the property" in out, f"{rc} {out}")
        # empty at first, and it stops where a property of nothing is asked for
        src.write_text(head + "int main(void) { Node *n; if (n) { return 2; } n = [[Node alloc] init]; Log(@\"%d\", n.key); return n.left.key; }\n")
        rc, out = run(WYVEC, "run", src); expect(rc not in (0, 2) and out.startswith("0\n"), f"{rc} {out}")
        # a message to nothing stops, even if the method asks nothing of `self`
        seven = head.replace("@property int key;\n", "@property int key;\n- (int)seven;\n").replace("@implementation Node\n", "@implementation Node\n- (int)seven { return 7; }\n")
        src.write_text(seven + "int main(void) { Node *n = [[Node alloc] init]; Log(@\"%d\", [n seven]); Log(@\"%d\", [n.left seven]); return 0; }\n")
        rc, out = run(WYVEC, "run", src); expect(rc != 0 and out.startswith("7\n") and out.count("7\n") == 1, f"{rc} {out}")
        # what was printed before comes out, into a file too, and nothing after it
        src.write_text(head + "int main(void) { Node *n = [[Node alloc] init]; Log(@\"before\"); n.left.key = 3; Log(@\"after\"); return 0; }\n")
        rc, out = run(WYVEC, "run", src); expect(rc != 0 and "before" in out and "after" not in out, f"{rc} {out}")

tests |= {"objects": objects, "links of objects": links, "memory of objects": queue_memory, "objects refused": objects_refused, "strings of objects": strings_of_objects, "had at once": had_at_once}
tests |= {"functions of C": foreign, "objects of C": objects_of_c, "as in C: foreign.wyv": lambda: as_in_c("foreign")}
tests["as in C: compare.wyv"] = lambda: as_in_c("compare")
tests["scans put in place"] = scan_in_place
tests |= {"as in C: library.wyv": lambda: as_in_c("library"), "oracle: library.wyv": lambda: oracle(HERE / "tests/library.wyv")}
tests |= {"as in C: math.wyv": lambda: as_in_c("math"), "oracle: math.wyv": lambda: oracle(HERE / "tests/math.wyv"), "names of math": math_names}
tests["starts at once"] = starts_at_once
RESULTS = '''TOKYO 5
none 1
Osaka
Kyoto
16 -1
1 1
half of 0 is 0
half of 2 is 1
2
not readable
World
0 1
'''
RESULT_BEFORE = '''@interface T
+ (Result<int> *)half:(int)n;
+ (Result<String *> *)city:(String *)s;
+ (int)take:(int)n;
@end
@implementation T
+ (Result<int> *)half:(int)n { if (n % 2 != 0) { return [Result error:NotANumber]; } return [Result value:n / 2]; }
+ (Result<String *> *)city:(String *)s { if (s.length == 0) { return [Result error:NotFound]; } return [Result value:s]; }
+ (int)take:(int)n { return n; }
@end
@interface P : Struct
@property int x;
- (Result<int> *)half:(int)n;
@end
@implementation P
- (Result<int> *)half:(int)n { return [T half:n]; }
@end
'''
# numbers that a text is, as Python reads them; one that does not fit is none
def parsed(read, fits, show, texts):
    def one(t):
        try: n = read(t)
        except ValueError: return "no 1"
        return show(n) if fits(n) and "n" not in t.strip() else "no 1"
    return "".join(one(t) + "\n" for t in texts)
RESULTS += parsed(int, lambda n: -2**63 <= n < 2**63, str, ["42", " -7\n", "+0", "", "-", "12abc", "1 2", "9223372036854775807", "-9223372036854775808", "9223372036854775808", "-9223372036854775809", "1.5"])
RESULTS += parsed(float, math.isfinite, lambda x: f"{x:.3f}", ["2.5", " -1e3 ", ".5", "5.", "1e-2", "", ".", "-", "1e", "1e+", "2.5x", "1.2.3", "nan", "inf", "1e999", "-0"])
# each reads a value without having asked, drops a result, or forgets a reason
RESULT_WRONG = [
    'Result<int> *h = [T half:3]; return h.value;',
    'Result<int> *(^f)(int) = ^Result<int> *(int x) { return [T half:x]; }; return f(1).value;',
    'Result<int> *(^f)(int) = ^Result<int> *(int x) { return [T half:x]; }; auto g = f(1); return g.value;',
    'return [T half:2].value + 1;',
    'Log(@"%@", [T city:@""].value);',
    'P p = [P new]; return [p half:3].value;',
    'P p = [P new]; auto h = [p half:3]; return h.value;',
    'P p = [P new]; [p half:3]; return 0;',
    'Result<int> *h = [T half:3]; if (h.error == NotFound) { return 0; } return h.value;',
    'Result<int> *h = [T half:3]; if (h.error != NotFound) { return h.value; }',
    'Result<int> *h = [T half:3]; if (h.ok) { } return h.value;',
    'Result<int> *h = [T half:3]; if (!h.ok) { return h.value; }',
    'Result<int> *h = [T half:3]; if (h.ok || h.value > 1) { return 1; }',
    'Result<int> *h = [T half:3]; if (h.ok) { h = [T half:3]; return h.value; }',
    'Result<int> *h = [T half:3]; if (!h.ok) { return 1; } for (int i = 0; i < 3; i++) { Log(@"%d", h.value); h = [T half:i]; }',
    'Result<int> *h = [T half:3]; while (h.ok) { h = [T half:3]; Log(@"%d", h.value); }',
    'Result<int> *h = [T half:3]; if (h.ok && [T take:1] == 1) { } else { return h.value; }',
    'Result<int> *h = [T half:3]; return h.ok ? 0 : h.value;',
    'Result<int> *h = [T half:3]; return [T take:h.value];',
    'Result<int> *h = [T half:3]; [T half:3]; return 0;',
    '[[T city:@"x"] valueOr:@"y"]; return [T half:2].value;',
    'Result<int> *h = [T half:3]; return 3 + [T half:h.value].error;',
    'Result<int> *h = [T half:3]; Result<int> *g = [T half:2]; if (g.ok) { return h.value; }',
    'Result<int> *h = [T half:3]; if (h.ok) { return 1; } else { Log(@"%d", h.value); }',
    'Result<String *> *s = [T city:@""]; Log(@"%@", s.value);',
    'Result<String *> *s = [T city:@""]; return (int)s.value.length;',
    'Result<String *> *s = [T city:@""]; if (s.ok) { Log(@"x"); } Log(@"%@", [s.value uppercaseString]);',
    'Result<String *> *s = [T city:@""]; for (UInteger i = 0; i < s.value.length; i++) { }',
    'Result<int> *h = [T half:3]; int xs[3]; xs[h.value] = 1;',
    'Result<int> *h = [T half:3]; int xs[3]; return xs[h.value];',
    'Result<int> *h = [T half:3]; h.value = 3; return 0;',
    'Result<int> *h = [T half:3]; h.error = 0; return h.value;',
    'Result<int> *h = [T half:3]; auto g = h; return g.value;',
    'auto g = [T half:3]; return g.value;',
    'Result<int> *h = [T half:3]; if (h.ok) { auto k = h; return k.value; }',
    'Result<int> *h = [T half:3]; int (^f)(int) = ^int(int x) { return x + h.value; }; return f(1);',
    'Result<int> *h = [T half:3]; switch (h.error) { case NotFound: return 1; case NotReadable: return 2; }',
    'Result<int> *h = [T half:3]; switch (h.error) { case NotFound: return 1; default: break; } return h.value;',
    'Result<int> *h = [T half:3]; BOOL fine = h.ok; if (fine) { return h.value; }',
    'Result<int> *h = [T half:3]; if (h.ok) { @autoreleasepool { h = [T half:3]; } return h.value; }',
    'Array<Result<int> *> *xs = @[]; return 0;',
    'Result<int> *h = [T half:3]; do { if (h.ok) { break; } } while (NO); return h.value;',
    'Result<int> *h = [T half:3]; if (h.ok) { while (YES) { Log(@"%d", h.value); h = [T half:3]; } }',
    'Result<int> *h = [T half:3]; return [h value];',
    'Result<int> *h = [T half:3]; return h.value + (h.ok ? 1 : 0);',
    'Result<int> *h = [T half:3]; if (!(h.ok && YES)) { return 0; } if (!h.ok || h.value) {} h = [T half:1]; return h.value;',
    'Result<int> *h; return h.value;',
    'String *s = [String stringWithContentsOfFile:@"a"]; return 0;',
    '[String stringWithContentsOfFile:@"a"]; return 0;',
    'return (int)[@"1" parseInteger].value;',
    'Result<int> *h = [T half:3]; { Result<int> *h2 = h; if (h2.ok) { return h.value; } }',
]
RESULT_RIGHT = [
    ('if ([T half:2].ok) { return 3; } return 1;', 3),
    ('return [T half:3].error;', 3),
    ('P p = [P new]; auto h = [p half:8]; return h.ok ? h.value : 0;', 4),
    ('Result<int> *h = [T half:3]; if (h.ok) { return h.value; } return 5;', 5),
    ('Result<int> *h = [T half:3]; if (!h.ok) { return 6; } return h.value;', 6),
    ('Result<int> *h = [T half:8]; if (!h.ok) { return 6; } return h.value;', 4),
    ('Result<int> *h = [T half:8]; return h.ok ? h.value : 9;', 4),
    ('Result<int> *h = [T half:8]; if (h.ok && h.value == 4) { return 1; } return 2;', 1),
    ('Result<int> *h = [T half:8]; if (!h.ok || h.value != 4) { return 1; } return 2;', 2),
    ('Result<int> *h = [T half:8]; if (h.error) { return 1; } return h.value;', 4),
    ('Result<int> *h = [T half:8]; if (h.error == 0) { return h.value; } return 1;', 4),
    ('return [[T half:3] valueOr:7];', 7),
    ('Result<int> *h = [T half:8]; Result<int> *g = [T half:2]; if (!h.ok || !g.ok) { return 9; } return h.value + g.value;', 5),
    ('Result<int> *h = [T half:8]; if (h.ok) { int k = h.value; int (^f)(int) = ^int(int x) { return x + k; }; return f(1); } return 0;', 5),
    ('Result<int> *h = [T half:8]; if (!h.ok) { return 1; } int s = 0; for (int i = 0; i < 3; i++) { s += h.value; } return s;', 12),
    ('Result<int> *h = [T half:8]; @autoreleasepool { if (!h.ok) { return 1; } } return h.value;', 4),
    ('int n = 0; for (int i = 0; i < 5; i++) { Result<int> *h = [T half:i]; if (!h.ok) { break; } n += 1; } return n;', 1),
    ('Result<int> *h = [T half:3]; while (!h.ok) { h = [T half:2]; } return h.ok ? h.value : 3;', 1),
    ('Result<int> *h = [T half:3]; if (!h.ok) { h = [T half:4]; } if (!h.ok) { return 8; } return h.value;', 2),
]
def results():
    """What a result is, and that nobody can read a value that may not be there."""
    rc, out = run(WYVEC, "run", HERE / "tests/results.wyv"); expect(rc == 0 and out == RESULTS, out)
    with tempfile.TemporaryDirectory() as d:
        def tried(k, how, body):
            f = Path(d) / f"{how}{k}.wyv"; f.write_text(RESULT_BEFORE + "int main(void)\n{\n    " + body + "\n    return 0;\n}\n"); return run(WYVEC, how, f)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for body, (rc, out) in zip(RESULT_WRONG, pool.map(lambda k: tried(k, "check", RESULT_WRONG[k]), range(len(RESULT_WRONG)))): expect(rc in (1, UNSUPPORTED) and "WYV" not in out, f"{body}: {rc} {out[:300]}")
            for (body, want), (rc, out) in zip(RESULT_RIGHT, pool.map(lambda k: tried(k, "run", RESULT_RIGHT[k][0]), range(len(RESULT_RIGHT)))): expect(rc == want, f"{body}: {rc} {out[:300]}")
def foundation():
    """Ranges, orders, numbers and paths, without an import. What it prints was printed by Apple's Foundation for the same program."""
    rc, out = run(WYVEC, "run", HERE / "tests/foundation.wyv"); expect(rc == 0 and out == FOUNDATION, out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        # a name that the program declares is its own
        f.write_text("typedef struct { int from; int to; } Range;\n@interface String (Mine)\n- (int)integerValue;\n@end\n@implementation String (Mine)\n- (int)integerValue { return 7; }\n@end\n" + in_main('Range r = {1, 2}; Log(@"%d %d", r.to, [@"3" integerValue]);'))
        rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "2 7\n", out)
        # it is not among the program's own for C and for `why`
        f.write_text("@interface T\n+ (String *)cut:(String *)s;\n@end\n@implementation T\n+ (String *)cut:(String *)s { return [s substringWithRange:MakeRange(0, 1)]; }\n@end\n")
        rc, out = run(WYVEC, "header", f, "-o", Path(d) / "a.h"); made = (Path(d) / "a.h").read_text(); expect(rc == 0 and "T_cut_" in made and "ubstring" not in made and "Range" not in made, made)
        rc, out = run(WYVEC, "why", f); expect(rc == 0 and "T cut:" in out and "substringWithRange" not in out, out)
def system_calls():
    """What is asked of the system besides reading and writing, and that it is said of a program that it can."""
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); exe = d / "p"; rc, out = run(WYVEC, "exe", HERE / "tests/system.wyv", "-o", exe); expect(rc == 0, out)
        for size in (255, 256, 257, 100000):
            at = d / str(size); at.mkdir(); (at / "here").write_text("")
            env = {k: v for k, v in os.environ.items() if k != "NONE"} | {"SHORT": "abz", "EMPTY": "", "LONG": "a" * (size - 1) + "z"}
            p = subprocess.run([str(exe)], capture_output=True, text=True, cwd=at, env=env, timeout=60)
            expect(p.returncode == 0 and p.stdout == f"1100\n100\n1\n0110\nSHORT 3 1\nEMPTY 0 0\nLONG {size} 1\nNONE no 1\n no 1\nA=B no 1\n", (size, p.stdout, p.stderr))
            expect([x.name for x in at.iterdir()] == ["here"], size)
        (d / "f").mkdir(); t = Fetching(d / "f"); t.publish(A, "v1.0.0", {"Package.wyv": package("Alpha"), "a.wyv": unit("Alpha", 1, also='if ([File removeItemAtPath:@"x"]) { return 2; } if ([Environment valueForName:@"x"].ok) { return 3; } ')})
        rc, out = t.wyvec("add", A); expect(rc == 0 and "it can remove files, read the environment, and do nothing else" in out, out)
def alone():
    """Each method of the library that gives a result, in a program that uses no other."""
    with tempfile.TemporaryDirectory() as d:
        def one(k):
            f = Path(d) / f"{k}.wyv"; f.write_text('int main(void) { @autoreleasepool { String *s = @"abc"; ' + ALONE[k][0] + " } return 0; }\n"); return run(WYVEC, "run", f)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for (body, want), (rc, out) in zip(ALONE, pool.map(one, range(len(ALONE)))): expect(rc == 0 and out == want, f"{body}: {out[:300]}")
ALONE = [('Result<Range> *r = [s rangeOfString:@"b"]; if (r.ok) { Log(@"%zu", r.value.location); }', "1\n"), ('Log(@"%d", [s parseInteger].ok);', "0\n"), ('Log(@"%.1f", [[s parseDouble] valueOr:2.5]);', "2.5\n"),
         ('Log(@"%@", [[String stringWithContentsOfFile:@"/none"] valueOr:@"-"]);', "-\n"), ('Log(@"%@", [[Environment valueForName:@"NO SUCH NAME"] valueOr:@"-"]);', "-\n")]
tests["one result alone"] = alone
def letters():
    rc, out = run(WYVEC, "run", HERE / "tests/letters.wyv"); expect(rc == 0 and out == (HERE / "tests/letters.txt").read_text(), out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for body, message in (('[s stringByAppendingFormat:s]', "must be a literal"), ('[s stringByAppendingFormat:@"%d"]', ""), ('[s stringByAppendingFormat:@"%d", s]', "")):
            f.write_text('int main(void) { @autoreleasepool { String *s = @"a"; Log(@"%@", ' + body + "); } return 0; }\n"); rc, out = run(WYVEC, "check", f); expect(rc == 1 and message in out, f"{body}: {out}")
        for pad, start in (("", 0), ("x", 1)):   # nothing to pad with
            f.write_text(f'int main(void) {{ @autoreleasepool {{ Log(@"%@", [@"a" stringByPaddingToLength:3 withString:@"{pad}" startingAtIndex:{start}]); }} return 0; }}\n'); rc, out = run(WYVEC, "run", f); expect(rc not in (0, 1) and "a" not in out.split(), f"{pad!r}: {rc} {out}")
tests["letters"] = letters
def mutables():
    rc, out = run(WYVEC, "run", HERE / "tests/mutable.wyv"); expect(rc == 0 and out == (HERE / "tests/mutable.txt").read_text(), out)
    with tempfile.TemporaryDirectory() as d:
        def one(k):
            f = Path(d) / f"{k}.wyv"; f.write_text("int main(void) { @autoreleasepool { MutableString *m = [@\"abc\" mutableCopy]; " + MUTABLES[k][0] + " } return 0; }\n"); return run(WYVEC, "run", f)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for (body, want, says), (rc, out) in zip(MUTABLES, pool.map(one, range(len(MUTABLES)))): expect((rc == want if want is not None else rc not in (0, 1)) and says in out and "bad" not in out, f"{body}: {rc} {out[:300]}")
        # a type of the program goes before it
        f = Path(d) / "own.wyv"; f.write_text('typedef struct { int k; } MutableString;\nint main(void) { MutableString m = {3}; Log(@"%d", m.k); return 0; }\n'); rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "3\n", out)
# what follows, how it ends (None: it is stopped), and what is said
MUTABLES = [("m = [MutableString string];", 1, "setString:"), ('m = @"x";', 1, "setString:"), ('MutableString *n = @"x";', 1, "needs a string of its own"), ("[m explode];", 1, "explode"),
            ('[m deleteCharactersInRange:MakeRange(2, 2)]; Log(@"bad");', None, ""), ('[m insertString:@"x" atIndex:4]; Log(@"bad");', None, ""),
            ('UInteger n = 0; [m deleteCharactersInRange:MakeRange(1, ~n)]; Log(@"bad");', None, ""), ('String *s = @"a"; [s appendString:@"b"];', 1, "appendString:"), ('[m appendFormat:@"%d", @"x"];', 1, "needs an"),
            # what was made of it stays as it was
            ('String *s = m; MutableArray<String *> *xs = [MutableArray array]; [xs addObject:m]; [m appendString:xs[0]]; Log(@"%@ %@ %@", s, xs[0], m);', 0, "abc abc abcabc\n"),
            ("m[0] = 'z'; for (Byte c in m) { Print(@\"%c.\", c); } Log(@\"%c\", m[2]);", 0, "z.b.c.c\n"),
            ('MutableDictionary<int> *d = [MutableDictionary<int> dictionary]; d[m] = 3; Log(@"%d %@", d[@"abc"], m.length > 9 ? m : @"-");', 0, "3 -\n")]
tests["strings that change"] = mutables
def listings():
    """Results with an array in them."""
    top = (HERE / "tests/listed.wyv").read_text()
    with tempfile.TemporaryDirectory() as d:
        def one(k):
            f = Path(d) / f"{k}.wyv"; f.write_text(top + "int main(void) { @autoreleasepool { " + LISTINGS[k][0] + " } return 0; }\n"); return run(WYVEC, "run", f)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for (body, want, says), (rc, out) in zip(LISTINGS, pool.map(one, range(len(LISTINGS)))): expect(rc == want and (says in out if rc else out == says) and "WYV" not in out and "$" not in out, f"{body}: {rc} {out[:400]}")
WORDS = 'Result<Array<String *> *> *r = [T words:@"b a c"]; '; UP_TO = "Result<Array<int> *> *r = [T upTo:4]; "
LISTINGS = [(WORDS + 'if (!r.ok) { return 1; } for (String *w in r.value) { Print(@"%@ ", w); } Log(@"%zu %@ %@", r.value.count, r.value[1], r.value[1].uppercaseString);', 0, "b a c 3 a A\n"),
            ('Result<Array<String *> *> *r = [T words:@""]; Log(@"%d %d", r.ok, r.error == NotFound); switch (r.error) { case NotFound: Log(@"nf"); break; default: break; }', 0, "0 1\nnf\n"),
            (UP_TO + 'if (r.ok) { int s = 0; for (int x in r.value) { s += x; } Log(@"%d %d %zu", s, r.value.lastObject, r.value.count); } Result<Array<int> *> *q = [T upTo:-1]; Log(@"%d", q.error);', 0, "14 9 4\n3\n"),
            ('Result<MutableArray<P> *> *r = [T people:3]; if (r.ok) { [r.value addObject:(P){9, @"x"}]; r.value[0].k = 7; for (P p in r.value) { Print(@"%d %@,", p.k, p.name); } Log(@"%@", r.value[2].name); }', 0, "7 p0,1 p1,2 p2,9 x,p2\n"),
            ('for (String *s in @[@"", @"one", @"a b c"]) { Result<Array<String *> *> *r = [T again:s]; if (r.ok) { Log(@"%@", [r.value componentsJoinedByString:@"-"]); } else { Log(@"none"); } }', 0, "none\nonly-one\na-b-c\n"),
            ('auto r = [T words:@"x y"]; if (r.ok) { Log(@"%zu", r.value.count); }', 0, "2\n"),
            (WORDS + 'Result<Array<String *> *> *q = [T words:@"z"]; if (r.ok && q.ok) { Log(@"%@%@", r.value[0], q.value[0]); }', 0, "bz\n"),
            (WORDS + 'if (r.ok) { MutableArray<String *> *m = [r.value mutableCopy]; [m sort]; Log(@"%@%@", m[0], r.value[0]); }', 0, "ab\n"),
            ('int (^f)(int) = ^int(int x) { Result<Array<int> *> *r = [T upTo:x]; if (!r.ok) { return -1; } return r.value[x - 1]; }; Log(@"%d %d", f(4), f(-4));', 0, "9 -1\n"),
            ('for (int i = 0; i < 3; i++) { @autoreleasepool { Result<Array<int> *> *r = [T upTo:i]; if (r.ok) { Print(@"%zu", r.value.count); } } } Log(@"");', 0, "012\n"),
            (WORDS + 'Log(@"%zu", r.value.count);', 1, "may have no value"), (WORDS + "for (String *s in r.value) { }", 1, "may have no value"), ('[T words:@"a"];', 1, "nobody looks at"),
            (UP_TO + "r.value[0] = 3;", 1, "may have no value"), (UP_TO + "if (r.ok) { r.value[0] = 3; }", 1, "does not change"), (UP_TO + "if (r.ok) { [r.value addObject:3]; }", 1, "`r.value` does not change"),
            ('Result<Array<int> *> *r = [T words:@"a"]; if (r.ok) { }', 1, "`Result<Array<String *> *>`"), ('Log(@"%d", [T words:@"a"].ok);', UNSUPPORTED, "a variable of its own"), (WORDS + 'r = [T words:@"a"];', UNSUPPORTED, "a variable of its own")]
tests["arrays in results"] = listings
def walks():
    rc, out = run(WYVEC, "run", HERE / "tests/walked.wyv"); expect(rc == 0 and out == (HERE / "tests/walked.txt").read_text(), out[:2000])
    with tempfile.TemporaryDirectory() as d:
        def one(k):
            f = Path(d) / f"{k}.wyv"; f.write_text("typedef struct { int k; String *name; } P;\nint main(void) { @autoreleasepool { MutableArray<String *> *n = [@[@\"b\", @\"a\"] mutableCopy]; Array<int> *a = @[3, 1, 2]; " + WALKS[k][0] + " } return 0; }\n"); return run(WYVEC, "run", f)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for (body, want, says), (rc, out) in zip(WALKS, pool.map(one, range(len(WALKS)))): expect(rc == want and (says in out if rc else out == says), f"{body}: {rc} {out[:400]}")
        # a method of the program by that name is its own
        f = Path(d) / "own.wyv"; f.write_text("@interface T\n+ (void)enumerateObjectsUsingBlock:(void (^)(int))f;\n@end\n@implementation T\n+ (void)enumerateObjectsUsingBlock:(void (^)(int))f { f(3); }\n@end\n"
            'int main(void) { [T enumerateObjectsUsingBlock:^(int x) { Log(@"%d", x); }]; return 0; }\n'); rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "3\n", out)
WALKS = [("[a enumerateObjectsUsingBlock:^(int x, UInteger i, BOOL *stop) { Print(@\"%zu:%d \", i, x); if (x == 1) { *stop = YES; } }]; Log(@\"\");", 0, "0:3 1:1 \n"),
         ('MutableDictionary<int> *d = [@{@"x": 1, @"y": 2} mutableCopy]; [d enumerateKeysAndObjectsUsingBlock:^(String *k, int v, BOOL *stop) { Print(@"%@%d", k, v); *stop = v == 1; }]; Log(@"");', 0, "x1\n"),
         ('MutableArray<P> *ps = [MutableArray array]; [ps addObject:(P){2, @"b"}]; [ps addObject:(P){1, @"a"}]; [ps enumerateObjectsUsingBlock:^(P p, UInteger i, BOOL *stop) { Print(@"%d%@", p.k, p.name); }]; Log(@"");', 0, "2b1a\n"),
         ('Array<int> *b = [a sortedArrayUsingComparator:^(int x, int y) { return y - x; }]; Array<int> *c = [a sortedArrayUsingSelector:@selector(compare:)]; Log(@"%d %d %d", a[0], b[1], c[0]);', 0, "3 2 1\n"),
         ('MutableArray<String *> *q = [[n sortedArrayUsingComparator:^(String *x, String *y) { return [x compare:y]; }] mutableCopy]; [q addObject:@"!"]; Log(@"%@%@", [q componentsJoinedByString:@""], n[0]);', 0, "ab!b\n"),
         # a block reads arrays of strings that are outside, and they can still change
         ("int (^many)(int) = ^int(int x) { return (int)n.count + x; }; void (^add)(String *) = ^void(String *s) { [n addObject:s]; }; add(@\"z\"); Log(@\"%d %@\", many(1), n[2]);", 0, "4 z\n"),
         ('[n sortUsingComparator:^(String *x, String *y) { [n addObject:@"q"]; return [x compare:y]; }];', 1, "`n`"),
         ("int s = 0; [a enumerateObjectsUsingBlock:^(int x, UInteger i, BOOL *stop) { s += x; }];", 1, "a block gets a copy of `s`"),
         ("[a enumerateObjectsUsingBlock:^(int x, UInteger i) { }];", 1, "BOOL *stop"), ("int k = [a enumerateObjectsUsingBlock:^(int x, UInteger i, BOOL *stop) { }];", 1, "a statement of its own"),
         ("[n sortUsingSelector:@selector(length)];", 1, ""), ("[n sortUsingSelector:@selector(hasPrefix:)];", 1, "`@selector(compare:)`"),
         ("Array<int> *b = [a sortedArrayUsingComparator:^(int x, int y) { return x - y; }]; [b addObject:3];", 1, "`b` does not change")]
tests["blocks that walk"] = walks
def gatherings():
    """Sets of strings."""
    rc, out = run(WYVEC, "run", HERE / "tests/gathered.wyv"); expect(rc == 0 and out == (HERE / "tests/gathered.txt").read_text(), out[:2000])
    top = ('@interface T\n+ (void)grow:(MutableSet<String *> *)s;\n+ (Set<String *> *)make;\n@end\n@implementation T\n+ (void)grow:(MutableSet<String *> *)s { [s addObject:@"g"]; }\n'
           '+ (Set<String *> *)make { MutableSet<String *> *s = [MutableSet set]; [s addObject:@"m"]; return s; }\n@end\nint main(void) { @autoreleasepool { MutableSet<String *> *m = [MutableSet set]; Set<String *> *f = [Set setWithArray:@[@"a", @"b"]]; ')
    with tempfile.TemporaryDirectory() as d:
        def one(k):
            f = Path(d) / f"{k}.wyv"; f.write_text(top + GATHERINGS[k][0] + " } return 0; }\n"); return run(WYVEC, "run", f)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for (body, want, says), (rc, out) in zip(GATHERINGS, pool.map(one, range(len(GATHERINGS)))): expect(rc == want and (says in out if rc else out == says), f"{body}: {rc} {out[:400]}")
        f = Path(d) / "own.wyv"; f.write_text('typedef struct { int k; } Set;\nint main(void) { Set s = {4}; Log(@"%d", s.k); return 0; }\n'); rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "4\n", out)
CHANGELESS = "`f` does not change"
GATHERINGS = [('[f addObject:@"q"];', 1, CHANGELESS), ("[T grow:f];", 1, CHANGELESS), ('void (^g)(int) = ^void(int x) { [f addObject:@"q"]; }; g(1);', 1, CHANGELESS), ("[f removeAllObjects];", 1, CHANGELESS),
              ("MutableSet<String *> *n;", 1, "needs a set"), ('m[@"a"] = YES;', 1, "`[m addObject:…]`"), ("[m addObject:3];", 1, ""), ("MutableSet<double> *n = [MutableSet set];", UNSUPPORTED, "a set of `double`"),
              ('[m unionSet:[Set setWithArray:@[@"a"]]]; Log(@"%d", [m containsObject:@"a"]);', 0, "1\n"), ('BOOL b = [Set setWithArray:@[@"a"]].count > 0;', UNSUPPORTED, "give it to a variable first"), ('[m addObject:@"z"]; for (String *x in m) { [m addObject:@"y"]; }', 1, "cannot change while"),
              # what is in it stays in the order in which it came
              ('[m addObject:@"z"]; [m addObject:@"c"]; [m addObject:@"z"]; [m addObject:@"a"]; for (String *x in m) { Print(@"%@", x); } for (String *x in m.allObjects) { Print(@"%@", x); } Log(@" %zu %@", m.allObjects.count, m.allObjects[1]);', 0, "zcazca 3 c\n"),
              ('Set<String *> *s = [T make]; Log(@"%zu %d %zu", s.count, [s containsObject:@"m"], T.make.count);', 0, "1 1 1\n"),
              ('MutableString *t = [@"k" mutableCopy]; [m addObject:t]; [t appendString:@"z"]; Log(@"%d %d", [m containsObject:@"k"], [m containsObject:t]);', 0, "1 0\n"),
              ('MutableSet<String *> *n = [MutableSet setWithSet:f]; [n addObject:@"c"]; Log(@"%zu %zu", n.count, f.count);', 0, "3 2\n"),
              ('MutableDictionary<BOOL> *d = [MutableDictionary dictionary]; d[@"x"] = NO; Log(@"%d %d", d[@"x"], [d containsKey:@"x"]);', 0, "0 1\n"),
              ('MutableDictionary<int> *d = [@{@"b": 1, @"a": 2} mutableCopy]; Array<String *> *k = [d.allKeys sortedArrayUsingSelector:@selector(compare:)]; Log(@"%@", [k componentsJoinedByString:@""]);', 0, "ab\n")]
tests["sets"] = gatherings
tests["oracle: gathered.wyv"] = lambda: oracle(HERE / "tests/gathered.wyv")
tests["oracle: walked.wyv"] = lambda: oracle(HERE / "tests/walked.wyv")
def ways_out():
    """`exit`, `fmod` and random numbers. What `fmod` gives for a million pairs is what C gives, as one number."""
    top = '@interface T\n+ (int)f:(int)x;\n@end\n@implementation T\n+ (int)f:(int)x { if (x > 0) { return x; } Print(@"bye"); exit(x + 2); }\n@end\nint main(void) { @autoreleasepool { '
    with tempfile.TemporaryDirectory() as t:
        def one(k):
            f = Path(t) / f"{k}.wyv"; f.write_text(top + WAYS_OUT[k][0] + " } return 0; }\n"); return run(WYVEC, "run", f)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for (body, want, says), (rc, out) in zip(WAYS_OUT, pool.map(one, range(len(WAYS_OUT)))): expect(rc == want and (says in out if rc == 1 else out == says), f"{body}: {rc} {out[:400]}")
        # a block by that name goes before it
        f = Path(t) / "own.wyv"; f.write_text('int main(void) { void (^exit)(int) = ^void(int x) { Log(@"own %d", x); }; exit(4); return 0; }\n'); rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "own 4\n", out)
    rc, out = run(WYVEC, "run", HERE / "tests/remainders.wyv"); expect(rc == 0 and out == (HERE / "tests/remainders.txt").read_text(), out[:2000])
WAYS_OUT = [
    ('Log(@"a"); if ([ProcessInfo argumentCount] < 100) { exit(3); } Log(@"b");', 3, "a\n"), ('Print(@"%d ", [T f:2]); Log(@"%d", [T f:0]);', 2, "2 bye"), ("exit(0);", 0, ""),
    ('exit(@"a");', 1, ""), ("int x = exit(1);", 1, ""),
    ('Log(@"%.3f %.3f %.3f %.3f %d", fmod(7.5, 2.0), fmod(-7.5, 2.0), fmod(1e300, 7.0), fmodf(5.5f, 2.0f), fmod(1.0, 0.0) != fmod(1.0, 0.0));', 0, "1.500 -1.500 1.000 1.500 1\n"),
    ("double x = fmod(1.0);", 1, "takes two numbers"),
    ("int seen[6]; for (int i = 0; i < 6; i++) { seen[i] = 0; } for (int i = 0; i < 60000; i++) { seen[arc4random_uniform(6)]++; } BOOL ok = YES; for (int i = 0; i < 6; i++) { ok = ok && seen[i] > 9400 && seen[i] < 10600; } "
     'UInteger a = arc4random(); UInteger b = arc4random(); Log(@"%d %d %d %zu %zu", ok, a < 4294967296, a != b, arc4random_uniform(1), arc4random_uniform(0));', 0, "1 1 1 0 0\n")]
tests["exit, fmod and random numbers"] = ways_out
def exact_math():
    """The functions of numbers that came later are less than one unit in the last place off."""
    sys.path.insert(0, str(HERE / "tests")); import exact_math as m
    with tempfile.TemporaryDirectory() as d:
        f, lib = Path(d) / "m.wyv", Path(d) / ("m.dylib" if sys.platform == "darwin" else "m.so"); f.write_text(m.source())
        rc, out = run(WYVEC, "lib", f, "-o", lib); expect(rc == 0, out)
        bad = m.failures(lib); expect(not bad, f"{len(bad)}: {bad[:4]}")
        f.write_text(in_main('Log(@"%d %.3f", (int)hypotf(3.0f, 4.0f), log2(8.0)); double x = hypot(1.0);')); rc, out = run(WYVEC, "check", f); expect(rc == 1 and "takes two numbers" in out, out)
tests["asin, sinh, log2 and others, against 50 digits"] = exact_math
ENUM_TOP = 'typedef enum : int { KindA, KindB } Kind;\ntypedef enum : int { ColorRed, ColorBlue } Color;\n@interface P : Struct\n@property Kind kind;\n@property (nonatomic) Color color, other;\n@end\n@implementation P\n@end\n@interface T\n+ (int)f:(Kind)k and:(Color)c;\n@end\n@implementation T\n+ (int)f:(Kind)k and:(Color)c { BODY return k + c; }\n@end\n'
ENUM_BAD = ['Kind k = ColorBlue;', 'Kind k = KindA; k = ColorRed;', 'Kind k = KindA; if (k == ColorBlue) { n = 1; }', 'P p = [P new]; p.kind = ColorBlue;', 'P p = [P new]; if (p.other != KindB) { n = 2; }', 'Kind k = KindA; while (n < 3) { n++; if (n == 2) { k = ColorRed; } }', 'Kind a = KindA, b = KindB; a = ColorBlue;']
ENUM_GOOD = ['Kind k = KindB; k = KindA; n = k;', 'Kind k = 1; Color c = ColorBlue; if (c == ColorBlue && k == KindB) { n = 5; }', '{ Kind k = KindA; n = k; } { int k = ColorBlue; n = k; k = ColorRed; }', 'Kind k = (int)ColorBlue; n = k;', 'P p = [P new]; p.kind = KindB; p.color = ColorBlue; n = p.kind;', 'int k = KindA; k = ColorBlue; n = k;', 'Kind k = n > 0 ? KindA : KindB; n = k;']
def other_enumerations():
    """A variable, a parameter or a property of one enumeration takes no name of another."""
    with tempfile.TemporaryDirectory() as d:
        def says(i, main, method=""):
            f = Path(d) / f"a{i}.wyv"; f.write_text(ENUM_TOP.replace("BODY", method) + "int main(void) { int n = 0; " + main + ' Log(@"%d", n + [T f:KindA and:ColorRed]); return 0; }'); return run(WYVEC, "check", f)
        for i, (main, method) in enumerate([(b, "") for b in ENUM_BAD] + [("", "k = ColorRed;"), ("", "if (c == KindA) { return 1; }")]):
            rc, out = says(i, main, method); expect(rc == 1 and "is needed here; `(int)" in out, (main, method, out))
        for i, main in enumerate(ENUM_GOOD): rc, out = says(100 + i, main); expect(rc == 0, (main, out))
tests["names of another enumeration"] = other_enumerations
def first_program():
    """The programs of docs/start.md print what the page says."""
    parts = re.findall(r"```objc\n(.*?)```\s+```console\n(.*?)```", (HERE / "docs/start.md").read_text(), re.S); expect(len(parts) == 5, len(parts))
    with tempfile.TemporaryDirectory() as d:
        for i, (code, said) in enumerate(parts):
            f = Path(d) / f"p{i}.wyv"; f.write_text(code); rc, out = run(WYVEC, "run", f)
            expect(rc == 0 and out == "".join(x for x in said.splitlines(True) if not x.startswith("$ ")), (i, rc, out))
def chosen_strings():
    """`c ? @"a" : @"b"` as an argument of any method."""
    rc, out = run(WYVEC, "run", HERE / "tests/chosen_strings.wyv"); expect(rc == 0 and out == "2 1\nsame word!\n4 4\n", out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"; f.write_text(in_main('BOOL d = YES; MutableArray<String *> *q = [MutableArray array]; [q addObject:d ? @"a" : @"b"]; Log(@"%@", [String stringWithFormat:@"%@%@%d", d ? q[0] : @"x", d ? @"c" : @"d", 4]);'))
        rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "ac4\n", out)
# what Foundation gives with NSNumericSearch, NSCaseInsensitiveSearch and both, each with NSLiteralSearch
OPTIONS = [("file10", "file9", 1, -1, 1), ("a007", "a7", 0, -1, 0), ("A2", "a10", -1, 1, -1), ("a", "B", 1, -1, -1), ("x1y", "x01y", 0, 1, 0), ("", "0", -1, -1, -1), ("Zz", "zZ", -1, 0, 0)]
def objc_lines():
    """Lines that programs in Objective-C are full of."""
    rc, out = run(WYVEC, "run", HERE / "tests/objc_lines.wyv"); expect(rc == 0 and out == "Write Read\n1 0 1 0\n1 file1 File9 file10 1\n2 3\n", out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"; o = ("NumericSearch", "CaseInsensitiveSearch", "CaseInsensitiveSearch | NumericSearch")
        f.write_text(in_main(" ".join(f'Log(@"%d", [@"{a}" compare:@"{b}" options:{x}]);' for a, b, *_ in OPTIONS for x in o))); rc, out = run(WYVEC, "run", f)
        expect(rc == 0 and out.split() == [str(w) for _, _, *want in OPTIONS for w in want], out)
        f.write_text(in_main("unichar c = 3;")); rc, out = run(WYVEC, "check", f); expect(rc == 1 and "write `Byte`" in out, out)
CLASS_BAD = [("@property int n;", "@interface C ()\n@property int n;\n@end", "", "already a property"), ("@property (readonly) int n;", "@interface C ()\n@property (readwrite) int n;\n@end", "C c = [C new]; c.n = 5;", "is `readonly`"),
             ("@property int n;", "@implementation C { int count; }\n@end", "", "begins with `_`"), ("@property int n;", "@interface C ()\n@property (readonly) int m;\n@end", "C c = [C new]; c.m = 5;", "is `readonly`")]
def class_extras():
    """Properties in a class extension, variables of a class, and a class without either."""
    rc, out = run(WYVEC, "run", HERE / "tests/class_extras.wyv")
    expect(rc == 0 and out == "Not enough money\n 1. +100.00 Salary\n 2. -30.50 Books\nBalance: 69.50\nHello, you 2 1 5 30\n", out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for first, more, main, says in CLASS_BAD:
            f.write_text(f"@interface C : Struct\n{first}\n@end\n{more}\n" + in_main(main)); rc, out = run(WYVEC, "check", f); expect(rc == 1 and says in out, (more, main, out))
        (Path(d) / "c.wyv").write_text("@interface C : Struct\n@property int n;\n@end\n@implementation C\n@end\n")
        f.write_text('#import "c.wyv"\n@interface C ()\n@property int m;\n@end\n' + in_main("")); rc, out = run(WYVEC, "check", f); expect(rc == 1 and "in the file with its first @interface" in out, out)
tests |= {"class extensions with properties": class_extras, "oracle: class_extras.wyv": lambda: oracle(HERE / "tests/class_extras.wyv")}
tests |= {"lines of Objective-C": objc_lines, "oracle: objc_lines.wyv": lambda: oracle(HERE / "tests/objc_lines.wyv")}
def fields_before_a_choice():
    """What is chosen gets a name in front of the statement, and so do the fields before it: a string is no number."""
    rc, out = run(WYVEC, "run", HERE / "tests/fields_before_a_choice.wyv"); expect(rc == 0 and out == "ab-\nab 0 7 AB\ncd-CD\ncd 1 8 none\ncd-AB\n1 AB\n", out)
    # both of them made by a format
    code = ('@interface T\n+ (int)say:(String *)s n:(int)n;\n+ (int)go:(String *)q b:(BOOL)b;\n@end\n@implementation T\n+ (int)say:(String *)s n:(int)n { Log(@"%@ %d", s, n); return n; }\n'
            '+ (int)go:(String *)q b:(BOOL)b { [T say:b ? [String stringWithFormat:@"a%@", q] : [String stringWithFormat:@"b%@", q] n:3];\n'
            'String *s = [q stringByAppendingString:b ? [String stringWithFormat:@"%d", 4] : [String stringWithFormat:@"%@!", q]]; Log(@"%@", s);\n'
            'return b && [T say:b ? [String stringWithFormat:@"%d", 1] : [String stringWithFormat:@"%d", 2] n:5] > 0 ? 1 : 0; }\n@end\nint main(void) { Log(@"%d %d", [T go:@"x" b:YES], [T go:@"y" b:NO]); return 0; }\n')
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"; f.write_text(code)
        for how in ([], ["--quick"]): rc, out = run(WYVEC, "run", f, *how); expect(rc == 0 and out == "ax 3\nx4\n1 5\nby 3\nyy!\n1 0\n", out)

tests["fields before a choice"] = fields_before_a_choice
tests |= {"a first program": first_program, "a choice between strings as an argument": chosen_strings, "oracle: chosen_strings.wyv": lambda: oracle(HERE / "tests/chosen_strings.wyv")}
def made_arrays():
    """Arrays that are made of others, and what changes more than one element."""
    top = ('typedef struct { int k; String *name; } P;\nint main(void) { @autoreleasepool { Array<int> *a = @[3, 1, 2]; Array<String *> *s = @[@"b", @"a", @"c"]; Array<P> *p = @[(P){1, @"x"}, (P){2, @"y"}]; '
           'MutableArray<int> *m = [a mutableCopy]; MutableArray<String *> *q = [s mutableCopy]; MutableArray<P> *r = [p mutableCopy]; ')
    with tempfile.TemporaryDirectory() as t:
        def one(k):
            f = Path(t) / f"{k}.wyv"; f.write_text(top + MADE_ARRAYS[k][0] + " } return 0; }\n"); return run(WYVEC, "run", f)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for (body, want, says), (rc, out) in zip(MADE_ARRAYS, pool.map(one, range(len(MADE_ARRAYS)))): expect((rc not in (0, 1, 3) if want == 133 else rc == want) and (says in out if rc else out == says), f"{body}: {rc} {out[:400]}")
MADE_ARRAYS = [
    ('Array<int> *b = [a arrayByAddingObject:9]; Array<String *> *c = [s arrayByAddingObject:@"z"]; Array<P> *d = [p arrayByAddingObject:(P){3, @"w"}]; Log(@"%zu %d %zu %@ %zu %@ %zu", b.count, b[3], c.count, c[3], d.count, d[2].name, a.count);', 0, "4 9 4 z 3 w 3\n"),
    ('Array<int> *b = [a arrayByAddingObjectsFromArray:@[7, 8]]; Array<String *> *c = [s arrayByAddingObjectsFromArray:s]; Log(@"%zu %d %@", b.count, b[4], [c componentsJoinedByString:@""]);', 0, "5 8 bacbac\n"),
    ('for (int x in [a reverseObjectEnumerator]) { Print(@"%d", x); } for (String *x in [s reverseObjectEnumerator]) { Print(@"%@", x); } for (P x in [p reverseObjectEnumerator]) { Print(@"%@", x.name); } '
     'Array<int> *none = @[]; for (int x in [none reverseObjectEnumerator]) { Print(@"%d", x); } Array<int> *b = [[a reverseObjectEnumerator] allObjects]; MutableArray<int> *c = [[[b reverseObjectEnumerator] allObjects] mutableCopy]; [c addObject:0]; Log(@" %d %d", b[0], c[0]);', 0, "213cabyx 2 3\n"),
    ('Array<int> *b = [m copy]; Array<P> *c = [r copy]; [m addObject:1]; [r removeLastObject]; Log(@"%zu %zu", b.count, c.count);', 0, "3 2\n"),
    ('[m removeObjectsInRange:MakeRange(0, 2)]; [q removeObjectsInRange:MakeRange(1, 1)]; [r removeObjectsInRange:MakeRange(2, 0)]; Log(@"%zu %d %@ %zu", m.count, m[0], [q componentsJoinedByString:@""], r.count);', 0, "1 2 bc 2\n"),
    ('[m setArray:@[4, 5]]; [m setArray:m]; [q setArray:@[@"n"]]; Log(@"%zu %d %@", m.count, m[0], q[0]); [q setArray:s]; Log(@"%zu", q.count);', 0, "2 4 n\n3\n"),
    ('[m removeObjectsInArray:@[1, 2]]; [q removeObjectsInArray:@[@"a", @"nowhere"]]; Print(@"%zu %d %@ ", m.count, m[0], [q componentsJoinedByString:@""]); [m removeObjectsInArray:m]; Log(@"%zu", m.count);', 0, "1 3 bc 0\n"),
    ('MutableDictionary<int> *d = [@{@"q": 1, @"b": 2} mutableCopy]; for (String *k in [d.allKeys sortedArrayUsingSelector:@selector(compare:)]) { Print(@"%@%d", k, d[k]); } for (int x in [a sortedArrayUsingSelector:@selector(compare:)]) { Print(@"%d", x); } Log(@"");', 0, "b2q1123\n"),
    ("[m removeObjectsInRange:MakeRange(2, 2)];", 133, "run-time checks"), ("for (int x in [m reverseObjectEnumerator]) { [m addObject:x]; }", 1, "cannot change while"),
    ("Array<int> *b = [a arrayByAddingObject:9]; [b addObject:3];", 1, "`b` does not change"), ("[a setArray:m];", 1, ""), ('Array<int> *b = [a arrayByAddingObject:@"x"];', 1, "")]
tests["arrays made of others"] = made_arrays
def dates():
    """Moments. `tests/dates.txt` is what Foundation says of the same ones."""
    rc, out = run(WYVEC, "run", HERE / "tests/dates.wyv"); expect(rc == 0 and out == (HERE / "tests/dates.txt").read_text(), out[:2000])
    with tempfile.TemporaryDirectory() as t:
        f = Path(t) / "now.wyv"
        f.write_text('int main(void)\n{\n    Date t = [Date date]; double u = [ProcessInfo systemUptime];\n    Log(@"%.0f %@", t.timeIntervalSince1970 - 0.5, t.description);\n'
                     '    Date a = [t earlierDate:[t dateByAddingTimeInterval:5.0]]; Date b = [t laterDate:[Date dateWithTimeIntervalSinceNow:60.0]];\n'
                     '    Log(@"%d %d %d %d", [a isEqualToDate:t], [t timeIntervalSinceNow] <= 0.0, [b timeIntervalSinceDate:t] >= 60.0, ProcessInfo.systemUptime >= u && u > 0.0);\n    return 0;\n}\n')
        before = time.time(); rc, out = run(WYVEC, "run", f); after = time.time(); expect(rc == 0, out)
        first, last = out.splitlines(); seconds, text = first.split(" ", 1); expect(last == "1 1 1 1" and before - 2 < int(seconds) < after + 2, out)
        expect(abs(time.mktime(time.strptime(text, "%Y-%m-%d %H:%M:%S +0000")) - time.timezone - int(seconds)) < 3 or time.daylight, out)
        f.write_text("typedef struct { int day; } Date;\nint main(void) { Date d = {4}; Log(@\"%d\", d.day); return 0; }\n"); rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "4\n", out)
# as in Objective-C, too, and in what holds others
        f.write_text('@interface T\n+ (Date *)first;\n+ (double)of:(Date *)d;\n+ (Result<Date *> *)found;\n@end\n@implementation T\n+ (Date *)first { return [Date dateWithTimeIntervalSince1970:5.0]; }\n'
                     '+ (double)of:(Date *)d { return d.timeIntervalSince1970; }\n+ (Result<Date *> *)found { return [Result value:[T first]]; }\n@end\nint main(void)\n{\n    Date *d = [T first]; CharacterSet *c = [CharacterSet decimalDigitCharacterSet];\n'
                     '    Array<Date *> *all = @[d, [d dateByAddingTimeInterval:2.0]]; Result<Date *> *r = [T found];\n    if (r.ok) { Log(@"%.1f %.1f %.1f %@", [T of:d], [T of:all[1]], [T of:r.value], [@"1a2" stringByTrimmingCharactersInSet:c]); }\n    return 0;\n}\n')
        rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "5.0 7.0 5.0 a\n", out)
tests["dates"] = dates
def descriptions():
    """What `%@` shows of arrays, dictionaries, sets and structs. `tests/shown.txt` is what Foundation shows of the same."""
    rc, out = run(WYVEC, "run", HERE / "tests/shown.wyv"); expect(rc == 0 and out == (HERE / "tests/shown.txt").read_text(), out[:2000])
    # and what a method gives of a dictionary without a name for it
    top = ('@interface K\n+ (Array<String *> *)keys:(Dictionary<int> *)d;\n+ (Array<int> *)values:(Dictionary<int> *)d;\n+ (Array<String *> *)some:(Dictionary<int> *)d;\n@end\n@implementation K\n+ (Array<String *> *)keys:(Dictionary<int> *)d { return d.allKeys; }\n+ (Array<int> *)values:(Dictionary<int> *)d { return [d allValues]; }\n+ (Array<String *> *)some:(Dictionary<int> *)d { return d.count > 1 ? d.allKeys : @[@"q"]; }\n@end\n'
           'typedef struct { int k; } P;\n@interface Ball : Struct\n@property int x;\n- (String *)description;\n@end\n@implementation Ball\n- (String *)description { return [String stringWithFormat:@"ball %d", self.x]; }\n@end\n'
           'int main(void) { @autoreleasepool { Ball b = {4}; Array<Ball> *bs = @[b, (Ball){5}]; MutableDictionary<int, Ball> *d = [MutableDictionary dictionary]; d[1] = b; ')
    with tempfile.TemporaryDirectory() as t:
        def one(k):
            f = Path(t) / f"{k}.wyv"; f.write_text(top + DESCRIPTIONS[k][0] + " } return 0; }\n"); return run(WYVEC, "run", f)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for (body, want, says), (rc, out) in zip(DESCRIPTIONS, pool.map(one, range(len(DESCRIPTIONS)))): expect(rc == want and (says in out if rc else out == says), f"{body}: {rc} {out[:400]}")
DESCRIPTIONS = [
    ('Log(@"%@ and %@", b, bs[1]); Log(@"%@%@", bs, d);', 0, 'ball 4 and ball 5\n(\n    "ball 4",\n    "ball 5"\n){\n    1 = "ball 4";\n}\n'),
    ('String *s = [String stringWithFormat:@"<%@>", @[1]]; Log(@"%@ %zu %zu", s, bs.description.length, [bs description].length); Log(@"%@", @[@"a", @"b c"]);', 0, '<(\n    1\n)> 30 30\n(\n    a,\n    "b c"\n)\n'),
    # letters that are not ASCII stay readable, which they do not in Foundation
    ('Array<String *> *w = @[@"日本", @"é"]; Log(@"%@", w); Log(@"%@%@", d.allKeys, d.allValues);', 0, '(\n    "日本",\n    "é"\n)\n(\n    1\n)(\n    "ball 4"\n)\n'),
    ('[bs enumerateObjectsUsingBlock:^(Ball x, UInteger i, BOOL *stop) { Array<UInteger> *n = @[i]; Print(@"%@ %@ ", x, n); }]; Log(@"%@", [Date dateWithTimeIntervalSince1970:0.0]);', 0,
     "ball 4 (\n    0\n) ball 5 (\n    1\n) 1970-01-01 00:00:00 +0000\n"),
    ('P p = {1}; Log(@"%@", p);', 1, "it has none"), ('Array<P> *p = @[(P){1}]; Log(@"%@", p);', 1, "it has none"), ('Array<Array<int> *> *r = @[@[1]]; Log(@"%@", r);', UNSUPPORTED, "an array of arrays"),
    ('int n = 3; Log(@"%@", n);', 0, "3\n"), ('MutableString *m = [@"a" mutableCopy]; [m appendString:@"b"]; Log(@"%@", m); Log(@"%@ %zu", [K keys:@{@"b": 1, @"a": 2}], [K values:@{@"b": 7}].count); Log(@"%@%@", [K some:@{@"b": 1}], [K some:@{@"b": 1, @"a": 2}]);', 0, "ab\n(\n    b,\n    a\n) 1\n(\n    q\n)(\n    b,\n    a\n)\n")]
tests["what %@ shows"] = descriptions
ANOTHER_TIME = "would be worked out at another time"
def picks():
    """Arrays picked from others and put in order, also in the middle of an expression."""
    top = 'typedef struct { int k; String *name; } P;\n@interface T\n+ (int)sum:(Array<int> *)a;\n+ (int)next:(MutableArray<int> *)a;\n+ (Array<int> *)odd:(Array<int> *)a;\n+ (int)of:(UInteger)n and:(Array<int> *)a;\n@end\n@implementation T\n+ (int)sum:(Array<int> *)a { int s = 0; for (int x in a) { s += x; } return s; }\n+ (int)next:(MutableArray<int> *)a { [a addObject:9]; return 9; }\n+ (Array<int> *)odd:(Array<int> *)a { return [a filteredArrayUsingPredicate:[Predicate predicateWithBlock:^BOOL(int x) { return x % 2 == 1; }]]; }\n+ (int)of:(UInteger)n and:(Array<int> *)a { return (int)n * 100 + a.lastObject; }\n@end\nint main(void) { @autoreleasepool { Array<int> *a = @[3, 1, 2]; Array<String *> *s = @[@"bb", @"a", @"ccc"]; Array<P> *p = @[(P){1, @"x"}, (P){2, @"y"}]; MutableArray<int> *m = [a mutableCopy]; Dictionary<int> *d = @{@"x": 3, @"y": 1, @"z": 2}; int low = 1; '
    with tempfile.TemporaryDirectory() as t:
        def one(k):
            f = Path(t) / f"{k}.wyv"; f.write_text(top + PICKS[k][0] + " } return 0; }\n"); return run(WYVEC, "run", f)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for (body, want, says), (rc, out) in zip(PICKS, pool.map(one, range(len(PICKS)))): expect(rc == want and (says in out if rc else out == says), f"{body}: {rc} {out[:400]}")
PICKS = [
    ('Array<int> *b = [a filteredArrayUsingPredicate:[Predicate predicateWithBlock:^BOOL(int x, Dictionary *bindings) { return x > low; }]]; Log(@"%zu %d", b.count, b[1]);', 0, "2 2\n"),
    ('Array<String *> *b = [s filteredArrayUsingPredicate:[Predicate predicateWithBlock:^BOOL(String *x) { return x.length > 1; }]]; Log(@"%zu %@", b.count, b[1]);', 0, "2 ccc\n"),
    ('for (P x in [p filteredArrayUsingPredicate:[Predicate predicateWithBlock:^BOOL(P x) { return x.k > 1; }]]) { Log(@"%@", x.name); }', 0, "y\n"),
    ('MutableArray<int> *b = [[a filteredArrayUsingPredicate:[Predicate predicateWithBlock:^BOOL(int x) { return x > 1; }]] mutableCopy]; [b addObject:7]; Log(@"%zu %d", b.count, [T odd:b][0]);', 0, "3 3\n"),
    ('for (String *k in [d.allKeys filteredArrayUsingPredicate:[Predicate predicateWithBlock:^BOOL(String *x) { return d[x] > 1; }]]) { Print(@"%@", k); } Log(@"");', 0, "xz\n"),
    ('Array<String *> *k = [d keysSortedByValueUsingComparator:^(int x, int y) { return y - x; }]; Log(@"%@", [k componentsJoinedByString:@""]); Log(@"%@", [[d keysSortedByValueUsingSelector:@selector(compare:)] componentsJoinedByString:@""]);', 0, "xzy\nyzx\n"),
    ('MutableDictionary<int, String *> *e = [@{5: @"b", 6: @"a"} mutableCopy]; for (int k in [e keysSortedByValueUsingSelector:@selector(compare:)]) { Print(@"%d", k); } Log(@" %d", [e keysSortedByValueUsingComparator:^(String *x, String *y) { return [y compare:x]; }][0]);', 0, "65 5\n"),
    ('Log(@"%d %d %d", [[a arrayByAddingObject:9] lastObject], [T sum:[a arrayByAddingObject:4]], [a sortedArrayUsingSelector:@selector(compare:)][0]);', 0, "9 10 1\n"),
    ('Log(@"%@", [[[s filteredArrayUsingPredicate:[Predicate predicateWithBlock:^BOOL(String *x) { return x.length != 2; }]] sortedArrayUsingComparator:^(String *x, String *y) { return [y compare:x]; }] componentsJoinedByString:@","]);', 0, "ccc,a\n"),
    ('Log(@"%zu %zu", [a arrayByAddingObject:1].count, [[a reverseObjectEnumerator] allObjects].count); Log(@"%@", [a subarrayWithRange:MakeRange(1, 2)]);', 0, "4 3\n(\n    1,\n    2\n)\n"),
    ('Log(@"%@ %d", [p arrayByAddingObject:(P){5, @"q"}].lastObject.name, [[p arrayByAddingObject:(P){5, @"q"}] lastObject].k);', 0, "q 5\n"),
    ('Log(@"%d", [T of:m.count and:[m arrayByAddingObject:[T next:m]]]);', 1, ANOTHER_TIME),
    ('Log(@"%d %zu", [T of:4 and:[m arrayByAddingObject:[T next:m]]], m.count);', 0, "409 4\n"),
    ('while ([a arrayByAddingObject:1].count < 2) { }', 1, ANOTHER_TIME),
    ('Log(@"%d %d", [T next:m], [[m arrayByAddingObject:1] lastObject]);', 1, ANOTHER_TIME),
    ('[a enumerateObjectsUsingBlock:^(int x, UInteger i, BOOL *stop) { Print(@"%d ", [T sum:[a arrayByAddingObject:x]]); }]; Log(@"");', 0, "9 7 8 \n"),
    ('MutableSet<int> *t = [MutableSet setWithArray:[a arrayByAddingObject:3]]; Log(@"%zu", t.count);', 0, "3\n"),
    ('int n = [T sum:[a filteredArrayUsingPredicate:[Predicate predicateWithBlock:^BOOL(int x) { return x != 3; }]]]; Log(@"%d", n);', 0, "3\n"),
    ('Array<String *> *w = [@"a,b;;c" componentsSeparatedByCharactersInSet:[CharacterSet characterSetWithCharactersInString:@",;"]]; Log(@"%zu %@ %zu", w.count, [w componentsJoinedByString:@"|"], [@"" componentsSeparatedByCharactersInSet:[CharacterSet newlineCharacterSet]].count);', 0, "4 a|b||c 1\n")]
tests["arrays picked from others"] = picks
def carried_over():
    """Programs as they are in Objective-C, but for names, against what they print with Foundation. And lines like theirs."""
    def whole(f): rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == f.with_suffix(".txt").read_text(), f"{f.name}: {rc} {out[:600]}")
    with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(whole, sorted((HERE / "tests/carried").glob("*.wyv"))))
    with tempfile.TemporaryDirectory() as d:
        def one(k):
            f = Path(d) / f"{k}.wyv"; f.write_text(CARRIED_TOP + CARRIED[k][0] + " } return 0; }\n"); return run(WYVEC, "run", f)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for (body, want, says), (rc, out) in zip(CARRIED, pool.map(one, range(len(CARRIED)))): expect(rc == want and (says in out if rc else out == says), f"{body}: {rc} {out[:400]}")
CARRIED_TOP = """typedef struct { int k; String *n; } K;
@interface A : Struct
@property int k;
@property MutableArray<double> *ds;
- (double)sum;
- (double)mean;
@end
@implementation A
- (double)sum { double s = 0; for (UInteger i = 0; i < _ds.count; i++) { s += [_ds[i] doubleValue] + self.ds[i].intValue; } return s; }
- (double)mean { return self.sum / (double)self.ds.count; }
- (String *)description { return [String stringWithFormat:@"<%d>", self.k]; }
@end
int main(void) { @autoreleasepool { Array<int> *xs = @[@3, @1, @2]; Dictionary<String *, int> *d = @{@"a": @3, @"b": @4}; """
EACH_X = "[xs enumerateObjectsUsingBlock:^(int x, UInteger i, BOOL *stop) { "
CARRIED = [("__block int s = 0; " + EACH_X + 'if (x == 1) { return; } s += x * (int)(i + 1); }]; Log(@"%d", s);', 0, "9\n"),
           ('__block int s = 0; [d enumerateKeysAndObjectsUsingBlock:^(String *k, int v, BOOL *stop) { s += v; *stop = [k isEqualToString:@"a"]; }]; Log(@"%d", s);', 0, "3\n"),
           ('__block int s = 0; [@"a\\nbb\\nccc" enumerateLinesUsingBlock:^(String *l, BOOL *stop) { s += (int)l.length; if (s == 3) { *stop = YES; return; } }]; Log(@"%d", s);', 0, "3\n"),
           ("__block int s = 0; " + EACH_X + '[xs enumerateObjectsUsingBlock:^(int y, UInteger j, BOOL *end) { if (y == x) { *end = YES; return; } s += y ^ x; }]; }]; Log(@"%d", s);', 0, "6\n"),
           ('__block String *most = @""; for (int r = 0; r < 2; r++) { [d enumerateKeysAndObjectsUsingBlock:^(String *k, int v, BOOL *stop) { if (v > 3) { most = k; } }]; } Log(@"%@", most);', 0, "b\n"),
           ("__block int s = 0; " + EACH_X + "for (int k = 0; k < x; k++) { if (k == 1) { return; } s++; } }];", 1, "leave the loop with `break` first"),
           ("__block int s = 0; " + EACH_X + "s += x; }]; int (^f)(int) = ^(int x) { return x + s; };", 1, "only the blocks of `enumerateObjectsUsingBlock:`"),
           ('Log(@"%d %g %d %lld", xs.firstObject.intValue, [xs[1] doubleValue], [[xs firstObject] boolValue], [d[@"a"] longLongValue]);', 0, "3 1 1 3\n"),
           ('int (^f)(int) = ^(int x) { return [xs[0] intValue] + x.intValue; }; Log(@"%d %d", f(1), [@"12" intValue]);', 0, "4 12\n"),
           ('int c[] = {3, 4, 5}, m[3][4]; int s = 0; for (int i = 0; i < sizeof(c) / sizeof(c[0]); i++) { s += c[i]; } Log(@"%d %zu %zu %zd", s, sizeof(c) / sizeof(*c), sizeof(m) / sizeof(m[0]), (Integer)-5);', 0, "12 3 3 -5\n"),
           ('int c[] = {3, 4, 5}, m[3][4] = {{0}}; int (^f)(int) = ^(int i) { return (int)(sizeof(c) / sizeof(c[0])) * 10 + (int)(sizeof(m) / sizeof(m[0])) + m[i][1]; }; Log(@"%d", f(1));', 0, "33\n"),
           ('String *s = [String stringWithFormat:@"%5@|%-5@|", [@"xy" uppercaseString], [@"abc" substringToIndex:1]]; Log(@"%@", s);', 0, "   XY|a    |\n"),
           ('int c[4]; Log(@"%zu", sizeof(c) / 4);', 1, "How many there are in `int xs[4]`"),
           ('Array<K> *ks = @[(K){3, @"7"}]; Log(@"%d %d %d", [ks[0].k intValue], [ks[0].n intValue], ks[0].n.intValue);', 0, "3 7 7\n"),
           ('int s = 0; for (Number *n in xs) s += [n intValue]; Number *b = @2.5; Log(@"%d %g", s, b.doubleValue);', 0, "6 2.5\n"), ("Array<Number *> *q = @[@1];", 1, "there is no `Number`"),
           ('A a = [A new]; a.k = 4; [a.ds addObject:@2.5]; Array<A> *all = @[a]; Log(@"%@ %@ %@ %g %g", a, [a description], all, [a sum], [a mean]);', 0, '<4> <4> (\n    "<4>"\n) 4.5 4.5\n'),
           ('for (String *k in d) { Log(@"%@: %@", k, d[k]); } Number *n = xs[0]; Log(@"%@ %@ %@ %5@", n, @2.5, @YES, xs[1]);', 0, "a: 3\nb: 4\n3 2.5 1     1\n"),
           ('Array<double> *ds = @[@0.1, @2, @1e20]; Array<BOOL> *bs = @[@YES, @NO]; Log(@"%@ %@ %@ %@", [xs componentsJoinedByString:@", "], [ds componentsJoinedByString:@"/"], [bs componentsJoinedByString:@""], [@[@1, @2] componentsJoinedByString:@"-"]);', 0, "3, 1, 2 0.1/2/1e+20 10 1-2\n")]
tests["programs carried over"] = carried_over
def computed():
    """A `readonly` property with a method of its name is that method. What is stored has no such methods."""
    with tempfile.TemporaryDirectory() as d:
        def one(k):
            f = Path(d) / f"{k}.wyv"; more, methods, body = COMPUTED[k][0]
            f.write_text(f"@interface S : Struct\n@property int k;\n{more}\n@end\n@implementation S\n{methods}\n@end\nint main(void) {{ @autoreleasepool {{ S s = [S new]; s.k = 3; {body} }} return 0; }}\n"); return run(WYVEC, "run", f)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for (what, want, says), (rc, out) in zip(COMPUTED, pool.map(one, range(len(COMPUTED)))): expect(rc == want and (says in out if rc else out == says), f"{what}: {rc} {out[:400]}")
        # what an extension makes `readwrite` is stored
        f = Path(d) / "own.wyv"; top = "@interface S : Struct\n@property (readonly) int m;\n- (void)up;\n@end\n@interface S ()\n@property (readwrite) int m;\n@end\n@implementation S\n- (void)up { self.m += 2; }\n"
        f.write_text(top + '@end\nint main(void) { S s = [S new]; [s up]; Log(@"%d", s.m); return 0; }\n'); rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "2\n", out)
        f.write_text(top + '- (int)m { return 7; }\n@end\nint main(void) { return 0; }\n'); rc, out = run(WYVEC, "check", f); expect(rc == 1 and "a property that is stored" in out, out)
COMPUTED = [(("@property (readonly) double half;", "- (double)half { return self.k / 2.0; }", 'Log(@"%g %g", s.half, [s half]);'), 0, "1.5 1.5\n"),
            (("@property (readonly) String *name; @property (readonly) Array<int> *all;", '- (String *)name { return [String stringWithFormat:@"n%d", _k]; } - (Array<int> *)all { return @[@1, @(self.k)]; }', 'Log(@"%@ %zu %d", s.name, s.all.count, s.all[1]);'), 0, "n3 2 3\n"),
            (("@property (readonly) BOOL empty; - (void)up;", "- (BOOL)empty { return _k == 0; } - (void)up { if (!self.empty) { _k++; } }", '[s up]; Array<S> *l = @[s]; int (^f)(int) = ^(int x) { return s.empty ? x : 2; }; Log(@"%d %d %d %d", s.k, s.empty, l[0].empty, f(1));'), 0, "4 0 0 2\n"),
            (("@property (readonly) int id2;", "- (instancetype)init { self = [super init]; _id2 = 5; return self; }", 'S t = [[S alloc] init]; Log(@"%d", t.id2);'), 0, "5\n"),
            (("@property int n; @property (readonly) int m;", "- (int)n { return self.n; } - (int)m { return _m; }", 's.n = 4; Log(@"%d %d %d", s.n, [s n], s.m);'), 0, "4 4 0\n"), (("@property int n;", "- (int)n { return 7; }", ""), 1, "a property that is stored, and a method as well"), (("@property int n;", "- (void)setN:(int)n { _n = n * 2; }", ""), 1, "would not call this")]
tests["computed properties"] = computed
def no_object():
    """`nil` is for objects. Several of them in one declaration, and one that a `for` goes on with."""
    with tempfile.TemporaryDirectory() as d:
        def one(k): f = Path(d) / f"{k}.wyv"; f.write_text(NIL_TOP + NIL[k][0] + " } return 0; }\n"); return run(WYVEC, "run", f)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for (body, want, says), (rc, out) in zip(NIL, pool.map(one, range(len(NIL)))): expect(bool(rc) == bool(want) and (says in out if rc else out == says), f"{body}: {rc} {out[:400]}")
NIL_TOP = """@interface N : Object
@property int k;
@property (strong) N *a, *b;
@end
@implementation N
@end
@interface T
+ (int)f:(N *)n;
+ (N *)g:(int)k;
@end
@interface D : Object
@end
@implementation D
- (String *)description { return @"d"; }
@end
@implementation T
+ (int)f:(N *)n { return n == nil ? -1 : n.k; }
+ (N *)g:(int)k { if (k < 0) return nil; N *n = [[N alloc] init]; n.k = k; return n; }
@end
int main(void) { @autoreleasepool { N *n = [T g:4], *m = nil, *z; """
NIL = [('Log(@"%d %d %d %d", [T f:nil], [T f:n], m == nil, nil != n); m = n.k > 3 ? n : nil; Log(@"%d %d", m == n, z == m);', 0, "-1 4 1 1\n1 0\n"),
       ('n.a = [T g:5]; n.a.b = n; Log(@"%d", n.a.b.k); n.a.b = nil; n.a = nil; Log(@"%d %d", n.a == nil, [T g:-1] == nil);', 0, "4\n1 1\n"),
       ('[n setA:n]; [n setA:nil]; m = n; m = nil; if (n.a != nil || !(nil == m)) Log(@"no");', 0, ""),
       ('n.b = [T g:6]; for (N *e = n, *f = nil; e != nil; e = e.b) { if (f) { Log(@"%d %d", f.k, e.k); continue; } f = e; }', 0, "4 6\n"),
       ('Log(@"%@", n);', 1, "and it has none"), ('D *d = nil; Log(@"%@", d);', 1, "run-time checks"), ('D *d = [D new]; Log(@"%@ %d", d, [String stringWithFormat:@"%5@|", d].length == 6);', 0, "d 1\n"),
       ('auto x = nil; Log(@"%d", n.k);', 1, "the type of `x` is not clear here"), ('N *q = n, r; Log(@"%d", q.k);', 1, "expected `;`, found `,`"),
       ('Log(@"%d", m.k);', 1, "run-time checks"), ('for (N *e in n) { }', 1, "a `N` is no array"),
       *[(x, 1, "there is no `nil`") for x in ('int x = nil; Log(@"%d", x);', 'Log(@"%d", nil == nil);', 'if (n.k == nil) Log(@"x");', 'if (nil) Log(@"x");')]]
tests["objects: nil"] = no_object
def objects_by_chance():
    """The same steps in Python, which counts owners as Objective-C does."""
    sys.path.insert(0, str(HERE / "tests")); from random_objects import check
    for seed, protocol in ((1, False), (2, False), (3, "protocol"), (4, "any"), (5, "blocks")): same, says = check(WYVEC, seed, 25, protocol); expect(same, says)
tests["objects by chance"] = objects_by_chance
def objects_by_protocol():
    """An object as an `id<Engine>`: `nil` can be passed and asked for, and a message to it stops. A struct is never `nil`."""
    top = "@protocol Engine\n@property int used;\n- (int)power;\n@end\n@interface D : Object <Engine>\n@property int used;\n@end\n@implementation D\n- (int)power { return 5; }\n@end\n"
    gauge = "@interface G : Struct <Engine>\n@property int used;\n@end\n@implementation G\n- (int)power { return 6; }\n@end\n"
    asks = "@interface T\n+ (int)of:(id<Engine>)e;\n@end\n@implementation T\n+ (int)of:(id<Engine>)e { CODE }\n@end\n"
    main = "int main(void) { D *d = [[D alloc] init]; Log(@\"%d\", [T of:d]); Log(@\"%d\", CALL); return 0; }\n"
    ways = [
        ("", "return [e power];", "[T of:nil]", None, "5\n"),
        ("", "return e == nil ? 1 : [e power];", "[T of:nil]", 0, "5\n1\n"),
        ("", "if (!e) { return 2; } return e && [e power] > 4 ? 3 : 4;", "[T of:nil]", 0, "3\n2\n"),
        (gauge, "if (e) { return e == nil ? 1 : [e power]; } return 2;", "[T of:[[G alloc] init]]", 0, "5\n6\n"),
        ("", "e.used = 7; e.used += 1; return e.used;", "d.used", 0, "8\n8\n"),
        (gauge, "e.used = 7; return 1;", "0", 1, "a `G` is one too, and a struct is passed as a copy"),
        ("@interface X : Object\n@end\n@implementation X\n@end\n", "return 1;", "[T of:[[X alloc] init]]", 1, "`X` does not say that it is a `Engine`"),
    ]
    with tempfile.TemporaryDirectory() as d:
        def one(k):
            more, code, call, _, _ = ways[k]; f = Path(d) / f"{k}.wyv"; f.write_text(top + more + asks.replace("CODE", code) + main.replace("CALL", call)); return run(WYVEC, "run", f)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for (more, code, call, want, says), (rc, out) in zip(ways, pool.map(one, range(len(ways)))):
                expect(rc not in (0, 1) and out.startswith(says) if want is None else rc == want and (out == says if rc == 0 else says in out), f"{code} {call}: {rc} {out}")
tests["objects by protocol"] = objects_by_protocol
def many_objects():
    """255 types of objects: a number in a byte tells them apart, and one more is refused."""
    def text(n):
        types = "".join(f"@interface A{k} : Object <Named>\n@property int x;\n@property (strong) id<Named> next;\n@end\n@implementation A{k}\n- (int)number {{ return {k} + self.x; }}\n@end\n" for k in range(n))
        links = "".join(f"A{k} *a{k} = [[A{k} alloc] init]; a{k}.x = {k * 1000}; a{k}.next = all; all = a{k};\n" for k in range(n))
        return ("@protocol Named\n- (int)number;\n@property (strong) id<Named> next;\n@end\n" + types +
                "int main(void) {\nid<Named> all = nil;\n" + links + "Int64 sum = 0; int many = 0;\nfor (id<Named> a = all; a; a = a.next) { sum += [a number]; many += 1; }\nLog(@\"%d %lld\", many, sum); return 0; }\n")
    with tempfile.TemporaryDirectory() as d:
        src = Path(d) / "a.wyv"; src.write_text(text(255)); rc, out = run(WYVEC, "run", src); expect(rc == 0 and out == f"255 {sum(k * 1001 for k in range(255))}\n", f"{rc} {out[:600]}")
        src.write_text(text(256)); rc, out = run(WYVEC, "check", src); expect(rc == 3 and "more than 255 types of objects" in out, f"{rc} {out[:600]}")
tests["objects of 255 types"] = many_objects
def any_object():
    """`id<Engine>` as a property, a variable and a result: which type it is, is known as it runs, and no table is asked."""
    rc, out = run(WYVEC, "run", HERE / "tests/protocols_any.wyv")
    want = "1 1 0\n9 1041\n29 2 2\n41 7\n16 25\n20 pair pair\nother 5\npair 4\npair 4\n41 17 18\n1 0 1 1\n1\n38 6 1\n1\n"; expect(rc not in (0, 1) and out.startswith(want) and "\n0\n" not in out, f"{rc} {out}")
    top = "@protocol Engine\n@property int used;\n- (int)power;\n@end\n@interface D : Object <Engine>\n@property int used;\n@end\n@implementation D\n- (int)power { return 5; }\n@end\n"
    top += "@interface G : Struct <Engine>\n@property int used;\n@end\n@implementation G\n- (int)power { return 6; }\n@end\n@interface X : Object\n@property (strong) id<Engine> e;\n@end\n@implementation X\n@end\n"
    top += "@interface K\n+ (int)of:(id<Engine>)e;\n@end\n@implementation K\n+ (int)of:(id<Engine>)e { return [e power]; }\n@end\n"
    ways = [("x.e = d; x.e.used = 8; Log(@\"%d %d %d\", [K of:g], [K of:x.e], d.used);", 0, "6 5 8\n"), ("x.e = x;", 1, "`X` does not say that it is a `Engine`"), ("x.e = 3;", 1, "this is no object, and an `id<Engine>` is one"),
        ("x.e = g;", 1, "this is no object, and an `id<Engine>` is one"), ("x.e = d; D *y = x.e;", 1, "this is a `id<Engine>`, and not a `D`"), ("[x.e go];", 1, "has no `- go`"),
        ("Log(@\"%d\", x.e.size);", 1, "`id<Engine>` has no property `size`"), ("Log(@\"%d\", x.e == x);", 1, "is never a"), ("id<Other> a = d;", 1, "there is no `@protocol Other`"),
        ("Array<id<Engine>> *a = @[d]; Log(@\"%d\", [a[0] power]);", 0, "5\n")]
    with tempfile.TemporaryDirectory() as d:
        def one(k): f = Path(d) / f"{k}.wyv"; f.write_text(top + "int main(void) { D *d = [[D alloc] init]; X *x = [[X alloc] init]; G g = {1}; " + ways[k][0] + " return 0; }\n"); return run(WYVEC, "run", f)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for (code, want, says), (rc, out) in zip(ways, pool.map(one, range(len(ways)))): expect(rc == want and (out == says if rc == 0 else says in out) and "any$" not in out, f"{code}: {rc} {out}")
tests["objects: any of a protocol"] = any_object
def by_dot():
    """`car.lost` calls a method that has a pool: what that lets go is held, as with `[car lost]`."""
    rc, out = run(WYVEC, "run", HERE / "tests/objects_by_dot.wyv"); expect(rc == 0 and out == "1 1 70\n2 2 80\n6 12 3 90\n5 5 70\n6 6 80\n6 12 7 90\n", out)
tests["objects: a method by a dot"] = by_dot
def forwarding():
    """`forwardingTargetForSelector:` writes the methods that are missing, and what it says is all it can say."""
    rc, out = run(WYVEC, "run", HERE / "tests/forwarding.wyv"); expect(rc not in (0, 1) and out.startswith("memory 3 3 20\n5 3 20\n9 7 4\n10 memory\n2 0.0\n"), f"{rc} {out}")
    top = "@protocol Engine\n@property int used;\n- (int)power:(int)x;\n@end\n@interface D : BASE <Engine>\n@property int used;\n@end\n@implementation D\n- (int)power:(int)x { return x * 5; }\n@end\n"
    car = "@interface Car : Object KEEPS\n@property (strong) D *engine;\n@property int size;\n@end\n@implementation Car\nBODY\n@end\nint main(void) { return 0; }\n"
    to = "- (id)forwardingTargetForSelector:(SEL)s { CODE }"
    ways = [("<Engine>", to.replace("CODE", "return self.engine;"), 0, ""), ("<Engine>", to.replace("CODE", "return _engine;"), 0, ""), ("<Engine>", "", 1, "has no `- used`, `- power:`"),
        ("", to.replace("CODE", "return self.engine;"), 1, "keeps no protocol"), ("<Engine>", to.replace("CODE", "return self.size;"), 1, "has no property `size` that is an object"),
        ("<Engine>", to.replace("CODE", "return self.motor;"), 1, "has no property `motor`"), ("<Engine>", to.replace("CODE", "if (self.size) { return self.engine; } return nil;"), 3, "only return one property"),
        ("<Engine>", to.replace("CODE", "return self.engine;") * 2, 1, "says twice")]
    with tempfile.TemporaryDirectory() as d:
        def one(k): f = Path(d) / f"{k}.wyv"; f.write_text(top.replace("BASE", "Object") + car.replace("KEEPS", ways[k][0]).replace("BODY", ways[k][1])); return run(WYVEC, "check", f)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for (keeps, body, want, says), (rc, out) in zip(ways, pool.map(one, range(len(ways)))): expect(rc == want and says in out, f"{keeps} {body}: {rc} {out}")
        # a struct that passes on is the struct that it passes on to; what it would set would be a copy
        struct = "@protocol Engine\n- (int)power:(int)x;\n@end\n@interface D : Struct <Engine>\n@property int used;\n@end\n@implementation D\n- (int)power:(int)x { return x * _used; }\n@end\n@interface Car : Struct <Engine>\n@property D engine;\n@end\n@implementation Car\n" + to.replace("CODE", "return self.engine;") + "\n@end\n@interface T\n+ (int)of:(Car)c x:(int)x;\n@end\n@implementation T\n+ (int)of:(Car)c x:(int)x { return CALL; }\n@end\n"; bodies = []
        f = Path(d) / "s.wyv"
        for call in ("[c power:x]", "[c.engine power:x]"):
            f.write_text(struct.replace("CALL", call)); rc, out = run(WYVEC, "build", f, "-o", Path(d) / "s.ll"); expect(rc == 0, out)
            rc, out = run(os.environ.get("WYVE_CLANG", "clang"), "-O2", "-S", "-emit-llvm", "-Wno-override-module", "-o", "-", Path(d) / "s.ll"); expect(rc == 0, out)
            bodies.append(re.sub(r"%[\w.$]+", "%", re.sub(r"^[\w.$]+:.*\n", "", re.search(r"^define [^\n]*@T_of_x_\(.*?^}", out, re.M | re.S)[0], flags=re.M)))
        expect("call i32" not in bodies[0] and bodies[0] == bodies[1], "\n".join(bodies))
        f.write_text(top.replace("BASE", "Struct") + car.replace(": Object KEEPS", ": Struct <Engine>").replace("(strong) D *", "D ").replace("BODY", to.replace("CODE", "return self.engine;")))
        rc, out = run(WYVEC, "check", f); expect(rc == 1 and "has no `- used`" in out, f"{rc} {out}")
tests["forwarding"] = forwarding
def optional():
    """An `@optional` method is only called where it was asked for, and what a type does not have leaves no code."""
    rc, out = run(WYVEC, "run", HERE / "tests/optional.wyv"); want = "dot 10\n2101 1008 994 1011\n2200 0 -10 0\n-1 1300 -1 -5 13\n1 0\n1008\n3414 0\nstops\n"; expect(rc not in (0, 1) and out.startswith(want), f"{rc} {out}")
    top = "@protocol L\n- (int)one;\n@optional\n- (int)two;\n- (int)of:(int)x;\n@end\n@interface A : Object <L>\n@end\n@implementation A\n- (int)one { return 1; }\n- (int)two { return 2; }\n@end\n@interface B : Object <L>\n@end\n@implementation B\n- (int)one { return 3; }\n@end\n"
    top += "@interface V : Object\n@property (weak) id<L> l;\n@end\n@implementation V\n@end\n@interface T\n+ (int)go:(id<L>)l with:(V *)v;\n@end\n@implementation T\n+ (int)go:(id<L>)l with:(V *)v { BODY }\n@end\nint main(void) { A *a = [[A alloc] init]; B *b = [[B alloc] init]; V *v = [[V alloc] init]; v.l = a; Log(@\"%d %d\", [T go:a with:v], [T go:b with:v]); return 0; }\n"
    first = "ask before, `if (["; two = "respondsToSelector:@selector(two)]"
    ways = [("return [l two];", 1, first), ("return l.two;", 1, first), ("return [v.l two];", 1, first), (f"if ([l {two}) {{ return [l two]; }} return 0;", 0, "2 0\n"), (f"return [l {two} ? l.two : 5;", 0, "2 5\n"),
        (f"if ([l {two} || [l one] > 0) {{ return [l two]; }} return 0;", 1, first), (f"if (![l {two} || [l two] == 9) {{ return 4; }} return [l two];", 0, "2 4\n"), (f"if ([l {two}) {{ return [v.l two]; }} return 0;", 1, first),
        (f"if ([l {two}) {{ return 1; }} else {{ return [l two]; }}", 1, first), (f"if ([v.l {two}) {{ v.l = nil; return [v.l two]; }} return 0;", 1, first), (f"v.l = nil; if ([v.l {two}) {{ return [v.l two]; }} return 6;", 0, "6 6\n"),
        (f"if (![v.l {two}) {{ return 0; }} return [v.l two];", 0, "2 2\n"), ("if ([v.l respondsToSelector:@selector(of:)]) { return [v.l of:3]; } return 8;", 0, "8 8\n"), ("if ([l respondsToSelector:@selector(of:)]) { return [l of:3]; } return 8;", 0, "8 8\n"),
        ("return [l respondsToSelector:@selector(three)];", 1, "has no `- three`"), ("return [l respondsToSelector:two];", 1, "`@selector(play:)`"), ("return [l respondsToSelector:@selector(one)] ? 1 : 0;", 0, "1 1\n")]
    with tempfile.TemporaryDirectory() as d:
        def one(k): f = Path(d) / f"{k}.wyv"; f.write_text(top.replace("BODY", ways[k][0])); return run(WYVEC, "run", f)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for (code, want, says), (rc, out) in zip(ways, pool.map(one, range(len(ways)))): expect(rc == want and (says in out if rc else out == says), f"{code}: {rc} {out}")
tests["optional methods"] = optional
def objects_in_blocks():
    """A block has the objects that it names, and they stay while it can be called. What could take one away from under it is refused."""
    rc, out = run(WYVEC, "run", HERE / "tests/objects_in_blocks.wyv"); expect(rc == 0 and out == "7 22\n9 300 3\n309\n336\n32103\n3 2 1\n100\n100\n10 1 1\n12 1 1\n", f"{rc} {out}")
    top = "@interface D : Object\n@property int size;\n@end\n@implementation D\n@end\n@interface T\n+ (void)run:(void (^)(int))body;\n+ (int)pool;\n@end\n@implementation T\n+ (void)run:(void (^)(int))body { body(1); }\n+ (int)pool { @autoreleasepool { D *d = [[D alloc] init]; d.size = 4; return d.size; } }\n@end\nint main(void) { D *d = [[D alloc] init]; d.size = 2; "
    ways = [("[T run:^(int i) { d.size += i; }]; Log(@\"%d\", d.size);", 0, "3\n"), ("[T run:^(int i) { d = nil; }];", 1, "a block gets a copy of `d`"), ("[T run:^(int i) { d.size = [T pool]; }];", 3, "in a block with objects"),
        ("[T run:^(int i) { @autoreleasepool { D *e = d; e.size = 3; } }];", 3, "in a block with objects"), ("[T run:^(int i) { Log(@\"%d\", [T pool]); }];", 0, "4\n"),
        ("[Parallel forCount:3 body:^(UInteger i) { d.size += 1; }];", 3, "`Parallel`"), ("[T run:^(int i) { D *e = d; [T run:^(int k) { e.size += k + i; }]; }]; Log(@\"%d\", d.size);", 0, "4\n"), ("[T run:^(int i) { d.width = 1; }];", 1, "has no property `width`"),
        ("[T run:^(int i) { D *none; if (i == 1 && none == nil && d) { Log(@\"%d\", d == none); } }];", 0, "0\n")]
    with tempfile.TemporaryDirectory() as d:
        def one(k): f = Path(d) / f"{k}.wyv"; f.write_text(top + ways[k][0] + " return 0; }\n"); return run(WYVEC, "run", f)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for (code, want, says), (rc, out) in zip(ways, pool.map(one, range(len(ways)))): expect(rc == want and (says in out if rc else out == says) and "$" not in out, f"{code}: {rc} {out}")
tests["objects in blocks"] = objects_in_blocks

def only_pool_in_a_block():
    """Where the only pool of a program is in a block, objects are counted all the same: this printed 0, and no object went."""
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"; f.write_text('@interface N : Object\n@property (strong) N *next;\n@property (weak) N *back;\n@end\n@implementation N\n@end\n\nint main(void) {\n    void (^f)(int) = ^(int n) {\n        N *a = [[N alloc] init];\n        a.next = [[N alloc] init];\n        N *b = [[N alloc] init];\n        b.back = a.next;\n        @autoreleasepool { a.next = nil; }\n        Log(@"%d", b.back == nil);\n    };\n    f(1);\n    return 0;\n}\n'); rc, out = run(WYVEC, "run", f); expect(rc == 3 and "in a block with objects" in out and "a.wyv:9" in out, (rc, out))
        f.write_text('@interface N : Object\n@property int k;\n@end\n@implementation N\n@end\nint main(void) {\n    N *a = [[N alloc] init]; a.k = 3; int s = 0;\n    int (^f)(int) = ^int(int n) { int t = 0; @autoreleasepool { String *x = [String stringWithFormat:@"%d", n]; t = (int)x.length; } return t; };\n    for (int i = 0; i < 100; i++) { s += f(i); }\n    Log(@"%d %d", s, a.k);\n    return 0;\n}\n'); rc, out = run(WYVEC, "run", f); expect((rc, out) == (0, "190 3\n"), (rc, out))
tests["the only pool in a block"] = only_pool_in_a_block
def object_arrays():
    """`MutableArray<Node *> *` is an object that has its elements; as a list of Python has them."""
    rc, out = run(WYVEC, "run", HERE / "tests/object_arrays.wyv")
    want = "15 4 2\n4 1 3\n5 12999\n7919 1 1 9\n0 799 1 0\n799799\n1\n38 9\n49 9\n12345 1\n24 1\n4 1\n"; expect(rc not in (0, 1) and out.startswith(want), f"{rc} {out}")
    top = "@interface N : Object\n@property int key;\n@property (strong) MutableArray<N *> *kids;\n@end\n@implementation N\n@end\n@interface M : Object\n@end\n@implementation M\n@end\nint main(void) { N *n = [[N alloc] init]; n.key = 4; MutableArray<N *> *xs = [MutableArray array]; [xs addObject:n]; "
    ways = [("Log(@\"%d\", xs[0].key);", 0, "4\n"), ("Log(@\"%d\", xs[1].key);", None, ""), ("int i = -1; Log(@\"%d\", xs[i].key);", None, ""), ("[xs removeLastObject]; [xs removeLastObject];", None, ""), ("[xs addObject:nil];", None, ""),
        ("MutableArray<N *> *none; Log(@\"%d\", (int)none.count);", None, ""), ("[xs addObject:[[M alloc] init]];", 1, "this is a `M`, and not a `N`"), ("[xs addObject:3];", 1, "this is no `N`"), ("xs.count = 3;", 1, "`readonly`"),
        ("Array<N *> *ys = xs; [ys addObject:n];", 1, "`Array<N *> *` does not change"), ("Array<N *> *ys = xs; ys[0] = n;", 1, "`Array<N *> *` does not change"), ("Array<N *> *ys = xs; MutableArray<N *> *zs = ys;", 1, "`[… mutableCopy]` makes one"),
        ("MutableArray<M *> *ys = xs;", 1, "this is a `MutableArray<N *> *`, and not a `MutableArray<M *> *`"), ("MutableArray<Q *> *ys = [MutableArray array];", 1, "`Q` is no object"), ("[xs sort];", 3, "of an array of objects"),
        ("for (M *m in xs) { }", 1, "this is a `N`, and not a `M`"), ("n.kids = xs; n.kids[0].key += 2; Log(@\"%d\", n.key); n.kids = nil;", 0, "6\n")]
    with tempfile.TemporaryDirectory() as d:
        def one(k): f = Path(d) / f"{k}.wyv"; f.write_text(top + ways[k][0] + " return 0; }\n"); return run(WYVEC, "run", f)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for (code, want, says), (rc, out) in zip(ways, pool.map(one, range(len(ways)))): expect((rc not in (0, 1) if want is None else rc == want) and (says in out if rc else out == says) and "$" not in out, f"{code}: {rc} {out}")
def objects_beside_strings():
    """What tidies up the strings of a struct lets no object go, so a method that has the name of one of its methods is as any other."""
    program = """@interface Node : Object
@property int value;
@property (strong) MutableArray<Node *> *parts;
+ (Node *)make:(int)value;
- (Node *)copied;
- (void)add:(int)v;
@end
@implementation Node
- (void)add:(int)v { self.value += v; }
+ (Node *)make:(int)value { Node *n = [[Node alloc] init]; n.value = value; n.parts = [MutableArray array]; return n; }
- (Node *)copied
{
    Node *new = [Node make:0]; [new add:self.value];
    for (Node *p in self.parts) { [new.parts addObject:[p copied]]; }
    return new;
}
@end
@interface Names : Struct
@property MutableArray<String *> *all;
- (void)set:(String *)s;
- (int)value;
@end
@implementation Names
- (int)value { [self set:@"x"]; return 1; }
- (void)set:(String *)s { [self.all addObject:s]; self.all[0] = [s stringByAppendingString:@"!"]; }
@end
int main(void)
{
    Node *n = [Node make:1]; [n.parts addObject:[Node make:2]]; [n.parts addObject:[Node make:3]];
    Names names = [Names new];
    for (int i = 0; i < 3000; i++) { [names set:[String stringWithFormat:@"name %d", i]]; n = [n copied]; }
    int sum = 0;
    for (Node *p in n.parts) { sum += p.value; }
    Log(@"%d %@ %zu", sum, names.all[0], names.all.count);
    return 0;
}
"""
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for text in (program, program.replace("i < 3000; i++) {", "i < 3000; i++) @autoreleasepool {")):
            f.write_text(text); rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "5 name 2999! 3000\n", (rc, out))
tests["objects beside strings"] = objects_beside_strings
tests["arrays of objects"] = object_arrays
def object_arrays_by_chance():
    sys.path.insert(0, str(HERE / "tests")); from random_object_arrays import check
    # in the program of seed 7005 only a variable that is not used any more has an object that another one sees
    for seed, many in ((1, 25), (2, 25), (7005, 4)): same, says = check(WYVEC, seed, many); expect(same, says)
tests["arrays of objects by chance"] = object_arrays_by_chance
def arrays_in_objects():
    """An array of numbers or structs as a property of an object: the object has it, and a variable gets a copy."""
    rc, out = run(WYVEC, "run", HERE / "tests/arrays_in_objects.wyv")
    want = "1 0\n5 30 30\n3 1.5 0 1\n34 7 1.25 1734\n6 16 1 0\n5 6 0\n84 7 1.5 0\n4 76\n1000 1\n40071\n"; expect(rc not in (0, 1) and out.startswith(want), f"{rc} {out}")
    top = "typedef struct { int k; double d; } P;\n@interface N : Object\n@property (strong) MutableArray<int> *xs;\n@property (strong) Array<int> *ro;\n@property (strong) MutableArray<P> *ps;\n@end\n@implementation N\n@end\n"
    top += "@interface T\n+ (void)grow:(MutableArray<int> *)a;\n@end\n@implementation T\n+ (void)grow:(MutableArray<int> *)a { [a addObject:1]; }\n@end\nint main(void) { N *n = [[N alloc] init]; n.xs = [@[4, 5] mutableCopy]; "
    ways = [("[T grow:n.xs]; Log(@\"%d\", (int)n.xs.count);", 0, "3\n"), ("n.ro = @[1]; [T grow:n.ro];", 1, "does not change, and this would change it"), ("MutableArray<int> *a = n.xs;", 1, "`[… mutableCopy]` says so"), ("Array<double> *a = n.xs;", 1, "`a` holds `double`"), ("n.ro = n.xs; n.ro[0] = 3;", 1, "`Array<int> *` does not change"), ("n.xs = n.ro;", 1, "makes one"),
        ("n.xs = 3;", 1, "this is no `MutableArray<int> *`"), ("[n.xs addObject:2.5];", 1, "is not int"), ("n.ps[0].z = 3;", 1, "`P` has no property `z`"), ("[n.xs sort];", 3, "a property of an object"), ("[n.ro lastObject];", None, ""), ("n.xs[2] = 1;", None, ""),
        ("int (^f)(int) = ^(int i) { return n.xs[i]; }; auto a = n.xs; [a addObject:6]; Log(@\"%d %d\", f(2), (int)n.xs.count);", 0, "6 3\n"), ("n.ps = [MutableArray array]; [n.ps addObject:(P){7, 2.5}]; n.ps[0].k++; for (P p in n.ps) { Log(@\"%d\", p.k); }", 0, "8\n")]
    # by chance, against a list
    r = random.Random(7); steps, have, says = [], [4, 5], []
    for _ in range(300):
        k, i, v = r.randrange(9), r.randrange(max(len(have), 1)), r.randrange(-50, 50)
        if k < 3 or not have: steps.append(f"[n.xs addObject:{v}];"); have.append(v)
        elif k == 3: steps.append(f"[n.xs insertObject:{v} atIndex:{i}];"); have.insert(i, v)
        elif k == 4: steps.append(f"[n.xs removeObjectAtIndex:{i}];"); del have[i]
        elif k == 5: steps.append(f"n.xs[{i}] += {v};"); have[i] += v
        elif k == 6: steps.append(f"[n.xs removeObject:{have[i]}];"); w = have[i]; have = [x for x in have if x != w]
        elif k == 7: steps.append("[n.xs removeLastObject];"); have.pop()
        else: steps.append("{ int s = 0; for (int x in n.xs) { s = (s * 3 + x) % 10007; } Log(@\"%d %d\", (int)n.xs.count, s); }"); s = 0; says.append([len(have), have[:]])
    def rem(a, b): return a - b * int(a / b)
    lines = []
    for n, xs in says:
        s = 0
        for x in xs: s = rem(s * 3 + x, 10007)
        lines.append(f"{n} {s}\n")
    ways.append((" ".join(steps), 0, "".join(lines)))
    with tempfile.TemporaryDirectory() as d:
        def one(k): f = Path(d) / f"{k}.wyv"; f.write_text(top + ways[k][0] + " return 0; }\n"); return run(WYVEC, "run", f)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for (code, want, says), (rc, out) in zip(ways, pool.map(one, range(len(ways)))): expect((rc not in (0, 1) if want is None else rc == want) and (says in out if rc else out == says) and "$" not in out, f"{code[:200]}: {rc} {out}")
tests["arrays in objects"] = arrays_in_objects
def strings_in_objects():
    """An array of strings, or of structs with strings, as a property of an object: it has copies, and frees each once."""
    rc, out = run(WYVEC, "run", HERE / "tests/strings_in_arrays.wyv")
    want = "7 6 the/quick/fox/and/the/slow/dog/\nquick 9 main.wyv 1\nvery quick/small/fox/and/small/slow/ 113 10\ndog xthe quick and slow dog 0 1\n6 small 7 more 0\n54750\n"; expect(rc not in (0, 1) and out.startswith(want), f"{rc} {out}")
    sys.path.insert(0, str(HERE / "tests")); from random_strings_in_objects import check
    for seed in (1, 2): same, says = check(WYVEC, seed); expect(same, says)
tests["strings in arrays of objects"] = strings_in_objects
def object_dictionaries():
    """`MutableDictionary<String *, Node *> *` is an object that has its keys and its objects, in the order in which they came."""
    rc, out = run(WYVEC, "run", HERE / "tests/object_dictionaries.wyv")
    want = "10 2 1 13\n100 1 7\n55 1\nkey 0=0 key 7=55 key 14=2 key 21=3 key 28=4 5 55234\n2 3255234 7 7\n0 1 b\n1 1\n3\n"; expect(rc not in (0, 1) and out.startswith(want), f"{rc} {out}")
    top = "@interface N : Object\n@property int key;\n@end\n@implementation N\n@end\n@interface M : Object\n@end\n@implementation M\n@end\nint main(void) { N *n = [[N alloc] init]; n.key = 4; MutableDictionary<String *, N *> *d = [MutableDictionary dictionary]; d[@\"a\"] = n; "
    ways = [("Log(@\"%d %d\", d[@\"a\"].key, d[@\"b\"] == nil);", 0, "4 1\n"), ("Log(@\"%d\", d[@\"b\"].key);", None, ""), ("d[@\"a\"] = nil;", None, ""), ("d[@\"a\"] = [[M alloc] init];", 1, "this is a `M`, and not a `N`"),
        ("Dictionary<String *, N *> *e = d; e[@\"a\"] = n;", 1, "does not change"), ("Dictionary<String *, N *> *e = d; [e removeAllObjects];", 1, "does not change"), ("MutableDictionary<String *, M *> *e = d;", 1, "and not a `MutableDictionary<String *, M *> *`"),
        ("MutableDictionary<String *, Q *> *e = [MutableDictionary dictionary];", 1, "`Q` is no object"), ("[d keysSortedByValueUsingSelector:@selector(compare:)];", 3, "of a dictionary of objects"), ("d.count = 2;", 1, "`readonly`"),
        ("MutableDictionary<N *> *e = [d mutableCopy]; [e removeObjectForKey:@\"a\"]; Log(@\"%d %d\", (int)d.count, (int)e.count);", 0, "1 0\n"), ("MutableDictionary<N *> *none; Log(@\"%d\", (int)none.count);", None, "")]
    with tempfile.TemporaryDirectory() as d:
        def one(k): f = Path(d) / f"{k}.wyv"; f.write_text(top + ways[k][0] + " return 0; }\n"); return run(WYVEC, "run", f)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for (code, want, says), (rc, out) in zip(ways, pool.map(one, range(len(ways)))): expect((rc not in (0, 1) if want is None else rc == want) and (says in out if rc else out == says) and "$" not in out, f"{code}: {rc} {out}")
    sys.path.insert(0, str(HERE / "tests")); from random_object_dictionaries import check
    for seed in (1, 2): same, says = check(WYVEC, seed); expect(same, says)
tests["dictionaries of objects"] = object_dictionaries
def own_arrays():
    """The array of an object, given to a method that changes it: there is a version of the method for that, and nothing is copied."""
    rc, out = run(WYVEC, "run", HERE / "tests/own_arrays.wyv")
    want = "3 100 99\n2 121\n401 13\n304 20\n404\n4 26\n4 1 4\n2 -2 1 -1 0 0 \nzero one!\n0 12\n15 9 8\n"; expect(rc == 0 and out == want, f"{rc} {out}")
    top = "@interface N : Object\n@property (strong) MutableArray<int> *xs;\n@end\n@implementation N\n@end\n@interface T\n+ (void)half:(MutableArray<double> *)a;\n+ (void)sort:(MutableArray<int> *)a;\n@end\n@implementation T\n+ (void)half:(MutableArray<double> *)a { [a addObject:0.5]; }\n+ (void)sort:(MutableArray<int> *)a { [a sort]; }\n@end\nint main(void) { N *n = [[N alloc] init]; "
    with tempfile.TemporaryDirectory() as d:
        for code, want, says in [("n.xs = [MutableArray array]; [T half:n.xs];", 1, "takes a `MutableArray<double> *`"), ("n.xs = [MutableArray array]; [T sort:n.xs];", 3, "`sort` of an array that is a property"), ("MutableArray<int> *a = [@[3, 1] mutableCopy]; [T sort:a]; Log(@\"%d\", a[0]);", 0, "1\n")]:
            f = Path(d) / "a.wyv"; f.write_text(top + code + " return 0; }\n"); rc, out = run(WYVEC, "run", f); expect(rc == want and says in out and "$" not in out, f"{code}: {rc} {out}")
tests["own arrays given on"] = own_arrays
def chosen_keys():
    """`d[c ? a : b]`, wherever a dictionary or a set takes a key."""
    with tempfile.TemporaryDirectory() as d:
        def one(k): f = Path(d) / f"{k}.wyv"; f.write_text(CHOSEN_TOP + CHOSEN[k][0] + " } return 0; }\n"); return run(WYVEC, "run", f)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for (body, want, says), (rc, out) in zip(CHOSEN, pool.map(one, range(len(CHOSEN)))): expect(rc == want and (says in out if rc else out == says), f"{body}: {rc} {out[:400]}")
CHOSEN_TOP = """@interface S : Struct
@property int n;
@property MutableDictionary<String *, int> *in;
@end
@implementation S
@end
int main(void) { @autoreleasepool { int i = 1; String *a = @"a", *z = @"z"; MutableDictionary<String *, int> *d = [MutableDictionary dictionary]; d[@"a"] = 1; d[@"b"] = 2; """
CHOSEN = [('Log(@"%d", d[i > 0 ? @"a" : @"b"]);', 0, '1\n'),
          ('d[i > 0 ? @"a" : z] = 5; Log(@"%d %zu", d[a], d.count);', 0, '5 2\n'),
          ('d[i > 3 ? a : z] += 5; Log(@"%d %zu", d[z], d.count);', 0, '5 3\n'),
          ('if (d[i > 0 ? a : z] == 1) Log(@"y"); String *k = i > 0 ? a : z; Log(@"%d %d", d[k], [d containsKey:i > 0 ? z : a]);', 0, 'y\n1 0\n'),
          ('[d removeObjectForKey:i > 0 ? a : z]; Log(@"%zu", d.count); [d setObject:4 forKey:i > 0 ? a : z]; Log(@"%d", [d[i > 0 ? a : z] intValue]);', 0, '1\n4\n'),
          ('S s = [S new]; s.in[i > 0 ? a : z] = 4; Log(@"%d", s.in[i > 0 ? a : z]); MutableDictionary<String *, S> *q = [MutableDictionary dictionary]; q[a] = s; q[i > 0 ? a : z].n = 6; Log(@"%d", q[i > 0 ? a : z].n);', 0, '4\n6\n'),
          ('MutableDictionary<String *, MutableArray<int> *> *m = [MutableDictionary dictionary]; m[i > 1 ? a : z] = [MutableArray array]; [m[i > 1 ? a : z] addObject:3]; Log(@"%zu %d", m[z].count, m[i > 1 ? a : z][0]);', 0, '1 3\n'),
          ('MutableSet<String *> *m = [MutableSet set]; [m addObject:i > 1 ? a : z]; Log(@"%d %d", [m containsObject:i > 1 ? a : z], [m containsObject:a]); int xs[] = {4, 5}; Log(@"%d", xs[i > 1 ? 0 : 1]);', 0, '1 0\n5\n'),
          ('if (i > 5) { } else if (d[i > 0 ? @"b" : @"a"] == 2) { Log(@"y"); } int (^f)(int) = ^(int k) { return d[k > 0 ? @"a" : @"b"]; }; Log(@"%d %d", f(0), f(1)); for (int k = 0; k < 2; k++) { d[k == 0 ? @"q" : @"r"] = k; } Log(@"%@", d.allKeys);', 0, 'y\n2 1\n(\n    a,\n    b,\n    q,\n    r\n)\n'),
          ('while (d[i > 0 ? a : z] > 0) { i--; }', 1, 'give this a name first')]
tests["keys by choice"] = chosen_keys
def foundation_lines():
    """Each of the lines in `tests/foundation.py`. What is missing there must not work by now, or it belongs with the others."""
    sys.path.insert(0, str(HERE / "tests")); from foundation import DONE, MISSING
    # many go into one program; what brings types of its own does not
    plain = [w for w in DONE if not w[4]]; jobs = [plain[i::4] for i in range(4)] + [[w] for w in DONE + MISSING if w[4] or w in MISSING]
    with tempfile.TemporaryDirectory() as d:
        def one(k):
            job = jobs[k]; at = Path(d) / str(k); at.mkdir(); (at / "in.txt").write_text("file\n"); f = at / "a.wyv"; names = [f"+ (int)p{i}" for i in range(len(job))]
            f.write_text(job[0][4] + "@interface Lines\n" + "".join(f"{n};\n" for n in names) + "@end\n@implementation Lines\n" + "".join(f"{n}\n{{\n    @autoreleasepool {{\n        {w[2]}\n    }}\n    return 0;\n}}\n" for n, w in zip(names, job))
                         + "@end\nint main(void) {\n" + "".join(f'    if ([Lines p{i}] != 0) {{ return 1; }} Log(@"\\n=end");\n' for i in range(len(job))) + "    return 0;\n}\n")
            p = subprocess.run([WYVEC, "run", f], cwd=at, capture_output=True, text=True); said = p.stdout.split("\n=end\n")
            if job[0] in MISSING: return expect(p.returncode != 0 or said[0].strip() != job[0][3].strip(), f"{job[0][1]} works by now")
            expect(p.returncode == 0, f"{[w[1] for w in job][:3]}: {(p.stdout + p.stderr)[-600:]}")
            for w, out in zip(job, said): expect(out.strip() == w[3].strip(), f"{w[0]}: {w[1]}: {out[:300]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(len(jobs))))
tests["what Foundation has"] = foundation_lines
def second_names():
    """`Array<int> *b = a;` is another name for `a`, and `[FileManager defaultManager]` one for `File`."""
    with tempfile.TemporaryDirectory() as d:
        def one(k): f = Path(d) / f"{k}.wyv"; f.write_text(in_main("@autoreleasepool { " + SECOND[k][0] + " }")); return run(WYVEC, "run", f)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for (body, want, says), (rc, out) in zip(SECOND, pool.map(one, range(len(SECOND)))): expect(rc == want and (says in out if rc else out == says), f"{body}: {rc} {out[:400]}")
GROWS = "MutableArray<int> *a = [MutableArray array]; [a addObject:1]; "
SECOND = [('Array<String *> *a = @[@"x", @"y"]; Array<String *> *b = a; for (String *s in b) { Print(@"%@", s); } Log(@"%zu %@", b.count, b[0]);', 0, "xy2 x\n"),
          (GROWS + 'Array<int> *b = a; [a addObject:2]; Log(@"%zu %d", b.count, b[1]);', 0, "2 2\n"),
          (GROWS + 'MutableArray<int> *b = a; [b addObject:2]; b[0] = 7; int s = 0; for (int x in b) { s += x; } for (UInteger i = 0; i < b.count; i++) { s += b[i]; } Log(@"%d %zu", s, a.count);', 0, "18 2\n"),
          (GROWS + "Array<int> *b = a; [b addObject:2];", 1, "`b` does not change"), ("Array<double> *a = @[@1.5]; Array<int> *b = a;", 1, "an array gets its name from"),
          ('Array<int> *a = @[@1]; Array<int> *b = a; int (^f)(int) = ^(int x) { return b[0] + x; }; Log(@"%d", f(1));', 0, "2\n"),
          ('FileManager *files = [FileManager defaultManager]; Log(@"%d %d", [files fileExistsAtPath:@"/"], [[FileManager defaultManager] fileExistsAtPath:@"/no such"]);', 0, "1 0\n"),
          ('ProcessInfo *info = [ProcessInfo processInfo]; Log(@"%zu %d", info.arguments.count, [info systemUptime] > 0);', 0, "1 1\n")]
tests["second names"] = second_names
def closed_switches():
    """A `return` for each name of an enumeration is one for every path. What has no name stops the program. And dictionaries among a class's variables."""
    top = "typedef enum : int { Red, Green = 5, Blue } Color;\n@interface T\n+ (int)of:(Color)c;\n+ (String *)name:(Color)c;\n@end\n@implementation T\n+ (int)of:(Color)c { switch (c) { BODY } }\n+ (String *)name:(Color)c { switch (c) { case Red: return @\"red\"; case Green: { return @\"green\"; } case Blue: return @\"blue\"; } }\n@end\n"
    all3 = "case Red: return 1; case Green: if (c > 9) { return 9; } return 2; case Blue: return 3;"
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "s.wyv"
        for body, main, want, says in [(all3, 'Log(@"%d %d %@ %@", [T of:Red], [T of:Blue], [T name:Green], [T name:Blue]);', 0, "1 3 green blue\n"), (all3, 'int n = 1; for (int i = 0; i < 2; i++) { n += 1; } Log(@"%d", [T of:(Color)n]);', None, ""),
                                       ("case Red: return 1; case Blue: return 3;", "", 1, "has nothing for `Green`"), ("case Red: return 1; case Green: break; case Blue: return 3;", "", 1, "not every path returns"), ("case 0: return 1; case 5: return 2; case 6: return 3;", "", 1, "not every path returns")]:
            f.write_text(top.replace("BODY", body) + in_main(main)); rc, out = run(WYVEC, "run", f); expect(rc not in (0, 1, 3) if want is None else rc == want and (says in out if rc else says == out), f"{body} {main}: {rc} {out[:300]}")
        f.write_text("@interface S : Struct\n- (int)go;\n@end\n@implementation S { MutableDictionary<String *, String *> *_all; int _n; MutableDictionary<int, double> *_more; }\n- (instancetype)init { self = [super init]; _all = [MutableDictionary dictionary]; return self; }\n"
                     '- (int)go { _all[@"a"] = @"b"; _more[4] = 2.5; _n = 3; return (int)_all.count + (int)_more[4] + _n; }\n@end\n' + in_main('S s = [S new]; Log(@"%d", [s go]);')); rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "6\n", out)
tests["switches without a default"] = closed_switches
def size_fields():
    """Fields `count` and `length` of what is in an array, beside how many there are."""
    with tempfile.TemporaryDirectory() as d:
        def one(k):
            f = Path(d) / f"{k}.wyv"; w = ("count", "length")[k % 2]; go, body, _ = SIZED[k // 2]
            f.write_text((SIZED_TOP.replace("GO", go) + body + " } return 0; }\n").replace("WORD", w)); return run(WYVEC, "run", f)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for k, (rc, out) in enumerate(pool.map(one, range(2 * len(SIZED)))): expect(rc == 0 and out == SIZED[k // 2][2], f"{SIZED[k // 2]} {k % 2}: {rc} {out[:400]}")
SIZED_TOP = """@interface Item : Struct
@property int WORD;
@property String *name;
@property Array<int> *ns;
@end
@implementation Item
@end
@interface T : Struct
@property MutableArray<Item> *items;
- (int)go;
@end
@implementation T
- (int)go { GO }
@end
int main(void) { @autoreleasepool { T all = [T new]; Item i = [Item new]; i.WORD = 5; i.name = @"n"; [all.items addObject:i]; [all.items addObject:i]; """
SIZED = [("return self.items[0].WORD;", 'Log(@"%d", [all go]);', "5\n"), ("int s = 0; for (Item i in self.items) { s += i.WORD; } return s + (int)self.items.count;", 'Log(@"%d", [all go]);', "12\n"),
         ("self.items[0].WORD = 7; return self.items[0].WORD + self.items[1].WORD;", 'Log(@"%d %d %zu", [all go], all.items[0].WORD, all.items.count);', "12 7 2\n"),
         ("return 1;", 'MutableArray<Item> *l = [MutableArray array]; [l addObject:i]; l[0].WORD = 4; l[0].WORD += 1; Log(@"%d %zu %d", l[0].WORD, l.count, i.WORD);', "5 1 5\n"),
         ("return 1;", 'Array<Item> *l = @[i, i]; int s = 0; for (UInteger k = 0; k < l.count; k++) { s += l[k].WORD; } for (Item q in l) { s += q.WORD + (int)q.ns.count; } Log(@"%d", s);', "20\n"),
         ("return 1;", 'MutableArray<T> *ts = [MutableArray array]; [ts addObject:all]; [ts addObject:[T new]]; Log(@"%zu %zu %zu", ts[0].items.count, ts[1].items.count, ts.count);', "2 0 2\n"),
         ("return 1;", 'MutableDictionary<String *, Item> *d = [MutableDictionary dictionary]; d[@"a"] = i; Log(@"%d %zu", d[@"a"].WORD, d.count);', "5 1\n"),
         ("return 1;", 'Array<Item> *t = [all.items sortedArrayUsingComparator:^ComparisonResult(Item a, Item b) { return a.WORD < b.WORD ? OrderedAscending : OrderedSame; }]; Log(@"%d %d", t[0].WORD, all.items.firstObject.WORD);', "5 5\n")]
tests["fields called count"] = size_fields

def passed_literals():
    """`@[…]`, `@{…}` and `[Set setWithArray:…]` as an argument, without a name."""
    top = ('typedef struct { int k; String *name; } P;\n@interface T\n+ (int)sum:(Array<int> *)a;\n+ (UInteger)many:(Array<String *> *)a;\n+ (int)first:(Array<P> *)a;\n+ (int)of:(Dictionary<int> *)d;\n'
           '+ (int)nums:(Dictionary<int, String *> *)d;\n+ (BOOL)in:(Set<String *> *)s;\n+ (int)next:(MutableArray<int> *)a;\n+ (int)of:(int)k in:(Array<int> *)a;\n+ (void)grow:(MutableArray<int> *)a;\n@end\n'
           '@implementation T\n+ (int)sum:(Array<int> *)a { int s = 0; for (int x in a) { s += x; } return s; }\n+ (UInteger)many:(Array<String *> *)a { return a.count; }\n+ (int)first:(Array<P> *)a { return a[0].k; }\n'
           '+ (int)of:(Dictionary<int> *)d { return d[@"a"]; }\n+ (int)nums:(Dictionary<int, String *> *)d { return (int)d[2].length; }\n+ (BOOL)in:(Set<String *> *)s { return [s containsObject:@"a"]; }\n'
           '+ (int)next:(MutableArray<int> *)a { [a addObject:9]; return (int)a.count; }\n+ (int)of:(int)k in:(Array<int> *)a { return a[0] * 10 + k; }\n+ (void)grow:(MutableArray<int> *)a { [a addObject:1]; }\n@end\n'
           'int main(void) { @autoreleasepool { MutableArray<int> *xs = [MutableArray array]; MutableArray<String *> *ss = [MutableArray array]; MutableSet<int> *s = [MutableSet set]; '
           'MutableDictionary<int> *d = [MutableDictionary dictionary]; int i = 4; ')
    with tempfile.TemporaryDirectory() as t:
        def one(k):
            f = Path(t) / f"{k}.wyv"; f.write_text(top + LITERALS[k][0] + " } return 0; }\n"); return run(WYVEC, "run", f)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for (body, want, says), (rc, out) in zip(LITERALS, pool.map(one, range(len(LITERALS)))): expect(rc == want and (says in out if rc else out == says), f"{body}: {rc} {out[:400]}")
LITERALS = [
    ('Log(@"%d %zu %d %d %d", [T sum:@[1, 2, i]], [T many:@[@"a", @"b"]], [T first:@[(P){3, @"x"}]], [T of:@{@"a": 5}], [T nums:@{2: @"abc"}]);', 0, "7 2 3 5 3\n"),
    ('Log(@"%d %d %d", [T in:[Set setWithArray:@[@"a"]]], [T sum:@[]], [T sum:@[1]] + [T sum:@[2]]);', 0, "1 0 3\n"),
    ('[xs addObjectsFromArray:@[3, 4]]; [xs addObjectsFromArray:@[5, xs[0]]]; Log(@"%zu %d %d %d", xs.count, xs[3], [xs isEqualToArray:@[3, 4, 5, 3]], [xs isEqualToArray:@[3]]);', 0, "4 3 1 0\n"),
    # to itself as well
    ('[ss addObjectsFromArray:@[@"p", @"q"]]; Array<String *> *q = @[@"r"]; [ss addObjectsFromArray:q]; [ss addObjectsFromArray:ss]; Log(@"%zu %@ %d", ss.count, [ss componentsJoinedByString:@""], [ss isEqualToArray:@[@"p"]]);', 0, "6 pqrpqr 0\n"),
    ('[s addObjectsFromArray:@[1, 1, 2]]; [s unionSet:[Set setWithArray:@[2, 3]]]; Array<int> *a = @[7]; [s unionSet:[Set setWithArray:a]]; Log(@"%zu %d", s.count, [s containsObject:7]);', 0, "4 1\n"),
    ('[d addEntriesFromDictionary:@{@"a": 1, @"b": 2}]; Dictionary<int> *e = @{@"a": 5}; [d addEntriesFromDictionary:e]; [d addEntriesFromDictionary:d]; Log(@"%zu %d %d", d.count, d[@"a"], d[@"b"]);', 0, "2 5 2\n"),
    ('Log(@"%@ %d", [@[@"a", @"b"] componentsJoinedByString:@"-"], [@[1, 2] containsObject:2]); for (int x in @[5, 6]) { Print(@"%d ", x); } Log(@"");', 0, "a-b 1\n5 6 \n"),
    ('int n = 0; while (n < [T sum:@[1, 2]]) { n++; } if (i > 3 && [T sum:@[1, 2]] == 3) { Log(@"%d", n); }', 0, "3\n"),
    ('Array<int> *a = @[1, 2]; [a enumerateObjectsUsingBlock:^(int x, UInteger k, BOOL *stop) { Print(@"%d ", [T sum:@[x, 10]]); }]; Log(@"%d", [T of:[T next:xs] in:@[i, 2]]);', 0, "11 12 41\n"),
    # a name in front of the statement would change what is in them
    ("Log(@\"%d\", [T of:[T next:xs] in:@[(int)xs.count]]);", 1, ANOTHER_TIME), ("if (xs.count > 0 && [T sum:@[xs[0]]] > 0) { }", 1, ANOTHER_TIME),
    ("int n = 0; while ([T sum:@[n, 1]] < 5) { n++; }", 1, ANOTHER_TIME),
    ("[T grow:@[1]];", 1, "give this array a name first"), ('Log(@"%d", [T sum:@[@"a"]]);', 1, "a string"), ('Array<String *> *q = @[@"p"]; [q addObjectsFromArray:ss];', 1, "`q` does not change"),
    ('Dictionary<double> *e = @{@"a": 1.0}; [d addEntriesFromDictionary:e];', 1, "the same keys and values"), ('Dictionary<int> *f = @{@"a": 1}; [f addEntriesFromDictionary:@{@"b": 2}];', 1, "`f` does not change")]
tests["literals as arguments"] = passed_literals
def number_sets():
    """Sets of numbers. The first has what Foundation says of the same changes."""
    rc, out = run(WYVEC, "run", HERE / "tests/number_sets.wyv"); expect(rc == 0 and out == (HERE / "tests/number_sets.txt").read_text(), out[:2000])
    top = ('@interface T\n+ (void)grow:(MutableSet<int> *)s;\n+ (Set<int> *)make;\n@end\n@implementation T\n+ (void)grow:(MutableSet<int> *)s { [s addObject:7]; }\n'
           '+ (Set<int> *)make { MutableSet<int> *s = [MutableSet set]; [s addObject:4]; return s; }\n@end\n'
           'int main(void) { @autoreleasepool { MutableSet<int> *s = [MutableSet set]; Set<int> *f = [Set setWithArray:@[3, 1, 3]]; ')
    with tempfile.TemporaryDirectory() as d:
        def one(k):
            f = Path(d) / f"{k}.wyv"; f.write_text(top + NUMBER_SETS[k][0] + " } return 0; }\n"); return run(WYVEC, "run", f)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for (body, want, says), (rc, out) in zip(NUMBER_SETS, pool.map(one, range(len(NUMBER_SETS)))): expect(rc == want and (says in out if rc else out == says), f"{body}: {rc} {out[:400]}")
NUMBER_SETS = [
    ('for (int x in f) { Print(@"%d ", x); } for (int x in f.allObjects) { Print(@"%d ", x); } Log(@"%zu", f.count);', 0, "3 1 3 1 2\n"),
    ('[T grow:s]; Set<int> *m = [T make]; Log(@"%zu %d %d %zu", s.count, [s containsObject:7], [m containsObject:4], T.make.count);', 0, "1 1 1 1\n"),
    ('MutableSet<Int64> *w = [MutableSet set]; [w addObject:-10000000000]; [w addObject:10000000000]; Log(@"%zu %d %d", w.count, [w containsObject:-10000000000], [w containsObject:0]);', 0, "2 1 0\n"),
    # both kinds in one program
    ('MutableSet<String *> *t = [MutableSet set]; [t addObject:@"a"]; MutableSet<String *> *v = [t mutableCopy]; [v unionSet:t]; [s unionSet:f]; Log(@"%zu %zu", s.count, v.count);', 0, "2 1\n"),
    ('Array<int> *a = @[1, 2, 1]; [a enumerateObjectsUsingBlock:^(int x, UInteger i, BOOL *stop) { if ([s containsObject:x]) { Print(@"again %d ", x); } [s addObject:x]; }]; Log(@"%zu", s.count);', 0, "again 1 2\n"),
    ('[s addObject:@"a"];', 1, "a string"), ("[f addObject:4];", 1, "make it a `MutableSet<int>`"), ("[T grow:f];", 1, "`f` does not change"),
    ("MutableSet<Int64> *t = [MutableSet set]; [s unionSet:t];", 1, "`s` is a set of `int`, and `t` one of `Int64`"),
    ("MutableSet<String *> *t = [MutableSet set]; BOOL b = [s isEqualToSet:t];", 1, "`s` is a set of `int`, and `t` one of `String *`"),
    ("for (int x in s) { [s addObject:x]; }", 1, "cannot change while"), ("s[1] = YES;", 1, "is a set")]
tests["number sets"] = number_sets
tests["oracle: number_sets.wyv"] = lambda: oracle(HERE / "tests/number_sets.wyv")
def number_keys():
    """Dictionaries with numbers for keys. The first has what Foundation says of the same changes."""
    rc, out = run(WYVEC, "run", HERE / "tests/number_keys.wyv"); expect(rc == 0 and out == (HERE / "tests/number_keys.txt").read_text(), out[:2000])
    top = ('typedef struct { float x; int hits; } P;\n@interface T\n+ (MutableDictionary<int, int> *)made:(int)n;\n+ (void)add:(MutableDictionary<int, int> *)d;\n+ (int)sum:(Dictionary<int, int> *)d;\n+ (UInteger)letters:(Dictionary<Int64, String *> *)d;\n@end\n@implementation T\n'
           '+ (int)sum:(Dictionary<int, int> *)d { int s = 0; for (int k in d) { s += k * d[k]; } return s + d[-1]; }\n'
           '+ (UInteger)letters:(Dictionary<Int64, String *> *)d { UInteger n = 0; for (Int64 k in d) { n += d[k].length; } return n; }\n'
           '+ (MutableDictionary<int, int> *)made:(int)n { MutableDictionary<int, int> *d = [MutableDictionary dictionary]; for (int i = 0; i < n; i++) { d[i] = i * i; } return d; }\n'
           '+ (void)add:(MutableDictionary<int, int> *)d { d[100] = 7; }\n@end\nint main(void) { @autoreleasepool { ')
    with tempfile.TemporaryDirectory() as d:
        def one(k):
            f = Path(d) / f"{k}.wyv"; f.write_text(top + NUMBER_KEYS[k][0] + " } return 0; }\n"); return run(WYVEC, "run", f)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for (body, want, says), (rc, out) in zip(NUMBER_KEYS, pool.map(one, range(len(NUMBER_KEYS)))): expect(rc == want and (says in out if rc else out == says), f"{body}: {rc} {out[:400]}")
        f = Path(d) / "p.wyv"; f.write_text("@interface Q : Struct\n@property MutableDictionary<float, int> *d;\n@end\nint main(void) { return 0; }\n"); rc, out = run(WYVEC, "run", f)
        expect(rc != 0 and "the keys of a dictionary are strings, or whole numbers" in out, out)
NEW = "MutableDictionary<int, int> *d = [MutableDictionary dictionary]; "
NUMBER_KEYS = [
    # the last key goes where one is taken out
    (NEW + 'd[5] = 50; d[-7] = 70; d[0] = 1; d[5] += 5; d[9] += 9; Print(@"%zu %d %d %d;", d.count, d[5], d[-7], d[1234]); [d removeObjectForKey:5]; [d removeObjectForKey:55]; '
     'for (int k in d) { Print(@" %d=%d", k, d[k]); } [d removeAllObjects]; Log(@"; %zu %d %d", d.count, d[0], [d containsKey:0]);', 0, "4 55 70 0; 9=9 -7=70 0=1; 0 0 0\n"),
    (NEW + '[d setObject:3 forKey:4]; Log(@"%d %d %d", [d objectForKey:4], [d keyAtIndex:0], [d valueAtIndex:0]);', 0, "3 4 3\n"),
    ('Dictionary<int, double> *d = @{3: 0.5, 1: 1.5}; Array<int> *k = d.allKeys; Array<double> *v = d.allValues; Array<UInteger> *o = [d indexesSortedByKey]; '
     'for (int x in d.allKeys) { Print(@"%d ", x); } Log(@"%zu %d %.1f %zu", k.count, k[1], v[1], o[0]);', 0, "3 1 2 1 1.5 1\n"),
    ('MutableDictionary<int, String *> *d = [@{1: @"one", 2: @"two"} mutableCopy]; d[3] = @"three"; Print(@"%@ %zu", d[1], d[2].length); for (int k in d) { Print(@" %d%@", k, d[k]); } '
     '[d enumerateKeysAndObjectsUsingBlock:^(int k, String *v, BOOL *stop) { Print(@" %d:%@", k, v); }]; Log(@"");', 0, "one 3 1one 2two 3three 1:one 2:two 3:three\n"),
    ('MutableDictionary<Int64, P> *d = [MutableDictionary dictionary]; d[10000000000] = (P){1.5f, 2}; d[10000000000].hits += 3; d[-1].x = 2; Print(@"%d %.1f ", d[10000000000].hits, d[-1].x); '
     '[d removeObjectForKey:10000000000]; Log(@"%zu %.1f %d", d.count, d[-1].x, d[7].hits);', 0, "5 2.0 1 2.0 0\n"),
    ('MutableDictionary<int, int> *d = [T made:4]; [T add:d]; MutableDictionary<int, int> *e = [d mutableCopy]; e[3] = 0; Log(@"%zu %d %d %d", d.count, d[3], d[100], e[3]);', 0, "5 9 7 0\n"),
    ('MutableDictionary<UInteger, BOOL> *d = [MutableDictionary dictionary]; d[18446744073709551615] = YES; UInteger i = 3; d[i] = YES; Log(@"%d %d %zu", d[18446744073709551615], d[4], d.count);', 0, "1 0 2\n"),
    ('MutableDictionary<Byte, int> *d = [MutableDictionary dictionary]; String *s = @"banana"; for (UInteger i = 0; i < s.length; i++) { d[s[i]] += 1; } Log(@"%d %d %zu", d[\'a\'], d[\'n\'], d.count);', 0, "3 2 3\n"),
    (NEW + "d[2] = 20; Array<int> *a = @[2, 1, 2]; [a enumerateObjectsUsingBlock:^(int x, UInteger i, BOOL *stop) { Print(@\"%d \", d[x]); d[x] += 1; }]; Log(@\"%d\", d[2]);", 0, "20 0 21 22\n"),
    (NEW + 'd[5] = 1; d[3] = 9; MutableArray<int> *k = [d.allKeys mutableCopy]; [k addObjectsFromArray:d.allValues]; [k sort]; for (int x in k) { Print(@"%d", x); } Log(@"");', 0, "1359\n"),
    ('MutableDictionary<int> *d = [@{@"a": 2, @"b": 1} mutableCopy]; MutableArray<int> *v = [d.allValues mutableCopy]; [v sort]; Log(@"%d", v[0]);', 0, "1\n"),
    # one that a method only reads
    (NEW + 'd[2] = 5; d[3] = 7; Dictionary<int, int> *f = @{4: 1, 5: 2}; Dictionary<Int64, String *> *t = @{1: @"ab", 2: @"c"}; Array<UInteger> *o = [t indexesSortedByValue]; '
     'Log(@"%d %d %zu %zu", [T sum:d], [T sum:f], [T letters:t], o[1]);', 0, "31 14 3 1\n"),
    ("Dictionary<int, int> *f = @{4: 1}; [T add:f];", 1, ""),
    (NEW + 'd[@"a"] = 1;', 1, "a string"), (NEW + "d[1.5] = 1;", 1, "not int"), (NEW + "Int64 k = 5000000000; d[k] = 1;", 1, "`k` is Int64"),
    ("Dictionary<int, int> *d = @{1: 1, 1: 2};", 1, "in here twice"), ("Dictionary<int, int> *d = @{1: 1}; d[2] = 1;", 1, "`d` does not change"),
    (NEW + "d[1] = 1; for (int k in d) { d[k + 1] = 1; }", 1, "cannot change while"), (NEW + "for (String *k in d) { }", 1, "the keys of `d` are `int`"),
    ("MutableDictionary<double, int> *d = [MutableDictionary dictionary];", UNSUPPORTED, "`double` for keys"),
    ("MutableDictionary<int> *d = [MutableDictionary dictionary]; [T add:d];", 1, "")]
tests["number keys"] = number_keys

def shared_hashes(k):
    """Keys that are of one hash, of one group of eight slots, or of the last group, put in, taken out and looked for by chance."""
    rng = random.Random(k); low = 0xFFFFFFFF; ty = ["Int64", "int", "UInt64"][k % 3]
    def hashed(x):
        if ty == "int": h = (x & low) * 0x9E3779B1 & low; return h ^ h >> 16
        h = (x & low) * 0x9E3779B1 ^ (x >> 32 & low) * 0x85EBCA77; return (h ^ h >> 32) & low
    seen, pairs, near = {}, [], []
    for _ in range(400000):
        x = rng.getrandbits(32 if ty == "int" else 64); h = hashed(x)
        if seen.setdefault(h, x) != x and ty != "int": pairs += [seen[h], x]
        if h >> 3 & 127 in (0, 5, 126, 127): near.append(x)
    expect(len(pairs) > 10 or ty == "int", "no two of one hash")
    for size, ops in ((30, 400), (700, 1500)):
        keys = list(dict.fromkeys(pairs[:20] + near[:size] + [0, 1])); bits = 32 if ty == "int" else 64
        shown = [x - (1 << bits) if ty != "UInt64" and x >> bits - 1 else x for x in keys]
        d, ops, out = {}, [(rng.choices((0, 1, 2), (5, 2, 4) if i < ops / 2 else (2, 5, 4))[0], rng.randrange(len(keys))) for i in range(ops)], []
        for i, (o, x) in enumerate(ops):
            if o == 0: d[x] = i + 1
            elif o == 1: d.pop(x, None)
            else: out.append(d.get(x, 0))
        out += [len(d)] + [d.get(x, 0) for x in range(len(keys))]
        text = (f"int main(void)\n{{\n    @autoreleasepool {{\n        MutableDictionary<{ty}, int> *d = [MutableDictionary dictionary];\n"
                f"        Array<{ty}> *keys = @[{', '.join('(-9223372036854775807 - 1)' if x == -1 << 63 else '(-2147483647 - 1)' if x == -1 << 31 and ty == 'int' else str(x) for x in shown)}];\n        Array<int> *ops = @[{', '.join(str(o * 100000 + x) for o, x in ops)}];\n"
                "        for (UInteger i = 0; i < ops.count; i++) {\n            int o = ops[i] / 100000;\n            " + ty + " k = keys[(UInteger)(ops[i] % 100000)];\n"
                "            if (o == 0) { d[k] = (int)i + 1; } else if (o == 1) { [d removeObjectForKey:k]; } else { Print(@\"%d \", d[k]); }\n        }\n"
                "        Print(@\"%zu \", d.count);\n        for (UInteger i = 0; i < keys.count; i++) { Print(@\"%d \", d[keys[i]]); }\n    }\n    return 0;\n}\n")
        with tempfile.TemporaryDirectory() as at:
            f = Path(at) / "s.wyv"; f.write_text(text); rc, got = run(WYVEC, "run", f)
            want = "".join(f"{x} " for x in out); expect(rc == 0 and got == want, f"{ty} {size}: {rc} {got[:300]} instead of {want[:300]}")
for k in range(3): tests[f"number keys of one hash {k}"] = lambda k=k: shared_hashes(k)
tests["oracle: number_keys.wyv"] = lambda: oracle(HERE / "tests/number_keys.wyv")
def folders():
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); exe = d / "p"; rc, out = run(WYVEC, "exe", HERE / "tests/folders.wyv", "-o", exe); expect(rc == 0, out)
        for name in ("some/sub", "none", "many"): (d / name).mkdir(parents=True)
        some = ["b", ".h", "..x", "...", "a b", "é", "x" * 255]; many = [f"name-{i}" for i in range(3000)]
        for n in some: (d / "some" / n).write_text("")
        for n in many: (d / "many" / n).write_text("")
        some = sorted([*some, "sub"], key=str.encode); size = lambda names: f"{len(names)} {sum(len(n.encode()) for n in names)}\n"
        p = subprocess.run([str(exe), "some", "none", "many", "some/b", "nowhere", ""], capture_output=True, text=True, cwd=d, timeout=60)
        expect(p.returncode == 0 and p.stdout == "[p some none many b nowhere  ] 7 some\n" + "".join(n + "," for n in some) + size(some) + "0 0\n" + size(many) + "no 1\n" * 3, (p.stdout, p.stderr))
tests["folders and arguments"] = folders
tests["oracle: mutable.wyv"] = lambda: oracle(HERE / "tests/mutable.wyv")
tests["oracle: letters.wyv"] = lambda: oracle(HERE / "tests/letters.wyv")
def dots():
    """A method called by a dot does what it does in brackets, and a dot is no way around asking a result."""
    rc, out = run(WYVEC, "run", HERE / "tests/dots.wyv"); lines = [l.split("|") for l in out.splitlines()]
    expect(rc == 0 and len(lines) == 22 and all(len(l) == 2 and l[0] == l[1] for l in lines), out)
    with tempfile.TemporaryDirectory() as d:
        for k, (body, message) in enumerate(NO_DOTS):
            f = Path(d) / f"{k}.wyv"; f.write_text('int main(void) { @autoreleasepool { String *s = @"1"; ' + body + " } return 0; }\n")
            rc, out = run(WYVEC, "check", f); expect(rc == 1 and message in out, f"{body}: {rc} {out}")
NO_DOTS = [('Log(@"%d", s.parseInteger.value);', "may have no value"), ('Log(@"%d", @"1".parseInteger.value);', "may have no value"), ('Log(@"%d", s.nothing);', "is not one"),
           ('Log(@"%d", [s.uppercaseString parseInteger].value);', "may have no value"), ('auto n = s.parseInteger; Log(@"%d", n.value);', "may have no value"), ("s.uppercaseString = @\"x\";", "")]
tests["dots"] = dots
tests["oracle: dots.wyv"] = lambda: oracle(HERE / "tests/dots.wyv")
tests["files, folders, environment"] = system_calls
tests["foundation"] = foundation
tests["results"] = results
tests["oracle: results.wyv"] = lambda: oracle(HERE / "tests/results.wyv")
tests["a property called count"] = property_count; tests["numbers rounded once"] = rounded_once; tests["switches as in C"] = switches_as_in_c; tests["accessors"] = accessors; tests["oracle: accessors.wyv"] = lambda: oracle(HERE / "tests/accessors.wyv"); tests["elements"] = elements; tests["oracle: elements.wyv"] = lambda: oracle(HERE / "tests/elements.wyv"); tests["parts of arrays"] = array_parts; tests["oracle: subarrays.wyv"] = lambda: oracle(HERE / "tests/subarrays.wyv"); tests["blocks and self"] = blocks_and_self; tests["oracle: owned_blocks.wyv"] = lambda: oracle(HERE / "tests/owned_blocks.wyv"); tests["reading dictionaries"] = reading_dictionaries; tests["oracle: reading_dictionaries.wyv"] = lambda: oracle(HERE / "tests/reading_dictionaries.wyv"); tests["constant arrays"] = constant_arrays; tests["oracle: constant_arrays.wyv"] = lambda: oracle(HERE / "tests/constant_arrays.wyv"); tests["rows everywhere"] = rows_everywhere; tests["oracle: rows_everywhere.wyv"] = lambda: oracle(HERE / "tests/rows_everywhere.wyv"); tests["UInt32"] = uint32s; tests["oracle: uint32.wyv"] = lambda: oracle(HERE / "tests/uint32.wyv"); tests["forgotten cases"] = forgotten_cases; tests["limits"] = limits; tests["nearest floats"] = nearest_floats; tests["strong strings, together"] = together; tests["oracle: together.wyv"] = lambda: oracle(HERE / "tests/together.wyv")
tests["oracle: foundation.wyv"] = lambda: oracle(HERE / "tests/foundation.wyv")
tests |= {"methods of strings": texts, "oracle: texts.wyv": lambda: oracle(HERE / "tests/texts.wyv"), "strings that structs own": owned_strings, "oracle: owned_strings.wyv": lambda: oracle(HERE / "tests/owned_strings.wyv"), "replaced again and again": replaced, "growing in an inner pool": outer_pools, "oracle: outer_pools.wyv": lambda: oracle(HERE / "tests/outer_pools.wyv"), "arrays that change as properties": movable, "oracle: movable.wyv": lambda: oracle(HERE / "tests/movable.wyv")}
LISTS = '9\n4\n4\n1\n5\n7\nfirst 9 last 7 has 1 none 0\n3 three 1\n2 two 2\n2 three\n8 2 2\na bc 1\ns4,s2,two,s3,s4,end s1 1 6\ns2,s3,s4,s4,two\n2 1 7 yes\nnone 0\n'
IN_LISTS = [("[a removeObjectAtIndex:2];", None), ("[a insertObject:1 atIndex:3];", None), ("[a removeAllObjects]; [a removeObjectAtIndex:0];", None), ("[n removeObjectAtIndex:1];", None),
            ("[n insertObject:@\"b\" atIndex:2];", None), ("n[1] = @\"b\";", None), ("[a removeAllObjects]; Log(@\"%d\", a.lastObject);", None), ("[a removeAllObjects]; Log(@\"%d\", a.firstObject);", None),
            ("Log(@\"%d\", [a objectAtIndex:2]);", None), ("Array<int> *b = @[1]; [b removeObjectAtIndex:0];", "`b` does not change; make it a `MutableArray<int>`"),
            ("Array<String *> *b = @[@\"x\"]; b[0] = @\"y\";", "`b` does not change; make it a `MutableArray<String *>`"), ("n[0] += @\"y\";", "a string has no `+`"),
            ("for (int x in a) { [a insertObject:x atIndex:0]; }", "cannot change while"), ("P p; Log(@\"%d\", [ps containsObject:p]);", "looking for a `P`"), ("Log(@\"%lu\", [a indexOfObject:1]);", "needs a `UInteger`, and what the call gives is not one"),
            ("[a indexOfObject:1];", "a result that nobody looks at"), ("auto at = [a indexOfObject:1]; Log(@\"%lu\", at.value);", "`at` may have no value here"),
            ("Log(@\"%d\", [ps indexOfObject:ps[0]].ok);", "looking for a `P`")]
def lists():
    """Putting in, taking out and looking for elements, against lists in Python; a place past the end stops the program."""
    rc, out = run(WYVEC, "run", HERE / "tests/lists.wyv"); expect(rc == 0 and out == LISTS, out)
    with tempfile.TemporaryDirectory() as d:
        def one(k):
            (body, want), f = IN_LISTS[k], Path(d) / f"a{k}.wyv"
            f.write_text("typedef struct { int k; } P;\nint main(void) { MutableArray<int> *a = [@[3, 1] mutableCopy]; MutableArray<String *> *n = [MutableArray array]; [n addObject:@\"a\"]; MutableArray<P> *ps = [MutableArray array]; " + body + " return 0; }\n")
            rc, out = run(WYVEC, "run", f); expect(rc != 0 and (want or "run-time checks") in out and "WYV" not in out, f"{body}: {rc} {out[:400]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(len(IN_LISTS))))

def lists_by_chance(k):
    sys.path.insert(0, str(HERE / "tests")); from random_lists import program
    with tempfile.TemporaryDirectory() as d:
        def random_one(seed):
            text, want = program(seed); f = Path(d) / f"r{seed}.wyv"; f.write_text(text); rc, out = run(WYVEC, "run", f)
            expect(rc == 0 and out == want, f"seed {seed}: {rc} {out[:600]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(random_one, range(k, 40, CHANCE_PARTS)))

KEYS = 'c 3\nd 4\ne 9\nc,d,e 3 9 3\nc+d+e 0\nleft 9\ntwo 1\n2 two\nend,Paris,end\n1 Paris\n3 2 2\n'
IN_KEYS = [("for (String *k in d) { [d removeObjectForKey:k]; }", "cannot change while"), ("[f removeObjectForKey:@\"a\"];", "`f` does not change; make it a `MutableDictionary`"),
           ("[f setObject:1 forKey:@\"a\"];", "`f` does not change"), ("Array<int> *k = d.allKeys;", "this gives an array of `String *`, and `k` is one of `int`"),
           ("MutableArray<String *> *k = d.allKeys;", "`k` can change, so it needs an array of its own"), ("Array<String *> *k = f.allKeys; [k addObject:@\"b\"];", "`k` does not change"),
           ("Array<int> *v = d.allValues; v[0] = 3;", "`v` is an `Array`, which does not change")]
def keys():
    """Dictionaries that keys are taken out of, against those of Python: what is there, and in which order."""
    rc, out = run(WYVEC, "run", HERE / "tests/keys.wyv"); expect(rc == 0 and out == KEYS, out)
    rc, out = run(WYVEC, "run", HERE / "tests/owned_values.wyv"); expect(rc == 0 and out == '1 wider than first XXXXX\n2 XXXXX\n3 YYYYY YYYYY\narg YYYYY\narg ......\n4 a ......\n4 b YYYYY\n5 ZZ\n6 QQ\n7 RR\n8 SS ZZ\n9 TT UU\n10 U\n11 VV\n12 WW\n13 11\n', out)
    rc, out = run(WYVEC, "run", HERE / "tests/lasts.wyv"); expect(rc == 0 and out == "3 5 8 1\n3 9 0\n2 1\n", out)
    with tempfile.TemporaryDirectory() as d:
        def one(k):
            (body, want), f = IN_KEYS[k], Path(d) / f"a{k}.wyv"
            f.write_text("int main(void) { MutableDictionary<int> *d = [@{@\"a\": 1} mutableCopy]; Dictionary<int> *f = @{@\"a\": 1}; " + body + " return 0; }\n")
            rc, out = run(WYVEC, "run", f); expect(rc != 0 and want in out and "WYV" not in out, f"{body}: {rc} {out[:400]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(len(IN_KEYS))))

def keys_by_chance(k):
    sys.path.insert(0, str(HERE / "tests")); from random_dictionaries import program
    with tempfile.TemporaryDirectory() as d:
        def random_one(seed):
            text, want = program(seed); f = Path(d) / f"r{seed}.wyv"; f.write_text(text); rc, out = run(WYVEC, "run", f)
            expect(rc == 0 and out == want, f"seed {seed}: {rc} {out[:600]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(random_one, range(k, 40, CHANCE_PARTS)))

tests |= {"methods of dictionaries": keys, "oracle: keys.wyv": lambda: oracle(HERE / "tests/keys.wyv"), "oracle: owned_values.wyv": lambda: oracle(HERE / "tests/owned_values.wyv"), "oracle: lasts.wyv": lambda: oracle(HERE / "tests/lasts.wyv")}
# what is declared, what it does, how it is used, and what that prints; `!` begins what an error says
GIVES = [
    ('', '', 'Log(@"%lu %@ %@", [T names:3].count, [[T names:3] lastObject], [T names:3][1]);', '3 n2 n1'),
    ('', '', 'Log(@"%@", [[T names:3] componentsJoinedByString:@"+"]);', 'n0+n1+n2'),
    ('', '', 'if ([[T names:3] containsObject:@"n1"]) { Log(@"yes"); }', 'yes'),
    ('', '', 'if ([[T names:3] containsObject:@"n9"] || [[T names:2] containsObject:@"n1"]) { Log(@"yes"); }', '!give it a name first'),
    ('', '', 'while ([T names:3].count > 4) { }', '!give it a name first'),
    ('', '', '[T names:3];', '!nobody looks'),
    ('', '', 'MutableArray<int> *x = [T names:3];', '!returns an array of `String *`, and `x` is an array of `int`'),
    ('', '', 'auto x = [T names:2]; [x addObject:@"q"]; Log(@"%@ %lu", x[2], x.count);', 'q 3'),
    ('', '', 'Array<String *> *x = [T names:2]; [x addObject:@"q"];', '!does not change'),
    ('+ (Array<String *> *)all;', '+ (Array<String *> *)all { return @[@"a", @"b"]; }', 'MutableArray<String *> *x = [T all];', '!needs an array of its own'),
    ('+ (Array<String *> *)all;', '+ (Array<String *> *)all { return @[@"a", @"b"]; }', 'MutableArray<String *> *x = [[T all] mutableCopy]; [x addObject:@"c"]; Log(@"%lu %lu", x.count, [T all].count);', '3 2'),
    ('+ (Array<String *> *)f:(int)n;', '+ (Array<String *> *)f:(int)n { if (n < 0) { return @[]; } MutableArray<String *> *r = [MutableArray array]; [r addObject:@"x"]; if (n == 0) { return @[@"none"]; } if (n == 1) { return @[r[0], @"y"]; } [r addObject:@"z"]; return r; }', 'for (int i = -1; i < 3; i++) { Array<String *> *a = [T f:i]; Print(@"%lu:%@ ", a.count, [a componentsJoinedByString:@","]); } Log(@"");', '0: 1:none 2:x,y 2:x,z '),
    ('+ (Array<String *> *)f:(int)n;', '+ (Array<String *> *)f:(int)n { if (n > 0) { return @[@"a"]; } }', '', '!can end without returning an array'),
    ('+ (Array<String *> *)f:(int)n;', '+ (Array<String *> *)f:(int)n { if (n > 0) { return @[@"a"]; } return; }', '', '!this function returns an array'),
    ('+ (Array<String *> *)f:(int)n;', '+ (Array<String *> *)f:(int)n { return n > 0 ? [T names:n] : [T names:1]; }', 'Log(@"%lu", [T f:4].count);', '4'),
    ('+ (Array<String *> *)f:(int)n;', '+ (Array<String *> *)f:(int)n { if (n == 0) { return @[]; } MutableArray<String *> *r = [[T f:n - 1] mutableCopy]; [r addObject:[String stringWithFormat:@"%d", n]]; return r; }', 'Log(@"%@", [[T f:4] componentsJoinedByString:@""]);', '1234'),
    ('+ (Array<String *> *)f:(Array<String *> *)a;', '+ (Array<String *> *)f:(Array<String *> *)a { return a; }', 'Log(@"%@", [T f:[T names:3]][2]);', 'n2'),
    ('+ (Array<String *> *)f:(MutableArray<String *> *)a;', '+ (Array<String *> *)f:(MutableArray<String *> *)a { MutableArray<String *> *was = [a mutableCopy]; [a removeAllObjects]; return was; }', 'MutableArray<String *> *a = [T names:3]; Array<String *> *b = [T f:a]; Log(@"%lu %lu", a.count, b.count);', '0 3'),
    ('+ (Array<int> *)f:(MutableArray<int> *)a;', '+ (Array<int> *)f:(MutableArray<int> *)a { [a addObject:4]; return a; }', 'MutableArray<int> *a = [@[1] mutableCopy]; Array<int> *b = [T f:a]; [a addObject:5]; Log(@"%lu %lu", a.count, b.count);', '3 2'),
    ('+ (MutableArray<P> *)f:(int)n;', '+ (MutableArray<P> *)f:(int)n { MutableArray<P> *r = [MutableArray array]; for (int i = 0; i < n; i++) { P p = {i, @"p"}; p.xs = @[i, i]; [r addObject:p]; } return r; }', 'MutableArray<P> *a = [T f:3]; [a[1].xs addObject:7]; a[1].name = @"q"; for (P p in a) { Print(@"%d%@%lu ", p.k, p.name, p.xs.count); } Log(@"%@ %d", [T f:2][1].name, [T f:2].lastObject.k);', '0p2 1q3 2p2 p 1'),
    ('+ (MutableDictionary<int> *)f:(Array<String *> *)a;', '+ (MutableDictionary<int> *)f:(Array<String *> *)a { MutableDictionary<int> *d = [MutableDictionary dictionary]; for (String *s in a) { d[s] += 1; } return d; }', 'MutableDictionary<int> *d = [T f:[@"a b a" componentsSeparatedByString:@" "]]; d[@"c"] = 9; Log(@"%d %d %lu", d[@"a"], d[@"c"], d.count);', '2 9 3'),
    ('+ (Dictionary<String *> *)f;', '+ (Dictionary<String *> *)f { return @{@"a": @"x", @"b": @"y"}; }', 'Dictionary<String *> *d = [T f]; Log(@"%@ %lu", d[@"b"], d.count);', 'y 2'),
    ('+ (Dictionary<String *> *)f;', '+ (Dictionary<String *> *)f { return @{@"a": @"x", @"b": @"y"}; }', 'Dictionary<String *> *d = [T f]; d[@"a"] = @"z";', '!does not change'),
    ('+ (Array<Array<int> *> *)f;', '+ (Array<Array<int> *> *)f { MutableArray<Array<int> *> *r = [MutableArray array]; [r addObject:@[1, 2]]; [r addObject:@[3]]; return r; }', 'for (Array<int> *r in [T f]) { Print(@"%lu ", r.count); } Array<Array<int> *> *x = [T f]; Log(@"%d", x[1][0]);', '2 1 3'),
    ('+ (MutableArray<MutableArray<int> *> *)f;', '+ (MutableArray<MutableArray<int> *> *)f { MutableArray<MutableArray<int> *> *r = [MutableArray array]; [r addObject:[@[1, 2] mutableCopy]]; return r; }', 'MutableArray<MutableArray<int> *> *x = [T f]; [x[0] addObject:5]; Log(@"%lu", x[0].count);', '3'),
    ('+ (MutableArray<String *> *)f;', '+ (MutableArray<String *> *)f { @autoreleasepool { MutableArray<String *> *r = [MutableArray array]; [r addObject:[String stringWithFormat:@"%d", 5]]; return r; } }', '@autoreleasepool { Log(@"%@", [T f][0]); }', '5'),
    ('+ (int)n:(Array<String *> *)a;', '+ (int)n:(Array<String *> *)a { return (int)a.count; }', 'int k = [T n:[T names:5]]; Log(@"%d %d", k, [T n:[T names:2]] + [T n:[T names:1]]);', '5 3'),
    ('', '', 'P p = [P new]; p.k = 1; p.name = @"nm"; P q = [P new]; q.xs = [p more]; Log(@"%lu %@", q.xs.count, [p words][1]);', '2 nm'),
    ('', '', 'MutableArray<P> *ps = [MutableArray array]; P p = [P new]; p.name = @"z"; [ps addObject:p]; Log(@"%@", [ps[0] words][1]); for (P x in ps) { for (String *s in [x words]) { Print(@"%@,", s); } } Log(@"");', 'z\nw,z,'),
    ('', '', 'for (int i = 0; i < 3; i++) { MutableArray<String *> *a = [T names:i]; [a addObject:@"e"]; Print(@"%lu ", a.count); } Log(@"");', '1 2 3 '),
    ('+ (Array<int> *)f;', '+ (Array<int> *)f { return @[4, 5]; }', 'Log(@"%d %lu %d", [T f][1], [T f].count, [T f].lastObject);', '5 2 5'),
    ('', '', 'Log(@"%lu %@", [@"a,b" componentsSeparatedByString:@","].count, [@"a,b" componentsSeparatedByString:@","][1]);', '2 b'),
    ('+ (Array<P> *)f:(P)p;', '+ (Array<P> *)f:(P)p { return @[p]; }', 'P p = [P new]; p.name = @"i"; Log(@"%@", [T f:p][0].name); P q = [T f:p].firstObject; Log(@"%@", q.name);', 'i\ni'),
    ('+ (Array<int> *)f;\n+ (int)sum:(Array<int> *)a;', '+ (Array<int> *)f { return @[4, 5]; }\n+ (int)sum:(Array<int> *)a { int s = 0; for (int x in a) { s += x; } return s; }', 'Log(@"%d %d %d", [T sum:[T f]], [[T f] containsObject:5], (int)[[[T f] indexOfObject:5] valueOr:9]); for (int x in [T f]) { Print(@"%d", x); } Log(@"");', '9 1 1\n45'),
    ('+ (MutableArray<int> *)f:(int)n;', '+ (MutableArray<int> *)f:(int)n { MutableArray<int> *r = [MutableArray arrayWithLength:(UInteger)n]; r[0] = 5; return r; }', 'MutableArray<int> *a = [T f:3]; [a addObject:1]; Log(@"%d %lu", a[0], a.count);', '5 4'),
    ('+ (MutableArray<int> *)f:(int)n;', '+ (MutableArray<int> *)f:(int)n { MutableArray<int> *r = [MutableArray array]; for (;;) { [r addObject:n]; if (r.count > 3) { return r; } } }', 'Log(@"%lu", [T f:3].count);', '4'),
    ('+ (Array<Q> *)f;', '+ (Array<Q> *)f { Q q = {4}; return @[q, q]; }', 'Log(@"%d", [T f][1].k);', '4'),
    ('+ (Array<double> *)f;', '+ (Array<double> *)f { return @[1.5, 2.5]; }', 'double s = 0; for (double d in [T f]) { s += d; } Log(@"%.1f", s);', '4.0'),
    ('+ (Array<String *> *)f:(int (^)(int))g;', '+ (Array<String *> *)f:(int (^)(int))g { MutableArray<String *> *r = [MutableArray array]; for (int i = 0; i < 3; i++) { [r addObject:[String stringWithFormat:@"%d", g(i)]]; } return r; }', 'int k = 10; Log(@"%@", [[T f:^(int x) { return x * k; }] componentsJoinedByString:@","]);', '0,10,20'),
    ('+ (void)each:(void (^)(int))g;', '+ (void)each:(void (^)(int))g { g(2); }', '[T each:^(int x) { Array<String *> *a = [T names:x]; Log(@"%@ %lu", a[1], [T names:x].count); }];', 'n1 2'),
    ('', '', 'MutableArray<String *> *a = [T names:2]; MutableArray<String *> *b = [a mutableCopy]; Array<String *> *c = [b copy]; [b addObject:@"k"]; b[0] = @"changed"; Log(@"%lu %lu %lu %@ %@", a.count, b.count, c.count, a[0], c[0]);', '2 3 2 n0 n0'),
    ('', '', 'Dictionary<String *> *d = @{@"a": @"x"}; MutableDictionary<String *> *e = [d mutableCopy]; e[@"b"] = @"y"; e[@"a"] = @"z"; Log(@"%@ %@ %lu %lu", d[@"a"], e[@"a"], d.count, e.count);', 'x z 1 2'),
    ('', '', 'MutableDictionary<int> *d = [@{@"a": 1} mutableCopy]; MutableDictionary<int> *e = [d mutableCopy]; e[@"a"] += 5; Log(@"%d %d", d[@"a"], e[@"a"]);', '1 6'),
    ('+ (MutableDictionary<P> *)f;', '+ (MutableDictionary<P> *)f { MutableDictionary<P> *d = [MutableDictionary dictionary]; P p = [P new]; p.name = @"in"; d[@"k"] = p; return d; }', 'MutableDictionary<P> *d = [T f]; Log(@"%@ %lu", d[@"k"].name, [T f].count);', 'in 1'),
    ('+ (int)say:(int)n;\n+ (String *)word:(int)n;\n+ (P)one:(int)n;\n+ (Array<int> *)few:(int)n;\n+ (int)a:(int)a b:(Array<String *> *)b c:(int)c;', '+ (int)say:(int)n { Print(@"%d ", n); return n; }\n+ (String *)word:(int)n { Print(@"w%d ", n); return @"w"; }\n+ (P)one:(int)n { Print(@"p%d ", n); P p; p.k = n; return p; }\n+ (Array<int> *)few:(int)n { Print(@"f%d ", n); return @[n]; }\n+ (int)a:(int)a b:(Array<String *> *)b c:(int)c { return a + (int)b.count + c; }',
     'Log(@"%d %lu %d", [T say:1], [T names:[T say:2]].count, [T say:3]); Log(@"%@ %d %d %d", [T word:4], [T one:5].k, [T few:6][0], [T say:7] + (int)[T names:[T say:8]].count); int k = [T a:[T say:9] b:[T names:[T say:1]] c:[T say:2]]; Log(@"%d", k);', '1 2 3 1 2 3\nw4 p5 f6 7 8 w 5 6 15\n9 1 2 12'),
    ('+ (MutableArray<P> *)f;', '+ (MutableArray<P> *)f { return [MutableArray array]; }', 'Log(@"%lu", [T f].count);', '0'),
    ('+ (MutableDictionary<int> *)f;', '+ (MutableDictionary<int> *)f { return [MutableDictionary dictionary]; }', 'Log(@"%lu", [T f].count);', '0'),
    ('+ (Array<String *> *)f;', '', '', '!`f` is declared in'),
    ('+ (Array<String *> *)f;', '+ (Array<P> *)f { return @[]; }', '', '!signature of `f` does not match'),
    ('+ (Array<String *> *)f;', '+ (Array<String *> *)f { return 3; }', '', '!an array of strings is made by'),
    ('', '', '[T names:3 of:4];', '!no kernel or function `names:of:`'),
    ('', '', 'String *s = [T names:3];', '!what the call returns is not a string'),
    ('', '', 'Log(@"%@", [T names:3]);', '(\n    n0,\n    n1,\n    n2\n)'),
    ('', '', 'MutableArray<String *> *a = [T names:1]; a = [T names:2]; Log(@"%lu %@", a.count, a[1]);', '2 n1'),
    ('+ (Array<P> *)f;', '+ (Array<P> *)f { return @[]; }', 'Log(@"%d", [T f][0].k);', '!run-time checks'),
]
GIVING = 'typedef struct { int k; } Q;\n@interface P : Struct\n@property int k;\n@property String *name;\n@property MutableArray<int> *xs;\n- (Array<int> *)more;\n- (Array<String *> *)words;\n@end\n@implementation P\n- (Array<int> *)more { return @[self.k, 2]; }\n- (Array<String *> *)words { return @[@"w", self.name]; }\n@end\n@interface T\n+ (MutableArray<String *> *)names:(int)n;\n' + "SAYS\n@end\n@implementation T\n" + '+ (MutableArray<String *> *)names:(int)n { MutableArray<String *> *r = [MutableArray array]; for (int i = 0; i < n; i++) { [r addObject:[String stringWithFormat:@"n%d", i]]; } return r; }\n' + "DOES\n@end\nint main(void) { @autoreleasepool { USES } return 0; }\n"
GIVEN_SAYS = "6 a,bb,ccc\n3 x1 x2 x3\nccc 3 bb\n2 1:2\n4 of 2\n"
def giving(k):
    """Methods that return arrays of strings, structs and arrays, arrays that grow, and dictionaries."""
    with tempfile.TemporaryDirectory() as d:
        def one(j):
            (says, does, uses, want), f = GIVES[j], Path(d) / f"g{j}.wyv"; f.write_text(GIVING.replace("SAYS", says).replace("DOES", does).replace("USES", uses)); rc, out = run(WYVEC, "run", f)
            clean = not any(w in out for w in ("WYV", "__into", "given$", "made$", "returned$", "other$"))
            expect((rc != 0 and want[1:] in out and clean) if want.startswith("!") else (rc == 0 and out == want + "\n"), f"{does} {uses}: {rc} {out[:400]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(k, len(GIVES), CHANCE_PARTS)))

def giving_whole():
    rc, out = run(WYVEC, "run", HERE / "tests/giving.wyv"); expect(rc == 0 and out == GIVEN_SAYS, out)
    # C has no form for what they return; `why` has their names as they are written
    rc, out = run(WYVEC, "header", HERE / "tests/giving.wyv"); expect(rc == 0 and "`Words longer:in:` is not here: C has no form for what it returns" in out and "into" not in out, out)
    rc, out = run(WYVEC, "why", HERE / "tests/giving.wyv"); expect(rc == 0 and "+[Words longer:in:]" in out and "__into:" not in out and "given$" not in out and "`.in." not in out, out)

def giving_by_chance(k):
    sys.path.insert(0, str(HERE / "tests")); from random_giving import program
    with tempfile.TemporaryDirectory() as d:
        def one(seed):
            text, want = program(seed); f = Path(d) / f"r{seed}.wyv"; f.write_text(text); rc, out = run(WYVEC, "run", f)
            expect(rc == 0 and out == want, f"seed {seed}: {rc} {out[:600]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(k, 40, CHANCE_PARTS)))

MAPS = '@interface Q : Struct\n@property int x;\n@property double t;\n@end\n@implementation Q\n@end\n@interface P : Struct\n@property int k;\n@property (nonatomic, copy) MutableDictionary<int> *n;\n@property MutableDictionary<String *, String *> *s;\n@property MutableDictionary<Q> *q;\n@property Dictionary<double> *f;\n- (void)win:(String *)who;\n- (int)total;\n@end\n@implementation P\n- (void)win:(String *)who { self.n[who] += 1; }\n- (int)total { int t = 0; for (int v in self.n.allValues) { t += v; } return t; }\n@end\nint main(void) { P p = [P new]; MutableArray<P> *ps = [MutableArray array]; UInteger i = 0; '
WITH_MAPS = [
    ('P r = [P new]; p.n[@"x"] = 1; r.s[@"y"] = @"t"; r.f = @{@"z": 0.5}; r.n = p.n; p.s = r.s; p.f = r.f; Log(@"%d %@ %.1f", r.n[@"x"], p.s[@"y"], p.f[@"z"]);', '1 t 0.5'),
    ('[ps addObject:p]; [ps addObject:p]; ps[i].n = @{@"a": 4}; ps[1].n = ps[i].n; ps[1].n[@"a"] += 1; MutableDictionary<int> *d = [ps[1].n mutableCopy]; d[@"b"] = 1; ps[i].n = d; Log(@"%d %lu %lu", ps[1].n[@"a"], ps[0].n.count, ps[1].n.count);', '5 2 1'),
    ('p.n[@"a"] = 3; p.n[@"b"] += 2; p.n[@"a"] -= 1; Log(@"%d %d %d %lu", p.n[@"a"], p.n[@"b"], p.n[@"z"], p.n.count);', '2 2 0 2'),
    ('[p win:@"x"]; [p win:@"x"]; [p win:@"y"]; Log(@"%d %d", [p total], p.n[@"x"]);', '3 2'),
    ('p.n[@"a"] = 1; P r = p; r.n[@"a"] = 9; r.n[@"b"] = 1; Log(@"%d %lu %d %lu", p.n[@"a"], p.n.count, r.n[@"a"], r.n.count);', '1 1 9 2'),
    ('[ps addObject:p]; [ps addObject:p]; ps[i].n[@"a"] = 4; ps[1].n[@"a"] += 5; [ps[1] win:@"a"]; Log(@"%d %d %lu", ps[0].n[@"a"], ps[i + 1].n[@"a"], ps[0].n.count);', '4 6 1'),
    ('p.s[@"a"] = @"one"; p.s[@"b"] = [String stringWithFormat:@"%d", 5]; Log(@"%@ %@ [%@] %lu %lu", p.s[@"a"], p.s[@"b"], p.s[@"c"], p.s.count, p.s[@"a"].length);', 'one 5 [] 2 3'),
    ('Q a = {4, 0.5}; p.q[@"a"] = a; p.q[@"a"].x += 2; p.q[@"b"].t = 2.5; Log(@"%d %.1f %.1f %lu", p.q[@"a"].x, p.q[@"a"].t, p.q[@"b"].t, p.q.count); Q b = p.q[@"a"]; Log(@"%d", b.x);', '6 0.5 2.5 2\n6'),
    ('p.n[@"a"] = 1; p.n[@"b"] = 2; p.n[@"c"] = 3; [p.n removeObjectForKey:@"b"]; [p.n removeObjectForKey:@"zz"]; for (String *k in p.n.allKeys) { Print(@"%@%d ", k, p.n[k]); } Log(@"%lu %d", p.n.count, [p.n containsKey:@"b"]);', 'a1 c3 2 0'),
    ('p.n[@"a"] = 1; [p.n removeAllObjects]; Log(@"%lu", p.n.count); p.n[@"q"] = 7; Log(@"%lu %d", p.n.count, p.n[@"q"]);', '0\n1 7'),
    ('MutableDictionary<int> *d = [@{@"a": 1, @"b": 2} mutableCopy]; p.n = d; d[@"a"] = 50; Log(@"%d %lu", p.n[@"a"], p.n.count); MutableDictionary<int> *e = [p.n mutableCopy]; e[@"c"] = 3; Log(@"%lu %lu %d", e.count, p.n.count, e[@"b"]);', '1 2\n3 2 2'),
    ('p.f = @{@"a": 1.5}; Log(@"%.1f %lu", p.f[@"a"], p.f.count);', '1.5 1'),
    ('Dictionary<double> *d = @{@"a": 1.5}; p.f = d; Log(@"%.1f %lu", p.f[@"a"], p.f.count);', '1.5 1'),
    ('p.f[@"a"] = 2.0;', '!does not change'),
    ('[p.f removeObjectForKey:@"a"];', '!does not change'),
    ('[p.n setObject:4 forKey:@"a"]; Log(@"%d %@", [p.n objectForKey:@"a"], [p.n keyAtIndex:0]);', '4 a'),
    ('P r = p; r.n[@"a"] = 2; p.n = r.n; r.n[@"a"] = 3; Log(@"%d %d", p.n[@"a"], r.n[@"a"]);', '2 3'),
    ('for (int j = 0; j < 200; j++) { @autoreleasepool { p.n[[String stringWithFormat:@"key%d", j % 60]] += j; } } Log(@"%lu %d %d", p.n.count, p.n[@"key7"], p.n[@"key59"]);', '60 388 357'),
    ('p.n[@"a"] = 1; Log(@"%@ %d", [p.n.allKeys componentsJoinedByString:@"+"], [p.n.allValues containsObject:1]);', 'a 1'),
    ('[p.n frob];', '!there is no `frob`'),
    ('p.n[@""] = 4; p.n[@"é"] = 5; Log(@"%d %d %lu", p.n[@""], p.n[@"é"], p.n.count);', '4 5 2'),
    ('p.n = [MutableDictionary dictionary]; p.n[@"a"] = 1; p.n = [MutableDictionary dictionary]; Log(@"%lu", p.n.count);', '0'),
    ('p.n[@"a"] = 1; @autoreleasepool { P r = p; r.n[@"b"] = 4; p = r; } Log(@"%d %lu", p.n[@"b"], p.n.count);', '4 2'),
    ('if (p.n[@"a"] == 0 && p.n.count == 0) { Log(@"empty"); }', 'empty'),
    ('p.n[@"b"] = 1; p.n[@"a"] = 2; [ps addObject:p]; for (P x in ps) { for (String *k in x.n.allKeys) { Print(@"%@=%d ", k, x.n[k]); } } Log(@"");', 'b=1 a=2 '),
    ('for (int j = 0; j < 500; j++) { p.s[[String stringWithFormat:@"k%d", j % 7]] = [String stringWithFormat:@"value %d", j * 7919]; } Log(@"%@ %@ %lu", p.s[@"k0"], p.s[@"k2"], p.s.count); [p.s removeObjectForKey:@"k0"]; p.s[@"k2"] = p.s[@"k3"]; p.s[@"k3"] = @""; Log(@"%@|%@|%@", p.s[@"k0"], p.s[@"k2"], p.s[@"k3"]);', 'value 3935743 value 3951581 7\n|value 3904067|'),
    ('p.s = @{@"a": @"x", @"b": p.s[@"q"]}; P r = p; r.s[@"a"] = @"changed"; Log(@"%@ %@ %@", p.s[@"a"], r.s[@"a"], [p.s.allValues componentsJoinedByString:@"/"]);', 'x changed x/'),
    ('p.n[@"a"] = 4; p.n = @{@"b": p.n[@"a"] + 1}; Log(@"%d %d", p.n[@"a"], p.n[@"b"]);', '0 5'),
    ('p.n[@"a"] = @"x";', '!'),
    ('p.n[3] = 4;', '!'),
    ('p.n = 3;', '!'),
    ('[p takes:p.n];', '!as an argument'),
    ('Log(@"%d", @{@"a": 1});', '!give this dictionary a name first'),
]
MAP_SAYS = "Ann 3 Bob 1 total 4\nAnn 9 Bob 1 total 10\nAnn=red Bob=blue\n2 1\n0.50 1\nAnn,Bob,Cy 2 Cy\n"
def maps(k):
    """A dictionary as a property: what each use gives, and what is refused. `!` begins what an error says."""
    with tempfile.TemporaryDirectory() as d:
        def one(j):
            (body, want), f = WITH_MAPS[j], Path(d) / f"m{j}.wyv"; f.write_text(MAPS + body + " return 0; }\n"); rc, out = run(WYVEC, "run", f)
            clean = not any(w in out for w in ("Wyve$", "WYV", "kValues", "Results.wyv", "__into"))
            expect((rc != 0 and want[1:] in out and clean) if want.startswith("!") else (rc == 0 and out == want + "\n"), f"{body}: {rc} {out[:400]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(k, len(WITH_MAPS), CHANCE_PARTS)))

NAMES_IN = '@interface P : Struct\n@property int k;\n@property (nonatomic, copy) MutableArray<String *> *n;\n@property Array<String *> *f;\n@property MutableArray<int> *xs;\n- (void)take:(String *)s;\n- (int)letters;\n- (Array<String *> *)names;\n@end\n@interface T\n+ (UInteger)many:(Array<String *> *)a;\n+ (Array<String *> *)two;\n@end\n@implementation P\n- (void)take:(String *)s { [self.n addObject:s]; }\n- (int)letters { int t = 0; for (String *s in self.n) { t += (int)s.length; } return t; }\n- (Array<String *> *)names { return self.n; }\n@end\n@implementation T\n+ (UInteger)many:(Array<String *> *)a { return a.count; }\n+ (Array<String *> *)two { return @[@"t1", @"t2"]; }\n@end\nint main(void) { P p = [P new]; MutableArray<P> *ps = [MutableArray array]; UInteger i = 0; '
WITH_NAMES_IN = [
    ('[ps addObject:p]; [ps addObject:p]; ps[i].n = @[@"a", @"b"]; ps[i + 1].n = ps[0].n; [ps[1].n addObject:@"c"]; ps[i].n = [T two]; Log(@"%lu %@ %@", ps[1].n.count, ps[0].n[1], ps[1].n[1]);', '3 t2 b'),
    ('[p.n addObject:@"a"]; [p.n addObject:@"bb"]; Log(@"%@ %@ %lu %lu", p.n[0], p.n[1], p.n.count, p.n[1].length);', 'a bb 2 2'),
    ('[p take:@"x"]; [p take:@"yy"]; Log(@"%d %@", [p letters], p.n.lastObject);', '3 yy'),
    ('[p.n addObject:@"a"]; [p.n addObject:@"bb"]; P q = p; q.n[0] = @"zzz"; [q.n addObject:@"c"]; Log(@"%@", [p.n componentsJoinedByString:@","]); Log(@"%@", [q.n componentsJoinedByString:@","]);', 'a,bb\nzzz,bb,c'),
    ('[p.n addObject:@"a"]; [p.n addObject:@"bb"]; [ps addObject:p]; [ps addObject:p]; [ps[1].n addObject:@"q"]; ps[i].n[0] = @"w"; [ps[1] take:@"r"]; for (P x in ps) { for (String *s in x.n) { Print(@"%@;", s); } } Log(@" %lu %@", ps[1].n.count, ps[i].n.firstObject);', 'w;bb;a;bb;q;r; 4 w'),
    ('[p.n addObject:@"a"]; [p.n addObject:@"bb"]; [p.n insertObject:@"i" atIndex:1]; [p.n insertObject:@"e" atIndex:3]; Log(@"%@", [p.n componentsJoinedByString:@","]); [p.n removeObjectAtIndex:0]; [p.n removeLastObject]; Log(@"%@", [p.n componentsJoinedByString:@","]);', 'a,i,bb,e\ni,bb'),
    ('[p.n addObject:@"a"]; [p.n addObject:@"bb"]; [p.n addObject:@"a"]; [p.n removeObject:@"a"]; Log(@"%@", [p.n componentsJoinedByString:@","]); [p.n removeAllObjects]; Log(@"%lu", p.n.count);', 'bb\n0'),
    ('p.n = [@[@"c", @"a", @"b"] mutableCopy]; [p.n sort]; Log(@"%@", [p.n componentsJoinedByString:@","]); [p.n exchangeObjectAtIndex:0 withObjectAtIndex:2]; Log(@"%@", [p.n componentsJoinedByString:@","]);', 'a,b,c\nc,b,a'),
    ('p.n = @[@"c", @"a"]; Log(@"%@", [p.n componentsJoinedByString:@","]); p.f = @[@"x"]; Log(@"%@ %lu", p.f[0], p.f.count); p.f = p.n; Log(@"%@", p.f[1]);', 'c,a\nx 1\na'),
    ('MutableArray<String *> *a = [MutableArray array]; [a addObject:@"l"]; p.n = a; [a addObject:@"m"]; Log(@"%@", [p.n componentsJoinedByString:@","]);', 'l'),
    ('p.n = [T two]; Log(@"%@", [p.n componentsJoinedByString:@","]); p.n = [@"x-y" componentsSeparatedByString:@"-"]; Log(@"%@", [p.n componentsJoinedByString:@","]);', 't1,t2\nx,y'),
    ('[p.n addObject:@"a"]; [p.n addObject:@"bb"]; Array<String *> *now = p.n; [p.n addObject:@"z"]; MutableArray<String *> *c = [p.n mutableCopy]; [c addObject:@"k"]; Log(@"%lu %lu %lu", now.count, p.n.count, c.count);', '2 3 4'),
    ('[p.n addObject:@"a"]; [p.n addObject:@"bb"]; Log(@"%lu %d %d %lu", [T many:p.n], [p.n containsObject:@"bb"], [p.n containsObject:@"q"], [[p.n indexOfObject:@"bb"] valueOr:9]);', '2 1 0 1'),
    ('[p.n addObject:@"a"]; [p.n addObject:@"bb"]; p.n[1] = p.n[0]; p.n[0] = [p.n[0] stringByAppendingString:@"!"]; Log(@"%@", [p.n componentsJoinedByString:@","]);', 'a!,a'),
    ('[p.n addObject:@"a"]; [p.n addObject:@"bb"]; p.n = @[p.n[1], p.n[0]]; Log(@"%@", [p.n componentsJoinedByString:@","]); Log(@"%lu", p.names.count); for (String *s in p.names) { Print(@"%@.", s); } Log(@"");', 'bb,a\n2\nbb.a.'),
    ('[p.n addObject:@"a"]; [p.n addObject:@"bb"]; P q = [P new]; q.n = p.n; [p.n removeAllObjects]; Log(@"%lu %lu", q.n.count, p.n.count);', '2 0'),
    ('[p.n addObject:@"a"]; [p.n addObject:@"bb"]; [p.n addObjectsFromArray:@[@"u", @"v"]]; Log(@"%@", [p.n componentsJoinedByString:@","]); [p.n replaceObjectAtIndex:0 withObject:@"R"]; Log(@"%@ %@", [p.n objectAtIndex:0], [p.n[1] uppercaseString]);', 'a,bb,u,v\nR BB'),
    ('for (int j = 0; j < 300; j++) { @autoreleasepool { [p.n addObject:[String stringWithFormat:@"s%d", j]]; if (p.n.count > 5) { [p.n removeObjectAtIndex:0]; } } } Log(@"%@", [p.n componentsJoinedByString:@","]);', 's295,s296,s297,s298,s299'),
    ('Log(@"%@", p.n[0]);', '!run-time checks'),
    ('[p.n removeLastObject];', '!run-time checks'),
    ('[p.n insertObject:@"a" atIndex:1];', '!run-time checks'),
    ('p.n[0] = @"q";', '!run-time checks'),
    ('p.f = @[@"a"]; p.f[0] = @"b";', '!does not change'),
    ('[p.f addObject:@"b"];', '!does not change'),
    ('[p.n addObject:@"a"]; [p.n addObject:@"bb"]; for (String *s in p.n) { [p.n addObject:s]; }', '!cannot change while'),
    ('MutableArray<String *> *x = p.n;', '!take a copy'),
    ('[p.n frob];', '!frob'),
    ('[p.n addObject:@"a"]; [p.n addObject:@"bb"]; [ps addObject:p]; [ps[i].n replaceObjectAtIndex:1 withObject:@"R"]; [ps[i].n addObjectsFromArray:@[@"u", ps[i].n[1]]]; Log(@"%@", [ps[0].n componentsJoinedByString:@","]);', 'a,R,u,R'),
    ('[p.n addObject:@"a"]; [p.n addObject:@"bb"]; [p.n sortUsingComparator:^(String *a, String *b) { return [b compare:a]; }]; Log(@"%@", p.n[0]);', 'bb'),
    ('p.f = @[@"a"]; [p.f replaceObjectAtIndex:0 withObject:@"R"];', '!does not change'),
    ('[p.n addObject:@"a"]; [p.n addObject:@"bb"]; if (p.n.count == 2 && p.n[0].length == 1) { Log(@"%lu %@", p.n.count * 2, p.n[p.n.count - 1]); }', '4 bb'),
    ('[p.n addObject:@"a"]; [p.n addObject:@"bb"]; [p.xs addObject:3]; p.k = p.xs[0]; [p.xs addObject:(int)p.n.count]; Log(@"%d %d", p.k, p.xs[1]);', '3 2'),
    ('[p.n addObject:4];', '!'),
    ('p.n = @[@1];', '!'),
]
def names_in(k):
    """An array of strings as a property, in the same way."""
    with tempfile.TemporaryDirectory() as d:
        def one(j):
            (body, want), f = WITH_NAMES_IN[j], Path(d) / f"n{j}.wyv"; f.write_text(NAMES_IN + body + " return 0; }\n"); rc, out = run(WYVEC, "run", f)
            clean = not any(w in out for w in ("Wyve$", "WYV", "kValues", "Results.wyv", "__into", "made$"))
            expect((rc != 0 and want[1:] in out and clean) if want.startswith("!") else (rc == 0 and out == want + "\n"), f"{body}: {rc} {out[:400]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(k, len(WITH_NAMES_IN), CHANCE_PARTS)))

FILLED = 'P p; for (int i = 1; i < 4; i++) { [p.es addObject:[U make:i]]; } '
WITH_NESTED = [
    ('#Log(@"%@ %d %d", p.es[1].s, p.es[2].xs[2], (int)p.es[2].xs.count);', 'n2 2 3'),
    ('#P q = p; q.es[0].s = @"changed"; [q.es[0].xs addObject:7]; q.es[1].xs[0] = 5; Log(@"%@ %d %d %@ %d", p.es[0].s, (int)p.es[0].xs.count, p.es[1].xs[0], q.es[0].s, (int)q.es[0].xs.count);', 'n1 1 0 changed 2'),
    ('#P q = p; p.es[0].s = @"changed"; [p.es[0].xs addObject:7]; Log(@"%@ %d", q.es[0].s, (int)q.es[0].xs.count);', 'n1 1'),
    ('#E e = p.es[1]; e.s = @"mine"; [e.xs addObject:3]; Log(@"%@ %d %@", p.es[1].s, (int)p.es[1].xs.count, e.s);', 'n2 2 mine'),
    ('E e = [U make:2]; P p; [p.es addObject:e]; [p.es addObject:e]; p.es[0].s = @"a"; [p.es[0].xs addObject:4]; Log(@"%@ %@ %d", p.es[1].s, e.s, (int)p.es[1].xs.count);', 'n2 n2 2'),
    ('#p.es[0] = p.es[2]; p.es[2].s = @"z"; p.es[2].xs[0] = 8; Log(@"%@ %d", p.es[0].s, p.es[0].xs[0]);', 'n3 0'),
    ('#[p.es removeObjectAtIndex:0]; [p.es addObject:[U make:5]]; p.es[2].s = @"new"; Log(@"%@ %@ %@ %d", p.es[0].s, p.es[1].s, p.es[2].s, p.es[2].xs[4]);', 'n2 n3 new 4'),
    ('#[p.es insertObject:[U make:6] atIndex:1]; p.es[1].s = @"in"; [p.es[1].xs addObject:1]; Log(@"%@ %@ %@ %d %d", p.es[0].s, p.es[1].s, p.es[2].s, (int)p.es[1].xs.count, (int)p.es[2].xs.count);', 'n1 in n2 7 2'),
    ('P p; for (int i = 0; i < 40; i++) { [p.es addObject:[U make:i % 5]]; } p.es[3].s = @"three"; int t = 0; for (E e in p.es) { t = t + (int)e.xs.count; } Log(@"%d %@ %@", t, p.es[3].s, p.es[8].s);', '80 three n3'),
    ('#for (E e in p.es) { Log(@"%@ %d", e.s, [e sum]); }', 'n1 0\nn2 1\nn3 3'),
    ('#[p.es[1] hit:4]; Log(@"%@ %d %d %d", p.es[1].s, p.es[1].k, [p.es[1] sum], [p.es[2] sum]);', 'n2! 6 5 3'),
    ('#P q; q.es = p.es; q.es[0].s = @"q"; p.es = @[[U make:4]]; Log(@"%d %@ %d %@", (int)p.es.count, p.es[0].s, (int)q.es.count, q.es[0].s);', '1 n4 3 q'),
    ('P p = [U full]; P q = [U full]; q.es[0].s = @"q"; Log(@"%@ %@", p.es[0].s, q.es[0].s);', 'n1 q'),
    ('P p; E e = [U make:2]; [p add:e]; e.s = @"later"; e.xs[0] = 9; Log(@"%@ %d", p.es[0].s, p.es[0].xs[0]);', 'n2 0'),
    ('#P q = p; [p grow]; Log(@"%d %@ %d", (int)p.es.count, p.es[3].s, p.es[3].xs[8]); Log(@"%@ %@", p.es[0].s, q.es[0].s);', '4 n9 8\ng n1'),
    ('#MutableArray<E> *v = [p.es mutableCopy]; v[0].s = @"v"; [v[0].xs addObject:3]; Log(@"%@ %d", p.es[0].s, (int)p.es[0].xs.count);', 'n1 1'),
    ('MutableArray<E> *v = [MutableArray array]; [v addObject:[U make:2]]; P p; p.es = v; v[0].s = @"v"; v[0].xs[1] = 7; Log(@"%@ %d", p.es[0].s, p.es[0].xs[1]);', 'n2 1'),
    ('#MutableArray<P> *ps = [MutableArray array]; [ps addObject:p]; [ps addObject:p]; [ps[0].es addObject:[U make:7]]; ps[0].es[0] = [U make:8]; Log(@"%d %d %@", (int)ps[0].es.count, (int)ps[1].es.count, ps[1].es[0].s);', '4 3 n1'),
    ('#MutableArray<P> *ps = [MutableArray array]; [ps addObject:p]; Log(@"%@ %d", ps[0].es[2].s, ps[0].es[2].k);', 'n3 3'),
    ('P p; p.d[@"a"] = [U make:2]; p.d[@"b"] = [U make:3]; P q = p; q.d[@"a"] = [U make:5]; Log(@"%@ %@ %d", p.d[@"a"].s, q.d[@"a"].s, (int)q.d[@"a"].xs.count);', 'n2 n5 5'),
    ('P p; for (int i = 0; i < 30; i++) { p.d[[String stringWithFormat:@"%d", i % 7]] = [U make:i % 4]; } [p.d removeObjectForKey:@"3"]; E e = p.d[@"2"]; e.s = @"mine"; Log(@"%d %@ %@", (int)p.d.count, p.d[@"2"].s, e.s);', '6 n3 mine'),
    ('#@autoreleasepool { [p.es addObject:[U make:6]]; p.es[0].s = [String stringWithFormat:@"%d-%d", 1, 2]; [p.es[0].xs addObject:8]; } @autoreleasepool { P q; q.z = 1; for (int i = 0; i < 9; i++) { [q.es addObject:[U make:3]]; } } Log(@"%@ %d %@", p.es[0].s, p.es[0].xs[1], p.es[3].s);', '1-2 8 n6'),
    ('#Log(@"%d", p.es[3].xs[0]);', '!run-time checks'),
    ('#Log(@"%d", p.es[0].xs[1]);', '!run-time checks'),
    ('#@autoreleasepool { [p.es addObject:[U make:6]]; } Log(@"%@ %d", p.es[3].s, p.es[3].xs[5]);', 'n6 5'),
    ('#@autoreleasepool { p.es[0].s = [String stringWithFormat:@"%d-%d", 1, 2]; } Log(@"%@", p.es[0].s);', '1-2'),
    ('#@autoreleasepool { [p.es[0].xs addObject:8]; } Log(@"%d", p.es[0].xs[1]);', '8'),
    ('@autoreleasepool { P q; q.z = 1; for (int i = 0; i < 9; i++) { [q.es addObject:[U make:3]]; } Log(@"%@", q.es[8].s); }', 'n3'),
    ('for (int k = 0; k < 2; k++) { @autoreleasepool { P q; [q.es addObject:[U make:3]]; Log(@"%@", q.es[0].s); } }', 'n3\nn3'),
    ('#@autoreleasepool { MutableArray<E> *v = [MutableArray array]; [v addObject:p.es[0]]; Log(@"%@", v[0].s); }', 'n1'),
    ('#@autoreleasepool { [p.es[0].xs addObject:8]; } @autoreleasepool { P q; [q.es addObject:[U make:3]]; } Log(@"%d %@", p.es[0].xs[1], p.es[0].s);', '8 n1'),
    ('#E e = p.es[0]; [p.es insertObject:e atIndex:0]; @autoreleasepool { [p.es insertObject:p.es[2] atIndex:0]; } p.es[0].s = @"a"; Log(@"%@ %@ %@ %@", p.es[0].s, p.es[1].s, p.es[2].s, p.es[3].s);', 'a n1 n1 n2'),
]
def nested(k):
    """Arrays and dictionaries, as properties, of structs that have a string and an array themselves. `#` begins with three of them."""
    sys.path.insert(0, str(HERE / "tests")); from random_nested import HEAD
    with tempfile.TemporaryDirectory() as d:
        def one(j):
            (body, want), f = WITH_NESTED[j], Path(d) / f"e{j}.wyv"; f.write_text(HEAD + "int main(void) { " + body.replace("#", FILLED) + " return 0; }\n"); rc, out = run(WYVEC, "run", f)
            expect((rc != 0 and want[1:] in out) if want.startswith("!") else (rc == 0 and out == want + "\n"), f"{body}: {rc} {out[:400]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(k, len(WITH_NESTED), CHANCE_PARTS)))

def nested_by_chance(k):
    sys.path.insert(0, str(HERE / "tests")); from random_nested import program
    with tempfile.TemporaryDirectory() as d:
        def one(seed):
            text, want = program(seed); f = Path(d) / f"r{seed}.wyv"; f.write_text(text); rc, out = run(WYVEC, "run", f)
            expect(rc == 0 and out == want, f"seed {seed}: {rc} {out[:600]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(k, 40, CHANCE_PARTS)))

DEEP = '@interface L : Struct\n@property String *s;\n@property MutableArray<int> *xs;\n@property MutableDictionary<int> *n;\n@property MutableArray<String *> *names;\n@end\n@implementation L\n@end\n@interface M : Struct\n@property int k;\n@property MutableArray<L> *ls;\n@property MutableDictionary<L> *d;\n@end\n@implementation M\n@end\n@interface T : Struct\n@property MutableArray<M> *ms;\n@property MutableDictionary<M> *by;\n@end\n@implementation T\n@end\nint main(void) { L l; l.s = [String stringWithFormat:@"l%d", 1]; [l.xs addObject:4]; l.n[@"a"] = 5; [l.names addObject:@"nn"]; M m; m.k = 1; [m.ls addObject:l]; m.d[@"q"] = l; T t; [t.ms addObject:m]; [t.ms addObject:m]; t.by[@"z"] = m; \n'
WITH_DEEP = [
    ('m.ls[0].n[@"a"] = 6; Log(@"%d %d", m.ls[0].n[@"a"], l.n[@"a"]);', '6 5'),
    ('m.ls[0].n[@"a"] += 6; m.ls[0].n[@"b"] = 1; Log(@"%d %lu %lu", m.ls[0].n[@"a"], m.ls[0].n.count, l.n.count);', '11 2 1'),
    ('[m.ls[0].names addObject:@"b"]; Log(@"%lu %@ %lu", m.ls[0].names.count, m.ls[0].names[1], l.names.count);', '2 b 1'),
    ('m.ls[0].names[0] = @"zz"; Log(@"%@ %@", m.ls[0].names[0], l.names[0]);', 'zz nn'),
    ('[m.ls[0].n removeObjectForKey:@"a"]; Log(@"%lu %lu", m.ls[0].n.count, l.n.count);', '0 1'),
    ('m.ls[0].names = @[@"q", @"r"]; Log(@"%@", [m.ls[0].names componentsJoinedByString:@"-"]);', 'q-r'),
    ('m.ls[0].n = @{@"x": 3}; Log(@"%d %lu", m.ls[0].n[@"x"], m.ls[0].n.count);', '3 1'),
    ('M w = m; w.ls[0].n[@"a"] = 8; [w.ls[0].names addObject:@"c"]; Log(@"%d %lu", m.ls[0].n[@"a"], m.ls[0].names.count);', '5 1'),
    ('t.ms[1].d[@"q"] = l; t.ms[1].d[@"r"] = l; Log(@"%lu %lu", t.ms[0].d.count, t.ms[1].d.count);', '1 2'),
    ('Log(@"%d", m.ls[1].n[@"a"]);', '!run-time checks'),
    ('T u = t; M x = u.ms[0]; L y = x.ls[0]; y.s = @"new"; y.xs[0] = 9; y.n[@"a"] = 9; [y.names addObject:@"b"]; x.ls[0] = y; u.ms[0] = x; M a = t.ms[0]; L b = a.ls[0]; M c = u.ms[0]; L e = c.ls[0]; Log(@"%@ %d %d %lu | %@ %d %d %lu", b.s, b.xs[0], b.n[@"a"], b.names.count, e.s, e.xs[0], e.n[@"a"], e.names.count);', 'l1 4 5 1 | new 9 9 2'),
]
INNER = {'int[]':('@property MutableArray<int> *xs;','[l.xs addObject:4];','{}.xs[0]','4','{}.xs[0] = 9;'),
'str':('@property String *s;','l.s = @"four";','(int){}.s.length','4','{}.s = @"x";'),
'{int}':('@property MutableDictionary<int> *n;','l.n[@"a"] = 4;','{}.n[@"a"]','4','{}.n[@"a"] = 9;'),
'{str}':('@property MutableDictionary<String *> *n;','l.n[@"a"] = @"four";','(int){}.n[@"a"].length','4','{}.n[@"a"] = @"x";'),
'str[]':('@property MutableArray<String *> *n;','[l.n addObject:@"four"];','(int){}.n[0].length','4','{}.n[0] = @"x";')}
DEEP_LOOPS = '[m.ls[0].names addObject:@"b"]; [m.ls[0].xs addObject:7]; int i = 0; t.ms[0] = m; MutableArray<L> *v = [MutableArray array]; [v addObject:m.ls[0]]; MutableArray<M> *w = [MutableArray array]; [w addObject:m]; '
WITH_LOOPS = [
    ('for (int x in m.ls[0].xs) { Print(@"%d,", x); }', '4,7,'),
    ('for (int x in m.ls[i].xs) { Print(@"%d,", x + m.ls[i].xs[0]); }', '8,11,'),
    ('for (String *s in m.ls[0].names) { Print(@"%@,", s); }', 'nn,b,'),
    ('for (String *s in v[0].names) { Print(@"%@,", s); }', 'nn,b,'),
    ('for (int x in v[0].xs) { Print(@"%d,", x); }', '4,7,'),
    ('for (String *k in m.ls[0].n.allKeys) { Print(@"%@,", k); }', 'a,'),
    ('for (int k in m.ls[0].n.allValues) { Print(@"%d,", k); }', '5,'),
    ('for (L x in t.ms[0].ls) { Print(@"%@ %d,", x.s, x.xs[1]); }', 'l1 7,'),
    ('for (L x in w[0].ls) { Print(@"%@ %d,", x.s, x.xs[1]); }', 'l1 7,'),
    ('for (int x in m.ls[0].xs) { m.ls[0].xs[1] = 9; Print(@"%d,", x); }', '4,7,'),
    ('for (int x in m.ls[0].xs) { [m.ls[0].xs addObject:x]; } Print(@"%lu", m.ls[0].xs.count);', '4'),
    ('for (L x in t.ms[0].ls) { for (String *s in x.names) { for (int q in t.ms[1].ls[0].xs) { Print(@"%@%d ", s, q); } } }', 'nn4 b4 '),
    ('for (int x in m.ls[1].xs) { Print(@"%d,", x); }', '!run-time checks'),
    ('int n = 0; for (int x in m.ls[0].xs) { if (x == 4) { continue; } n += x; } Print(@"%d", n);', '7'),
    ('Print(@"%@ %lu %@", m.ls[0].s.uppercaseString, m.ls[0].n.allKeys.count, m.ls[0].n.allKeys[0]);', 'L1 1 a'),
    ('Array<int> *q = m.ls[0].n.allValues; Print(@"%lu %d", q.count, q[0]);', '1 5'),
    ('if ([m.ls[0].s isEqualToString:@"l1"] && [m.ls[0].s hasPrefix:@"l"]) { Print(@"yes %lu", m.ls[0].s.length); }', 'yes 2'),
]
def deep(k):
    """Two and three deep: each kind of content in an array or a dictionary, that in another; a copy is changed and the first is read."""
    import itertools
    def outer(k,ty,f,v,o): return (f'@property MutableArray<{ty}> *{f};',f'[{o}.{f} addObject:{v}];',lambda b:f'{b}.{f}[0]') if k=='A' else (f'@property MutableDictionary<{ty}> *{f};',f'{o}.{f}[@"q"] = {v};',lambda b:f'{b}.{f}[@"q"]')
    def st(n,p): return f'@interface {n} : Struct\n@property int k;\n{p}\n@end\n@implementation {n}\n@end\n'
    def program(c):
        i,a,b=c; p,init,read,want,ch=INNER[i]; o=outer(a,'L','ls','l','m')
        src=st('L',p)+st('M',o[0]); body='L l; '+init+' M m; '+o[1]
        if b:
            q=outer(b,'M','ms','m','t'); src+=st('T',q[0])
            body+=' T t; '+q[1]+' T u = t; M x = '+q[2]('t')+'; L y = '+o[2]('x')+'; '+ch.format('y')+' M x2 = '+q[2]('u')+'; L y2 = '+o[2]('x2')+';'
        else: body+=' M w = m; L y = '+o[2]('m')+'; '+ch.format('y')+' L y2 = '+o[2]('w')+';'
        return src+'int main(void) { '+body+f' Log(@"%d", {read.format("y2")}); return 0; }}\n', want
    all = [program(c) for c in itertools.product(INNER, "AD", ["", "A", "D"])] + [(DEEP + body + " return 0; }\n", want) for body, want in WITH_DEEP] + [(DEEP + DEEP_LOOPS + body + ("" if want.startswith("!") else ' Log(@"");') + " return 0; }\n", want) for body, want in WITH_LOOPS]
    with tempfile.TemporaryDirectory() as d:
        def one(j):
            (text, want), f = all[j], Path(d) / f"p{j}.wyv"; f.write_text(text); rc, out = run(WYVEC, "run", f)
            expect((rc != 0 and want[1:] in out) if want.startswith("!") else (rc == 0 and out == want + "\n"), f"{text[text.index('int main'):]}: {rc} {out[:400]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(k, len(all), CHANCE_PARTS)))

ROWS_IN = '@interface P : Struct\n@property int k;\n@property MutableArray<MutableArray<int> *> *r;\n@property Array<Array<int> *> *f;\n@property MutableArray<Array<String *> *> *w;\n- (void)grow;\n- (int)sum;\n@end\n@implementation P\n- (void)grow { [self.r[0] addObject:self.k]; [self.r addObject:@[1]]; self.r[0][0] = 8; }\n- (int)sum { int t = 0; for (Array<int> *row in self.r) { for (int v in row) { t += v; } } return t; }\n@end\n@interface S : Struct\n@property MutableArray<P> *p;\n@end\n@implementation S\n@end\n@interface T\n+ (int)first:(Array<int> *)a;\n@end\n@implementation T\n+ (int)first:(Array<int> *)a { return a[0]; }\n@end\nint main(void) { P p; MutableArray<int> *x = [MutableArray array]; [x addObject:3]; [x addObject:4]; int i = 0; MutableArray<P> *ps = [MutableArray array]; '
WITH_ROWS_IN = [
    ('[p.r addObject:x]; [p.r addObject:@[7, 8, 9]]; Log(@"%d %d %lu %lu", p.r[0][1], p.r[1][2], p.r[1].count, p.r.count);', '4 9 3 2'),
    ('[p.r addObject:x]; [p.r addObject:@[7, 8, 9]]; x[0] = 100; Log(@"%d", p.r[0][0]);', '3'),
    ('[p.r addObject:x]; [p.r addObject:@[7, 8, 9]]; p.r[i][1] = 5; p.r[1][0] += 3; Log(@"%d %d", p.r[0][1], p.r[1][0]);', '5 10'),
    ('[p.r addObject:x]; [p.r addObject:@[7, 8, 9]]; [p.r[1] addObject:6]; [p.r[0] removeLastObject]; Log(@"%lu %d %lu", p.r[1].count, p.r[1][3], p.r[0].count);', '4 6 1'),
    ('[p.r addObject:x]; [p.r addObject:@[7, 8, 9]]; P q = p; q.r[0][0] = 9; [q.r addObject:x]; [q.r[1] addObject:1]; Log(@"%d %lu %lu %d", p.r[0][0], p.r.count, p.r[1].count, q.r[0][0]);', '3 2 3 9'),
    ('[p.r addObject:x]; [p.r addObject:@[7, 8, 9]]; p.k = 6; [p grow]; Log(@"%d %d %lu %d", p.r[0][2], p.r[0][0], p.r.count, [p sum]);', '6 8 3 43'),
    ('[p.r addObject:x]; [p.r addObject:@[7, 8, 9]]; for (Array<int> *row in p.r) { Print(@"%lu:", row.count); for (int v in row) { Print(@"%d,", v); } } Log(@"");', '2:3,4,3:7,8,9,'),
    ('[p.r addObject:x]; [p.r addObject:@[7, 8, 9]]; for (int v in p.r[1]) { Print(@"%d,", v); } Log(@"");', '7,8,9,'),
    ('[p.r addObject:x]; [p.r addObject:@[7, 8, 9]]; p.r[0] = @[1, 2, 3]; p.r[1] = x; Log(@"%lu %d", p.r[0].count, p.r[1][1]);', '3 4'),
    ('[p.r addObject:x]; [p.r addObject:@[7, 8, 9]]; p.r[0] = p.r[1]; p.r[1][0] = 0; Log(@"%lu %d", p.r[0].count, p.r[0][0]);', '3 7'),
    ('[p.r addObject:x]; [p.r addObject:@[7, 8, 9]]; [p.r removeObjectAtIndex:0]; [p.r insertObject:x atIndex:1]; [p.r insertObject:@[5] atIndex:0]; Log(@"%lu %d %d %d", p.r.count, p.r[0][0], p.r[1][0], p.r[2][0]);', '3 5 7 3'),
    ('[p.r addObject:x]; [p.r addObject:@[7, 8, 9]]; [p.r exchangeObjectAtIndex:0 withObjectAtIndex:1]; Log(@"%d %d", p.r[0][0], p.r[1][0]); [p.r removeAllObjects]; Log(@"%lu", p.r.count);', '7 3\n0'),
    ('p.f = @[@[1, 2], @[], @[3]]; Log(@"%lu %d %lu %d", p.f.count, p.f[0][1], p.f[1].count, p.f[2][0]);', '3 2 0 3'),
    ('p.r = @[@[1, 2], x]; p.r = @[p.r[1], p.r[0]]; Log(@"%d %d %lu", p.r[0][0], p.r[1][1], p.r.count);', '3 2 2'),
    ('MutableArray<Array<int> *> *v = [MutableArray array]; [v addObject:x]; [v addObject:@[9]]; p.r = v; p.f = v; Log(@"%lu %d %d %lu", p.r.count, p.r[0][1], p.f[1][0], p.f[0].count);', '2 4 9 2'),
    ('for (int a = 0; a < 3; a++) { [p.r addObject:[MutableArray array]]; for (int b = 0; b < 4; b++) { [p.r[a] addObject:a * b]; } } Log(@"%d %lu", p.r[2][3], p.r[1].count);', '6 4'),
    ('[p.r addObject:x]; [p.r addObject:@[7, 8, 9]]; Array<int> *row = p.r[1]; Log(@"%lu %d", row.count, row[2]);', '3 9'),
    ('[p.r addObject:x]; [p.r addObject:@[7, 8, 9]]; Log(@"%d %d", [T first:p.r[1]], [p.r[0] containsObject:4]);', '7 1'),
    ('[p.w addObject:@[@"a", @"bb"]]; [p.w addObject:[@"x,y,z" componentsSeparatedByString:@","]]; Log(@"%@ %lu %@ %lu", p.w[0][1], p.w[1].count, p.w[1][2], p.w[0][1].length);', 'bb 3 z 2'),
    ('[p.w addObject:@[@"a", @"bb"]]; P q = p; q.w[0] = @[@"n"]; for (String *s in p.w[0]) { Print(@"%@,", s); } Log(@"%@ %@", q.w[0][0], [p.w[0] componentsJoinedByString:@"-"]);', 'a,bb,n a-bb'),
    ('[p.r addObject:x]; [p.r addObject:@[7, 8, 9]]; [ps addObject:p]; [ps addObject:p]; ps[1].r[0][0] = 5; Log(@"%d", ps[1].r[0][0]);', '5'),
    ('[p.r addObject:x]; [p.r addObject:@[7, 8, 9]]; [ps addObject:p]; [ps[0].r addObject:@[1, 2, 3, 4]]; Log(@"%lu %lu %d", ps[0].r.count, p.r.count, ps[0].r[2][3]);', '3 2 4'),
    ('[p.r addObject:x]; [p.r addObject:@[7, 8, 9]]; [ps addObject:p]; P q = ps[0]; q.r[0][0] = 1; ps[0] = q; for (P y in ps) { Log(@"%d %d", y.r[0][0], [y sum]); }', '1 29'),
    ('[p.r addObject:x]; [p.r addObject:@[7, 8, 9]]; [ps addObject:p]; ps[0].r = @[@[2]]; Log(@"%lu %d", ps[0].r.count, ps[0].r[0][0]);', '1 2'),
    ('[p.r addObject:x]; [p.r addObject:@[7, 8, 9]]; Log(@"%d", p.r[2][0]);', '!run-time checks'),
    ('[p.r addObject:x]; [p.r addObject:@[7, 8, 9]]; Log(@"%d", p.r[0][2]);', '!run-time checks'),
    ('[p.r addObject:x]; [p.r addObject:@[7, 8, 9]]; p.r[0][2] = 1;', '!run-time checks'),
    ('p.f = @[@[1]]; p.f[0][0] = 2;', '!does not change'),
    ('[p.f addObject:x];', '!does not change'),
    ('[p.r addObject:x]; [p.r addObject:@[7, 8, 9]]; MutableArray<MutableArray<int> *> *v = p.r;', '!'),
    ('[p.r addObject:x]; [p.r addObject:@[7, 8, 9]]; [p.r frob];', '!frob'),
    ('[p.r addObject:x]; [p.r addObject:@[7, 8, 9]]; [p.r addObject:3];', '!'),
    ('[p.r addObject:x]; [p.r addObject:@[7, 8, 9]]; for (int j = 0; j < 100; j++) { @autoreleasepool { [p.r addObject:@[j, j + 1]]; [p.r[0] addObject:j]; if (p.r.count > 4) { [p.r removeObjectAtIndex:1]; } } } Log(@"%lu %d %d", p.r[0].count, p.r[3][0], p.r[0][101]);', '102 99 99'),
    ('MutableArray<S> *v = [MutableArray array]; S q; [q.p addObject:p]; [q.p[0].r addObject:@[4, 5]]; [v addObject:q]; S z = v[0]; P y = z.p[0]; y.r[0][0] = 1; Log(@"%d %d %lu", y.r[0][0], q.p[0].r[0][1], p.r.count);', '1 5 0'),
]
def rows_in(k):
    """An array of arrays as a property, in the same way."""
    with tempfile.TemporaryDirectory() as d:
        def one(j):
            (body, want), f = WITH_ROWS_IN[j], Path(d) / f"o{j}.wyv"; f.write_text(ROWS_IN + body + " return 0; }\n"); rc, out = run(WYVEC, "run", f)
            clean = not any(w in out for w in ("Wyve$", "WYV", "row$", "items"))
            expect((rc != 0 and want[1:] in out and clean) if want.startswith("!") else (rc == 0 and out == want + "\n"), f"{body}: {rc} {out[:400]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(k, len(WITH_ROWS_IN), CHANCE_PARTS)))

def rows_by_chance(k):
    sys.path.insert(0, str(HERE / "tests")); from random_rows import program
    with tempfile.TemporaryDirectory() as d:
        def one(seed):
            text, want = program(seed); f = Path(d) / f"r{seed}.wyv"; f.write_text(text); rc, out = run(WYVEC, "run", f)
            expect(rc == 0 and out == want, f"seed {seed}: {rc} {out[:600]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(k, 32, CHANCE_PARTS)))

HANDED = '@interface B : Struct\n@property int k;\n@property String *s;\n@end\n@implementation B\n@end\n@interface T : Struct\n@property MutableDictionary<int> *w;\n@property Dictionary<String *> *c;\n@property MutableDictionary<B> *b;\n- (int)over:(Dictionary<int> *)d;\n- (void)take:(Dictionary<int> *)d;\n- (int)own;\n- (String *)called:(String *)k;\n@end\n@implementation T\n- (int)over:(Dictionary<int> *)d { return (int)d.count * 10 + (int)self.w.count; }\n- (void)take:(Dictionary<int> *)d { for (String *k in d.allKeys) { self.w[k] += d[k]; } }\n- (String *)called:(String *)k { return self.c[k]; }\n- (int)own { return [U total:self.w]; }\n@end\n@interface U\n+ (int)total:(Dictionary<int> *)d;\n+ (int)twice:(Dictionary<int> *)d by:(int)n;\n+ (int)both:(Dictionary<int> *)a and:(Dictionary<int> *)b;\n+ (int)fact:(Dictionary<int> *)d depth:(int)n;\n+ (void)add:(MutableDictionary<int> *)d;\n+ (String *)colours:(Dictionary<String *> *)d;\n+ (int)balls:(Dictionary<B> *)d;\n+ (Array<String *> *)keys:(Dictionary<int> *)d;\n+ (int)copied:(Dictionary<int> *)d;\n@end\n@implementation U\n+ (int)total:(Dictionary<int> *)d { int t = 0; for (String *k in d.allKeys) { t += d[k]; } for (int v in d.allValues) { t += v; } return t / 2; }\n+ (int)twice:(Dictionary<int> *)d by:(int)n { return [U total:d] * n; }\n+ (int)both:(Dictionary<int> *)a and:(Dictionary<int> *)b { return [U total:a] * 100 + [U total:b] + (int)a.count; }\n+ (int)fact:(Dictionary<int> *)d depth:(int)n { return n == 0 ? d[@"a"] : [U fact:d depth:n - 1] + 1; }\n+ (void)add:(MutableDictionary<int> *)d { d[@"z"] = 9; }\n+ (String *)colours:(Dictionary<String *> *)d { return [d[@"x"] stringByAppendingString:d[@"y"]]; }\n+ (int)balls:(Dictionary<B> *)d { B b = d[@"q"]; return b.k + (int)b.s.length + d[@"q"].k; }\n+ (Array<String *> *)keys:(Dictionary<int> *)d { Array<String *> *all = d.allKeys; return all; }\n+ (int)copied:(Dictionary<int> *)d { MutableDictionary<int> *m = [d mutableCopy]; m[@"new"] = 5; return (int)m.count * 10 + (int)d.count; }\n@end\nint main(void) { T t; t.w[@"a"] = 4; t.w[@"b"] = 5; MutableDictionary<int> *e = [MutableDictionary dictionary]; e[@"a"] = 100; T u; u.w[@"a"] = 7; MutableArray<T> *ts = [MutableArray array]; [ts addObject:t]; '
WITH_HANDED = [
    ('Log(@"%d %d", [U total:t.w], [U total:e]);', '9 100'),
    ('Log(@"%d", [U twice:t.w by:3]);', '27'),
    ('Log(@"%d %d %d", [U both:t.w and:u.w], [U both:t.w and:e], [U both:e and:t.w]);', '909 1002 10010'),
    ('Log(@"%d", [U fact:t.w depth:3]);', '7'),
    ('Log(@"%d %d", [t over:u.w], [t over:t.w]);', '12 22'),
    ('[t take:u.w]; Log(@"%d %d", t.w[@"a"], u.w[@"a"]);', '11 7'),
    ('[t take:t.w]; Log(@"%d %d %lu", t.w[@"a"], t.w[@"b"], t.w.count);', '8 10 2'),
    ('Log(@"%d", [t own]);', '9'),
    ('Log(@"%d %d", [U total:ts[0].w], [ts[0] over:u.w]);', '9 12'),
    ('t.c = @{@"x": @"re", @"y": @"d"}; Log(@"%@", [U colours:t.c]);', 'red'),
    ('B b; b.k = 3; b.s = @"four"; t.b[@"q"] = b; Log(@"%d", [U balls:t.b]);', '10'),
    ('Array<String *> *k = [U keys:t.w]; Log(@"%lu %@", k.count, k[1]);', '2 b'),
    ('Log(@"%d %lu", [U copied:t.w], t.w.count);', '32 2'),
    ('int s = 0; for (int i = 0; i < 3; i++) { t.w[@"a"] = i; s += [U total:t.w]; } Log(@"%d", s);', '18'),
    ('if ([U total:t.w] == 9 && [t over:t.w] > 1) { Log(@"yes"); }', 'yes'),
    ('[U add:t.w];', '!as an argument'),
    ('[U total:t.c];', '!'),
    ('[U colours:t.w];', '!'),
    ('T z; Log(@"%d", [U total:z.w]);', '0'),
    ('t.c = @{@"x": @"re"}; Log(@"%@", [t called:@"x"]);', 're'),
]
def handed_maps(k):
    """A dictionary that is a property as an argument: a method that only reads it is there in a version for that."""
    with tempfile.TemporaryDirectory() as d:
        def one(j):
            (body, want), f = WITH_HANDED[j], Path(d) / f"h{j}.wyv"; f.write_text(HANDED + body + " return 0; }\n"); rc, out = run(WYVEC, "run", f)
            clean = not any(w in out for w in ("Wyve$", "WYV", "$held", "kValues"))
            expect((rc != 0 and want[1:] in out and clean) if want.startswith("!") else (rc == 0 and out == want + "\n"), f"{body}: {rc} {out[:400]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(k, len(WITH_HANDED), CHANCE_PARTS)))
        f = Path(d) / "a.wyv"; f.write_text(HANDED + "Log(@\"%d\", [U total:t.w]); return 0; }\n"); rc, out = run(WYVEC, "header", f); expect(rc == 0 and "held" not in out, out)

NUMBERS_IN = '@interface B : Struct\n@property int k;\n@property String *s;\n@property MutableArray<int> *xs;\n@end\n@implementation B\n@end\n@interface P : Struct\n@property MutableDictionary<int, int> *i;\n@property MutableDictionary<Integer, String *> *s;\n@property MutableDictionary<UInteger, B> *b;\n@property Dictionary<int, double> *f;\n@property MutableDictionary<Byte, BOOL> *y;\n- (void)count:(int)k;\n- (int)sum;\n@end\n@implementation P\n- (void)count:(int)k { self.i[k] += 1; }\n- (int)sum { int t = 0; for (int k in self.i.allKeys) { t += k * self.i[k]; } return t; }\n@end\n@interface U\n+ (int)total:(Dictionary<int, int> *)d;\n@end\n@implementation U\n+ (int)total:(Dictionary<int, int> *)d { int t = 0; for (int v in d.allValues) { t += v; } return t + d[3]; }\n@end\nint main(void) { P p; MutableArray<P> *ps = [MutableArray array]; '
WITH_NUMBERS_IN = [
    ('p.i[3] = 4; p.i[-7] = 5; p.i[3] += 2; Log(@"%d %d %d %lu", p.i[3], p.i[-7], p.i[9], p.i.count);', '6 5 0 2'),
    ('for (int k = 0; k < 500; k++) { p.i[k * 7] = k; } for (int k = 0; k < 500; k += 2) { [p.i removeObjectForKey:k * 7]; } int t = 0; for (int k = 0; k < 3500; k++) { if ([p.i containsKey:k]) { t += p.i[k]; } } Log(@"%lu %d", p.i.count, t);', '250 62500'),
    ('p.i[1] = 1; P q = p; q.i[1] = 2; q.i[5] = 3; Log(@"%d %lu %d %lu", p.i[1], p.i.count, q.i[1], q.i.count);', '1 1 2 2'),
    ('p.s[-1] = @"minus"; p.s[9000000000] = @"big"; Log(@"%@ %@ [%@] %lu", p.s[-1], p.s[9000000000], p.s[2], p.s[-1].length);', 'minus big [] 5'),
    ('B b; b.k = 2; b.s = @"q"; [b.xs addObject:8]; p.b[70] = b; P q = p; q.b[70].s = @"n"; Log(@"%d %@ %d %@", p.b[70].k, p.b[70].s, p.b[71].k, q.b[70].s);', '2 q 0 n'),
    ('B b; b.k = 2; b.s = @"q"; [b.xs addObject:8]; p.b[70] = b; b.s = @"z"; p.b[70].k = 5; B c = p.b[70]; Log(@"%d %@ %d %d", c.k, c.s, c.xs[0], p.b[71].k);', '5 q 8 0'),
    ('p.f = @{1: 0.5, 2: 1.5}; Log(@"%.1f %.1f %lu", p.f[1], p.f[2], p.f.count);', '0.5 1.5 2'),
    ('p.y[\'a\'] = YES; Log(@"%d %d", p.y[\'a\'], p.y[\'b\']);', '1 0'),
    ('for (int k = 0; k < 9; k++) { [p count:k % 3]; } Log(@"%d %d", p.i[2], [p sum]);', '3 9'),
    ('p.i[3] = 4; p.i[1] = 1; Log(@"%d", [U total:p.i]);', '9'),
    ('MutableDictionary<int, int> *d = [MutableDictionary dictionary]; d[3] = 8; p.i = d; d[3] = 9; MutableDictionary<int, int> *e = [p.i mutableCopy]; e[4] = 1; Log(@"%d %lu %lu %d", p.i[3], p.i.count, e.count, e[3]);', '8 1 2 8'),
    ('[ps addObject:p]; ps[0].i[5] = 6; ps[0].i[5] += 1; Log(@"%d %lu %lu", ps[0].i[5], ps[0].i.count, p.i.count);', '7 1 0'),
    ('p.i[5] = 6; Array<int> *k = p.i.allKeys; Log(@"%d %d %d", k[0], [p.i keyAtIndex:0], [p.i valueAtIndex:0]); [p.i removeAllObjects]; p.i[2] = 1; Log(@"%lu %d %d", p.i.count, p.i[5], p.i[2]);', '5 5 6\n1 0 1'),
    ('for (int j = 0; j < 100000; j++) { @autoreleasepool { p.s[j % 50] = [String stringWithFormat:@"v%d", j]; if (j % 3 == 0) { [p.s removeObjectForKey:j % 50]; } } } Log(@"%lu %@", p.s.count, p.s[48]);', '33 v99998'),
    ('for (int k in p.i) { Print(@"%d", k); } p.i[4] = 2; for (int k in p.i) { Log(@"%d", k); }', '4'),
    ('p.i[4] = 2; p.i[6] = 3; for (int k in p.i) { p.i[k] = 0; Print(@"%d,", k); } Log(@"%d", [p sum]);', '4,6,0'),
    ('p.i[@"a"] = 1;', '!'),
    ('p.f[1] = 2;', '!does not change'),
]
def numbers_in(k):
    """A dictionary with numbers for keys as a property: its uses, and random programs."""
    sys.path.insert(0, str(HERE / "tests")); from random_number_maps import program
    with tempfile.TemporaryDirectory() as d:
        def one(j):
            (body, want), f = WITH_NUMBERS_IN[j], Path(d) / f"n{j}.wyv"; f.write_text(NUMBERS_IN + body + " return 0; }\n"); rc, out = run(WYVEC, "run", f)
            clean = not any(w in out for w in ("Wyve$", "WYV", "kKeys", "kValues"))
            expect((rc != 0 and want[1:] in out and clean) if want.startswith("!") else (rc == 0 and out == want + "\n"), f"{body}: {rc} {out[:400]}")
        def by_chance(seed):
            text, want = program(seed); f = Path(d) / f"r{seed}.wyv"; f.write_text(text); rc, out = run(WYVEC, "run", f)
            expect(rc == 0 and out == want, f"seed {seed}: {rc} {out[:600]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(k, len(WITH_NUMBERS_IN), CHANCE_PARTS))); list(pool.map(by_chance, range(k, 40, CHANCE_PARTS)))

GROUPS = '@interface R : Struct\n@property MutableArray<int> *a;\n@property MutableDictionary<int> *m;\n@end\n@implementation R\n@end\n@interface U\n+ (int)sum:(Dictionary<R> *)d;\n+ (void)add:(MutableDictionary<R> *)d;\n+ (MutableDictionary<R> *)made;\n+ (int)rows:(Array<R> *)v;\n@end\n@implementation U\n+ (int)sum:(Dictionary<R> *)d { int t = 0; for (String *k in d) { R r = d[k]; for (int x in r.a) { t += x; } } return t; }\n+ (void)add:(MutableDictionary<R> *)d { R r = d[@"a"]; [r.a addObject:50]; d[@"a"] = r; }\n+ (MutableDictionary<R> *)made { MutableDictionary<R> *d = [MutableDictionary dictionary]; R r; [r.a addObject:1]; d[@"z"] = r; return d; }\n+ (int)rows:(Array<R> *)v { return v[0].m[@"k"]; }\n@end\n'
GROUPS += '@interface B : Struct\n@property MutableDictionary<R> *d;\n@end\n@implementation B\n@end\n'
GROUPS_MAIN = 'int main(void) { MutableDictionary<R> *d = [MutableDictionary dictionary]; R r; [r.a addObject:3]; r.m[@"k"] = 8; '
WITH_GROUPS = [
    ('B b; b.d[@"a"] = r; [b.d[@"a"].a addObject:4]; b.d[@"a"].a[0] = 9; b.d[@"b"].a = @[1, 2]; Log(@"%lu %d %d", b.d[@"a"].a.count, b.d[@"a"].a[0], b.d[@"b"].a[1]);', '2 9 2'),
    ('B b; b.d[@"a"] = r; for (int x in b.d[@"a"].a) { [b.d[@"a"].a addObject:x + 1]; } Array<int> *xs = b.d[@"a"].a; [b.d[@"a"].a removeAllObjects]; Log(@"%lu %d %lu %lu", xs.count, xs[1], b.d[@"a"].a.count, b.d[@"q"].a.count);', '2 4 0 0'),
    ('d[@"a"] = r; Log(@"%d %lu", d[@"a"].a[0], d[@"a"].a.count);', '3 1'),
    ('d[@"a"] = r; [d[@"a"].a addObject:4]; Log(@"%lu", d[@"a"].a.count);', '2'),
    ('[d[@"n"].a addObject:4]; Log(@"%lu", d[@"n"].a.count);', '1'),
    ('d[@"a"] = r; d[@"a"].a[0] = 9; Log(@"%d %d", d[@"a"].a[0], r.a[0]);', '9 3'),
    ('d[@"a"].a = @[1, 2]; Log(@"%lu", d[@"a"].a.count);', '2'),
    ('d[@"a"] = r; for (int x in d[@"a"].a) { Log(@"%d", x); }', '3'),
    ('d[@"a"] = r; [U add:d]; Log(@"%d", [U sum:d]);', '53'),
    ('MutableDictionary<R> *e = [U made]; Log(@"%d", [U sum:e]);', '1'),
    ('d[@"a"] = r; d[@"a"].m[@"k"] += 1; Log(@"%d %lu", d[@"a"].m[@"k"], d[@"a"].m.count);', '9 1'),
    ('MutableArray<R> *v = [MutableArray array]; [v addObject:r]; v[0].m[@"k"] += 1; v[0].m[@"q"] = 5; Log(@"%d %lu %d %d", v[0].m[@"k"], v[0].m.count, r.m[@"k"], [U rows:v]);', '9 2 8 9'),
    ('d[@"a"] = r; MutableDictionary<R> *e = [d mutableCopy]; R q = e[@"a"]; q.a[0] = 7; e[@"a"] = q; Log(@"%d %d", d[@"a"].a[0], e[@"a"].a[0]);', '3 7'),
    ('d[@"a"] = r; for (R q in d.allValues) { Log(@"%d", q.a[0]); }', '3'),
    ('d[@"a"] = r; Array<int> *t = d[@"a"].a; [d[@"a"].a addObject:4]; Log(@"%lu %lu", t.count, d[@"a"].a.count);', '1 2'),
    ('d[@"a"] = r; [d[@"b"].a addObjectsFromArray:d[@"a"].a]; Log(@"%d %d", d[@"b"].a[0], [d[@"a"].a containsObject:3]);', '3 1'),
    ('d[@"a"] = r; [d[@"b"].a addObject:d[@"a"].a[0] + (int)d.count]; Log(@"%d", d[@"b"].a[0]);', '4'),
    ('d[@"a"] = r; [d[@"a"].a removeLastObject]; Log(@"%lu", d[@"a"].a.count); [d removeObjectForKey:@"a"]; [d[@"a"].a addObject:1]; Log(@"%lu %d", d[@"a"].a.count, d[@"a"].a[0]);', '0\n1 1'),
    ('Log(@"%lu %lu", d[@"q"].a.count, d.count); for (int x in d[@"q"].a) { Log(@"%d", x); }', '0 0'),
    ('MutableDictionary<int, R> *n = [MutableDictionary dictionary]; for (int i = 0; i < 9; i++) { [n[i % 2].a addObject:i]; } Log(@"%lu %d %d", n[0].a.count, n[1].a[3], n[1].m[@"z"]);', '5 7 0'),
    ('for (int i = 0; i < 3000; i++) { @autoreleasepool { [d[[String stringWithFormat:@"%d", i % 7]].a addObject:i]; } } int t = 0; for (String *k in d) { for (int x in d[k].a) { t += x; } } Log(@"%d %lu", t, d[@"3"].a.count);', '4498500 429'),
    ('for (int i = 0; i < 10; i++) { String *k = [String stringWithFormat:@"%d", i % 3]; R q = d[k]; [q.a addObject:i]; d[k] = q; } Log(@"%lu %d", d[@"0"].a.count, d[@"1"].a[2]);', '4 7'),
    ('d[@"a"] = r; Log(@"%d", d[@"a"].a[5]);', '!run-time checks'),
    ('d[[String stringWithFormat:@"%d", 1]] = r; Log(@"%d", d[[String stringWithFormat:@"%d", 1]].a[0]);', '!put the struct in a variable first'),
]
def groups(k):
    """An array or a dictionary in a struct in a dictionary, read and changed where it is: its uses, and random programs."""
    sys.path.insert(0, str(HERE / "tests")); from random_groups import program
    with tempfile.TemporaryDirectory() as d:
        def one(j):
            (body, want), f = WITH_GROUPS[j], Path(d) / f"g{j}.wyv"; f.write_text(GROUPS + GROUPS_MAIN + body + " return 0; }\n"); rc, out = run(WYVEC, "run", f)
            expect((rc != 0 and want[1:] in out and "Wyve$" not in out) if want.startswith("!") else (rc == 0 and out == want + "\n"), f"{body}: {rc} {out[:400]}")
        def by_chance(seed):
            text, want = program(seed); f = Path(d) / f"r{seed}.wyv"; f.write_text(text); rc, out = run(WYVEC, "run", f)
            expect(rc == 0 and out == want, f"seed {seed}: {rc} {out[:600]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(k, len(WITH_GROUPS), CHANCE_PARTS))); list(pool.map(by_chance, range(k, 40, CHANCE_PARTS)))

ARRAYS_BY_KEY = '@interface Q : Struct\n@property int k;\n@end\n@implementation Q\n@end\n@interface U\n+ (int)sum:(Dictionary<Array<int> *> *)d;\n+ (int)total:(MutableDictionary<MutableArray<int> *> *)d;\n+ (void)add:(MutableDictionary<MutableArray<int> *> *)d;\n+ (MutableDictionary<MutableArray<int> *> *)made;\n@end\n@implementation U\n+ (int)sum:(Dictionary<Array<int> *> *)d { int t = 0; for (String *k in d) { for (int x in d[k]) { t += x; } } return t; }\n+ (int)total:(MutableDictionary<MutableArray<int> *> *)d { int t = 0; for (String *k in d) { Array<int> *xs = d[k]; t += xs[0] + (int)xs.count; } return t; }\n+ (void)add:(MutableDictionary<MutableArray<int> *> *)d { [d[@"a"] addObject:50]; }\n+ (MutableDictionary<MutableArray<int> *> *)made { MutableDictionary<MutableArray<int> *> *d = [MutableDictionary dictionary]; [d[@"z"] addObject:1]; return d; }\n@end\n'
ARRAYS_BY_KEY_IN = {"B b;": '@interface B : Struct\n@property int n;\n@property MutableDictionary<MutableArray<int> *> *d;\n- (void)put:(int)x under:(String *)k;\n@end\n@implementation B\n- (void)put:(int)x under:(String *)k { [self.d[k] addObject:x]; }\n@end\n', "S s;": '@interface S : Struct\n@property MutableDictionary<String *, MutableArray<String *> *> *d;\n@end\n@implementation S\n@end\n'}
ARRAYS_BY_KEY_MAIN = 'int main(void) { MutableDictionary<String *, MutableArray<int> *> *d = [MutableDictionary dictionary]; '
WITH_ARRAYS_BY_KEY = [
    ('[d[@"a"] addObject:3]; Log(@"%zu %d %@", [[@"Hello, World" rangeOfString:@"World"] valueOr:MakeRange(0, 0)].location, [@"ab" hasPrefix:@"a"], [NSString_ stringWithFormat:@"%d", d[@"a"][0]]);'.replace("NSString_", "String"), '7 1 3'),
    ('Log(@"%@", d);', '!`%@` of a dictionary of arrays'),
    ('[d[@"a"] addObject:3]; [d[@"a"] addObject:4]; Log(@"%lu %d %lu", d[@"a"].count, d[@"a"][1], d.count);', '2 4 1'),
    ('MutableArray<int> *xs = [MutableArray array]; [xs addObject:5]; d[@"a"] = xs; [xs addObject:6]; Log(@"%lu", d[@"a"].count);', '1'),
    ('d[@"a"] = @[1, 2]; Log(@"%d", d[@"a"][1]);', '2'),
    ('d[@"a"] = [MutableArray array]; [d[@"a"] addObject:2]; Log(@"%d", d[@"a"][0]);', '2'),
    ('d[@"a"] = [@[1, 2] mutableCopy]; Log(@"%d", d[@"a"][1]);', '2'),
    ('[d[@"a"] addObject:3]; d[@"a"][0] = 7; d[@"a"][0] += 1; Log(@"%d", d[@"a"][0]);', '8'),
    ('[d[@"a"] addObject:3]; [d[@"b"] addObject:4]; for (String *k in d) { for (int x in d[k]) { Print(@"%@%d ", k, x); } } Log(@"");', 'a3 b4 '),
    ('[d[@"a"] addObject:3]; Array<int> *xs = d[@"a"]; Log(@"%d %lu", xs[0], xs.count);', '3 1'),
    ('[d[@"a"] addObject:3]; [d[@"a"] addObject:4]; Log(@"%d %d", d[@"a"].firstObject, d[@"a"].lastObject);', '3 4'),
    ('[d[@"a"] addObject:3]; Log(@"%d %d", [d[@"a"] containsObject:3], [d[@"q"] containsObject:3]);', '1 0'),
    ('[d setObject:@[9] forKey:@"a"]; Log(@"%d", [d objectForKey:@"a"][0]);', '9'),
    ('[d[@"a"] addObject:3]; for (Array<int> *xs in d.allValues) { Log(@"%d", xs[0]); }', '3'),
    ('[d[@"a"] addObject:3]; Log(@"%d", d.allValues[0][0]);', '!without a name'),
    ('[d[@"a"] addObject:3]; [d[@"b"] addObject:4]; Array<int> *xs = d.allValues[1]; Log(@"%d %lu", xs[0], d.allValues.count);', '4 2'),
    ('S s; s.d[@"a"] = @[@"x"]; [s.d[@"a"] addObject:@"y"]; [s.d[@"b"] addObject:s.d[@"a"][1]]; Log(@"%@ %lu %@", s.d[@"a"][1], s.d[@"a"].count, s.d[@"b"][0]);', 'y 2 y'),
    ('S s; if (!s.d[@"a"]) { s.d[@"a"] = [MutableArray array]; } [s.d[@"a"] addObject:@"y"]; for (String *t in s.d[@"a"]) { Log(@"%@", t); } Log(@"%lu", s.d.count);', 'y\n1'),
    ('B b; b.d[@"a"] = @[1, 2]; for (Array<int> *xs in b.d.allValues) { Log(@"%d", xs[1]); }', '2'),
    ('B b; b.d[@"a"] = @[1, 2]; b.d[@"a"][1] = 5; b.d[@"a"][1] += (int)b.d.count; [b.d[@"a"] sort]; Log(@"%d %d %lu", b.d[@"a"][1], [b.d[@"a"] containsObject:6], b.d[@"q"].count);', '6 1 0'),
    ('B b; [b.d[@"a"] addObject:(int)b.d.count]; [b.d[@"b"] addObject:b.d[@"a"][0] + (int)b.d.count]; Log(@"%d %d", b.d[@"a"][0], b.d[@"b"][0]);', '0 1'),
    ('B b; b.d[@"a"] = @[1, 2]; Log(@"%d", [U sum:b.d]);', '3'),
    ('B b; [U add:b.d];', '!give the method a copy'),
    ('B b; [d[@"a"] addObject:3]; b.d = d; Log(@"%d", b.d[@"a"][0]); MutableDictionary<MutableArray<int> *> *e = [b.d mutableCopy]; [e[@"a"] addObject:4]; Log(@"%lu %lu", b.d[@"a"].count, e[@"a"].count);', '3\n1 2'),
    ('B b; b.d[@"a"] = @[1, 2]; int t = 0; for (int i = 0; i < b.d[@"a"].count; i++) { t += b.d[@"a"][i]; } Log(@"%d", t);', '3'),
    ('d[@"a"] = @[1, 2, 3]; [d[@"a"] removeObjectAtIndex:0]; [d[@"a"] insertObject:9 atIndex:1]; Log(@"%d %d %lu", d[@"a"][0], d[@"a"][1], d[@"a"].count);', '2 9 3'),
    ('[d[@"b"] addObject:3]; for (String *k in d.allKeys) { Log(@"%@", k); }', 'b'),
    ('[d[@"a"] addObject:3]; [U add:d]; Log(@"%d %d", [U sum:d], [U total:d]);', '53 5'),
    ('MutableDictionary<MutableArray<int> *> *e = [U made]; Log(@"%d", [U total:e]);', '2'),
    ('Dictionary<Array<int> *> *e = @{@"x": @[1, 2], @"y": @[3]}; Log(@"%d %lu", [U sum:e], e.count);', '6 2'),
    ('MutableDictionary<MutableArray<int> *> *e = [@{@"x": @[1, 2]} mutableCopy]; [e[@"x"] addObject:4]; Log(@"%lu", e[@"x"].count);', '3'),
    ('[d[@"a"] addObject:3]; MutableDictionary<MutableArray<int> *> *e = [d mutableCopy]; [e[@"a"] addObject:4]; Log(@"%lu %lu", d[@"a"].count, e[@"a"].count);', '1 2'),
    ('[d[@"a"] addObject:3]; [d removeObjectForKey:@"a"]; Log(@"%lu %lu", d.count, d[@"a"].count);', '0 0'),
    ('MutableDictionary<MutableArray<String *> *> *e = [MutableDictionary dictionary]; [e[@"a"] addObject:@"x"]; [e[@"a"] addObject:@"y"]; Log(@"%@ %lu", e[@"a"][1], e[@"a"].count);', 'y 2'),
    ('MutableDictionary<MutableArray<String *> *> *e = [MutableDictionary dictionary]; [e[@"a"] addObject:@"x"]; for (String *s in e[@"a"]) { Log(@"%@", s); }', 'x'),
    ('MutableDictionary<MutableArray<String *> *> *e = [MutableDictionary dictionary]; e[@"a"] = @[@"x", @"y"]; Log(@"%@", [e[@"a"] componentsJoinedByString:@"-"]);', 'x-y'),
    ('MutableDictionary<MutableArray<Q> *> *e = [MutableDictionary dictionary]; Q q; q.k = 4; [e[@"a"] addObject:q]; e[@"a"][0].k += 1; Log(@"%d", e[@"a"][0].k);', '5'),
    ('MutableDictionary<int, MutableArray<int> *> *e = [MutableDictionary dictionary]; for (int i = 0; i < 9; i++) { [e[i % 2] addObject:i]; } for (int k in e) { Print(@"%d:%lu ", k, e[k].count); } Log(@"");', '0:5 1:4 '),
    ('B b; [b.d[@"a"] addObject:3]; [b put:4 under:@"a"]; B c = b; [c.d[@"a"] addObject:5]; Log(@"%lu %lu %d", b.d[@"a"].count, c.d[@"a"].count, c.d[@"a"][2]);', '2 3 5'),
    ('B b; b.d[@"a"] = @[1, 2]; for (String *k in b.d) { for (int x in b.d[k]) { Log(@"%d", x); } }', '1\n2'),
    ('B b; if (!b.d[@"a"]) { b.d[@"a"] = [MutableArray array]; } Log(@"%lu", b.d.count);', '1'),
    ('d[@"a"] = @[3, 1, 2]; [d[@"a"] sort]; Log(@"%d", d[@"a"][0]);', '1'),
    ('if (d[@"a"].count == 0) { Log(@"none %lu", d.count); }', 'none 0'),
    ('if (!d[@"a"]) { d[@"a"] = [MutableArray array]; } if (d[@"a"]) { Log(@"%lu", d.count); }', '1'),
    ('if (d[@"a"] == nil) { d[@"a"] = [MutableArray array]; } if (d[@"a"] != nil) { Log(@"%lu", d.count); }', '1'),
    ('MutableDictionary<Array<int> *> *e = [MutableDictionary dictionary]; e[@"a"] = @[1, 2]; e[@"b"] = e[@"a"]; Log(@"%d", e[@"b"][1]);', '2'),
    ('MutableDictionary<Array<int> *> *e = [MutableDictionary dictionary]; [e[@"a"] addObject:1];', '!do not change'),
    ('d[@"a"] = 3;', '!is needed here'),
    ('[d[@"a"] addObject:@"x"];', '!a string cannot be used here'),
    ('Log(@"%d", d[@"a"]);', '!needs an'),
]
def arrays_by_key(k):
    """A dictionary of arrays, in a variable, a parameter and a struct: its uses, what is refused, and random programs."""
    sys.path.insert(0, str(HERE / "tests")); from random_dictionaries_of_arrays import program
    with tempfile.TemporaryDirectory() as d:
        def one(j):
            (body, want), f = WITH_ARRAYS_BY_KEY[j], Path(d) / f"g{j}.wyv"
            f.write_text("".join(text for name, text in ARRAYS_BY_KEY_IN.items() if name in body) + ARRAYS_BY_KEY + ARRAYS_BY_KEY_MAIN + body + " return 0; }\n"); rc, out = run(WYVEC, "run", f)
            clean = not any(w in out for w in ("Wyve$", "row$", "kValues", "Group"))
            expect((rc != 0 and want[1:] in out and clean) if want.startswith("!") else (rc == 0 and out == want + "\n"), f"{body}: {rc} {out[:400]}")
        def by_chance(seed):
            text, want = program(seed); f = Path(d) / f"r{seed}.wyv"; f.write_text(text); rc, out = run(WYVEC, "run", f)
            expect(rc == 0 and out == want, f"seed {seed}: {rc} {out[:600]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(k, len(WITH_ARRAYS_BY_KEY), CHANCE_PARTS))); list(pool.map(by_chance, range(k, 40, CHANCE_PARTS)))

BY_KEY_IN_ARRAYS = '@interface Q : Struct\n@property int k;\n@property String *s;\n@end\n@implementation Q\n@end\n@interface B : Struct\n@property int n;\n@property MutableArray<MutableDictionary<int> *> *v;\n@property Array<Dictionary<int> *> *w;\n@end\n@implementation B\n@end\n@interface U\n+ (int)sum:(Array<Dictionary<int> *> *)v;\n+ (int)one:(Dictionary<int> *)d;\n+ (void)add:(MutableArray<MutableDictionary<int> *> *)v;\n+ (Array<Dictionary<int> *> *)made;\n@end\n@implementation U\n+ (int)sum:(Array<Dictionary<int> *> *)v { int t = 0; for (Dictionary<int> *r in v) { for (String *k in r) { t += r[k]; } } return t; }\n+ (int)one:(Dictionary<int> *)d { int t = 0; for (String *k in d) { t += d[k]; } return t; }\n+ (void)add:(MutableArray<MutableDictionary<int> *> *)v { [v addObject:@{@"a": 50}]; v[0][@"n"] = 7; }\n+ (Array<Dictionary<int> *> *)made { MutableArray<Dictionary<int> *> *v = [MutableArray array]; [v addObject:@{@"z": 3}]; return v; }\n@end\n'
BY_KEY_IN_ARRAYS_MAIN = 'int main(void) { MutableArray<MutableDictionary<String *, int> *> *v = [MutableArray array]; MutableDictionary<int> *d = [MutableDictionary dictionary]; d[@"a"] = 1; '
WITH_BY_KEY_IN_ARRAYS = [
    ('[v addObject:d]; Dictionary<int> *r = v[0]; v[0][@"a"] = 8; Log(@"%d %lu", r[@"a"], r.count);', '1 1'),
    ('[v addObject:d]; d[@"a"] = 9; Log(@"%d %lu", v[0][@"a"], v.count);', '1 1'),
    ('[v addObject:@{@"x": 2, @"y": 3}]; Log(@"%d %lu", v[0][@"y"], v[0].count);', '3 2'),
    ('[v addObject:[MutableDictionary dictionary]]; v[0][@"q"] = 3; v[0][@"q"] += 1; Log(@"%d", v[0][@"q"]);', '4'),
    ('Array<Dictionary<int> *> *w = @[@{@"a": 1}, @{@"a": 2, @"b": 5}]; Log(@"%lu %d %d", w.count, w[1][@"b"], [U sum:w]);', '2 5 8'),
    ('[v addObject:d]; [v addObject:@{@"b": 2}]; for (Dictionary<int> *r in v) { for (String *k in r) { Print(@"%@%d ", k, r[k]); } Print(@"%lu ", r.count); } Log(@"");', 'a1 1 b2 1 '),
    ('[v addObject:d]; [v addObject:@{@"b": 2}]; for (MutableDictionary<int> *r in v) { r[@"n"] = (int)r.count; r[@"n"] += 1; [r removeObjectForKey:@"a"]; } Log(@"%d %d %lu", v[0][@"n"], v[1][@"n"], v[0].count);', '2 2 1'),
    ('[v addObject:d]; for (String *k in v[0]) { Log(@"%@", k); } for (String *k in v[0].allKeys) { Log(@"%@", k); }', 'a\na'),
    ('[v addObject:d]; MutableDictionary<int> *r = v[0]; v[0][@"a"] = 8; Log(@"%d %lu", r[@"a"], r.count);', '1 1'),
    ('[v addObject:d]; MutableDictionary<int> *r = v[0]; Log(@"%d %d", r[@"a"], [r containsKey:@"b"]);', '1 0'),
    ('[v addObject:d]; Log(@"%d %d", v.lastObject[@"a"], v.firstObject[@"a"]);', '1 1'),
    ('[v addObject:d]; [v[0] setObject:4 forKey:@"m"]; Log(@"%d", [v[0] objectForKey:@"m"]);', '4'),
    ('[v addObject:d]; [U add:v]; Log(@"%d %d", [U sum:v], [U one:v[1]]);', '58 50'),
    ('Array<Dictionary<int> *> *w = [U made]; Log(@"%d", w[0][@"z"]);', '3'),
    ('[v addObject:d]; v[0] = @{@"r": 6}; Log(@"%d %lu", v[0][@"r"], v[0].count); [v replaceObjectAtIndex:0 withObject:d]; Log(@"%d", v[0][@"a"]);', '6 1\n1'),
    ('[v addObject:d]; [v addObject:v[0]]; v[1][@"a"] = 5; v[0] = v[1]; v[1][@"a"] = 6; Log(@"%d %d", v[0][@"a"], v[1][@"a"]);', '5 6'),
    ('[v addObject:d]; [v addObject:@{@"b": 2}]; [v removeObjectAtIndex:0]; Log(@"%lu %d", v.count, v[0][@"b"]); [v removeLastObject]; Log(@"%lu", v.count);', '1 2\n0'),
    ('[v addObject:d]; MutableDictionary<int> *x = [v[0] mutableCopy]; x[@"a"] = 5; Log(@"%d %d", v[0][@"a"], x[@"a"]);', '1 5'),
    ('Array<Dictionary<String *> *> *w = @[@{@"name": @"Ann", @"at": @"Oslo"}, @{@"name": @"Bo"}]; for (Dictionary<String *> *r in w) { Log(@"%@ %lu", r[@"name"], r[@"at"].length); }', 'Ann 4\nBo 0'),
    ('MutableArray<MutableDictionary<Q> *> *w = [MutableArray array]; MutableDictionary<Q> *e = [MutableDictionary dictionary]; Q q; q.k = 4; q.s = @"x"; e[@"a"] = q; [w addObject:e]; w[0][@"a"].k += 1; Log(@"%d %@", w[0][@"a"].k, w[0][@"a"].s);', '5 x'),
    ('MutableArray<MutableDictionary<int, int> *> *w = [MutableArray array]; [w addObject:@{5: 6}]; w[0][7] = 8; for (int k in w[0]) { Print(@"%d:%d ", k, w[0][k]); } Log(@"");', '5:6 7:8 '),
    ('MutableArray<MutableDictionary<MutableArray<int> *> *> *w = [MutableArray array]; MutableDictionary<MutableArray<int> *> *e = [MutableDictionary dictionary]; [e[@"a"] addObject:3]; [w addObject:e]; MutableDictionary<MutableArray<int> *> *r = w[0]; Log(@"%d %lu", r[@"a"][0], r[@"a"].count);', '3 1'),
    ('B b; [b.v addObject:d]; b.v[0][@"c"] = 3; b.w = @[@{@"x": 1}]; B c = b; c.v[0][@"c"] = 4; Log(@"%d %d %d %lu", b.v[0][@"c"], c.v[0][@"c"], b.w[0][@"x"], b.v.count);', '3 4 1 1'),
    ('B b; [b.v addObject:d]; for (Dictionary<int> *r in b.v) { for (String *k in r) { Log(@"%@ %d", k, r[k]); } }', 'a 1'),
    ('[v addObject:d]; if ([v[0] containsKey:@"a"] && ![v[0] containsKey:@"b"]) { Log(@"yes"); }', 'yes'),
    ('for (int i = 0; i < 300; i++) { @autoreleasepool { MutableDictionary<int> *e = [MutableDictionary dictionary]; e[@"i"] = i; e[[String stringWithFormat:@"k%d", i % 7]] = 1; [v addObject:e]; } } int t = 0; for (Dictionary<int> *r in v) { t += r[@"i"] + r[@"k3"]; } Log(@"%d %lu", t, v.count);', '44893 300'),
    ('MutableArray<Dictionary<int> *> *w = [MutableArray array]; [w addObject:d]; w[0][@"a"] = 3;', '!does not change'),
    ('MutableArray<Dictionary<int> *> *w = [MutableArray array]; [w addObject:d]; [w[0] removeAllObjects];', '!does not change'),
    ('Log(@"%d", v[0][@"a"]);', '!run-time checks'),
    ('[v addObject:d]; MutableDictionary<int> *r = v[0]; r[@"a"] = 2;', '!mutableCopy'),
    ('Log(@"%@", v);', '!`%@` of an array of dictionaries'),
    ('[v addObject:d]; B b; [b.v addObject:v[0]]; v[0][@"a"] = 5; [v addObject:b.v[0]]; Log(@"%d %d", b.v[0][@"a"], v[1][@"a"]);', '1 1'),
]
def by_key_in_arrays(k):
    """An array of dictionaries, in a variable, a parameter and a struct: its uses, what is refused, and random programs."""
    sys.path.insert(0, str(HERE / "tests")); from random_arrays_of_dictionaries import program
    with tempfile.TemporaryDirectory() as d:
        def one(j):
            (body, want), f = WITH_BY_KEY_IN_ARRAYS[j], Path(d) / f"g{j}.wyv"; f.write_text(BY_KEY_IN_ARRAYS + BY_KEY_IN_ARRAYS_MAIN + body + " return 0; }\n"); rc, out = run(WYVEC, "run", f)
            clean = not any(w in out for w in ("Wyve$", "row$", "kValues", "Entry"))
            expect((rc != 0 and want[1:] in out and clean) if want.startswith("!") else (rc == 0 and out == want + "\n"), f"{body}: {rc} {out[:400]}")
        def by_chance(seed):
            text, want = program(seed); f = Path(d) / f"r{seed}.wyv"; f.write_text(text); rc, out = run(WYVEC, "run", f)
            expect(rc == 0 and out == want, f"seed {seed}: {rc} {out[:600]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(k, len(WITH_BY_KEY_IN_ARRAYS), CHANCE_PARTS))); list(pool.map(by_chance, range(k, 40, CHANCE_PARTS)))

BY_KEY_RETURNED = '@interface A : Struct\n@property double balance;\n- (BOOL)withdraw:(double)x;\n- (double)add:(double)x;\n@end\n@implementation A\n- (BOOL)withdraw:(double)x { if (x > self.balance) { return NO; } self.balance -= x; return YES; }\n- (double)add:(double)x { self.balance += x; return self.balance; }\n@end\n@interface S : Struct\n@property MutableDictionary<String *, String *> *all;\n@property MutableDictionary<int> *n;\n@property (readonly) Dictionary<int> *numbers;\n- (Dictionary<String *, String *> *)values;\n- (Dictionary<int> *)numbersFrom:(int)k;\n- (Dictionary<int, String *> *)byNumber;\n- (Dictionary<int> *)made;\n- (int)total;\n@end\n@implementation S\n- (Dictionary<String *, String *> *)values { return _all; }\n- (Dictionary<int> *)numbers { return _n; }\n- (Dictionary<int, String *> *)byNumber { return @{1: @"a", 3: @"c"}; }\n- (Dictionary<int> *)made { return @{@"z": 7}; }\n- (int)total { int t = 0; for (String *k in self.numbers) { t += self.numbers[k]; } return t; }\n- (Dictionary<int> *)numbersFrom:(int)k { MutableDictionary<int> *d = [MutableDictionary dictionary]; for (String *s in self.n) { if (self.n[s] >= k) { d[s] = self.n[s]; } } return d; }\n@end\n'
BY_KEY_RETURNED_MAIN = 'int main(void) { S s; s.all[@"a"] = @"x"; s.all[@"b"] = @"yy"; s.n[@"p"] = 1; s.n[@"q"] = 5; MutableDictionary<A> *accounts = [MutableDictionary dictionary]; accounts[@"Ann"].balance = 40.0; '
WITH_BY_KEY_RETURNED = [
    ('Log(@"%@", s.values[@"a"]);', 'x'),
    ('Log(@"%@ %d", [s values][@"a"], [s numbersFrom:2][@"q"]);', 'x 5'),
    ('int t = s.numbers[@"q"] + 1; Log(@"%d", t);', '6'),
    ('for (String *k in s.values) { Print(@"%@ ", k); } Log(@"");', 'a b '),
    ('for (String *k in s.values) { Print(@"%@%@ ", k, s.values[k]); } Log(@"");', 'ax byy '),
    ('for (String *k in [s numbersFrom:2]) { Log(@"%@", k); }', 'q'),
    ('Dictionary<String *, String *> *d = s.values; Log(@"%lu %@", d.count, d[@"b"]);', '2 yy'),
    ('MutableDictionary<int> *e = [MutableDictionary dictionary]; e[@"a"] = 1; Dictionary<int> *d = e; Log(@"%d %lu", d[@"a"], d.count);', '1 1'),
    ('MutableDictionary<int> *e = [MutableDictionary dictionary]; MutableDictionary<int> *d = e; d[@"a"] = 3; Log(@"%d", e[@"a"]);', '3'),
    ('for (String *k in [s.values.allKeys sortedArrayUsingSelector:@selector(compare:)]) { Log(@"%@", k); }', 'a\nb'),
    ('for (String *k in [s.values.allKeys sortedArrayUsingSelector:@selector(compare:)]) { Log(@"%@ %@", k, s.values[k]); }', 'a x\nb yy'),
    ('Log(@"%lu", s.values.count); for (String *k in s.values.allKeys) { Print(@"%@", k); } Log(@"");', '2\nab'),
    ('Log(@"%d", [s.numbers containsKey:@"p"]);', '1'),
    ('Log(@"%d", [s.numbers objectForKey:@"q"]);', '5'),
    ('if (s.numbers[@"q"] == 5 && s.numbers[@"p"] == 1) { Log(@"yes"); }', 'yes'),
    ('BOOL ok = [accounts[@"Ann"] withdraw:30.25]; BOOL no = [accounts[@"Ann"] withdraw:30.25]; Log(@"%d %d %.2f", ok, no, accounts[@"Ann"].balance);', '1 0 9.75'),
    ('if ([accounts[@"Ann"] withdraw:30.0]) { Log(@"%.1f", accounts[@"Ann"].balance); }', '10.0'),
    ('double b = [accounts[@"Bo"] add:3.0]; Log(@"%.1f %lu", b, accounts.count);', '3.0 2'),
    ('for (int k in [s byNumber]) { Print(@"%d ", k); } Log(@"%@", s.byNumber[3]);', '1 3 c'),
    ('MutableDictionary<int> *e = [MutableDictionary dictionary]; e[@"a"] = 1; Dictionary<int> *d = e; e[@"b"] = 2; for (String *k in d) { Print(@"%@%d ", k, d[k]); } Log(@"%lu", d.count);', 'a1 b2 2'),
    ('Dictionary<int> *d = s.n; Log(@"%d", d[@"q"]);', '5'),
    ('Log(@"%d", [s total]);', '6'),
    ('int i = 0; while (i < s.numbers[@"q"]) { i++; } Log(@"%d", i);', '5'),
    ('int i = 0; while (i < [s numbersFrom:2][@"q"]) { i++; } Log(@"%d", i);', '!'),
    ('if (s.n.count > 9 && s.made[@"q"] == 1) { Log(@"no"); } else { Log(@"else"); }', '!'),
    ('Log(@"%d", s.made[@"z"]); for (String *k in s.made) { Log(@"%@", k); }', '7\nz'),
    ('Dictionary<int> *d = s.n; d[@"q"] = 3;', '!'),
    ('MutableDictionary<int> *e = [MutableDictionary dictionary]; Dictionary<int> *d = e; d[@"q"] = 3;', '!'),
    ('s.values[@"q"] = @"r";', '!'),
    ('[s.values removeObjectForKey:@"a"];', '!'),
    ('if (s.n.count > 9 && [accounts[@"Ann"] withdraw:1.0]) { Log(@"no"); }', '!'),
    ('Dictionary<String *> *d = s.numbers;', '!'),
    ('Log(@"%d", [accounts[@"Ann"] withdraw:1.0]); Log(@"%.1f", accounts[@"Ann"].balance);', '1\n39.0'),
]
def returned_dictionaries():
    """What is asked right behind a method that returns a dictionary, second names for dictionaries, and methods that change a struct in one and return something."""
    with tempfile.TemporaryDirectory() as d:
        def one(j):
            (body, want), f = WITH_BY_KEY_RETURNED[j], Path(d) / f"g{j}.wyv"; f.write_text(BY_KEY_RETURNED + BY_KEY_RETURNED_MAIN + body + " return 0; }\n"); rc, out = run(WYVEC, "run", f)
            clean = not any(w in out for w in ("Wyve$", "asked$", "sent$", "kValues", "given$"))
            expect((rc != 0 and ("error: " in out or "unsupported: " in out) and clean) if want == "!" else (rc == 0 and out == want + "\n"), f"{body}: {rc} {out[:400]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(len(WITH_BY_KEY_RETURNED))))

PART_AS_ARGUMENT = '@interface Q : Struct\n@property int k;\n@property String *s;\n@property MutableArray<int> *xs;\n@property MutableDictionary<int> *d;\n@end\n@implementation Q\n@end\n@interface P : Struct\n@property int k;\n@property double w;\n@end\n@implementation P\n@end\n@interface B : Struct\n@property int id;\n@property MutableArray<Q> *v;\n@property MutableArray<P> *p;\n@property Array<P> *fixed;\n@property MutableArray<Dictionary<int> *> *w;\n- (int)own;\n- (int)both:(Array<Q> *)other;\n@end\n@interface U\n+ (int)f:(Array<Q> *)v;\n+ (int)two:(Array<P> *)a and:(Array<P> *)b;\n+ (String *)names:(Array<Q> *)v;\n+ (Q)last:(Array<Q> *)v;\n+ (int)deep:(Array<Q> *)v at:(int)i;\n+ (int)sum:(Array<Dictionary<int> *> *)v;\n+ (void)grow:(MutableArray<P> *)v;\n@end\n@implementation B\n- (int)own { return [U f:self.v] + [U two:self.p and:self.p]; }\n- (int)both:(Array<Q> *)other { return [U f:self.v] * 100 + [U f:other]; }\n@end\n@implementation U\n+ (int)f:(Array<Q> *)v { int t = 0; for (Q q in v) { t += q.k; for (int x in q.xs) { t += x; } t += q.d[@"a"]; } return t * 10 + (int)v.count; }\n+ (int)two:(Array<P> *)a and:(Array<P> *)b { int t = 0; for (P p in a) { t += p.k; } for (P p in b) { t += p.k * 10; } return t; }\n+ (String *)names:(Array<Q> *)v { MutableString *s = [MutableString string]; for (Q q in v) { [s appendString:q.s]; } return s; }\n+ (Q)last:(Array<Q> *)v { return v.lastObject; }\n+ (int)deep:(Array<Q> *)v at:(int)i { return i == 0 ? v[0].k : [U deep:v at:i - 1] + v[i].k; }\n+ (int)sum:(Array<Dictionary<int> *> *)v { int t = 0; for (Dictionary<int> *d in v) { t += d[@"a"]; } return t; }\n+ (void)grow:(MutableArray<P> *)v { P p; p.k = 9; [v addObject:p]; }\n@end\n'
PART_AS_ARGUMENT_MAIN = 'int main(void) { B b; Q q; q.k = 3; q.s = @"x"; [q.xs addObject:7]; q.d[@"a"] = 5; [b.v addObject:q]; q.k = 4; q.s = @"yy"; [b.v addObject:q]; P p; p.k = 2; [b.p addObject:p]; p.k = 3; [b.p addObject:p]; [b.w addObject:@{@"a": 6}]; '
WITH_PART_AS_ARGUMENT = [
    ('Log(@"%d", [U f:b.v]);', '312'),
    ('Log(@"%@", [U names:b.v]);', 'xyy'),
    ('Log(@"%d", [U two:b.p and:b.p]);', '55'),
    ('MutableArray<P> *o = [MutableArray array]; [o addObject:p]; Log(@"%d %d", [U two:o and:b.p], [U two:b.p and:o]);', '53 35'),
    ('Array<Q> *xs = b.v; Log(@"%d %lu", [U f:xs], xs.count);', '312 2'),
    ('Log(@"%d %d", [b own], [b both:b.v]);', '367 31512'),
    ('MutableArray<B> *bs = [MutableArray array]; [bs addObject:b]; [bs addObject:b]; Log(@"%d", [U f:bs[1].v]);', '312'),
    ('MutableDictionary<B> *d = [MutableDictionary dictionary]; d[@"a"] = b; Log(@"%d %d", [U f:d[@"a"].v], [U f:d[@"zz"].v]);', '312 0'),
    ('Q l = [U last:b.v]; [l.xs addObject:1]; Log(@"%@ %lu %lu", l.s, l.xs.count, b.v[1].xs.count);', 'yy 2 1'),
    ('B e; Log(@"%d", [U f:e.v]);', '0'),
    ('Log(@"%d", [U deep:b.v at:1]);', '7'),
    ('int t = 0; for (int i = 0; i < 3; i++) { [b.p addObject:p]; t += [U two:b.p and:b.p]; } Log(@"%d", t);', '363'),
    ('[b.w addObject:@{@"a": 1}]; Log(@"%d", [U sum:b.w]);', '7'),
    ('b.fixed = b.p; Log(@"%d", [U two:b.fixed and:b.p]);', '55'),
    ('@autoreleasepool { Log(@"%d", [U f:b.v]); }', '312'),
    ('B c = b; [c.v removeLastObject]; Log(@"%d %d", [U f:b.v], [U f:c.v]);', '312 151'),
    ('UInteger n = b.p.count; [U grow:b.p]; Log(@"%lu", b.p.count - n);', '1'),
    ('Log(@"%d", [U f:b.p]);', '!this array holds `P`'),
]
def parts_as_arguments():
    """An array of structs that is a property is passed as it is, whatever is in the structs."""
    with tempfile.TemporaryDirectory() as d:
        def one(j):
            (body, want), f = WITH_PART_AS_ARGUMENT[j], Path(d) / f"g{j}.wyv"; f.write_text(PART_AS_ARGUMENT + PART_AS_ARGUMENT_MAIN + body + " return 0; }\n"); rc, out = run(WYVEC, "run", f)
            expect((rc != 0 and want[1:] in out and "rooms" not in out) if want.startswith("!") else (rc == 0 and out == want + "\n"), f"{body}: {rc} {out[:400]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(len(WITH_PART_AS_ARGUMENT))))

LINES_THAT_GROW = '@interface U\n+ (int)all:(Array<Array<String *> *> *)v;\n+ (void)add:(MutableArray<MutableArray<String *> *> *)v;\n+ (MutableArray<MutableArray<String *> *> *)made;\n+ (int)one:(Array<String *> *)r;\n@end\n@implementation U\n+ (int)all:(Array<Array<String *> *> *)v { int t = 0; for (Array<String *> *r in v) { for (String *s in r) { t += (int)s.length; } } return t * 10 + (int)v.count; }\n+ (void)add:(MutableArray<MutableArray<String *> *> *)v { [v addObject:@[@"q"]]; [v[0] addObject:@"zz"]; }\n+ (MutableArray<MutableArray<String *> *> *)made { MutableArray<MutableArray<String *> *> *v = [MutableArray array]; [v addObject:@[@"m", @"n"]]; return v; }\n+ (int)one:(Array<String *> *)r { return (int)r.count; }\n@end\n'
LINES_THAT_GROW_MAIN = 'int main(void) { MutableArray<MutableArray<String *> *> *v = [MutableArray array]; '
WITH_LINES_THAT_GROW = [
    ('[v addObject:[MutableArray array]]; [v[0] addObject:@"a"]; [v[0] addObject:@"bc"]; Log(@"%zu %@ %zu", v[0].count, v[0][1], v.count);', '2 bc 1'),
    ('[v addObject:@[@"a", @"b"]]; [v[0] addObject:@"c"]; Log(@"%@", [v[0] componentsJoinedByString:@"-"]);', 'a-b-c'),
    ('MutableArray<String *> *r = [MutableArray array]; [r addObject:@"a"]; [v addObject:r]; [r addObject:@"b"]; Log(@"%zu %zu", v[0].count, r.count);', '1 2'),
    ('[v addObject:@[@"a", @"b"]]; [v addObject:@[@"c"]]; for (Array<String *> *r in v) { for (String *s in r) { Print(@"%@ ", s); } Print(@"%zu; ", r.count); } Log(@"");', 'a b 2; c 1; '),
    ('[v addObject:@[@"a"]]; [v addObject:@[@"c"]]; for (MutableArray<String *> *r in v) { [r addObject:@"x"]; } Log(@"%zu %@", v[1].count, v[1][1]);', '2 x'),
    ('[v addObject:@[@"a", @"b"]]; for (String *s in v[0]) { Print(@"%@", s); } Log(@"");', 'ab'),
    ('[v addObject:@[@"a", @"b"]]; v[0][1] = @"longer than before"; Log(@"%@", v[0][1]);', 'longer than before'),
    ('[v addObject:@[@"a", @"b"]]; v[0] = @[@"z"]; Log(@"%zu %@", v[0].count, v[0][0]);', '1 z'),
    ('[v addObject:@[@"a"]]; [v addObject:v[0]]; [v[1] addObject:@"b"]; Log(@"%zu %zu", v[0].count, v[1].count);', '1 2'),
    ('[v addObject:@[@"a"]]; [v addObject:@[@"b"]]; [v removeObjectAtIndex:0]; [v[0] removeLastObject]; Log(@"%zu %zu", v.count, v[0].count);', '1 0'),
    ('[v addObject:@[@"a"]]; Array<String *> *r = v[0]; Log(@"%@ %zu", r[0], r.count);', 'a 1'),
    ('[v addObject:@[@"abc"]]; [U add:v]; Log(@"%d %d", [U all:v], [U one:v[0]]);', '62 2'),
    ('MutableArray<MutableArray<String *> *> *w = [U made]; [w[0] addObject:@"o"]; Log(@"%d", [U all:w]);', '31'),
    ('[v addObject:@[@"b", @"a"]]; [v[0] sort]; Log(@"%@", v[0][0]);', 'a'),
    ('[v addObject:@[@"b", @"a"]]; [v.lastObject addObject:@"c"]; Log(@"%@", v.lastObject.lastObject);', 'c'),
    ('[v addObject:@[@"b", @"a"]]; Log(@"%d %d", [v[0] containsObject:@"a"], [v[0] containsObject:@"z"]);', '1 0'),
    ('for (String *l in [@"a b\\nc" componentsSeparatedByString:@"\\n"]) { [v addObject:[[l componentsSeparatedByString:@" "] mutableCopy]]; } Log(@"%zu %@", v.count, v[0][1]);', '2 b'),
    ('Array<Array<String *> *> *w = @[@[@"a", @"b"], @[@"c"]]; Log(@"%d %@", [U all:w], w[1][0]);', '32 c'),
    ('MutableArray<MutableArray<int> *> *n = [MutableArray array]; [n addObject:@[@1, @2]]; [n[0] addObject:3]; Log(@"%zu %d", n[0].count, n[0][2]);', '3 3'),
    ('Array<Array<String *> *> *w = @[@[@"a"]]; [w[0] addObject:@"b"];', '!'),
    ('MutableArray<Array<String *> *> *w = [MutableArray array]; [w addObject:@[@"a"]]; [w[0] addObject:@"b"];', '!does not change'),
    ('[v addObject:@[@"a"]]; Log(@"%@", v[0][3]);', '!run-time checks'),
    ('[v addObject:@[@"a"]]; MutableArray<String *> *r = v[0]; [r addObject:@"b"];', '!mutableCopy'),
    ('[v addObject:@[@"a", @"b"]]; int i = 1; v[i - 1][i] = @"c"; [v[0] removeObjectAtIndex:i - 1]; Log(@"%@", v[0][i - 1]);', 'c'),
]
def lines_that_grow(k):
    """Arrays of arrays of strings that all can grow: their uses, what is refused, and random programs."""
    sys.path.insert(0, str(HERE / "tests")); from random_lines import program
    with tempfile.TemporaryDirectory() as d:
        def one(j):
            (body, want), f = WITH_LINES_THAT_GROW[j], Path(d) / f"g{j}.wyv"; f.write_text(LINES_THAT_GROW + LINES_THAT_GROW_MAIN + body + " return 0; }\n"); rc, out = run(WYVEC, "run", f)
            clean = not any(w in out for w in ("Wyve$", "row$", "Line_", "kValues"))
            expect((rc != 0 and want[1:] in out and clean) if want.startswith("!") else (rc == 0 and out == want + "\n"), f"{body}: {rc} {out[:400]}")
        def by_chance(seed):
            text, want = program(seed); f = Path(d) / f"r{seed}.wyv"; f.write_text(text); rc, out = run(WYVEC, "run", f)
            expect(rc == 0 and out == want, f"seed {seed}: {rc} {out[:600]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(k, len(WITH_LINES_THAT_GROW), CHANCE_PARTS))); list(pool.map(by_chance, range(k, 40, CHANCE_PARTS)))

WAYS_DOWN = """@interface R : Struct
@property MutableArray<int> *i;
@end
@implementation R
@end
@interface P : Struct
@property MutableArray<R> *r;
@end
@implementation P
@end
@interface N : Struct
@property MutableArray<MutableArray<int> *> *r;
@end
@implementation N
@end
"""
WAYS_DOWN_MAIN = """int main(void) { MutableArray<P> *v = [MutableArray array]; MutableArray<N> *n = [MutableArray array]; P p; R r; r.i = @[1, 2]; [p.r addObject:r]; [v addObject:p]; N m; [m.r addObject:@[1, 2]]; [n addObject:m]; """
WAYS_BY_KEY = """MutableDictionary<P> *d = [MutableDictionary dictionary]; d[@"a"] = p; """
WITH_WAYS_DOWN = [
    ('Log(@"%d %zu %zu", n[0].r[0][1], n[0].r.count, n[0].r[0].count);', "2 1 2"),
    ('n[0].r[0][1] = 5; n[0].r[0][0] += 3; n[0].r[0][0] *= 2; Log(@"%d %d", n[0].r[0][1], n[0].r[0][0]);', "5 8"),
    ('n[0].r[0] = @[7, 8, 9]; Log(@"%zu %d", n[0].r[0].count, n[0].r[0][2]);', "3 9"),
    ('[n[0].r addObject:@[7]]; for (Array<int> *s in n[0].r) { Print(@"%d %zu,", s[0], s.count); } Log(@"");', "1 2,7 1,"),
    ('for (int x in n[0].r[0]) { Print(@"%d,", x); } Log(@"");', "1,2,"),
    ('[n[0].r[0] addObject:4]; [n[0].r[0] removeLastObject]; [n[0].r[0] removeLastObject]; Log(@"%zu %d", n[0].r[0].count, n[0].r[0].lastObject);', "1 1"),
    ('v[0].r[0].i = @[7, 8, 9]; Log(@"%zu", v[0].r[0].i.count);', "3"),
    ('for (int x in v[0].r[0].i) { Print(@"%d,", x); } Log(@"");', "1,2,"),
    ('Array<int> *a = v[0].r[0].i; Log(@"%d %zu", a[1], a.count);', "2 2"),
    ('v[0].r[0].i[0] += 4; v[0].r[0].i[0]++; Log(@"%d", v[0].r[0].i[0]);', "6"),
    (WAYS_BY_KEY + '[d[@"a"].r[0].i addObject:9]; d[@"a"].r[0].i[0] = 3; Log(@"%d %d", d[@"a"].r[0].i[2], d[@"a"].r[0].i[0]);', "9 3"),
    ('int k = 0; for (int a = 0; a < 3; a++) { @autoreleasepool { [v[k].r addObject:r]; [v[k].r[a + 1].i addObject:a]; } } Log(@"%zu %d", v[0].r.count, v[0].r[3].i[2]);', "4 2"),
    ('P w = v[0]; w.r[0].i[0] = 50; Log(@"%d %d", v[0].r[0].i[0], w.r[0].i[0]);', "1 50"),
    ('Log(@"%d", v[0].r[0].i[7]);', "!stopped by one of its run-time checks"),
    ('Log(@"%d", [v[0].r[0].i containsObject:2]);', "1"),
    ('[v[0].r[0].i removeObjectAtIndex:0]; [v[0].r[0].i insertObject:6 atIndex:0]; Log(@"%d %d", v[0].r[0].i[0], v[0].r[0].i[1]);', "6 2"),
    (WAYS_BY_KEY + '[d[@"a"].r[0].i removeLastObject]; Log(@"%zu", d[@"a"].r[0].i.count);', "1"),
    (WAYS_BY_KEY + 'd[@"a"].r[0].i = @[4, 5, 6]; Log(@"%zu %d", d[@"a"].r[0].i.count, d[@"a"].r[0].i.lastObject);', "3 6"),
    (WAYS_BY_KEY + '[d[@"a"].r removeObjectAtIndex:0]; Log(@"%zu", d[@"a"].r.count);', "0"),
    (WAYS_BY_KEY + '[d[@"a"].r[0].i removeObjectAtIndex:0]; Log(@"%d", d[@"a"].r[0].i[0]);', "2"),
    (WAYS_BY_KEY + 'for (int x in d[@"a"].r[0].i) { Print(@"%d,", x); } Log(@"");', "1,2,"),
    (WAYS_BY_KEY + 'String *k = @"a"; int j = 0; [d[k].r[j].i insertObject:7 atIndex:1]; Log(@"%d %d %zu", d[k].r[j].i[1], d[k].r[j].i[2], d[k].r[j].i.count);', "7 2 3"),
    (WAYS_BY_KEY + '[d[@"a"].r[0].i addObject:d[@"a"].r[0].i[0]]; Log(@"%d", d[@"a"].r[0].i[2]);', "1"),
    (WAYS_BY_KEY + 'd[@"a"].r[0].i[1] += d[@"a"].r[0].i[1]; Log(@"%d", d[@"a"].r[0].i[1]);', "4"),
    ('int j = 0; [v[j].r[j].i removeObject:1]; Log(@"%zu %d", v[0].r[0].i.count, v[0].r[0].i.firstObject);', "1 2"),
    ('[v[0].r[0].i exchangeObjectAtIndex:0 withObjectAtIndex:1]; [v[0].r[0].i replaceObjectAtIndex:1 withObject:9]; Log(@"%d %d", v[0].r[0].i[0], v[0].r[0].i[1]);', "2 9"),
    ('[v[0].r removeObjectAtIndex:0]; Log(@"%zu", v[0].r.count);', "0"),
    ('[v[0].r insertObject:v[0].r[0] atIndex:0]; [v[0].r[0].i addObject:8]; Log(@"%zu %zu %zu", v[0].r.count, v[0].r[0].i.count, v[0].r[1].i.count);', "2 3 2"),
    ('[n[0].r removeObjectAtIndex:0]; Log(@"%zu", n[0].r.count);', "0"),
    ('[n[0].r[0] removeObjectAtIndex:0]; [n[0].r[0] insertObject:5 atIndex:0]; Log(@"%d %d", n[0].r[0][0], n[0].r[0][1]);', "5 2"),
    ('Log(@"%d", v[0].r.lastObject.i.lastObject);', "2"),
    ('Log(@"%d", v.lastObject.r.lastObject.i[1]);', "2"),
    ('[v[0].r[0].i removeObjectAtIndex:2];', "!stopped by one of its run-time checks"),
    ('[v[0].r[0].i insertObject:4 atIndex:3];', "!stopped by one of its run-time checks"),
    ('Log(@"%d %d", n[0].r.lastObject[0], n[0].r[0].lastObject);', "1 2"),
    ('int i = 0; [v[i].r[i].i removeObjectAtIndex:i]; Log(@"%d", v[0].r[0].i[0]);', "2"),
    ('@autoreleasepool { Array<int> *a = v[0].r[0].i; Print(@"%d", a[0]); } @autoreleasepool { v[0] = p; } Array<int> *a = v[0].r[0].i; Log(@"%d", a[1]);', "12"),
    ('double x = 0.5; [v[0].r[0].i removeObjectAtIndex:x];', "!`x` is double"),
    ('Log(@"%d", v[0].r[0].zz[1]);', "!zz"),
]
def ways_down(k):
    """What is several arrays down, as in `v[0].rows[1].items[2]`: read, changed, gone through, by key, and random programs."""
    sys.path.insert(0, str(HERE / "tests")); from random_ways import program
    with tempfile.TemporaryDirectory() as d:
        def one(j):
            (body, want), f = WITH_WAYS_DOWN[j], Path(d) / f"g{j}.wyv"; f.write_text(WAYS_DOWN + WAYS_DOWN_MAIN + body + " return 0; }\n"); rc, out = run(WYVEC, "run", f)
            expect((rc != 0 and want[1:] in out) if want.startswith("!") else (rc == 0 and out == want + "\n"), f"{body}: {rc} {out[:400]}")
        def by_chance(seed):
            text, want = program(seed); f = Path(d) / f"r{seed}.wyv"; f.write_text(text); rc, out = run(WYVEC, "run", f)
            expect(rc == 0 and out == want, f"seed {seed}: {rc} {out[:600]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(k, len(WITH_WAYS_DOWN), CHANCE_PARTS))); list(pool.map(by_chance, range(k, 40, CHANCE_PARTS)))

CUBES = """@interface Q : Struct
@property MutableArray<MutableArray<MutableArray<int> *> *> *c;
@property MutableArray<MutableArray<int> *> *rows;
@end
@implementation Q
@end
@interface T
+ (int)sum:(Array<Array<Array<int> *> *> *)c;
+ (void)grow:(MutableArray<MutableArray<MutableArray<int> *> *> *)c;
@end
@implementation T
+ (int)sum:(Array<Array<Array<int> *> *> *)c { int s = 0; for (Array<Array<int> *> *q in c) { for (Array<int> *r in q) { for (int x in r) { s += x; } } } return s; }
+ (void)grow:(MutableArray<MutableArray<MutableArray<int> *> *> *)c { [c[0][0] addObject:50]; [c addObject:@[@[7]]]; }
@end
"""
CUBES_MAIN = """int main(void) { MutableArray<MutableArray<MutableArray<int> *> *> *c = [MutableArray array]; MutableArray<MutableArray<int> *> *p = [MutableArray array]; [p addObject:@[1, 2, 3]]; [p addObject:@[4, 5]]; [c addObject:p]; [c addObject:p]; """
CUBES_IN_ELEMENTS = """MutableArray<Q> *v = [MutableArray array]; Q q; [q.c addObject:p]; [v addObject:q]; """
WITH_CUBES = [
    ('Log(@"%zu", c.count);', '2'),
    ('Log(@"%d %zu %zu", c[0][1][0], c[0].count, c[0][1].count);', '4 2 2'),
    ('c[1][0][2] = 9; Log(@"%d %d", c[1][0][2], c[0][0][2]);', '9 3'),
    ('c[1][0][2] += 9; c[1][0][0]++; Log(@"%d %d", c[1][0][2], c[1][0][0]);', '12 2'),
    ('[c[0][1] addObject:7]; Log(@"%zu %d %zu", c[0][1].count, c[0][1][2], c[1][1].count);', '3 7 2'),
    ('[c[0] addObject:@[8]]; Log(@"%zu %d", c[0].count, c[0][2][0]);', '3 8'),
    ('int s = 0; for (MutableArray<MutableArray<int> *> *q in c) { for (MutableArray<int> *r in q) { for (int x in r) { s += x; } } } Log(@"%d", s);', '30'),
    ('int s = 0; for (Array<Array<int> *> *q in c) { for (Array<int> *r in q) { for (int x in r) { s += x; } } } Log(@"%d", s);', '30'),
    ('int s = 0; for (UInteger i = 0; i < c.count; i++) { for (UInteger j = 0; j < c[i].count; j++) { for (UInteger k = 0; k < c[i][j].count; k++) { s += c[i][j][k]; } } } Log(@"%d", s);', '30'),
    ('for (int x in c[0][1]) { Print(@"%d,", x); } Log(@"");', '4,5,'),
    ('c[0][1] = @[6]; Log(@"%zu %d", c[0][1].count, c[0][1][0]);', '1 6'),
    ('c[0] = p; [c[0] removeObjectAtIndex:0]; Log(@"%zu %d", c[0].count, c[0][0][1]);', '1 5'),
    ('[c removeLastObject]; Log(@"%zu", c.count);', '1'),
    ('c[0][0] = c[1][1]; Log(@"%zu", c[0][0].count);', '2'),
    ('c[0] = c[1]; [c addObject:c[0]]; Log(@"%zu %d", c.count, c[2][0][0]);', '3 1'),
    ('[c addObject:@[@[1], @[2, 3]]]; Log(@"%d", c[2][1][1]);', '3'),
    ('Log(@"%d", c[0][1][2]);', '!run-time checks'),
    ('Array<int> *r = c[0][0]; Log(@"%d %zu", r[2], r.count);', '3 3'),
    ('Log(@"%d %d", c.lastObject[0][1], c[0].lastObject[0]);', '2 4'),
    ('Log(@"%d", [T sum:c]);', '30'),
    ('[T grow:c]; Log(@"%zu %d %d", c.count, c[0][0].lastObject, c[2][0][0]);', '3 50 7'),
    ('Q q; [q.c addObject:p]; q.c[0][1][0] = 9; [q.c[0][0] addObject:1]; Log(@"%d %zu %d", q.c[0][1][0], q.c[0][0].count, [T sum:q.c]);', '9 4 21'),
    ('Q q; q.c = c; q.c[0][0][0] = 9; Log(@"%d %d", c[0][0][0], q.c[0][0][0]);', '1 9'),
    ('MutableArray<Q> *v = [MutableArray array]; Q q; [q.c addObject:p]; [v addObject:q]; v[0].c[0][1][1] = 8; Log(@"%d", v[0].c[0][1][1]);', '8'),
    ('Array<Array<Array<int> *> *> *k = c; Log(@"%zu", k[0][1].count);', '2'),
    ('MutableArray<Array<Array<int> *> *> *k = [MutableArray array]; [k addObject:p]; k[0][0][0] = 1;', '!does not change'),
    ('MutableArray<Array<Array<int> *> *> *k = [MutableArray array]; [k addObject:p]; k[0] = @[@[6]]; Log(@"%d", k[0][0][0]);', '6'),
    ('MutableArray<MutableArray<Array<int> *> *> *k = [MutableArray array]; [k addObject:p]; k[0][1] = @[6]; Log(@"%d", k[0][1][0]);', '6'),
    ('MutableArray<MutableArray<Array<int> *> *> *k = [MutableArray array]; [k addObject:p]; k[0][1][0] = 6;', '!does not change'),
    ('MutableArray<MutableArray<Array<int> *> *> *k = [MutableArray array]; [k addObject:p]; [k[0][1] addObject:6];', '!does not change'),
    ('MutableArray<MutableArray<MutableArray<String *> *> *> *k = [MutableArray array]; [k addObject:@[@[@"a", @"b"]]]; [k[0][0] addObject:@"cc"]; k[0][0][0] = @"z"; Log(@"%@%@ %zu", k[0][0][0], k[0][0][2], k[0][0].count);', 'zcc 3'),
    ('MutableArray<MutableArray<MutableArray<MutableArray<int> *> *> *> *h = [MutableArray array]; [h addObject:c]; h[0][1][0][2] = 7; Log(@"%d %zu", h[0][1][0][2], h[0].count);', '!arrays more than three deep'),
    ('Array<Array<Array<int> *> *> *k = @[@[@[1, 2], @[3]], @[@[4]]]; Log(@"%d", [T sum:k]);', '10'),
    ('MutableArray<MutableArray<MutableArray<double> *> *> *k = [MutableArray array]; [k addObject:@[@[0.5]]]; Log(@"%.1f", k[0][0][0]);', '0.5'),
    ('for (MutableArray<MutableArray<int> *> *q in c) { [q addObject:@[1]]; } Log(@"%zu", c[1].count);', '3'),
    ('MutableArray<int> *r = c[0][1]; [r addObject:6]; Log(@"%zu", c[0][1].count);', '3'),
    ('c[0][5][0] = 1;', '!run-time checks'),
    ('[c[0][1] removeObjectAtIndex:0]; [c[0][1] insertObject:3 atIndex:1]; Log(@"%d %d", c[0][1][0], c[0][1][1]);', '5 3'),
    ('Log(@"%d %d", [c[0][1] containsObject:5], c.firstObject.lastObject.firstObject);', '1 4'),
    ('MutableArray<Array<Array<int> *> *> *k = [c mutableCopy]; Log(@"%zu", k.count);', '2'),
    (CUBES_IN_ELEMENTS + '[v[0].c addObject:p]; [v[0].c[1] addObject:@[8]]; [v[0].c[1][0] addObject:9]; Log(@"%zu %zu %d %d", v[0].c.count, v[0].c[1].count, v[0].c[1][0].lastObject, v[0].c[1][2][0]);', '2 3 9 8'),
    (CUBES_IN_ELEMENTS + 'v[0].c[0] = @[@[5]]; Log(@"%zu %d", v[0].c[0].count, v[0].c[0][0][0]);', '1 5'),
    (CUBES_IN_ELEMENTS + 'for (int x in v[0].c[0][1]) { Print(@"%d", x); } Log(@"");', '45'),
    (CUBES_IN_ELEMENTS + 'v[0].c[0][1] = @[5]; v[0].c[0][1][0] += 2; Log(@"%zu %d", v[0].c[0][1].count, v[0].c[0][1][0]);', '1 7'),
    (CUBES_IN_ELEMENTS + 'v[0].c = c; Log(@"%zu", v[0].c.count);', '2'),
    (CUBES_IN_ELEMENTS + 'for (Array<Array<int> *> *r in v[0].c) { for (Array<int> *w in r) { Print(@"%zu,", w.count); } } Log(@"");', '3,2,'),
    # another name for an array in an element, which changes by it
    ('Q q; [q.rows addObject:@[1, 2, 3]]; [q.rows addObject:@[4]]; for (MutableArray<int> *r in q.rows) { Print(@"%zu,", r.count); } Log(@"");', '3,1,'),
    ('Q q; [q.rows addObject:@[1, 2, 3]]; [q.rows addObject:@[4]]; for (MutableArray<int> *r in q.rows) { [r addObject:9]; } Print(@"%zu", q.rows[1].count); Log(@"");', '2'),
    ('Q q; [q.rows addObject:@[1, 2, 3]]; [q.rows addObject:@[4]]; for (MutableArray<int> *r in q.rows) { r[0] = 9; } Print(@"%d", q.rows[1][0]); Log(@"");', '9'),
    ('Q q; [q.rows addObject:@[1, 2, 3]]; [q.rows addObject:@[4]]; MutableArray<int> *r = q.rows[0]; Print(@"%d", r[1]); Log(@"");', '2'),
    ('Q q; [q.rows addObject:@[1, 2, 3]]; [q.rows addObject:@[4]]; MutableArray<int> *r = q.rows[0]; [r addObject:5]; Print(@"%zu", q.rows[0].count); Log(@"");', '4'),
    ('Q q; [q.rows addObject:@[1, 2, 3]]; [q.rows addObject:@[4]]; MutableArray<int> *r = q.rows[0]; [q.rows removeObjectAtIndex:0]; [r addObject:1];', '!taken out further down'),
    ('Q q; [q.rows addObject:@[1, 2, 3]]; [q.rows addObject:@[4]]; int i = 0; MutableArray<int> *r = q.rows[i]; i = 1; [r addObject:7]; Log(@"%d %zu", r.lastObject, q.rows[1].count);', '7 1'),
]
def cubes(k):
    """Arrays of arrays of arrays: their uses, what is refused, and random programs."""
    sys.path.insert(0, str(HERE / "tests")); from random_cubes import program
    with tempfile.TemporaryDirectory() as d:
        def one(j):
            (body, want), f = WITH_CUBES[j], Path(d) / f"g{j}.wyv"; f.write_text(CUBES + CUBES_MAIN + body + " return 0; }\n"); rc, out = run(WYVEC, "run", f)
            clean = not any(w in out for w in ("Wyve$", "row$", "Plane_", "kValues"))
            expect((rc != 0 and want[1:] in out and clean) if want.startswith("!") else (rc == 0 and out == want + "\n"), f"{body}: {rc} {out[:400]}")
        def by_chance(seed):
            text, want = program(seed); f = Path(d) / f"r{seed}.wyv"; f.write_text(text); rc, out = run(WYVEC, "run", f)
            expect(rc == 0 and out == want, f"seed {seed}: {rc} {out[:600]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(k, len(WITH_CUBES), CHANCE_PARTS))); list(pool.map(by_chance, range(k, 40, CHANCE_PARTS)))

NAMES_DOWN = """@interface Q : Struct
@property MutableArray<MutableArray<String *> *> *rows;
@property MutableArray<String *> *names;
@property Array<String *> *kept;
@end
@implementation Q
@end
@interface W : Struct
@property MutableArray<Q> *qs;
@end
@implementation W
@end
@interface T
+ (void)all:(Array<String *> *)xs;
@end
@implementation T
+ (void)all:(Array<String *> *)xs { Log(@"%@", [xs componentsJoinedByString:@"+"]); }
@end
"""
NAMES_DOWN_MAIN = """int main(void) { Q q; [q.names addObject:@"n"]; [q.names addObject:@"m"]; [q.rows addObject:@[@"a", @"b"]]; q.kept = @[@"k"]; W w; [w.qs addObject:q]; MutableArray<W> *v = [MutableArray array]; [v addObject:w]; MutableDictionary<W> *d = [MutableDictionary dictionary]; d[@"x"] = w; int i = 0; """
WITH_NAMES_DOWN = [
    ('Log(@"%@ %zu %@", v[0].qs[0].names[1], v[0].qs[0].names.count, v[0].qs[i].names.lastObject);', 'm 2 m'),
    ('[v[0].qs[0].names addObject:@"o"]; v[0].qs[i].names[0] = @"zz"; [T all:v[0].qs[0].names];', 'zz+m+o'),
    ('[v[0].qs[0].names removeObjectAtIndex:0]; [v[0].qs[0].names insertObject:@"p" atIndex:i]; [T all:v[0].qs[0].names];', 'p+m'),
    ('[v[0].qs[0].rows[0] addObject:@"c"]; v[0].qs[0].rows[0][1] = @"dd"; [T all:v[0].qs[0].rows[0]];', 'a+dd+c'),
    ('[v[0].qs[0].rows addObject:@[@"e"]]; Log(@"%zu %@", v[0].qs[0].rows.count, v[0].qs[0].rows[1][0]);', '2 e'),
    ('for (String *s in v[0].qs[0].rows[0]) { Print(@"%@,", s); } Log(@"");', 'a,b,'),
    ('for (Array<String *> *r in v[0].qs[0].rows) { for (String *s in r) { Print(@"%@,", s); } } Log(@"");', 'a,b,'),
    ('for (String *s in v[0].qs[0].names) { Print(@"%@,", s); } Log(@"");', 'n,m,'),
    ('v[0].qs[0].names = @[@"x", @"y", @"z"]; [T all:v[0].qs[0].names];', 'x+y+z'),
    ('v[0].qs[0].rows[0] = @[@"x"]; [T all:v[0].qs[0].rows[0]];', 'x'),
    ('[d[@"x"].qs[0].names addObject:@"o"]; d[@"x"].qs[0].names[0] = @"zz"; [T all:d[@"x"].qs[0].names];', 'zz+m+o'),
    ('Array<String *> *r = v[0].qs[0].names; [v[0].qs[0].names removeAllObjects]; Log(@"%zu %zu", r.count, v[0].qs[0].names.count);', '2 0'),
    ('Log(@"%d %@ %zu", [v[0].qs[0].names containsObject:@"m"], [v[0].qs[0].names componentsJoinedByString:@"-"], v[0].qs[0].names[1].length);', '1 n-m 1'),
    ('v[0].qs[0].kept[0] = @"z";', '!does not change'),
    ('[v[0].qs[0].kept addObject:@"z"];', '!does not change'),
    ('Log(@"%@", v[0].qs[0].names[9]);', '!run-time checks'),
    ('Q c = v[0].qs[0]; [c.names addObject:@"o"]; Log(@"%zu %zu", c.names.count, v[0].qs[0].names.count);', '3 2'),
    ('v[0].qs[0].names = q.names; [v[0].qs[0].names addObject:@"r"]; Log(@"%zu %zu", v[0].qs[0].names.count, q.names.count);', '3 2'),
    ('if ([v[0].qs[0].names[0] isEqualToString:@"n"]) { Log(@"%@", [v[0].qs[0].names[0] uppercaseString]); }', 'N'),
    ('[v[0].qs[0].names removeObject:@"n"]; [v[0].qs[0].names removeLastObject]; Log(@"%zu", v[0].qs[0].names.count);', '0'),
    ('String *s = v[0].qs[0].rows[0][1]; v[0].qs[0].rows[0][1] = @"q"; Log(@"%@", s);', 'b'),
    ('Log(@"%@ %@", v[0].qs[0].rows.lastObject[0], v[0].qs[0].rows[0].lastObject);', 'a b'),
]
def names_down(k):
    """Arrays of strings several arrays down, and arrays of strings three deep: uses, what is refused, and random programs."""
    sys.path.insert(0, str(HERE / "tests")); from random_cubes import program
    with tempfile.TemporaryDirectory() as d:
        def one(j):
            (body, want), f = WITH_NAMES_DOWN[j], Path(d) / f"g{j}.wyv"; f.write_text(NAMES_DOWN + NAMES_DOWN_MAIN + body + " return 0; }\n"); rc, out = run(WYVEC, "run", f)
            expect((rc != 0 and want[1:] in out) if want.startswith("!") else (rc == 0 and out == want + "\n"), f"{body}: {rc} {out[:400]}")
        def by_chance(seed):
            text, want = program(seed, True); f = Path(d) / f"r{seed}.wyv"; f.write_text(text); rc, out = run(WYVEC, "run", f)
            expect(rc == 0 and out == want, f"seed {seed}: {rc} {out[:600]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(k, len(WITH_NAMES_DOWN), CHANCE_PARTS))); list(pool.map(by_chance, range(k, 24, CHANCE_PARTS)))

DEEP_MESSAGES = """@interface A : Struct
@property MutableArray<int> *xs;
@property int n;
- (void)up;
@end
@implementation A
- (void)up { self.n += 1; [self.xs addObject:self.n]; }
@end
@interface P : Struct
@property A a;
@end
@implementation P
@end
@interface Q : Struct
@property MutableArray<P> *ps;
- (void)all;
@end
@implementation Q
- (void)all { [self.ps[0].a up]; for (UInteger i = 0; i < self.ps.count; i++) { [self.ps[i].a up]; } }
@end
@interface U
+ (void)go:(MutableArray<Q> *)v;
+ (void)key:(MutableDictionary<Q> *)d;
@end
@implementation U
+ (void)go:(MutableArray<Q> *)v { [v[0].ps[0].a up]; [v[0] all]; }
+ (void)key:(MutableDictionary<Q> *)d { [d[@"a"].ps[0].a up]; }
@end
int main(void) { P p; Q q; [q.ps addObject:p]; [q all]; MutableArray<Q> *v = [MutableArray array]; [v addObject:q]; [U go:v]; MutableDictionary<Q> *d = [MutableDictionary dictionary]; d[@"a"] = q; [U key:d]; Log(@"%d %zu %d %zu %d", q.ps[0].a.n, v[0].ps[0].a.xs.count, v[0].ps[0].a.xs[4], d[@"a"].ps[0].a.xs.count, d[@"a"].ps[0].a.n); return 0; }
"""
LENT_ARRAYS = """@interface P : Struct
@property MutableArray<int> *xs;
@property MutableArray<int> *ys;
@property MutableArray<String *> *names;
@property int n;
- (void)put:(int)v to:(MutableArray<int> *)to;
- (void)twice:(int)v;
@end
@interface Q : Struct
@property MutableArray<P> *ps;
@property P one;
@end
@implementation Q
@end
@interface U
+ (void)add:(int)v to:(MutableArray<int> *)xs;
+ (int)pop:(MutableArray<int> *)xs;
+ (void)down:(int)n to:(MutableArray<int> *)xs;
+ (void)from:(MutableArray<int> *)a to:(MutableArray<int> *)b;
+ (void)all:(Array<int> *)a to:(MutableArray<int> *)b;
+ (void)order:(MutableArray<int> *)xs;
+ (void)say:(String *)s in:(MutableArray<String *> *)names;
+ (void)grow:(MutableArray<P> *)ps with:(P)p;
+ (void)bump:(MutableArray<int> *)xs;
@end
@implementation U
+ (void)add:(int)v to:(MutableArray<int> *)xs { [xs addObject:v]; }
+ (int)pop:(MutableArray<int> *)xs { int x = xs.lastObject; [xs removeLastObject]; return x; }
+ (void)down:(int)n to:(MutableArray<int> *)xs { if (n == 0) { return; } [xs addObject:n]; [U down:n - 1 to:xs]; }
+ (void)from:(MutableArray<int> *)a to:(MutableArray<int> *)b { while (a.count > 0) { [b addObject:a.lastObject]; [a removeLastObject]; } }
+ (void)all:(Array<int> *)a to:(MutableArray<int> *)b { for (int x in a) { [b addObject:x]; } }
+ (void)order:(MutableArray<int> *)xs { [xs sort]; }
+ (void)say:(String *)s in:(MutableArray<String *> *)names { [names addObject:s]; names[0] = s; }
+ (void)grow:(MutableArray<P> *)ps with:(P)p { [ps addObject:p]; ps[0].n = 5; }
+ (void)bump:(MutableArray<int> *)xs { for (UInteger i = 0; i < xs.count; i++) { xs[i] += 1; xs[i]++; } for (int x in xs) { Print(@"%d,", x); } }
@end
@implementation P
- (void)put:(int)v to:(MutableArray<int> *)to { [to addObject:v + self.n]; }
- (void)twice:(int)v { [U add:v to:self.xs]; [self put:v to:self.xs]; }
@end
"""
LENT_ARRAYS_MAIN = """int main(void) { P p; p.n = 1; [p.xs addObject:4]; [p.xs addObject:2]; Q q; [q.ps addObject:p]; q.one = p; MutableArray<Q> *v = [MutableArray array]; [v addObject:q]; MutableDictionary<P> *d = [MutableDictionary dictionary]; d[@"a"] = p; int i = 0; """
WITH_LENT_ARRAYS = [
    ('[U add:6 to:p.xs]; Log(@"%zu %d", p.xs.count, p.xs[2]);', '3 6'),
    ('[U add:6 to:q.ps[0].xs]; Log(@"%zu %zu", q.ps[0].xs.count, p.xs.count);', '3 2'),
    ('[U add:6 to:v[0].ps[i].xs]; [U add:7 to:v[i].ps[0].xs]; Log(@"%zu %d", v[0].ps[0].xs.count, v[0].ps[0].xs[3]);', '4 7'),
    ('[U add:6 to:q.one.xs]; Log(@"%zu", q.one.xs.count);', '3'),
    ('[U add:6 to:d[@"a"].xs]; [U add:6 to:d[@"new"].xs]; Log(@"%zu %zu", d[@"a"].xs.count, d[@"new"].xs.count);', '3 1'),
    ('int x = [U pop:p.xs]; Log(@"%d %zu", x, p.xs.count);', '2 1'),
    ('Log(@"%d %d", [U pop:p.xs], [U pop:q.ps[0].xs]); Log(@"%zu", p.xs.count);', '2 2\n1'),
    ('[U down:3 to:p.xs]; Log(@"%zu %d", p.xs.count, p.xs[4]);', '5 1'),
    ('[U from:p.xs to:p.ys]; Log(@"%zu %zu %d", p.xs.count, p.ys.count, p.ys[0]);', '0 2 2'),
    ('[U from:v[0].ps[0].xs to:v[0].ps[0].ys]; Log(@"%zu %zu", v[0].ps[0].xs.count, v[0].ps[0].ys.count);', '0 2'),
    ('P r; [U from:p.xs to:r.xs]; Log(@"%zu %zu", p.xs.count, r.xs.count);', '0 2'),
    ('[U all:p.xs to:p.ys]; [U all:p.xs to:p.xs]; Log(@"%zu %zu", p.xs.count, p.ys.count);', '4 2'),
    ('[U order:p.xs]; Log(@"%d %d", p.xs[0], p.xs[1]);', '2 4'),
    ('[U order:v[0].ps[0].xs]; Log(@"%d %d", v[0].ps[0].xs[0], v[0].ps[0].xs[1]);', '2 4'),
    ('[p twice:9]; Log(@"%zu %d %d", p.xs.count, p.xs[2], p.xs[3]);', '4 9 10'),
    ('[p put:9 to:p.xs]; [p put:9 to:q.ps[0].xs]; Log(@"%zu %zu %d", p.xs.count, q.ps[0].xs.count, q.ps[0].xs[2]);', '3 3 10'),
    ('[p put:9 to:q.one.xs]; Log(@"%zu", q.one.xs.count);', '3'),
    ('[U say:@"z" in:p.names]; [U say:@"y" in:p.names]; Log(@"%@ %@ %zu", p.names[0], p.names[1], p.names.count);', 'y y 2'),
    ('[U say:@"z" in:v[0].ps[0].names]; Log(@"%@", v[0].ps[0].names[0]);', 'z'),
    ('[U grow:q.ps with:p]; Log(@"%zu %d", q.ps.count, q.ps[0].n);', '2 5'),
    ('[U grow:v[0].ps with:p]; Log(@"%zu %d", v[0].ps.count, v[0].ps[0].n);', '2 5'),
    ('[U bump:p.xs]; [U bump:v[0].ps[0].xs]; Log(@"%d", p.xs[0]);', '6,4,6,4,6'),
    ('@autoreleasepool { [U add:6 to:p.xs]; [U add:7 to:v[0].ps[0].xs]; } Log(@"%d %d", p.xs[2], v[0].ps[0].xs[2]);', '6 7'),
    ('[U add:(int)p.xs.count to:p.xs]; Log(@"%d", p.xs[2]);', '2'),
    ('MutableArray<int> *w = [MutableArray array]; [U add:6 to:w]; [U add:6 to:p.xs]; Log(@"%zu %zu", w.count, p.xs.count);', '1 3'),
    ('P c = p; [U add:6 to:c.xs]; Log(@"%zu %zu", c.xs.count, p.xs.count);', '3 2'),
    ('if ([U pop:p.xs] == 2) { Log(@"%zu", p.xs.count); }', '1'),
    ('p.xs = [p.xs copy]; [U from:p.xs to:q.one.ys]; [q.one put:3 to:p.xs]; Log(@"%zu %zu", p.xs.count, q.one.ys.count);', '1 2'),
]
def lent_arrays():
    """An array in a struct for a method that changes it: that one is changed. The random programs are in `ways down`."""
    with tempfile.TemporaryDirectory() as d:
        def one(j):
            (body, want), f = WITH_LENT_ARRAYS[j], Path(d) / f"g{j}.wyv"; f.write_text(LENT_ARRAYS + LENT_ARRAYS_MAIN + body + " return 0; }\n"); rc, out = run(WYVEC, "run", f)
            expect((rc != 0 and want[1:] in out and "$" not in out) if want.startswith("!") else (rc == 0 and out == want + "\n"), f"{body}: {rc} {out[:400]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(len(WITH_LENT_ARRAYS))))
        f = Path(d) / "m.wyv"; f.write_text(DEEP_MESSAGES); rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "2 5 5 3 3\n", out)
        # nothing is copied: a million are added to one of a million
        f.write_text(LENT_ARRAYS + "int main(void) { P p; for (int i = 0; i < 1000000; i++) { [U add:i to:p.xs]; } Log(@\"%zu\", p.xs.count); return 0; }\n"); rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "1000000\n", out)

SORTED_IN_PLACE = """typedef struct { int a; int b; } B;
@interface P : Struct
@property MutableArray<int> *xs;
@property MutableArray<String *> *names;
@property MutableArray<B> *bs;
@property MutableArray<MutableArray<int> *> *rows;
@property Array<int> *kept;
- (void)order;
@end
@implementation P
- (void)order { [self.xs sort]; [self.names sort]; }
@end
"""
SORTED_IN_PLACE_MAIN = """int main(void) { P p; [p.xs addObject:4]; [p.xs addObject:2]; [p.xs addObject:3]; [p.names addObject:@"b"]; [p.names addObject:@"a"]; B b = {1, 2}; [p.bs addObject:b]; b.a = 0; [p.bs addObject:b]; [p.rows addObject:@[9, 8]]; p.kept = @[2, 1]; MutableArray<P> *v = [MutableArray array]; [v addObject:p]; MutableDictionary<P> *d = [MutableDictionary dictionary]; d[@"a"] = p; int i = 0; """
WITH_SORTED_IN_PLACE = [
    ('[p.xs sort]; Log(@"%d %d %d", p.xs[0], p.xs[2], v[0].xs[0]);', '2 4 4'),
    ('[v[0].xs sort]; Log(@"%d %d", v[0].xs[0], p.xs[0]);', '2 4'),
    ('[p.xs sortUsingComparator:^(int a, int b) { return b - a; }]; Log(@"%d %d", p.xs[0], p.xs[2]);', '4 2'),
    ('[p.names sort]; [v[i].names sort]; Log(@"%@ %@", p.names[0], v[0].names[1]);', 'a b'),
    ('[p.bs sortUsingComparator:^(B x, B y) { return x.a - y.a; }]; Log(@"%d", p.bs[0].a);', '0'),
    ('[p.rows[0] sort]; [v[0].rows[0] sort]; Log(@"%d %d", p.rows[0][0], v[0].rows[0][0]);', '8 8'),
    ('[d[@"a"].xs sort]; Log(@"%d", d[@"a"].xs[0]);', '2'),
    ('[p order]; Log(@"%d %@", p.xs[0], p.names[0]);', '2 a'),
    ('[p.kept sort];', '!does not change'),
    ('int s = -1; [p.xs sortUsingComparator:^(int a, int b) { return s * (a - b); }]; Log(@"%d", p.xs[0]);', '4'),
    ('[p.names sortUsingComparator:^(String *a, String *b) { return [b compare:a]; }]; Log(@"%@", p.names[0]);', 'b'),
    ('[v[0].bs sortUsingComparator:^(B x, B y) { return x.a - y.a; }]; Log(@"%d %d", v[0].bs[0].a, p.bs[0].a);', '0 1'),
]
def sorted_in_place():
    """`[p.xs sort]`, by a block too, for each kind of array in a struct, and wherever that is."""
    with tempfile.TemporaryDirectory() as d:
        def one(j):
            (body, want), f = WITH_SORTED_IN_PLACE[j], Path(d) / f"g{j}.wyv"; f.write_text(SORTED_IN_PLACE + SORTED_IN_PLACE_MAIN + body + " return 0; }\n"); rc, out = run(WYVEC, "run", f)
            expect((rc != 0 and want[1:] in out) if want.startswith("!") else (rc == 0 and out == want + "\n"), f"{body}: {rc} {out[:400]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(len(WITH_SORTED_IN_PLACE))))

def exchanged():
    """Two elements of an array of structs change places, and one of the array itself is inserted; and a name in a pool and outside."""
    with tempfile.TemporaryDirectory() as d:
        for field, put, show, said in [("", "", "", ["", "", ""]), ("@property String *s;", 'e.s = [String stringWithFormat:@"n%d", i];', "Print(@\"%@\", e.s);", ["n0", "n1", "n2"]),
                                       ("@property MutableArray<int> *xs;", "[e.xs addObject:i * 10];", 'Print(@"%d", e.xs[0]);', ["0", "10", "20"])]:
            f = Path(d) / "a.wyv"; f.write_text(f"@interface E : Struct\n@property int k;\n{field}\n@end\n@implementation E\n@end\n" + in_main(
                "MutableArray<E> *v = [MutableArray array]; for (int i = 0; i < 3; i++) { @autoreleasepool { E e; e.k = i; " + put + " [v addObject:e]; } } "
                "[v exchangeObjectAtIndex:0 withObjectAtIndex:2]; [v insertObject:v[1] atIndex:0]; for (E e in v) { Print(@\"%d\", e.k); " + show + " }"))
            rc, out = run(WYVEC, "run", f); want = "".join(f"{k}{said[k]}" for k in (1, 2, 1, 0)); expect(rc == 0 and out == want, f"{field}: {rc} {out[:300]}, not {want}")

def reused(part):
    """Strings that are gone make room for others, and one that was taken out before stays what it was: against Python."""
    sys.path.insert(0, str(HERE / "tests")); from random_reuse import program
    with tempfile.TemporaryDirectory() as d:
        for seed in range(part, 48, 4):
            text, want = program(seed); f = Path(d) / f"r{seed}.wyv"; f.write_text(text); rc, out = run(WYVEC, "run", f)
            expect(rc == 0 and out == want, f"seed {seed}: {rc} {out[:600]}")

REUSED = ['names[0] = [String stringWithFormat:@"a name that is number %d", i];', '[names addObject:[String stringWithFormat:@"a name that is number %d", i]]; [names removeObjectAtIndex:0];',
          '[names insertObject:[String stringWithFormat:@"number %d", i] atIndex:0]; [names removeAllObjects]; [names addObject:@"one"];', 'String *s = names[0]; n += s.length; names[0] = [s isEqualToString:@"some text"] ? @"some more text" : @"some text";',
          'd[@"a key"] = i; [d removeObjectForKey:@"a key"]; d[@"another"] = 2; [d removeAllObjects];']
def reused_memory():
    """Two million strings that come and go need no more memory than a thousand."""
    with tempfile.TemporaryDirectory() as d:
        def one(k):
            most = []
            for n in ("1000", "2000000"):
                f, e = Path(d) / f"a{k}_{n}.wyv", Path(d) / f"a{k}_{n}"
                f.write_text('int main(void) { MutableArray<String *> *names = [MutableArray array]; [names addObject:@"first"]; MutableDictionary<int> *d = [MutableDictionary dictionary]; UInteger n = 0; '
                             f"for (int i = 0; i < {n}; i++) {{ @autoreleasepool {{ " + REUSED[k] + ' } } Log(@"%zu %zu", names.count, d.count); return 0; }')
                rc, out = run(WYVEC, "exe", f, "-o", e); expect(rc == 0, (REUSED[k], out))
                status, used, out = most_of(e); expect(status == 0 and out == "1 0\n", (REUSED[k], status, out)); most.append(used)
            expect(most[1] - most[0] < 20, (REUSED[k], f"{most[0]:.0f} and {most[1]:.0f} MB"))
        with concurrent.futures.ThreadPoolExecutor(2) as pool: list(pool.map(one, range(len(REUSED))))
LYING = [("f.xs[4] = 1;", "there is no element 4"), ("Log(@\"%d\", f.xs[9]);", "there is no element 9"), ("int i = 4; f.xs[i] = 1;", 133), ("int i = -1; Log(@\"%d\", f.xs[i]);", 133),
         ("Four g = {{1, 2, 3, 4, 5}, 5};", "has 4 fields, and this gives 5"), ("Out o = {{1, 2, 3}, 5};", "`In` has 2 fields, and this gives 3")]
def lying_arrays():
    """Arrays with a length in a struct: the elements lie in it, and there are no others."""
    rc, out = run(WYVEC, "run", HERE / "tests/lying_arrays.wyv")
    expect(rc == 0 and out == "2 2 3 9 7 14\n013 004 000 000 3 8\n12.0 0 4 3 101 box\n30 4 2.5\n50 8 51 3 32\n7 7 1 14\n", out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"; top = "typedef struct { int xs[4]; int k; } Four;\ntypedef struct { int a, b; } In;\ntypedef struct { In i; int k; } Out;\n"
        for body, says in LYING:
            f.write_text(top + in_main("Four f = {0}; " + body)); rc, out = run(WYVEC, "run", f)
            expect(rc not in (0, 1, 3) if says == 133 else rc == 1 and says in out, (body, rc, out))
        for text, rc, says in [("typedef struct { double m[3][3]; } M;", UNSUPPORTED, "two lengths"), ("typedef struct { int xs[17]; } M;", UNSUPPORTED, "up to 16"), ("typedef struct { String *xs[3]; } M;", UNSUPPORTED, "can be numbers"),
                               ("typedef struct { int xs[0]; } M;", 1, "at least one"), ("typedef struct { int xs[N]; } M;", 1, "constant of this file"), ("@interface M : Struct\n@property int xs[4];\n@end\n@implementation M\n@end", 1, "a property cannot be a C array")]:
            f.write_text(text + "\nint main(void) { return 0; }"); got = run(WYVEC, "check", f); expect(got[0] == rc and says in got[1], (text, got))
tests |= {"arrays that lie in a struct": lying_arrays, "oracle: lying_arrays.wyv": lambda: oracle(HERE / "tests/lying_arrays.wyv")}
tests["strings that make room"] = reused_memory
for k in range(4): tests[f"strings that make room, by chance {k}"] = lambda k=k: reused(k)

def nested_memory():
    """Taking elements out and putting others in needs no more memory the longer it goes on."""
    sys.path.insert(0, str(HERE / "tests")); from random_nested import HEAD
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        text = HEAD + """int main(void) { P p; E a = [U make:3]; for (int i = 0; i < N; i++) { @autoreleasepool {
    [p.es removeAllObjects]; [p.es addObject:a]; [p.es addObject:a]; p.es[1] = a; [p.es removeLastObject]; [p.es insertObject:a atIndex:0]; p.d[@"a"] = a; p.es[0].s = @"abc"; } }
    Log(@"%lu %@", p.es.count, p.es[0].s); return 0; }
"""
        used = []
        for n in ("1000", "200000"):
            f.write_text(text.replace("N;", n + ";")); rc, out = run(WYVEC, "exe", f, "-o", Path(d) / n); expect(rc == 0, out)
            status, most, said = most_of(Path(d) / n); expect(status == 0 and said == "2 abc\n", f"{status} {said}"); used.append(most)
        expect(used[1] < used[0] * 1.5, f"{used}")

def maps_whole():
    rc, out = run(WYVEC, "run", HERE / "tests/maps.wyv"); expect(rc == 0 and out == MAP_SAYS, out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for text, want in [("@interface P : Struct\n@property int k;\n@property MutableDictionary<P> *q;\n@end\n", "which has"),
                           ("@interface P : Struct\n@property int k;\n@property MutableArray<P> *q;\n@end\n", "which has"),
                           ("@interface P : Struct\n@property (strong) MutableDictionary<int> *q;\n@end\n", "would be one dictionary in two structs"),
                           ("@interface P : Struct\n@property MutableDictionary<int> q;\n@end\n", "is written `MutableDictionary<int> *`")]:
            f.write_text(text + in_main("P p = [P new];")); rc, out = run(WYVEC, "check", f); expect(rc != 0 and want in out and "Wyve$" not in out, out)

def maps_by_chance(k):
    sys.path.insert(0, str(HERE / "tests")); from random_maps import program
    with tempfile.TemporaryDirectory() as d:
        def one(seed):
            text, want = program(seed); f = Path(d) / f"r{seed}.wyv"; f.write_text(text); rc, out = run(WYVEC, "run", f)
            expect(rc == 0 and out == want, f"seed {seed}: {rc} {out[:600]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(k, 40, CHANCE_PARTS)))
tests["structs with arrays in arrays as properties, memory"] = nested_memory
tests["structs that change places"] = exchanged
tests |= {"dictionaries as properties": maps_whole, "oracle: maps.wyv": lambda: oracle(HERE / "tests/maps.wyv")}
PARTS_SAYS = "3 4 10 3\n3 6 44\n19 33310 6\n116 3100310 8\n3 4 30 BCD CDJ BC\n"
def changed_for_a_string():
    """A method whose struct is changed only by a method that also gives a string changes it, too, wherever the string goes."""
    head = "@interface T : Struct\n@property MutableArray<int> *xs;\n- (String *)add;\n- (String *)all;\n@end\n@implementation T\n- (String *)add { [self.xs addObject:1]; return @\"ab\"; }\n"
    for body in ("String *a = [self add]; return a;", "MutableString *s = [MutableString string]; [s appendString:[self add]]; return [s copy];", 'return [String stringWithFormat:@"%@", [self add]];',
                 'return [@"" stringByAppendingString:[self add]];', 'if ([self add].length > 5) { return @""; } return @"ab";'):
        with tempfile.TemporaryDirectory() as d:
            f = Path(d) / "a.wyv"; f.write_text(head + "- (String *)all { " + body + ' }\n@end\nint main(void)\n{\n    T t = [T new];\n    Log(@"%@ %zu", [t all], t.xs.count);\n    return 0;\n}\n')
            rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "ab 1\n", (body, rc, out))

def parts():
    rc, out = run(WYVEC, "run", HERE / "tests/parts.wyv"); expect(rc == 0 and out == PARTS_SAYS, out)
    with tempfile.TemporaryDirectory() as d:
        # more bytes than the array has, though there is room after them
        f = Path(d) / "a.wyv"; f.write_text("@interface P : Struct\n@property MutableArray<Byte> *k;\n@end\n" + in_main('P p = [P new]; [p.k addObject:65]; String *s = [String stringWithBytes:p.k length:2]; Log(@"%@", s);'))
        rc, out = run(WYVEC, "run", f); expect(rc != 0 and "run-time checks" in out, out)
tests |= {"structs in self": parts, "changed for a string": changed_for_a_string, "oracle: parts.wyv": lambda: oracle(HERE / "tests/parts.wyv")}
tests |= {"returned arrays": giving_whole, "oracle: giving.wyv": lambda: oracle(HERE / "tests/giving.wyv")}
PASSED_STRUCTS = '5 2 1\n6 3 1\n7 1\n11 3 1 n\n5 3 1\n12 0 2\n54 8 4\n62 100 1\n62 1\n3\n7\n3 1\n3\n7\n3 1\n3 5\n2 1\n8 1\n17 1 1 q 3 n\n4 8 3 1 3\n4 6 4\n2112 3 1\nn!! 3 n 1\n54\n40 4\n8 2\n14 1 2\n44 3 1\n11\n'
def passed_structs():
    """A struct that is passed is the method's own copy, and can be changed, but not a `const` one, nor what a block was made with."""
    rc, out = run(WYVEC, "run", HERE / "tests/passed_structs.wyv"); expect(rc == 0 and out == PASSED_STRUCTS, out)
    text = """@interface A : Struct
@property int n;
@property MutableArray<int> *xs;
- (void)up;
@end
@interface U
+ (int)f:(const A)a;
@end
@implementation A
- (void)up { self.n += 1; }
@end
@implementation U
+ (int)f:(const A)a { BODY return a.n; }
@end
int main(void) { A a = [A new]; MAIN return [U f:a]; }
"""
    copy = "a block gets a copy of `a`"
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "p.wyv"
        for body, main, want in [("a.n = 5;", "", "`a` is `const`"), ("[a up];", "", "`a` is `const`"), ("if (a.n > 0) { [a.xs addObject:1]; }", "", "`a` is `const`"),
                                 ("A b = [A new]; a = b;", "", "`a` is `const`"), ("", "void (^b)(void) = ^{ a.n = 3; }; b();", copy),
                                 ("", "void (^b)(void) = ^{ [a up]; }; b();", copy), ("", "void (^b)(void) = ^{ [a.xs addObject:3]; }; b();", copy)]:
            f.write_text(text.replace("BODY", body).replace("MAIN", main)); rc, out = run(WYVEC, "check", f); expect(rc == REFUSED and want in out, f"{body}{main}: {rc} {out}")

PROGRAMS = {
    'program_lru': '1\n-1 3 c d a\na,c,d 10\n',
    'program_calc': '1 + 2 * 3 => 7.00\n(1 + 2) * 3 => 9.00\n-x * (4 - 1.5) => -5.00\n10 / 4 - 1 => 1.50\n2 * pi => 6.28\n(1 +  => error\n1 2 => error\n',
    'program_routes': 'tokyo 0\nnagoya 350\nosaka 530\nkanazawa 450\nhiroshima 860\n860\n',
    'program_orders': '<Cid: 3 lines, 1220> #big #new\n<Ann: 2 lines, 1160>\n<Bob: 1 lines, 1100>\n<Cid: 3 lines, 610> discount=50% #big #new / 1220\ncup 2\npen 14\n',
    'returns_and_grows': '1 2 4 3\n1 2\n0.5\n1.0\n2 2 2\na!3 b!4 b!\n4 7\n9 8 7 1\n9\n',
    'choices': '256 4100 4100\n1024 256\n12288 20480\n4 4096\n4096 4097 1\n8.0 5 11\n4100 12 1\n1025\n',
    'chosen_elements': '@0\n31\n@1\n41\n@2\n51\n@3\n41\n@4\n51\n@5\n51\n@6\n1\n@7\n1 4 1\n@8\n1 1\n@9\n1\n@10\nw\n@11\n3\n@12\n3\n@13\n3\n@14\n3\n@15\n3 5\n@16\n3.0 0.5\n@17\n3\n@18\n3\n@19\n2 a\n@20\n3 a 2\n',
    'zero_first': '1 0 1\n2 0 0\n0\n',
    'program_copies': '1: 6 7 1\n2: b 2 a 1\n3: 2 1 given a\n4: 2 9 2\n5: 3 2 2\n6: 2 0\n7: 2 3 9 18\n8: 12 2\n9: 5 11 -31\n10: 0 9\n11: 1 45 45 4\n12: 1\n13: 1 77 b copy\n14: 9 3\n15: 1 y 2\n16: b zzzzzz\n',
    'chosen_properties': 'k1.1 k1.1 1\nk2.2 none 2\nk2.2 k2.2!\nk3.3 13, k5.14 24\nk6.25 k3.3 k3.3\nk7.26 26\n',
    'chosen_late': '001 7 1\n010 7 2\n011 6 4\n110 5 6\n0 1 11\nzx\n1\n2 2\nyes\n',
    'same_name_blocks': '@0\n2\n1\n@1\n1\n@2\n7 1\n2\n@3\nq\n4\n8\n@4\nq\n7\n@5\nq\n12\n@6\nq\n3 4\n@7\nq\n3 4\n@8\nq\n3 5 1\n@9\n3\n36\n@10\n3\n5\n@11\n3\n3\n@12\n3\nab1\nab2\n@13\n8\n10\nout 1\n@14\n10\n11\n2\n@15\n5\n2\ns1\n',
    'same_name_words': '@0\nq\n1003\n@1\nq\n10\n@2\nq\n11\n@3\nq\n28\n@4\nq\n1 2\n@5\nq\n1003 1002\n@6\nq\n17\n@7\nq\n5\n@8\nq\n23\n@9\nq\nm 2\nm\n@10\nq\n4 -2\n@11\n1\n4 6\n@12\n1\n7\n@13\n1\n3\n',
    'inside_blocks': '@0\n1\n@1\n3\n@2\n1 2\n@3\n1\n@4\n1 4\n@5\na\n@6\n7\n@7\n2 3\n@8\n1 2\n@9\n1\n@10\n1\n@11\nq\n3\n@12\n2\n@13\nq\n@14\na\n0 a\n@15\na\nb\na-b\n@16\nxy\n@17\n(\n    7,\n    8\n) (\n    5\n) n4\n',
    'field_called_count': 'loop\n5\n6\nset\n9\n2\ncopy\n5 9\nremove\n1 6\ninsert\n3 9 6\npass\n5\n6\ngrow\n3 9\ngive\n9\nc\n9 9\ndict\n1 6\nsort\n6 2\nblock\n0 2 5\n1 2 5\ninner\n6\n1 6\nprop\n1 6\n6\ndeep\n2 9 5\n5\n9\narrs\n1 1 9\n2\nrows\n2\n1\n2 2\nlast\n6\n0\n',
    'field_called_count_text': 'loop\ns0\ns1\nset\nzz\n2\ncopy\ns0 zz\nremove\n1 s1\ninsert\n3 zz s1\npass\ns0\ns1\ngrow\n3 zz\ngive\nzz\nc\nzz zz\ndict\n1 s1\nsort\ns1 2\nblock\n0 2 s0\n1 2 s0\ninner\ns1\n1 s1\nprop\n1 s1\ns1\ndeep\n2 zz s0\ns0\nzz\narrs\n1 1 zz\n2\nrows\n2\n1\n2 2\nlast\ns1\n0\n',
    'field_called_count_array': 'loop\n2:0\n2:1\nset\n1:8\n2\ncopy\n2:0 1:8\nremove\n1 2:1\ninsert\n3 1:8 2:1\npass\n2:0\n2:1\ngrow\n3 1:8\ngive\n1:8\nc\n1:8 1:8\ndict\n1 2:1\nsort\n2:1 2\nblock\n0 2 2:0\n1 2 2:0\ninner\n2:1\n1 2:1\nprop\n1 2:1\n2:1\ndeep\n2 1:8 2:0\n2:0\n1:8\narrs\n1 1 1:8\n2\nrows\n2\n1\n2 2\nlast\n2:1\n0\n',
    'loops_over_renamed': 'view a\nview b\ncount a 1\ncount b 2\nsize 3\nname n\nnumber 7\nkey a\nkey b\n2\nin a block a\nin a block b\n',
    'choices_in_objects': 'ab!\nz!\nAB\nAB\nsay one\nabone ab\nsay AB\nab AB\nabonex 6\n',
    'choices_in_strings': '@0\ncdef\n@1\nab\n@2\nbcd\n@3\n99\n@4\n99\n@5\nef\na\n@6\ncdef\n@7\nc\n@8\nc\n@9\nc\n@10\nC\n@11\n7 2\n@12\nbc\n0\n@13\nbc\nbc\n@14\ny\n@15\nbcd\n@16\ny\n@17\n1\n@18\nab\n',
    'program_bank': '1 0 0\nann has 45 left\ncid: error 1\nbob has 5 left\nfrom ann +30\ntaken -25\n50 in 2 accounts\n',
    'program_words': ' 1|the quick brown.|\n 2|fox jumps over..|\n 3|the lazy dog and|\n 4|runs away.......|\nthe: 2\nand: 1\naway: 1\n1 0 THE slow BROWN\n',
    'program_maze': '7 -1\n  1  2 -1  8\n  2 -1  6  7\n  3  4  5  6\n',
    'program_events': '2 first late\n1.0 first\n1.0 start\n3.0 stop\n3 run, 1 left, now 3.0\n[] 0\n',
    'sent_into_dictionaries': '15 15\n12 12\n12 12\nx! x\n1 7 7\n2 2\n0 1\n3 2\n13 1 2\n13 10\n3 2 1\n1\n1\n3\n1\n11 22\n0\n11\n11\n679 k3 8\n1\n1\n11\nlong 1\n10 15\n',
    'sent_in_blocks': '6 6 9\n1\n2\n',
    'program_shelves': '1 0\nbolt 2\nnut 8\n2 A B 1 2\nnut+3@A bolt+2@A nut+4@A nut+1@B 0\n',
    'program_trie': '1 0 0\ncar cart cat; do dog; 0\n5 9\n',
    'program_stats': '9.375 9.375\n 0 ##\n 5 #\n10 ##\n15 #\n3 4.92 18.0\n',
    'program_shapes': 'circle 12.0, box 6.0, square 16.0 = 34.0\n4 12 26\n',
    'program_json': '{"a":[1,2.5,-3],"b":{"c":null,"d":true},"e":"hi"} 0 9\n[] 0 1\n[1,2] 1 3\n[[],{}] 0 3\n',
    'program_order': 'trousers belt shoes shirt tie jacket\n1 0 4\n2 1 3 8\n',
    'program_settings': 'example.org 80 7 none\n2 line 5: bad line\n8080 0 host,port\n',
    'program_matrix': '1 1; 1 0 | 89 55; 55 34\n0 1 2; 3 4 5 | 0 3; 1 4; 2 5 | 5 14; 14 50\n',
}
def whole_programs():
    """Programs as one would write them in Objective-C, and what they print."""
    def one(p): rc, out = run(WYVEC, "run", HERE / f"tests/{p[0]}.wyv"); expect(rc == 0 and out == p[1], (p[0], rc, out[:500]))
    with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, PROGRAMS.items()))

def sent_there():
    """What must not be sent into a dictionary in a struct, `readonly` by every way of setting it, and `firstObject` and `lastObject` that get a message."""
    text = """@interface A : Struct
@property (readonly) int n;
@property int m;
- (int)get;
- (int)put:(int)k;
- (void)own;
@end
@implementation A
- (int)get { return self.m; }
- (int)put:(int)k { self.m += k; return self.m; }
- (void)own { A p = [A new]; OWN _n = p.n; }
@end
@interface P : Struct
@property MutableArray<String *> *xs;
@property MutableArray<A> *as;
@property MutableDictionary<String *, A> *d;
@property (copy) Dictionary<String *, A> *f;
@end
int main(void) {
    P p = [P new]; MutableArray<String *> *xs = [MutableArray array]; [xs addObject:@"a"]; [p.xs addObject:@"b"]; A a = [A new]; a.m = 4; [p.as addObject:a]; p.f = @{@"k": a};
    MutableArray<P> *ps = [MutableArray array]; [ps addObject:p];
    MAIN
    return 0;
}
"""
    with tempfile.TemporaryDirectory() as d:
        def one(k):
            own, main, want = CASES[k]; f = Path(d) / f"s{k}.wyv"; f.write_text(text.replace("OWN", own).replace("MAIN", main)); rc, out = run(WYVEC, "run", f)
            expect(out == want + "\n" and rc == 0 if want[0] != "!" else rc in (REFUSED, UNSUPPORTED) and want[1:] in out, (own, main, want, out[:400]))
        CASES = [("", '[p.f[@"k"] put:3];', "!this dictionary does not change, and `put:`"), ("", 'BOOL y = p.as.count > 5 && [p.d[@"k"] put:1] > 0;', "!a line of its own"), ("", 'while ([p.d[@"k"] put:1] < 9) { }', "!a line of its own"),
                 ("[self setN:3];", "", "!is `readonly`"), ("self.n = 3;", "", "!is `readonly`"), ("[p setN:3];", "", "!is `readonly`"), ("p.n = 3;", "", "!is `readonly`"), ("_n = 3; [self setM:3];", 'Log(@"ok");', "ok"),
                 ("", 'Log(@"%d", [p.f[@"k"] get]);', "4"), ("", 'Log(@"%d %zu", [p.d[@"no"] get], p.d.count);', "0 0"), ("", 'Log(@"%@ %lu", [xs.firstObject uppercaseString], [xs.lastObject length]);', "A 1"),
                 ("", 'Log(@"%@ %lu", [p.xs.firstObject uppercaseString], [p.xs.lastObject length]);', "B 1"), ("", 'Log(@"%d %d %d", [p.as.lastObject get], [p.as.lastObject put:7], p.as[0].m);', "4 11 11"),
                 ("", 'Log(@"%@ %d %d", [ps.lastObject.xs.firstObject uppercaseString], [ps.firstObject.as.lastObject put:2], p.as[0].m);', "B 6 4"), ("", 'Log(@"%d", [ps[0].as.firstObject put:3]);', "7")]
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, range(len(CASES))))

ANY_NAME = """@interface In : Struct
@property int WORD;
@property String *s;
@end
@interface Mid : Struct
@property int WORD;
@property MutableArray<In> *ins;
@property MutableDictionary<String *, int> *ns;
@property In one;
@end
@interface Top : Struct
@property MutableArray<Mid> *mids;
@property MutableDictionary<String *, Mid> *by;
@property MutableArray<String *> *names;
- (int)sum;
- (void)bump:(int)k;
@end
@implementation Top
- (int)sum { int n = 0; for (Mid m in self.mids) { n += m.WORD; for (In i in m.ins) { n += i.WORD; } n += m.one.WORD; } for (String *k in self.by) { n += self.by[k].WORD + self.by[k].one.WORD; } return n; }
- (void)bump:(int)k { for (UInteger i = 0; i < self.mids.count; i++) { self.mids[i].WORD += k; self.mids[i].one.WORD = k; self.mids[i].ins[0].WORD -= k; } }
@end
int main(void) {
    In a = {1, @"a"}; Mid m = [Mid new]; m.WORD = 10; m.one = a; [m.ins addObject:a]; m.ns[@"x"] = 5;
    Top t = [Top new]; [t.mids addObject:m]; [t.mids addObject:m]; t.by[@"k"] = m; [t.names addObject:@"n"];
    Log(@"%d %d %d %d", t.sum, m.WORD, m.ns[@"x"], m.WORD + m.ns[@"x"]);
    [t bump:3]; Log(@"%d %d %d", [t sum], t.mids[1].WORD, t.mids[1].ins[0].WORD);
    t.by[@"k"].WORD = 7; t.by[@"k"].WORD++; t.by[@"k"].one.WORD = 2; t.by[@"k"].ins[0].WORD += 4;
    Log(@"%d %d %d %zu", t.by[@"k"].WORD, t.by[@"k"].one.WORD, t.by[@"k"].ins[0].WORD, t.by[@"k"].ins.count);
    MutableArray<Mid> *ms = [t.mids mutableCopy]; ms[0].WORD = 1; ms[0].ins[0].WORD = 2; ms[1].one.WORD += 5;
    [ms sortUsingComparator:^ComparisonResult(Mid x, Mid y) { return x.WORD > y.WORD ? OrderedAscending : x.WORD < y.WORD ? OrderedDescending : OrderedSame; }];
    Log(@"%d %d %d %zu", ms[0].WORD, ms[1].WORD, ms[1].ins[0].WORD, ms.count);
    int WORD = 4; m.WORD = WORD; Mid c = {.WORD = WORD + 1}; void (^f)(Mid) = ^(Mid q) { Log(@"%d %d", q.WORD, c.WORD); }; f(m);
    Log(@"%d %d %@ %d", m.WORD, m.ins.firstObject.WORD, m.one.s, [t.names[0] length] > 0 ? t.mids.lastObject.WORD : 0);
    return 0;
}
"""
def named_anyhow():
    """A property may have a name that means something elsewhere, as `count`; and `-=`, `*=` and `--` work as deep as `=` does."""
    with tempfile.TemporaryDirectory() as d:
        def one(w): f = Path(d) / f"{w}.wyv"; f.write_text(ANY_NAME.replace("WORD", w)); rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == '35 10 5 15\n39 13 -2\n8 2 5 1\n13 1 2 2\n4 5\n4 1 a 13\n', (w, rc, out[:400]))
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, ["amount", "count", "length", "value", "items", "at", "bytes", "first", "last", "description", "error", "index"]))
        f = Path(d) / "o.wyv"
        f.write_text("@interface In : Struct\n@property int w;\n@property String *s;\n@end\n@interface Mid : Struct\n@property MutableArray<In> *ins;\n@property MutableArray<int> *ns;\n@end\n" + in_main(
            'In a = {9, @"a"}; Mid m = [Mid new]; [m.ins addObject:a]; [m.ns addObject:9]; MutableArray<Mid> *ms = [MutableArray array]; [ms addObject:m]; '
            'ms[0].ins[0].w -= 2; ms[0].ins[0].w *= 3; ms[0].ins[0].w--; ms[0].ins[0].w |= 8; ms[0].ins[0].w <<= 1; ms[0].ns[0] -= 2; ms[0].ns[0] *= 3; ms[0].ns[0]--; Log(@"%d %d %d", ms[0].ins[0].w, ms[0].ns[0], m.ins[0].w);'))
        rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "56 20 9\n", out)

def several_names():
    """`T *a = …, *b = …;` for dictionaries, sets and strings that change, as for arrays."""
    lines = [("MutableSet<int> *a = [MutableSet set], *b = [MutableSet set]; [b addObject:1]; [a addObject:1];", "count", 2), ("Set<int> *a = [Set setWithArray:@[@1, @4]], *b = [Set setWithArray:@[@2]];", "count", 3),
             ('MutableDictionary<String *, int> *a = [MutableDictionary dictionary], *b = [MutableDictionary dictionary], *c = [a mutableCopy]; b[@"k"] = 1; c[@"k"] = 2; a[@"j"] = (int)c.count;', "count", 2),
             ('Dictionary<String *, int> *a = @{@"k": @1, @"l": @2}, *b = @{@"k": @2};', "count", 3), ('MutableDictionary<String *, MutableArray<int> *> *a = [MutableDictionary dictionary], *b = [MutableDictionary dictionary]; [a[@"k"] addObject:4];', "count", 1),
             ('MutableString *a = [MutableString stringWithFormat:@"%d, %d", 1, 2], *b = [MutableString string]; [b appendString:@"q"];', "length", 5)]
    with tempfile.TemporaryDirectory() as d:
        def one(k): f = Path(d) / f"n{k}.wyv"; l, n, want = lines[k]; f.write_text(in_main(f'{l} Log(@"%lu", a.{n} + b.{n});')); rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == f"{want}\n", (l, rc, out[:400]))
        with concurrent.futures.ThreadPoolExecutor(3) as pool: list(pool.map(one, range(len(lines))))

def copies_into_properties():
    """`c.ts = [m mutableCopy];` for arrays of numbers and of structs, with and without arrays and strings in them, and a block that reads an array that a call returned."""
    types = ["typedef struct { int a; int b; } T;", "@interface T : Struct\n@property String *s;\n@end", "@interface T : Struct\n@property MutableArray<int> *ys;\n@property String *s;\n@end"]
    lines = [("c.ts = [m mutableCopy];", "1 2 0"), ("cs[0].ts = [m mutableCopy]; c = cs[0];", "1 2 1"), ("c.ts = [c.ts mutableCopy]; [c.ts addObject:t]; c.ts = [c.ts mutableCopy];", "1 2 0"),
             ("C e = {.ts = [m mutableCopy], .us = [m copy]}; c = e;", "2 2 0"), ("c.us = m; c.ts = [c.us mutableCopy];", "2 2 0"), ("cs[0].ts = [m mutableCopy]; c.us = [cs[0].ts copy];", "1 2 1")]
    text = """TYPE
@interface C : Struct
@property MutableArray<T> *ts;
@property (copy) Array<T> *us;
@end
@interface U
+ (Array<T> *)f:(MutableArray<T> *)ys;
@end
@implementation U
+ (Array<T> *)f:(MutableArray<T> *)ys { [ys addObject:ys[0]]; return ys; }
@end
@interface M
MAINS
@end
@implementation M
BODIES
@end
int main(void) { CALLS return 0; }
"""
    body = """+ (void)NAME {
    C c = [C new]; MutableArray<C> *cs = [MutableArray array]; [cs addObject:c]; MutableArray<T> *m = [MutableArray array]; T t = [T new]; [m addObject:t];
    LINE [m addObject:t]; Log(@"%zu %zu %zu", c.ts.count + c.us.count, m.count, cs[0].ts.count);
    Array<T> *d = [U f:m]; void (^b)(UInteger) = ^(UInteger i) { T one = d[i]; Log(@"%zu", d.count); }; b(0);
}"""
    text = text.replace("MAINS", "\n".join(f"+ (void)c{k};" for k in range(len(lines)))).replace("CALLS", " ".join(f"[M c{k}];" for k in range(len(lines))))
    text = text.replace("BODIES", "\n".join(body.replace("NAME", f"c{k}").replace("LINE", l[0]) for k, l in enumerate(lines))); want = "".join(l[1] + "\n3\n" for l in lines)
    with tempfile.TemporaryDirectory() as d:
        def one(k): f = Path(d) / f"c{k}.wyv"; f.write_text(text.replace("TYPE", types[k])); rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == want, (types[k], out[:500]))
        with concurrent.futures.ThreadPoolExecutor(3) as pool: list(pool.map(one, range(3)))

tests |= {"whole programs": whole_programs, "messages into dictionaries": sent_there, "properties of any name": named_anyhow, "several names at once": several_names, "copies into properties": copies_into_properties} | {f"oracle: {p}.wyv": (lambda p=p: oracle(HERE / f"tests/{p}.wyv")) for p in PROGRAMS}
tests |= {"structs that are passed": passed_structs, "oracle: passed_structs.wyv": lambda: oracle(HERE / "tests/passed_structs.wyv")}
tests |= {"methods of arrays": lists, "oracle: lists.wyv": lambda: oracle(HERE / "tests/lists.wyv")}
tests |= {"arrays as properties": held, "oracle: held.wyv": lambda: oracle(HERE / "tests/held.wyv")}
tests |= {"arrays that do not change": fixed, "oracle: fixed.wyv": lambda: oracle(HERE / "tests/fixed.wyv")}
tests |= {"rows by number": rows_at, "oracle: rowsat.wyv": lambda: oracle(HERE / "tests/rowsat.wyv"), "totals": totals, "oracle: totals.wyv": lambda: oracle(HERE / "tests/totals.wyv")}
tests["either returns"] = either_returns; tests["the prelude is plain"] = plain_prelude; tests["the prelude is read when it is called"] = late_prelude; tests["auto"] = autos; tests["oracle: auto.wyv"] = lambda: oracle(HERE / "tests/auto.wyv"); tests["names"] = names; tests["oracle: names.wyv"] = lambda: oracle(HERE / "tests/names.wyv"); tests["forms cost nothing"] = forms_cost; tests["clang reads the syntax"] = clang_reads
tests |= {"rows that change": grown_rows, "oracle: growrows.wyv": lambda: oracle(HERE / "tests/growrows.wyv"), "rows": rows, "oracle: rows.wyv": lambda: oracle(HERE / "tests/rows.wyv"), "grids": grids, "oracle: grids.wyv": lambda: oracle(HERE / "tests/grids.wyv")}
tests["a clang that waits"] = early_clang
tests["@available"] = available
tests["structs by CPU"] = structs_by_cpu
tests["small numbers with a sign"] = signed_once
tests["loops that write few fields"] = few_fields
tests["a small recursion is put into itself"] = put_into_itself
tests["small numbers are asked about once for eight rounds"] = asked_once
tests["what is only inside a program is not kept"] = inside_programs
tests["oracle: matrix.wyv without a matrix unit"] = without_sme
tests["oracle: product.wyv without a matrix unit"] = lambda: without_sme("product")
for s in VECTOR_SABOTAGE: tests[f"oracle catches: {s[0]}"] = lambda s=s: vector_catches(*s)
if "sme.mopa" in run(WYVEC, "build", HERE / "tests/matrix.wyv")[1]:
    for s in SME_SABOTAGE:
        tests[f"oracle catches: {s[0]}"] = sabotage(*s, HERE / "tests/matrix.wyv")
    for s in WIDE_SABOTAGE: tests[f"C catches: {s[0]}"] = lambda s=s: scan_catches(*s, name="product")
    for s in PRODUCT_SABOTAGE:
        tests[f"oracle catches: {s[0]}"] = sabotage(*s, HERE / "tests/product.wyv")
else: print("no matrix unit here: its code is not tested")
for s in EVERYDAY_SABOTAGE:
    tests[f"oracle catches: {s[0]}"] = sabotage(*s, HERE / "tests/everyday.wyv")
for s in TYPES_SABOTAGE:
    tests[f"oracle catches: {s[0]}"] = sabotage(*s, HERE / "tests/types.wyv")
for s in STRUCT_SABOTAGE:
    tests[f"oracle catches: {s[0]}"] = sabotage(*s, HERE / "tests/structs.wyv")
for s in METHOD_SABOTAGE[:2]:
    tests[f"oracle catches: {s[0]}"] = sabotage(*s, HERE / "tests/methods.wyv")
for s in COLUMN_SABOTAGE:
    tests[f"oracle catches: {s[0]}"] = sabotage(*s, HERE / "tests/columns.wyv")
tests["returned dictionaries"] = returned_dictionaries
tests["arrays of structs in structs as arguments"] = parts_as_arguments
tests["arrays in structs for methods that change them"] = lent_arrays
tests["arrays in structs, sorted"] = sorted_in_place
for k in range(CHANCE_PARTS):
    tests[f"methods of arrays, by chance {k}"] = lambda k=k: lists_by_chance(k)
    tests[f"returned arrays, uses {k}"] = lambda k=k: giving(k)
    tests[f"dictionaries as properties, uses {k}"] = lambda k=k: maps(k)
    tests[f"arrays of strings as properties, uses {k}"] = lambda k=k: names_in(k)
    tests[f"dictionaries as properties, by chance {k}"] = lambda k=k: maps_by_chance(k)
    tests[f"structs with arrays in arrays as properties, uses {k}"] = lambda k=k: nested(k)
    tests[f"dictionaries of structs as arguments {k}"] = lambda k=k: handed_maps(k)
    tests[f"arrays in structs in dictionaries {k}"] = lambda k=k: groups(k)
    tests[f"dictionaries of arrays {k}"] = lambda k=k: arrays_by_key(k)
    tests[f"arrays of dictionaries {k}"] = lambda k=k: by_key_in_arrays(k)
    tests[f"rows of strings that grow {k}"] = lambda k=k: lines_that_grow(k)
    tests[f"ways down {k}"] = lambda k=k: ways_down(k)
    tests[f"cubes {k}"] = lambda k=k: cubes(k)
    tests[f"names down {k}"] = lambda k=k: names_down(k)
    tests[f"number keys as properties {k}"] = lambda k=k: numbers_in(k)
    tests[f"arrays of arrays as properties, uses {k}"] = lambda k=k: rows_in(k)
    tests[f"arrays of arrays as properties, by chance {k}"] = lambda k=k: rows_by_chance(k)
    tests[f"growing in an inner pool, by chance {k}"] = lambda k=k: pools_by_chance(k)
    tests[f"structs in structs in arrays as properties {k}"] = lambda k=k: deep(k)
    tests[f"structs with arrays in arrays as properties, by chance {k}"] = lambda k=k: nested_by_chance(k)
    tests[f"returned arrays, by chance {k}"] = lambda k=k: giving_by_chance(k)
    tests[f"methods of dictionaries, by chance {k}"] = lambda k=k: keys_by_chance(k)
    tests[f"arrays that grow as properties, by chance {k}"] = lambda k=k: movable_by_chance(k)
    tests[f"arrays as properties, uses {k}"] = lambda k=k: held_uses(k)
    tests[f"arrays as properties, given by methods {k}"] = lambda k=k: held_ways(k)
for k in range(NAMED_PARTS):
    tests[f"strings in structs, by chance {k}"] = lambda k=k: named_by_chance(k)
    tests[f"strings in structs, uses {k}"] = lambda k=k: named_uses(k)
tests["strings in structs that are passed on, memory"] = strings_passed_on
for name in ["structs", "methods"]: tests[f"oracle: {name}.wyv in columns"] = lambda name=name: in_columns(name)
for s in STRING_SABOTAGE:
    tests[f"oracle catches: {s[0]}"] = sabotage(*s, HERE / "tests/strings.wyv")
for name in ["syntax", "bits", "blocks", "sorting", "returning", "nested", "everyday", "types", "structs", "methods", "strings", "flags", "output", "format", "pools", "growing", "scan", "product"]: tests[f"in pieces: {name}.wyv"] = lambda name=name: in_pieces(name)
tests |= {"init": init, "oracle: init.wyv": lambda: oracle(HERE / "tests/init.wyv"), "dictionaries of strings": worded, "oracle: worded.wyv": lambda: oracle(HERE / "tests/worded.wyv"), "counting": counting, "oracle: counting.wyv": lambda: oracle(HERE / "tests/counting.wyv"), "asked": asked, "oracle: asked.wyv": lambda: oracle(HERE / "tests/asked.wyv")}
tests |= {"strings from what grows": handing, "oracle: handing.wyv": lambda: oracle(HERE / "tests/handing.wyv")}
tests |= {"strings stay": staying, "oracle: staying.wyv": lambda: oracle(HERE / "tests/staying.wyv")}
tests |= {"memory without a system": bare_heap, "a Cortex-M": cortex_m, "a small operating system": small_os, "a RISC-V": risc_v}
tests |= {"in pieces: matrix.wyv": products_in_pieces, "in pieces: a program": program_in_pieces, "headers": headers, "headers agree": headers_agree, "clang diagnostics": clang_diagnostics, "xcode project": xcode_project, "clangd": clangd_reads, "devices": devices, "debugger": debugger, "pieces kept": kept_pieces, "several files": several_files, "wrong imports": wrong_imports, "packages": packages, "wrong packages": wrong_packages, "fetching": fetching, "fetching: what it can do": fetching_tells, "fetching watches": fetching_watches}
for how, broken_ones in ("steps", SCAN_SABOTAGE), ("masked", MASKED_SABOTAGE):
    for s in broken_ones: tests[f"C catches: {s[0]}"] = lambda s=s, how=how: scan_catches(*s, env={"WYVE_SCAN": how})
    for name in "scan", "compare", "strings": tests[f"as in C: {name}.wyv, scanned by {how}"] = lambda name=name, how=how: as_in_c(name, {"WYVE_SCAN": how})
for s in OUTPUT_SABOTAGE:
    tests[f"oracle catches: {s[0]}"] = sabotage(*s, HERE / "tests/output.wyv")
for s in FLAG_SABOTAGE:
    tests[f"oracle catches: {s[0]}"] = sabotage(*s, HERE / "tests/flags.wyv")
for s in POOL_SABOTAGE:
    tests[f"oracle catches: {s[0]}"] = sabotage(*s, HERE / "tests/pools.wyv")
for s in GROW_SABOTAGE:
    tests[f"oracle catches: {s[0]}"] = sabotage(*s, HERE / "tests/growing.wyv")
for s in FAST_SABOTAGE:
    tests[f"oracle catches: {s[0]}"] = sabotage(*s, HERE / "tests/fast.wyv")
for s in SLICE_SABOTAGE:
    tests[f"oracle catches: {s[0]}"] = sabotage(*s[:3], HERE / f"tests/{s[3]}.wyv")
for p in [*sorted(EX.glob("*.wyv")), *sorted(EX.glob("invalid/*.wyv"))]:
    tests[f"example: {p.relative_to(EX)}"] = lambda p=p: example(p)


def quick_builds():
    """What `run` makes, and `exe --quick`, prints what the fast one does, stops where it does, and has one form of each loop."""
    files = [f for d in ("tests", "examples") for f in sorted((HERE / d).glob("*.wyv")) if "int main(void)" in f.read_text()]
    def one(f):
        # some print bytes that are no text
        a, b = [subprocess.run([WYVEC, "run", f, *how], capture_output=True, stdin=subprocess.DEVNULL, timeout=100) for how in (["--release"], [])]
        expect((a.returncode, a.stdout, a.stderr) == (b.returncode, b.stdout, b.stderr), (f.name, a.returncode, b.returncode, a.stdout[-200:], b.stdout[-200:], b.stderr[-200:]))
    with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, files))
    expect(len(files) > 50, len(files))
    with tempfile.TemporaryDirectory() as d:
        f, e = Path(d) / "a.wyv", Path(d) / "a"
        f.write_text("int main(void) { MutableArray<int> *xs = [MutableArray array]; [xs addObject:1]; int i = (int)xs.count + 2; Log(@\"%d\", xs[i]); return 0; }\n")
        for how in (["--quick"], []):
            rc, out = run(WYVEC, "exe", f, *how, "-o", e); expect(rc == 0, out); expect(run(e)[0] != 0, how)
        rc, out = run(WYVEC, "run", f, "--quick"); expect(rc in (132, 133) and "run-time checks" in out, (rc, out))
        rc, out = run(WYVEC, "check", f, "--release"); expect(rc == 2 and "usage" in out, (rc, out))
tests["quick builds"] = quick_builds

def counting_by_choice():
    """`if ([all has:x]) { n += 1; }` counts right, stops where the number is full, and has no jump that the processor has to guess."""
    top = """@interface F
+ (int)count:(Array<int> *)xs of:(Set<int> *)all from:(int)n;
+ (Int64)less:(Array<int> *)xs of:(Set<int> *)all;
+ (int)texts:(Array<String *> *)xs as:(String *)s;
@end
@implementation F
+ (int)count:(Array<int> *)xs of:(Set<int> *)all from:(int)n { for (int x in xs) { if ([all containsObject:x]) { n += 3; } } return n; }
+ (Int64)less:(Array<int> *)xs of:(Set<int> *)all { Int64 n = 0; for (int x in xs) { BOOL has = [all containsObject:x]; if (has) { n += -2; } if (!has) { n += 1; } } return n; }
+ (int)texts:(Array<String *> *)xs as:(String *)s { int n = 0; for (String *x in xs) { if ([x isEqualToString:s]) { n++; } else { n += 100; } if ([x hasPrefix:s]) { n += 10000; } } return n; }
@end
int main(void)
{
    @autoreleasepool {
        Array<int> *xs = @[@1, @2, @3, @4, @5, @6, @7]; Set<int> *all = [Set setWithObjects:2, 4, 6, 9, nil]; Array<String *> *ss = @[@"a", @"ab", @"b", @"a"];
        Log(@"%d %lld %d", [F count:xs of:all from:5], [F less:xs of:all], [F texts:ss as:@"a"]);
        Log(@"%d", [F count:xs of:all from:2147483638]);
        Log(@"%d", [F count:xs of:all from:2147483639]);
    }
    return 0;
}
"""
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"; f.write_text(top)
        for how in ([], ["--quick"]):
            rc, out = run(WYVEC, "run", f, *how); expect(rc in (132, 133) and out.startswith("14 -2 30202\n2147483647\nwyvec: "), (rc, out))
        rc, ir = run(WYVEC, "build", f); expect(rc == 0, ir)
        body = re.search(r"^define [^\n]*@F_count_.*?^}", ir, re.S | re.M)[0]; expect(".counts" in body, body)
tests["counting by choice"] = counting_by_choice

def property_wholes():
    """A range, or all of some, taken out of an array that is a property, and another put in its place."""
    rc, out = run(WYVEC, "run", HERE / "tests/property_wholes.wyv")
    expect(rc == 0 and out == "1 4 5 n2 n3 n4 n5 1 2 3 \n1 2 3 4 5 n1 n2 n3 n4 n5 1 2 3 4 5 \n1 5 n2 n4 1 2 3 \n4 9 7 x y 1 2 3 \nx y 1 2 3 \n1 2 3 4 5 n1 n2 n3 n4 n5 1 2 3 4 5 \n", out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for body, says in (("[b.xs removeObjectsInRange:MakeRange(1, 1)];", "run-time checks"), ("[b.ys removeObjectsInRange:MakeRange(0, 1)];", "does not change")):
            f.write_text("@interface B : Struct\n@property MutableArray<int> *xs;\n@property Array<int> *ys;\n@end\n" + in_main("B b = [B new]; [b.xs addObject:1]; " + body)); rc, out = run(WYVEC, "run", f)
            expect(rc != 0 and says in out, (rc, out))
def choices_in_order():
    rc, out = run(WYVEC, "run", HERE / "tests/choices_in_order.wyv")
    want = "one two 6\n1 2 12\n1 2 12\n305 8\n901\na b b 2\np 1 5 15\nl r lr\n"
    return None if (rc, out) == (0, want) else f"exit {rc}: {out}"


tests["choices as arguments, in order"] = choices_in_order


def one_name():
    """variables of different kinds with one name"""
    want = f"20 3\n2 {(3 << 6 | 1) << 6 | 2} 4 5\n{3 + 50 + 300 + 1500} {3 + 60 + 700 + 8000} 34\n"
    for how in ("--quick", "--release"):
        rc, out = run(*([WYVEC, "run", HERE / "tests/one_name.wyv"] if how == "--release" else ["env", WYVEC, "run", HERE / "tests/one_name.wyv"]))
        expect((rc, out) == (0, want), (how, rc, out))
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        f.write_text("typedef struct { int a; } V;\n@interface T\n+ (int)f:(int)n;\n@end\n@implementation T\n"
                     "+ (int)f:(int)n { { int x = 1; n += x; } { V x = {1}; n += x.b; } return n; }\n@end\nint main(void) { return [T f:1]; }\n")
        rc, out = run(WYVEC, "check", f)
        expect(rc != 0 and "`x.b`" in out and "$" not in out, (rc, out))


tests["one name for variables of different kinds"] = one_name


def unused_arrays():
    """a method gets the arrays of its object that it reads, itself or through others"""
    f = HERE / "tests/unused_arrays.wyv"
    rc, out = run(WYVEC, "run", f); expect((rc, out) == (0, "3 7 4 -1 6\n17.5 17\n"), (rc, out))
    with tempfile.TemporaryDirectory() as d:
        ll = Path(d) / "a.ll"
        rc, out = run(WYVEC, "build", f, "-o", ll); expect(rc == 0, out)
        ir = ll.read_text()
    for name, gets in (("first", {"int"}), ("through_", {"int"}), ("even_", {"Byte"}), ("odd_", {"Byte"}), ("none_", set()), ("all", {"int", "Byte", "double"})):
        head = re.search(rf"^define .*@Three__{name}\((.*?)\) nounwind", ir, re.M)
        expect(head, name)
        expect({x for x in ("int", "Byte", "double") if re.search(rf"rooms_\S*{x}\.", head[1])} == gets, (name, head[1]))
    # what C passes to a library does not depend on what a method does inside
    with tempfile.TemporaryDirectory() as d:
        lib, h = Path(d) / "a.wyv", Path(d) / "a.h"; heads = []
        for inside in ("return self.xs[0];", "return (int)self.zs[0];", "return 1;"):
            lib.write_text("@interface T : Struct\n@property MutableArray<int> *xs;\n@property MutableArray<Byte> *zs;\n- (int)f;\n@end\n"
                           "@implementation T\n- (int)f { " + inside + " }\n@end\n")
            rc, out = run(WYVEC, "header", lib, "-o", h); expect(rc == 0, out)
            heads.append(h.read_text())
    expect(len(set(heads)) == 1 and "_rooms_int" in heads[0], heads)



tests["arrays that a method does not read"] = unused_arrays
tests["oracle: unused_arrays.wyv"] = lambda: oracle(HERE / "tests/unused_arrays.wyv")
def with_objects():
    """`arrayWithObject:`, `setWithObjects:` and their like"""
    for how in ("--quick", "--release"):
        rc, out = run(*([WYVEC, "run", HERE / "tests/with_objects.wyv"] if how == "--release" else ["env", WYVEC, "run", HERE / "tests/with_objects.wyv"]))
        expect((rc, out) == (0, "2 4 c 3 7\n3 40 1 4 2 n\n30 50 3\n1 2 1 0\n7 1\n"), (how, rc, out))
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for line, says in (("Array<int> *a = [Array arrayWithObjects:1, 2];", "and then `nil`"), ("Array<int> *b = [Array arrayWithObject:1]; MutableArray<int> *a = [MutableArray arrayWithObjectx:3];", "expected `[MutableArray<int> array]`"), ("Set<int> *a = [Set setWithObjects:1];", "and then `nil`"),
                           ("Array<int> *a = [Array arrayWithObject:@\"x\"];", "error")):
            f.write_text("int main(void)\n{\n    " + line + "\n    return 0;\n}\n")
            rc, out = run(WYVEC, "check", f)
            expect(rc != 0 and says in out and "$" not in out and "3" in out, (line, rc, out))


tests["arrays and sets with these objects"] = with_objects


def given_again():
    """`cur = next;` and `row = [MutableArray array];`, and where somebody else holds one of the two"""
    want = '0 1 2\n5 3\n3 yy\na b\n1 4\n3 2 1\n1 2\n2 1 9\n1 0 7\n2 4\n1 2 3\n2 a b 1 c\n1 n 7 1 2\n2 1 8 2\n'
    for how in ("--quick", "--release"):
        rc, out = run(*([WYVEC, "run", HERE / "tests/given_again.wyv"] if how == "--release" else ["env", WYVEC, "run", HERE / "tests/given_again.wyv"]))
        expect((rc, out) == (0, want), (how, rc, out))
    make, s = "[U make:2]", "MutableArray<int> *s = [@[1] mutableCopy]; "
    wrong = [
        (s + f"MutableArray<int> *u = s; s = {make};", "it has another name"), (s + f"MutableArray<int> *u = {make}; s = u; [u addObject:3];", "take a copy, `s = [u mutableCopy];`"),
        (s + f"MutableArray<int> *u = {make}; for (int i = 0; i < 2; i++) {{ s = u; }}", "take a copy"), (s + f"for (int x in s) {{ s = {make}; }}", "a loop goes through `s`"),
        (s + f"for (int x in s) s = {make};", "a loop goes through `s`"), (s + f'void (^b)(void) = ^{{ Log(@"%d", s[0]); }}; s = {make}; b();', "a block uses it"),
        (s + f"int *p = &s[0]; s = {make};", "there is a pointer to it"), (s + f"Array<int> *w = [s subarrayWithRange:MakeRange(0, 1)]; s = {make};", "a part of it has one"),
        (s + f"int c = 1; s = c > 0 ? {make} : {make};", "by an `if`"), (s + f"for (int i = 0; i < 3; s = {make}) {{ i++; }}", "by a line of its own"),
        ("Array<int> *s = @[1]; s = @[2];", "make `s` a `MutableArray`"), ("P p = [P new]; " + s + "s = p.xs;", "take a copy, `s = [p.xs mutableCopy];`"),
    ]
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        head = ("@interface P : Struct\n@property MutableArray<int> *xs;\n@end\n@interface U\n+ (MutableArray<int> *)make:(int)n;\n+ (void)change:(MutableArray<int> *)a;\n@end\n@implementation U\n"
                "+ (MutableArray<int> *)make:(int)n { return [@[n] mutableCopy]; }\n+ (void)change:(MutableArray<int> *)a { GIVE }\n@end\nint main(void)\n{\n    LINE\n    return 0;\n}\n")
        for give, line, says in [("[a addObject:1];", l, w) for l, w in wrong] + [("a = [U make:1];", "", "`a` was passed")]:
            f.write_text(head.replace("GIVE", give).replace("LINE", line))
            rc, out = run(WYVEC, "check", f)
            expect(rc != 0 and says in out and "$" not in out, (line, rc, out))


tests["variables given another array"] = given_again

def loop_without_type():
    """What stands before the `*` in `for (T *x in xs)` is a word."""
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for of in ("[", "3", "@\"a\""):
            f.write_text("int main(void)\n{\n    Array<int> *xs = @[1, 2];\n    for (" + of + " *n in xs) { Log(@\"x\"); }\n    return 0;\n}\n"); rc, out = run(WYVEC, "check", f); expect(rc != 0 and "expected" in out and ":4" in out, (of, rc, out))
tests["loops without a type"] = loop_without_type


def in_braces():
    """arrays of strings and dictionaries in the braces of a struct"""
    want = 'a 3 b\na a 1 2\n2 1\n2 1\nx s 2\nv 4 0\nw 1\nk9 1\nx\nx\nx\nx\nx s\n2\n2\n3 z\n'
    for how in ("--quick", "--release"):
        rc, out = run(*([WYVEC, "run", HERE / "tests/braces.wyv"] if how == "--release" else ["env", WYVEC, "run", HERE / "tests/braces.wyv"]))
        expect((rc, out) == (0, want), (how, rc, out))


tests["arrays of strings in braces"] = in_braces


def set_properties():
    """sets as properties, and what they do not have"""
    # also where the file has no array and no dictionary
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "only.wyv"; f.write_text('@interface T : Struct\n@property MutableSet<String *> *seen;\n@end\n@implementation T\n@end\nint main(void)\n{\n    T t = [T new]; [t.seen addObject:@"a"];\n    Log(@"%d %zu", [t.seen containsObject:@"a"], t.seen.count);\n    return 0;\n}\n')
        rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == "1 1\n", (rc, out))
    want = '2 1 0 1\n1 0 1\n2 3\na b\nb 2\n7\n2 1 5\n2 1\n1 2 3\n22 12\n1 0\n1 2 0\n0 3\n50 1 0\n1 0 1 7\n0 1\n2 1\n'
    for how in ("--quick", "--release"):
        rc, out = run(*([WYVEC, "run", HERE / "tests/set_properties.wyv"] if how == "--release" else ["env", WYVEC, "run", HERE / "tests/set_properties.wyv"]))
        expect((rc, out) == (0, want), (how, rc, out))
    head = "@interface R : Struct\n@property MutableSet<String *> *names;\n@property MutableSet<int> *nums;\n@property Set<int> *few;\n@property MutableDictionary<String *, BOOL> *d;\n@end\nint main(void)\n{\n    R r = [R new];\n    LINE\n    return 0;\n}\n"
    wrong = [("[r.few addObject:1];", "make the property a `MutableSet`"), ("[r.names unionSet:r.names];", "a set of a struct as an argument"), ('r.names[@"a"] = YES;', "`addObject:` puts something into it"),
             ('Log(@"%@", r.names);', "`MutableSet<String *>`"), ("[r.names addObject:3];", "must be a string"), ("[r.nums sort];", "there is no `sort`"), ('[r.d addObject:@"a"];', "there is no `addObject:`"),
             ("MutableSet<int> *s = r.nums; [s addObject:1];", "take a copy")]
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for line, says in wrong:
            f.write_text(head.replace("LINE", line)); rc, out = run(WYVEC, "check", f)
            expect(rc != 0 and says in out and "$" not in out and "Member_" not in out, (line, rc, out))


tests["sets as properties"] = set_properties


def one_lookup():
    """a key is looked for once in a statement, unless the dictionary may be another one by then"""
    want = '3 30\n0 3 30\n33\n10 1 0\n20 1 20\n7 70 12\n1 2 2 1\n0 1\n3 1 6 1\n5 1\n4 0\n<1><2><2>11 <2>\na1 b2 \n'
    for how in ("--quick", "--release"):
        rc, out = run(*([WYVEC, "run", HERE / "tests/one_lookup.wyv"] if how == "--release" else ["env", WYVEC, "run", HERE / "tests/one_lookup.wyv"]))
        expect((rc, out) == (0, want), (how, rc, out))
    head = ("@interface In : Struct\n@property int k;\n@property MutableArray<int> *xs;\n@end\n@interface Out : Struct\n@property MutableArray<In> *ins;\n@end\n"
            "@interface U\n+ (int)change:(MutableDictionary<Out> *)d;\n@end\n@implementation U\n+ (int)change:(MutableDictionary<Out> *)d { [d removeAllObjects]; return 1; }\n@end\n"
            "int main(void)\n{\n    MutableDictionary<Out> *d = [MutableDictionary dictionary];\n    LINE\n    return 0;\n}\n")
    with tempfile.TemporaryDirectory() as d:
        f, ll = Path(d) / "a.wyv", Path(d) / "a.ll"
        # what finds the element says where the struct is up to 81 times
        for line, most in (('int x = d[@"a"].ins[0].k; Log(@"%d", x);', 1), ('Log(@"%d %d %d", d[@"a"].ins[1].xs.firstObject, d[@"a"].ins[1].xs.lastObject, [d[@"a"].ins[1].xs containsObject:4]);', 1),
                           ('Log(@"%d %d", d[@"a"].ins[1].k, d[@"b"].ins[1].k);', 2), ('d[@"a"].ins[1].xs[0] = d[@"b"].ins[1].xs[2];', 3)):
            f.write_text(head.replace("LINE", line)); rc, out = run(WYVEC, "build", f, "-o", ll); expect(rc == 0, out)
            main = ll.read_text().split("@WYVProgram_main(")[1].split("\n}\n")[0]
            found = len(re.findall(r"call [^\n]*Table_find_keys", main)); expect(1 <= found <= most, (line, found))
        f.write_text(head.replace("LINE", 'Log(@"%d %d", [U change:d], d[@"a"].ins[0].k);')); rc, out = run(WYVEC, "build", f, "-o", ll); expect(rc == 0, out)
        main = ll.read_text().split("@WYVProgram_main(")[1].split("\n}\n")[0]
        expect(main.index("@U_change_(") < main.index("Table_find_keys"), "asked before the dictionary changed")


tests["a key is looked for once"] = one_lookup

def kinds_by_chance(k):
    sys.path.insert(0, str(HERE / "tests")); from random_kinds import program
    with tempfile.TemporaryDirectory() as d:
        text, want = program(k); f = Path(d) / "a.wyv"; f.write_text(text); rc, out = run(WYVEC, "run", f); expect(rc == 0 and out == want, f"{rc} {out[:600]}")
for k in range(4): tests[f"one name for several kinds, by chance {k}"] = lambda k=k: kinds_by_chance(k)
def pairs_of_kinds():
    """Each kind of variable after each other one, by the same name, in blocks and in pools."""
    sys.path.insert(0, str(HERE / "tests")); from random_kinds import KINDS, pair
    with tempfile.TemporaryDirectory() as d:
        def one(job):
            n, (a, b, how) = job; f = Path(d) / f"{n}.wyv"
            for seed in range(3): f.write_text(pair(a, b, how, seed)); rc, out = run(WYVEC, "check", f); expect(rc == 0, f"{a}, then {b}, {how} {seed}: {out[:300]}")
        with concurrent.futures.ThreadPoolExecutor(4) as pool: list(pool.map(one, enumerate((a, b, how) for how in ("{", "@autoreleasepool {") for a in KINDS for b in KINDS)))
tests["one name for two kinds, all pairs"] = pairs_of_kinds
tests |= {"arrays in properties as a whole": property_wholes, "oracle: property_wholes.wyv": lambda: oracle(HERE / "tests/property_wholes.wyv")}

RESULT_OBJECTS = '@interface Node : Object\n@property int key;\n@property (strong) Node *left;\n@property (weak) Node *up;\n@end\n@implementation Node\n@end\n@interface Other : Object\n@property int k;\n@end\n@implementation Other\n@end\n@interface U\n+ (Result<Node *> *)make:(int)k;\n+ (Result<Node *> *)churn:(int)k;\n+ (Result<Node *> *)pool:(int)k;\n+ (int)drain:(int)k;\n+ (int)two:(Result<Node *> *)r and:(int)k;\n@end\n@implementation U\n+ (Result<Node *> *)make:(int)k { if (k < 0) { return [Result error:NotFound]; } Node *n = [[Node alloc] init]; n.key = k; return [Result value:n]; }\n+ (Result<Node *> *)churn:(int)k { int s = [U drain:k]; return [U make:s]; }\n+ (Result<Node *> *)pool:(int)k { return [U make:k]; }\n+ (int)drain:(int)k { int s = 0; @autoreleasepool { for (int i = 0; i < 50; i++) { Node *n = [[Node alloc] init]; n.key = 1000 + i; s += n.key > 0 ? 0 : 1; } } return s + k; }\n+ (int)two:(Result<Node *> *)r and:(int)k { int d = [U drain:k]; return r.ok ? r.value.key + d : d; }\n@end\n'
def result_objects():
    """A result with an object in it, which stays as long as somebody can look at it."""
    want = "7 3 4\ntop 3\n0 1 3\n50 8\n1\n6 -1\n50 9\n1\n7 1 99\n7 6\n8\n0 1\n0\n1\n7\n9 6\n499500 999\n5\n4\n6\n"
    rc, out = run(WYVEC, "run", HERE / "tests/result_objects.wyv"); expect((rc, out) == (0, want), (rc, out))
    wrong = [
        ('Result<Node *> *r = [U make:4]; Log(@"%d", r.value.key);', '`r` may have no value here'),
        ('Result<Node *> *r = [U make:4]; if (r.ok) { r = [U make:5]; Log(@"%d", r.value.key); }', '`r` may have no value here'),
        ('Result<Node *> *r = [U make:4]; if (r.ok) { Other *o = r.value; Log(@"%d", o.k); }', 'this is a `Node`, and not a `Other`'),
        ('Node *n = [[U make:4] valueOr:[[Other alloc] init]]; Log(@"%d", n.key);', 'this is a `Other`, and not a `Node`'),
        ('[U make:4];', 'a result that nobody looks at'),
        ('Result<Node *> *r = [U make:4]; if (r.ok) { r.value = nil; }', 'a result does not change'),
        ('Result<Node *> *r = [U make:4]; if (r.ok) { Log(@"%d", r.value.nothing); }', '`Node` has no property `nothing`'),
        ('Log(@"%d", [U two:[U make:5] and:[U drain:2]]);', 'beside a result without a name'),
        ('Result<Node *> *r = [Result value:3]; if (r.ok) { Log(@"x"); }', 'this is no `Node`'),
    ]
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for line, says in wrong:
            f.write_text(RESULT_OBJECTS + "int main(void)\n{\n    " + line + "\n    return 0;\n}\n"); rc, out = run(WYVEC, "check", f)
            expect(rc != 0 and says in out and "$" not in out, (line, rc, out))
tests["results with objects"] = result_objects

# What Wyve cannot use in WASI yet: tasks that wait
NOT_IN_WASI = {"nanosleep"}
# These are about whole numbers that a `UInteger` or an `Integer` of 32 bits cannot be
NOT_IN_32_BITS = {"asked", "counting", "foreign", "integers", "output", "returning", "slices"}
# And these say what the largest `Integer` is
SAYS_THE_LARGEST = {"foundation", "results"}
RUN_WASI = """const { WASI } = require("wasi"), [file, ...args] = process.argv.slice(1);
const w = new WASI({ version: "preview1", args: ["p", ...args], env: process.env, preopens: { ".": "." } });
WebAssembly.instantiate(require("fs").readFileSync(file), w.getImportObject())
    .then(m => { process.exitCode = w.start(m.instance); }, e => { console.error(e); process.exitCode = 99; });"""
def for_wasi(path, ll): return run(WYVEC, "build", path, "--target", "wasm32-wasip1", "-o", ll)
def linked_for_wasi(ll):
    rc, out = run("llvm-irlink", ll, "--target", "wasm32-wasip1", "-o", ll.with_suffix(".wasm")); expect(rc == 0, out); return ll.with_suffix(".wasm")
def in_wasi(wasm, *args, cwd, stdin=b"", env=None):
    """What a program does in WebAssembly: how it ends, what it prints, and whether it was stopped. It sees the folder `cwd`."""
    p = subprocess.run(["node", "--no-warnings", "-e", RUN_WASI, wasm, *args], input=stdin, capture_output=True, timeout=120, cwd=cwd, env=env)
    return p.returncode, p.stdout, b"RuntimeError: unreachable" in p.stderr

def wasi_as_here(path):
    """In WebAssembly a program does what it does here, or wyvec says what is not there."""
    with tempfile.TemporaryDirectory() as d:
        ll, exe = Path(d) / "p.ll", Path(d) / "p"
        rc, out = for_wasi(path, ll)
        if rc:
            if path.stem in NOT_IN_32_BITS: expect(rc == REFUSED and ("has 32 bits here" in out or "makes an array of `Int64`" in out), out); return
            lacks = set(re.findall(r"needs `(\w+)` of C's library", out))
            expect(rc == REFUSED and (lacks and lacks <= NOT_IN_WASI or "uses a device" in out), out); return
        rc, out = run(WYVEC, "exe", path, "--quick", "-o", exe); expect(rc == 0, out)
        a, b = Path(d) / "a", Path(d) / "b"; a.mkdir(); b.mkdir()
        here = subprocess.run([exe], capture_output=True, timeout=120, stdin=subprocess.DEVNULL, cwd=a)
        rc, out, stopped = in_wasi(linked_for_wasi(ll), cwd=b)
        if path.stem in SAYS_THE_LARGEST:
            lines = list(zip(here.stdout.splitlines(), out.splitlines(), strict=True)); large = lambda l: any(abs(int(n)) >= 2**31 for n in re.findall(rb"-?\d+", l))
            expect(rc == here.returncode and any(x != y for x, y in lines) and all(x == y or large(x) for x, y in lines), [l for l in lines if l[0] != l[1]]); return
        expect(out == here.stdout and (stopped if here.returncode < 0 else rc == here.returncode), (here.returncode, here.stdout[-300:], rc, out[-300:], stopped))

def wasi():
    """The IR for WebAssembly, and what cannot be done there."""
    with tempfile.TemporaryDirectory() as d:
        f, ll = Path(d) / "a.wyv", Path(d) / "a.ll"
        rc, out = for_wasi(HERE / "tests/nodes.wyv", ll); expect(rc == 0, out); ir = ll.read_text()
        expect(ir.startswith('target triple = "wasm32-unknown-wasip1"\n') and "declare ptr @malloc(i32)" in ir and "@malloc(i64" not in ir, ir[:300])
        expect("null_pointer_is_valid" not in ir and "@signal" not in ir, "nobody asks whether an object is there")
        for p, what in [("waits", "`nanosleep`"), ("devices", "uses a device")]:
            rc, out = for_wasi(HERE / f"tests/{p}.wyv", ll); expect(rc == REFUSED and what in out, (p, out))
        rc, out = run(WYVEC, "build", f, "--target", "wasm64-wasip1", "-o", ll); expect(rc == 2, out)
        if not all(shutil.which(t) for t in ("llvm-irlink", "node")):
            expect("wasi" not in sys.argv, "llvm-irlink or node is not here"); return
        # the first addresses are memory there: only a check stops a program that reads a property of nothing
        for line in ('Log(@"%d", n.next.key);', "n.next.key = 1;"):
            f.write_text("@interface N : Object\n@property int key;\n@property (strong) N *next;\n@end\n@implementation N\n@end\nint main(void)\n{\n    N *n = [[N alloc] init];\n    Log(@\"%d\", n.key);\n    " + line + "\n    return 0;\n}\n")
            rc, out = for_wasi(f, ll); expect(rc == 0, out)
            got = in_wasi(linked_for_wasi(ll), cwd=d); expect(got[1:] == (b"0\n", True), (line, got))
        f.write_text("@interface T\n+ (UInteger)f:(UInteger)n;\n@end\n@implementation T\n+ (UInteger)f:(UInteger)n { MutableArray<int> *xs = [MutableArray arrayWithCapacity:n]; [xs addObject:1]; return xs.count; }\n@end\n"
            "int main(void)\n{\n    Log(@\"%zu\", [T f:4]);\n    Log(@\"%zu\", [T f:4000000000]);\n    return 0;\n}\n")
        rc, out = for_wasi(f, ll)
        if rc == 0:
            # more memory than an address can tell is not cut down to a few bytes
            got = in_wasi(linked_for_wasi(ll), cwd=d); expect(got[1:] == (b"1\n", True), got)
        else: expect(False, out)

def wasi_words():
    """`UInteger` and `Integer` have 32 bits where an address has: what is worked out, what stops the program, and what is refused."""
    check = lambda f: run(WYVEC, "check", f, "--target", "wasm32-wasip1")
    head = "@interface Box : Struct\n@property UInt64 big;\n@end\n@interface T\n+ (UInteger)u:(UInteger)a;\n+ (UInt64)w:(UInt64)a;\n+ (Integer)i:(Integer)a;\n+ (UInteger)sum:(Array<UInteger> *)xs;\n+ (void)grow:(MutableArray<UInteger> *)xs;\n@end\n@implementation T\n+ (UInteger)u:(UInteger)a { return a; }\n+ (UInt64)w:(UInt64)a { return a; }\n+ (Integer)i:(Integer)a { return a; }\n+ (UInteger)sum:(Array<UInteger> *)xs { return xs[0]; }\n+ (void)grow:(MutableArray<UInteger> *)xs { [xs addObject:1]; }\n@end\n"
    main = lambda body: head + "int main(void)\n{\n    MutableArray<int> *xs = [@[1, 2, 3] mutableCopy];\n    UInteger a = [T u:4000000000]; UInt64 w = [T w:5000000000]; Integer i = [T i:2000000000];\n    " + body + "\n    return 0;\n}\n"
    with tempfile.TemporaryDirectory() as d:
        f, ll = Path(d) / "a.wyv", Path(d) / "a.ll"
        for line, says in [("UInteger b = w;", "`w` is UInt64, but UInteger is needed here"), ("a = [T w:1];", "UInteger is needed here"), ("[T u:w];", "UInteger is needed here"), ("a += w;", "UInteger is needed here"), ("a = a + w;", "UInteger is needed here"),
                ("Array<UInteger> *ys = @[w];", "UInteger is needed here"), ("a = 4294967296;", "has 32 bits here"), ("i = 3000000000;", "does not fit `int`"),
                ("i = [T w:1];", "is needed here"), ("Int64 z = 1; i = z;", "is needed here"), ("a = [Bits ofDouble:1.0];", "UInteger is needed here"),
                *[("MutableArray<UInt64> *ws = [@[w] mutableCopy]; MutableDictionary<String *, UInt64> *d = [MutableDictionary dictionary]; MutableDictionary<UInt64, UInt64> *k = [MutableDictionary dictionary]; Box b; " + l, "") for l in
                    ("a = ws[0];", "for (UInt64 x in ws) { a = x; }", "a = [ws lastObject];", 'a = d[@"a"];', "a = k[w];", "for (UInt64 x in k) { a = x; }", "a = [k keyAtIndex:0];", "a = b.big;", "[d enumerateKeysAndObjectsUsingBlock:^(String *s, UInt64 v, BOOL *stop) { a = v; }];", "UInteger (^f)(void) = ^UInteger { return w; };", "[T sum:ws];", "[T grow:ws];")]]:
            f.write_text(main(line)); rc, out = check(f); expect(rc == REFUSED and says in out and "$" not in out and "Wide" not in out, (line, rc, out))
        # all of these are the same with 64 bits, too
        for line in ("w = a; w = xs.count; w += a;", "a = xs.count - 1; a = (UInteger)w % 7;", "Int64 z = i; double q = (double)i;", "UInt32 n = 7; a = n; w = n;", "for (UInteger k = 0; k < xs.count; k++) { a = k; w += k; }"):
            for how in (check, lambda f: run(WYVEC, "check", f)): f.write_text(main(line)); rc, out = how(f); expect(rc == OK, (line, out))
        if not all(shutil.which(t) for t in ("llvm-irlink", "node")): return
        says = [("a + 294967295", 4294967295), ("a - 1", 3999999999), ("a / 3", 1333333333), ("a << 1", 4000000000 * 2 % 2**32), ("~a", 294967295), ("a >> 31", 1), ("a ^ 1", 4000000001), ("a & 255", 0), ("UIntegerMax", 2**32 - 1), ("(UInteger)[T i:7] * 9", 63),
            ("w * 3", 15000000000), ("w + a", 9000000000), ("~w", 2**64 - 1 - 5000000000), ("w << 40", (5000000000 << 40) % 2**64), ("[T w:18446744073709551615]", 2**64 - 1), ("(UInt64)a * a", 16 * 10**18)]
        f.write_text(main(" ".join(f'Log(@"%zu", {e});' for e, _ in says) + ' Log(@"%d %d %d", i + 147483647, IntegerMax, IntegerMin); Log(@"%x %@", w, [String stringWithFormat:@"%zu|%zu", w, a]);'
            ' MutableArray<UInt64> *ws = [@[w, 7, 6000000000] mutableCopy]; [ws sort]; Log(@"%zu %zu %d", ws[0], ws[2], [ws containsObject:w]); [ws sortUsingComparator:^(UInt64 x, UInt64 y) { return x < y ? 1 : x > y ? -1 : 0; }]; Log(@"%zu", ws[0]);'
            ' MutableDictionary<UInt64, UInt64> *k = [MutableDictionary dictionary]; k[w] = w; k[w] += w; k[w + 4294967296] = 1; Log(@"%zu %zu", k[w], k.count);'))
        rc, out = for_wasi(f, ll); expect(rc == 0, out); got = in_wasi(linked_for_wasi(ll), cwd=d)
        expect(got == (0, ("".join(f"{v}\n" for _, v in says) + "2147483647 2147483647 -2147483648\n12a05f200 5000000000|4000000000\n7 6000000000 1\n6000000000\n10000000000 2\n").encode(), False), got)
        for line in ("a += 294967296;", "a = a * 2;", "a = a - [T u:4000000001];", "a = (UInteger)w;", "i = i + 147483648;", "a++; a += 294967295;", "a = [T u:a + a];", "xs[a + a] = 1;", "a = (UInteger)1 << 40;", "a = a >> (UInteger)[T i:32];", "w = a + a;"):
            f.write_text(main('Log(@"on"); ' + line + ' Log(@"past %zu %d %zu", a, i, w);')); rc, out = for_wasi(f, ll); expect(rc == 0, (line, out))
            got = in_wasi(linked_for_wasi(ll), cwd=d); expect(got[1:] == (b"on\n", True), (line, got))

C_IN_32_BITS = """@interface C : CLibrary
@symbol("write")
@bounds(bytes: count)
+ (Integer)file:(int)file write:(const Byte *)bytes count:(UInteger)count;
@symbol("own_sum")
@bounds(xs: n)
+ (UInteger)sum:(const UInt32 *)xs count:(UInteger)n plus:(UInt64)more;
@symbol("strlen")
+ (UInteger)lengthOf:(String *)text;
@end
@interface Thing : CObject
@symbol("free")
- (void)dealloc;
@symbol("own_get")
- (int)get;
@end
@interface Make : CLibrary
@symbol("own_make")
+ (int)make:(int)n into:(Thing **)thing;
@end
int main(void)
{
    Byte xs[] = {72, 105, 10};
    if ([C file:1 write:xs count:3] != 3) { return 1; }
    UInt32 ys[] = {4000000000, 5, 6};
    Log(@"%zu %zu", [C sum:ys count:3 plus:5000000000], [C lengthOf:@"hello"]);
    Thing *t;
    for (int i = 0; i < 3; i++) { if ([Make make:i into:&t] == 0) { Log(@"%d", [t get]); } }
    return 0;
}
"""
OWN_IN_32_BITS = """target triple = "wasm32-unknown-wasip1"
declare ptr @malloc(i32)
define i32 @own_sum(ptr %xs, i32 %n, i64 %more) {
  %p = getelementptr i32, ptr %xs, i32 %n
  %q = getelementptr i32, ptr %p, i32 -1
  %last = load i32, ptr %q
  %high = lshr i64 %more, 32
  %h = trunc i64 %high to i32
  %a = add i32 %last, %h
  %r = add i32 %a, -100
  ret i32 %r
}
define i32 @own_make(i32 %n, ptr %out) {
  %p = call ptr @malloc(i32 4)
  store i32 %n, ptr %p
  store ptr %p, ptr %out
  ret i32 0
}
define i32 @own_get(ptr %t) {
  %r = load i32, ptr %t
  ret i32 %r
}
"""
def words_shared():
    """A `Shared` where an address has 32 bits: its `UInteger` has as many and stops at their end, and its `UInt64` is no `UInteger`."""
    text = lambda body: "@interface T : Shared\n@property (atomic) UInt64 wide;\n@property (atomic) UInteger count;\n@end\nint main(void)\n{\n    T *t = [T shared];\n    t.wide = 5000000000; t.count = 4000000000;\n    " + body + "\n    return 0;\n}\n"
    with tempfile.TemporaryDirectory() as d:
        f, ll = Path(d) / "a.wyv", Path(d) / "a.ll"
        f.write_text(text("UInteger a = t.wide;")); rc, out = run(WYVEC, "check", f, "--target", "wasm32-wasip1"); expect(rc == REFUSED and "UInteger is needed here" in out and "$" not in out, out)
        rc, out = run(WYVEC, "check", f); expect(rc == OK, out)
        f.write_text("@interface D : Device\n@property UInteger x;\n@end\nint main(void) { D *d = [D at:4096]; return d.x > 3 ? 1 : 0; }\n"); rc, out = run(WYVEC, "check", f, "--target", "wasm32-wasip1"); expect(rc == REFUSED and "say `UInt32` or `UInt64`" in out, out)
        if not all(shutil.which(t) for t in ("llvm-irlink", "node")): return
        for body, wanted in [('t.wide += 5000000000; UInt64 w = t.wide; UInteger c = t.count; Log(@"%zu %zu", w, c + 1);', (b"10000000000 4000000001\n", False)), ('Log(@"on"); t.count += 400000000; Log(@"past");', (b"on\n", True))]:
            f.write_text(text(body)); rc, out = for_wasi(f, ll); expect(rc == 0, out); got = in_wasi(linked_for_wasi(ll), cwd=d); expect(got[1:] == wanted, (body, got))

def wasi_c():
    """For C a `UInteger` is a `size_t` in WebAssembly too, and an `Integer` a `ssize_t`; also of a function that Wyve itself calls."""
    with tempfile.TemporaryDirectory() as d:
        f, ll, own = Path(d) / "a.wyv", Path(d) / "a.ll", Path(d) / "own.ll"
        f.write_text(C_IN_32_BITS); own.write_text(OWN_IN_32_BITS); rc, out = for_wasi(f, ll); expect(rc == 0, out); ir = ll.read_text()
        for line in ("declare i32 @write(i32, ptr, i32)", "declare i32 @strlen(ptr)", "declare i32 @own_sum(ptr, i32, i64)"): expect(ir.count(line) == 1, line)
        expect("@c." not in ir, "a name that is not C's")
        for says, rest in (("const UInteger *", REFUSED), ("UInteger *", REFUSED), ("const UInt64 *", OK), ("const Integer *", OK)):
            f.write_text(f'@interface C : CLibrary\n@symbol("f")\n@bounds(xs: n)\n+ (int)f:({says})xs count:(UInteger)n;\n@end\nint main(void) {{ return 0; }}\n')
            rc, out = run(WYVEC, "check", f, "--target", "wasm32-wasip1"); expect(rc == rest and (rc == OK or "C's `size_t` has 32" in out and "$" not in out), (says, out))
            rc, out = run(WYVEC, "check", f); expect(rc == OK, out)
        if not all(shutil.which(t) for t in ("llvm-irlink", "node")): return
        rc, out = run("llvm-irlink", ll, own, "--target", "wasm32-wasip1", "-o", ll.with_suffix(".wasm")); expect(rc == 0, out)
        got = in_wasi(ll.with_suffix(".wasm"), cwd=d); expect(got == (0, b"Hi\n4294967203 5\n0\n1\n2\n", False), got)

def wasi_files():
    """Files, folders, input, arguments and the environment in WebAssembly: each program beside the one for here, each in a folder of its own."""
    many = [f"name-{i}" for i in range(3000)]; data = bytes((i * i + 7 * i) % 251 for i in range(3000001))
    csv = "id,region,note,amount\r\n" + "".join(f'{i},"Tokyo, {i % 7}","a, b",{i % 1000}.25\r\n' for i in range(20000))
    def fill(at):
        for n in ("some/sub", "none", "many"): (at / n).mkdir(parents=True)
        for n in ["b", ".h", "..x", "...", "a b", "é", "x" * 255]: (at / "some" / n).write_text("")
        for n in many: (at / "many" / n).write_text("")
        for n, b in [("in", data), ("empty", b""), ("65536", data[:65536]), ("t.csv", csv.encode()), ("log", b"was ")]: (at / n).write_bytes(b)
    programs = {
        HERE / "tests/files.wyv": [(a, b"") for a in (["copy", "in", "out"], ["copy", "empty", "out"], ["copy", "65536", "some/new"], ["copy", "nowhere", "out"], ["copy", "none", "out"], ["copy", "", "out"], ["copy", "x" * 5000, "out"],
            ["copy", "in", "none"], ["open", "log"], ["open", "nowhere"], ["append", "log", "added"], ["append", "new", "x"], ["append", "none", "x"], [], ["a", "", "b c", "波"])]
            + [(["numbers"], b"4\n38\n"), (["input"], b"a\nb\n\nc"), (["input"], b""), (["input"], b"l" * 1000 + b"\n" + b"r" * 100000)],
        HERE / "tests/folders.wyv": [(["some", "none", "many", "some/b", "nowhere", ""], b"")],
        HERE / "tests/system.wyv": [([], b"")],
        EX / "csvsum.wyv": [(["t.csv", "region", "amount"], b""), (["t.csv", "region", "none"], b""), (["nowhere", "a", "b"], b"")]}
    env = {k: v for k, v in os.environ.items() if k != "NONE"} | {"SHORT": "abz", "EMPTY": "", "LONG": "a" * 9999 + "z"}
    left = lambda at: {str(p.relative_to(at)): p.read_bytes() if p.is_file() else None for p in at.rglob("*")}
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); a, b = d / "a", d / "b"; fill(a); fill(b)
        for f, calls in programs.items():
            rc, out = for_wasi(f, d / "p.ll"); expect(rc == 0, out); wasm = linked_for_wasi(d / "p.ll")
            rc, out = run(WYVEC, "exe", f, "--quick", "-o", d / "p"); expect(rc == 0, out)
            for args, stdin in calls:
                here = subprocess.run([d / "p", *args], input=stdin, capture_output=True, timeout=60, cwd=a, env=env)
                rc, out, stopped = in_wasi(wasm, *args, cwd=b, stdin=stdin, env=env)
                expect((rc, out, stopped) == (here.returncode, here.stdout, False), (f.name, [x[:20] for x in args], here.returncode, here.stdout[-200:], rc, out[-200:]))
            one, other = left(a), left(b); expect(one == other, (f.name, [n for n in one.keys() | other.keys() if one.get(n, 0) != other.get(n, 0)][:9]))

def wasi_products():
    """Products of 64 bits in WebAssembly, which has a way of its own to see that they fit: against whole numbers without an end."""
    whole = sorted({s * ((1 << k) + d) for k in (0, 1, 2, 15, 30, 31, 32, 33, 34, 47, 62, 63, 64) for d in (-1, 0, 1) for s in (1, -1)} | {3037000499, 3037000500, 4294967295 * 2147483649})
    script = """(async () => { Error.stackTraceLimit = 0; const { WASI } = require("wasi"), w = new WASI({ version: "preview1" });
        const x = (await WebAssembly.instantiate(require("fs").readFileSync(process.argv[1]), w.getImportObject())).instance.exports;
        const all = JSON.parse(process.argv[2]).map(BigInt); let n = 0, bad = [];
        for (const [f, low, high, as] of [[x.M_signed_by_, -(2n ** 63n), 2n ** 63n - 1n, BigInt.asIntN], [x.M_unsigned_by_, 0n, 2n ** 64n - 1n, BigInt.asUintN]]) {
            const ours = all.filter(v => low <= v && v <= high);
            for (const a of ours) for (const b of ours) {
                let got; try { got = as(64, f(a, b)); } catch (e) { got = null; }
                const p = a * b, want = low <= p && p <= high ? p : null; n++;
                if (got !== want) bad.push([String(a), String(b), String(got)]);
            } }
        console.log(n, JSON.stringify(bad.slice(0, 5))); })()"""
    with tempfile.TemporaryDirectory() as d:
        f, ll, wasm = Path(d) / "a.wyv", Path(d) / "a.ll", Path(d) / "a.wasm"
        f.write_text("@interface M\n+ (Int64)signed:(Int64)a by:(Int64)b;\n+ (UInt64)unsigned:(UInt64)a by:(UInt64)b;\n@end\n@implementation M\n+ (Int64)signed:(Int64)a by:(Int64)b { return a * b; }\n"
            "+ (UInt64)unsigned:(UInt64)a by:(UInt64)b { return a * b; }\n@end\nint main(void) { return 0; }\n")
        rc, out = for_wasi(f, ll); expect(rc == 0, out)
        rc, out = run("llvm-irlink", ll, "--target", "wasm32-wasip1", "--export", "M_signed_by_", "--export", "M_unsigned_by_", "-o", wasm); expect(rc == 0, out)
        rc, out = run("node", "--no-warnings", "-e", script, wasm, json.dumps([str(v) for v in whole])); n, _, bad = out.partition(" ")
        expect(rc == 0 and int(n) > 5000 and bad.strip() == "[]", (rc, out[:400]))

tests["wasi"] = wasi
def range_at_once():
    """`removeObjectsInRange:` on an array that is a property takes all of them out in one step, and stops the program past the end."""
    src = """@interface P : Struct
@property MutableArray<int> *xs;
- (void)cut:(int)n;
@end
@implementation P
- (void)cut:(int)n { [self.xs removeObjectsInRange:MakeRange((UInteger)n, self.xs.count - (UInteger)n)]; }
@end
int main(void) { @autoreleasepool {
    P p = [P new]; for (int i = 0; i < 100000; i++) { [p.xs addObject:i]; }
    [p.xs removeObjectsInRange:MakeRange(2, 3)]; Log(@"%zu %d %d %d", p.xs.count, p.xs[1], p.xs[2], p.xs[99996]);
    [p cut:4]; [p.xs addObject:77]; Log(@"%zu %d %d", p.xs.count, p.xs[3], p.xs[4]); [p cut:0]; Log(@"%zu", p.xs.count);
    MORE
} return 0; }
"""
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for more, stops in (("", False), ("[p.xs removeObjectsInRange:MakeRange(0, 1)];", True), ("[p.xs addObject:1]; [p.xs removeObjectsInRange:MakeRange(1, 1)];", True)):
            f.write_text(src.replace("MORE", more))
            for how in ([], ["--quick"]):
                rc, out = run(WYVEC, "run", f, *how); expect(out.startswith("99997 1 5 99999\n5 6 77\n0\n") and (rc != 0) == stops, f"{more} {how}: {rc} {out[:300]}")
        f.write_text(src.replace("MORE", "")); rc, out = run(WYVEC, "build", f, "-o", Path(d) / "a.ll"); expect(rc == 0, out)
        expect("less_by" in (Path(d) / "a.ll").read_text(), "one by one")
tests["a range taken out at once"] = range_at_once

def block_objects():
    """Blocks that get and return objects, and the right method where two structs have one of the same name."""
    want = "1 2 3 4 5 6 7 \n6 1\n4 4 3 9 12 15 21 \n1 -2 3 -4 5 -6 7 \n2 3 4 5 6 7 \n15\n8 4\n7 7\n108 4 0\nn1\nn2\nn3\n0\n7 7\n0 2\n1 5\n1\n2\n3\n1 2 3 4\n"
    rc, out = run(WYVEC, "run", HERE / "tests/block_objects.wyv"); expect((rc, out) == (0, want), (rc, out))
    top = (HERE / "tests/block_objects.wyv").read_text().split("int main(void)")[0]
    wrong = [
        ('Node *t = [U tree:1 to:7]; [t each:^(Other *n) { Log(@"%d", n.k); }];', 'this block is a `^(Other *)`, and is passed where a `^(Node *)` is expected'),
        ('int (^f)(Node *) = ^(Node *n) { return n.key; }; Other *o = [[Other alloc] init]; Log(@"%d", f(o));', 'this is a `Other`, and not a `Node`'),
        ('Node *t = [U tree:1 to:7]; Node *r = [U turn:t by:^(Node *x) { Other *o = [[Other alloc] init]; return o; }]; Log(@"%d", r.key);', 'this is a `Other`, and not a `Node`'),
        ('void (^f)(Ball *) = ^(Ball *b) { Log(@"x"); };', 'a pointer as the parameter of a block'),
        ('Node *t = [U tree:1 to:7]; [t each:^(Node *n) { Log(@"%d", n.nothing); }];', '`Node` has no property `nothing`'),
        ('Node *t = [U tree:1 to:7]; [U walk:t do:^(Node *x) { Log(@"x"); } depth:1];', 'passed where a `^(Node *, int)` is expected'),
        ('Node *t = [U tree:1 to:7]; void (^f)(Other *) = ^(Other *n) { Log(@"%d", n.k); }; [t each:f];', 'passed where a `^(Node *)`'),
        ('void (^f)(Other *) = ^(Other *n) { Log(@"%d", n.k); }; void (^g)(Node *) = f; g(nil);', 'passed where a `^(Node *)`'),
        ('int (^f)(Node *) = ^(Node *n) { return n.key; }; Log(@"%d", f(5));', 'this is no `Node`'),
        ('Node *t = [U tree:1 to:7]; [t each:^(UInt64 n) { Log(@"x"); }];', 'passed where a `^(Node *)`'),
        ('C c = [C new]; Node *n = [[Node alloc] init]; n.key = 1; Log(@"%d", [c take:n]);', 'this takes a `Other`, and not a `Node`'),
        ('C c = [C new]; Log(@"%d", [c give:^(Node *x) { return x.key; }]);', 'passed where a `^(Other *)`'),
    ]
    with tempfile.TemporaryDirectory() as d:
        def one(k):
            f = Path(d) / f"{k}.wyv"; f.write_text(top + "int main(void)\n{\n    " + wrong[k][0] + "\n    return 0;\n}\n"); return run(WYVEC, "check", f)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for (line, says), (rc, out) in zip(wrong, pool.map(one, range(len(wrong)))): expect(rc != 0 and says in out and "$" not in out, (line, rc, out))
tests["blocks with objects as parameters"] = block_objects

def kinds_of_objects():
    """`[e isKindOfClass:[Add class]]`, and `(Add *)e`, which stops where `e` is another type."""
    rc, out = run(WYVEC, "run", HERE / "tests/kinds_of_objects.wyv"); expect((rc, out) == (0, "1 0 1 1\n0 0 1\n3 1 1\n8\n1 6\n1 8\n1 1\n"), (rc, out))
    top = (HERE / "tests/kinds_of_objects.wyv").read_text().split("int main(void)")[0]
    wrong = [
        ('Number *n = [[Number alloc] init]; Add *a = (Add *)n; Log(@"%d", a == nil);', 'never'),
        ('Number *n = [[Number alloc] init]; Log(@"%d", [n isKindOfClass:[Add class]]);', 'never'),
        ('id<Expr> e = [U make:1]; Other *o = (Other *)e; Log(@"%d", o == nil);', 'never'),
        ('int k = 3; Add *a = (Add *)k; Log(@"%d", a == nil);', 'only an object'),
        ('id<Expr> e = [U make:1]; Log(@"%d", [e isKindOfClass:e]);', 'takes a type of objects'),
        ('id<Expr> e = [U make:1]; Log(@"%d", (Nothing *)e == nil);', 'only an object'),
    ]
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for line, says in wrong:
            f.write_text(top + "int main(void)\n{\n    " + line + "\n    return 0;\n}\n"); rc, out = run(WYVEC, "check", f); expect(rc != 0 and says in out and "$" not in out, (line, rc, out))
        f.write_text(top + "int main(void)\n{\n    " + 'id<Expr> e = [U make:1]; Add *a = (Add *)e; Log(@"not here %d", a == nil);' + "\n    return 0;\n}\n"); rc, out = run(WYVEC, "run", f); expect(rc not in (0, 1) and out.startswith("wyvec: the program was stopped"), (rc, out))
tests["kinds of objects"] = kinds_of_objects

def own_pools():
    """What a method makes for itself goes when it returns, and what it gives to others stays."""
    s = 0
    for t in range(100000): s = (s + (999 ^ t) + (t % 1100 + 1 if t % 1100 < 1000 else t)) % 1000003
    at = sum_ = 0; lines = []
    for _ in range(50):
        for n in range(1, 38):
            at += 1
            if at % 100 == 0: break
        sum_ = sum_ * 3 % 10007 + (n if at % 100 == 0 else -37) + 40
        if at >= 100: lines.append(f"stopped at token number {at // 100 * 100 - 1}")
    lines += [f"{sum_ + 7} {at} {at + 31} down 30", *(f"token number {i}. {i} TOKEN NUMBER {i}" for i in range(0, 1400, 111)), "down 30", str(s)]
    want = f"51999 name 299 of many name 17 of many! name 5 of many 300\nm3 m299 v297 m299-x 4 set 299\n2.0 3819000\n" + "\n".join(lines) + "\n"
    with tempfile.TemporaryDirectory() as d:
        exe = Path(d) / "a"; rc, out = run(WYVEC, "exe", HERE / "tests/own_pools.wyv", "-o", exe); expect(rc == 0, out)
        rc, out = run(exe, env={"MallocScribble": "1", "MallocPreScribble": "1"}); expect((rc, out) == (0, want), out)
        if sys.platform == "darwin":
            most = subprocess.run(["/usr/bin/time", "-l", exe], capture_output=True, text=True).stderr
            expect(int(re.search(r"(\d+)  maximum resident", most)[1]) < 20_000_000, most)
tests["own pools"] = own_pools

SCAN_OBJECTS = '0 none alone\n1 0 0\nann runs fast 3 | eve goes 6 | none\n3004010 5006000 4 7\n1ann,3ann,4reruns,5cy,\nbob runs 2 and cy runs 5 | alone\nann  ann  1; ann 8\nnobody none\ncycy runs 5 0\nnone\n'
def scan_objects():
    """A loop over the structs of an object takes of each only the strings that are needed, and sees the same as before"""
    f = HERE / "tests/scan_objects.wyv"
    for how in ([], ["--quick"]):
        rc, out = run(WYVEC, "run", f, *how, env={"MallocScribble": "1", "MallocPreScribble": "1"}); expect((rc, out) == (0, SCAN_OBJECTS), (rc, out))
    with tempfile.TemporaryDirectory() as d:
        ll = Path(d) / "a.ll"; rc, out = run(WYVEC, "build", f, "-o", ll); expect(rc == 0, out); ir = ll.read_text()
    for name in ("has_what_", "linesOf_", "called_", "changed_"):
        body = re.search(rf'^define [^\n]*@"?Facts_{name}"?\(.*?^}}', ir, re.S | re.M); expect(body, f"no Facts_{name}")
        # (`in:at:who:` sets a string)
        expect("Fact_in_at_(" not in body.group(0), f"{name}: whole elements are taken")
tests["scan objects"] = scan_objects

def text_among():
    """`[@[@"a", @"b"] containsObject:x]` makes no array, for a string of an object neither"""
    f = HERE / "tests/text_among.wyv"
    for how in ([], ["--quick"]): rc, out = run(WYVEC, "run", f, *how); expect((rc, out) == (0, '1 1 1 0 0\n1 2 22 3\n0\n1\n0\n10 3 5\n1 0\nmade\n'), (rc, out))
    with tempfile.TemporaryDirectory() as d:
        ll = Path(d) / "a.ll"; rc, out = run(WYVEC, "build", f, "-o", ll); expect(rc == 0, out); ir = ll.read_text()
    for name in ("Reader_isKey", "Reader_keys", "Reader_from_", "T_isVowel_", "T_kind_"):
        body = re.search(rf'^define [^\n]*@{name}\(.*?^}}', ir, re.S | re.M); expect(body, f"no {name}")
        expect("literal$" not in body.group(0) and "wyve_pool" not in body.group(0), f"{name} makes an array, or a copy")
tests["text among"] = text_among

def seen_arrays():
    """The array of an object as an argument is a copy as far as anybody can tell, and none is made where nobody can"""
    f = HERE / "tests/seen_arrays.wyv"
    for how in ([], ["--quick"]):
        rc, out = run(WYVEC, "run", f, *how, env={"MallocScribble": "1", "MallocPreScribble": "1"}); expect((rc, out) == (0, '0 0 nothing 99\n25 1 0 1\n2 99 1 0\nTHREE 50 12 138\none/three/two/one//\n10 10\n10 10\n10 three\n120 50\n15 0\n5021 0\n5062 0\n51\n0\n'), (rc, out))
    with tempfile.TemporaryDirectory() as d:
        ll = Path(d) / "a.ll"; rc, out = run(WYVEC, "build", f, "-o", ll); expect(rc == 0, out); ir = ll.read_text()
    made = set(re.findall(r"^define [^(\n]*@T_(\w+)\$own", ir, re.M))
    for name in ("kinds", "has_in", "find_in_from", "longest", "twice_of", "pairs", "count_and"): expect(name in made, f"{name} gets a copy: {sorted(made)}")
    # these change an array of an object, return the array, or go through it with a block or a pool
    for name in ("clear_seeing", "cut_seeing", "through_seeing", "same", "sum_by", "pooled"): expect(name not in made, f"{name} gets no copy")
tests["seen arrays"] = seen_arrays

def parts_of_elements():
    """A loop over the array of an object takes only what it asks for of an element, and a name for such an array is no copy where nobody can tell"""
    f = HERE / "tests/parts_of_elements.wyv"; there = "14\n304\n3301\n<>\nONE3ONETHREE5THREE0\n106 106\n53\n6\n23\n18\n8\n9\n9\n"
    for how in ([], ["--quick"]):
        rc, out = run(WYVEC, "run", f, *how, env={"MallocScribble": "1", "MallocPreScribble": "1"}); expect((rc, out) == (0, there), out)
    with tempfile.TemporaryDirectory() as d:
        ll = Path(d) / "a.ll"; rc, out = run(WYVEC, "build", f, "-o", ll); expect(rc == 0, out); ir = ll.read_text()
    calls = {n: re.findall(r"call [^@\n]*@Wyve\$List\$Tok_(\w+)\(", b) for n, b in re.findall(r"^define [^(\n]*@T_(\w+)_\((.*?)^}", ir, re.M | re.S)}
    for name in ("named", "moved"): expect(not any(c.startswith("copied") for c in calls[name]), f"{name} gets a copy: {calls[name]}")
    expect(any(c.startswith("copied") for c in calls["changed"]), f"changed gets no copy: {calls['changed']}")
    # `in:at:` gives a whole element, with copies of all its strings
    for name in ("joined", "twice_of"): expect("in_at_" not in calls.get(name, ["in_at_"]), f"{name} takes whole elements: {sorted(calls)} {calls.get(name)}")
    expect("in_at_" in calls["kept"], f"kept needs whole elements: {calls['kept']}")
tests["parts of elements"] = parts_of_elements

def names_given_back():
    """A string from a `static` table may be returned: the table is in the program, and is not freed. A buffer may not."""
    there = "one one one one one\ntwo two two two two\nthree three three three three\nother\n"
    for how in ([], ["--quick"]):
        rc, out = run(WYVEC, "run", HERE / "tests/names_given_back.wyv", *how); expect((rc, out) == (0, there), out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"; f.write_text("@interface T\n+ (Array<int> *)all;\n@end\n@implementation T\n+ (Array<int> *)all { int t[3]; t[0] = 1; return t; }\n@end\nint main(void) { return [T all][0]; }\n")
        rc, out = run(WYVEC, "check", f); expect(rc == 1 and "is a buffer, which is freed on return" in out, out)
tests["names given back"] = names_given_back

def empty_methods():
    """A method that does nothing may be called as any other, also by what passes messages on."""
    for how in ([], ["--quick"]):
        rc, out = run(WYVEC, "run", HERE / "tests/empty_methods.wyv", *how); expect((rc, out) == (0, "0 4\n"), (rc, out))
tests["empty methods"] = empty_methods

def names_of_the_library():
    """What the library has for itself takes no name that a program could want"""
    names = ("Arguments", "Folders", "Sets", "MutableStrings", "Uptime", "Random")
    types = "".join(f"@interface {n} : Object\n@property int n;\n@end\n@implementation {n}\n@end\n" for n in names)
    made = "".join(f"{n} *a{k} = [[{n} alloc] init]; a{k}.n = {k}; n += a{k}.n; " for k, n in enumerate(names))
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        f.write_text(types + "int main(int argc, const char *argv[])\n{\n    @autoreleasepool {\n        int n = 0; " + made + """
        Array<String *> *all = ProcessInfo.arguments; Result<Array<String *> *> *in = [File contentsOfDirectoryAtPath:@"/nowhere/at/all"];
        MutableString *s = [@"ab" mutableCopy]; [s insertString:@"x" atIndex:1]; Set<String *> *one = [Set setWithArray:@[@"a", @"b"]]; Set<String *> *two = [Set setWithArray:@[@"b", @"a"]];
        BOOL later = ProcessInfo.systemUptime > 0; BOOL small = arc4random_uniform(3) < 3;
        Log(@"%d %zu %d %d %@ %d %d %d", n, all.count, argc, in.ok, s, [one isEqualToSet:two], later, small);
    }
    return 0;
}
""")
        rc, out = run(WYVEC, "run", f); expect((rc, out) == (0, "15 1 1 0 axb 1 1 1\n"), (rc, out))
tests["names of the library"] = names_of_the_library

def own_pools_structs():
    """The same for what the structs of a method have in their arrays and strings: this took 3 GB."""
    t = 0
    for i in range(20000):
        k = i % 60; found = len(f"n{k // 2}") + len(f"box of {k}") + k + 1 if k < 50 else -50
        t = (t + 3051 + 6102 + found) % 1000003
    want = f"862 41 box of 78 n39 n78\n7 5 box of 5 6\n18 -10 1416 52 120\n41 n0\n{t}\n"
    with tempfile.TemporaryDirectory() as d:
        for how in ([], ["--quick"]):
            exe = Path(d) / "a"; rc, out = run(WYVEC, "exe", HERE / "tests/own_pools_structs.wyv", *how, "-o", exe); expect(rc == 0, out)
            rc, out = run(exe, env={"MallocScribble": "1", "MallocPreScribble": "1"}); expect((rc, out) == (0, want), out)
            if sys.platform == "darwin":
                most = subprocess.run(["/usr/bin/time", "-l", exe], capture_output=True, text=True).stderr
                expect(int(re.search(r"(\d+)  maximum resident", most)[1]) < 20_000_000, most)
tests["own pools of structs"] = own_pools_structs

def own_rounds():
    """What a round of a loop makes goes with the round, and what is for later stays, against a model: this took 261 MB."""
    t, k = 0, 0
    def leaving(n):
        s = 0
        for i in range(n):
            t = str(i * 7)
            if t.startswith("3"): continue
            s += 2 * (len(t) + 1)
            if len(t) > 4: return s * 10 + len(t)
            if i == 5000: break
        return s
    for i in range(100000):
        k = (k + (7 ^ i)) % 1000; t = (t + (3 ^ i ^ 1) + (1 ^ i) + (2 ^ i) + (1 if i % 3 == 0 else 5 ^ i) + 40 + k) % 1000003
    for i in range(100000): t = (t + len(str(i))) % 1000003
    want = f"kept 0 kept 4 KEPT 1 kept 4 6\n-{''.join(map(str, range(100)))} 10 81 {leaving(100000)}\n{t} {k}\n"
    with tempfile.TemporaryDirectory() as d:
        for how in ([], ["--quick"]):
            exe = Path(d) / "a"; rc, out = run(WYVEC, "exe", HERE / "tests/own_rounds.wyv", *how, "-o", exe); expect(rc == 0, out)
            rc, out = run(exe, env={"MallocScribble": "1", "MallocPreScribble": "1"}); expect((rc, out) == (0, want), out)
            if sys.platform == "darwin":
                most = subprocess.run(["/usr/bin/time", "-l", exe], capture_output=True, text=True).stderr
                expect(int(re.search(r"(\d+)  maximum resident", most)[1]) < 20_000_000, most)
tests["own rounds"] = own_rounds

def loop_without_a_type():
    """`for (* *x in xs)` is told of where it stands."""
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"; f.write_text("int main(void)\n{\n    MutableArray<int> *xs = [MutableArray array];\n    for (* *x in xs) { }\n    return 0;\n}\n")
        rc, out = run(WYVEC, "check", f); expect(rc == 1 and "expected a variable, found `*`" in out and "a.wyv:4" in out and "$" not in out, (rc, out))
tests["a loop without a type"] = loop_without_a_type

def own_arrays_structs():
    """The array of an object, given to a method of a struct that changes it, against a model with lists."""
    r = {"all": 0, "own": []}; fixed, parts, numbers, next_fixed, next_numbers = [], [], [], [], []
    def param(xs): xs.append(f"p{r['all']}"); r["all"] += 1
    for _ in range(3):
        param(fixed); param(next_fixed); param(r["own"]); k = r["all"]
        parts.append([k, f"part {k}"]); next_numbers.append(k * 2); parts[0][0] += 100; r["all"] += len(parts) + len(next_numbers)
        param(fixed); fixed.pop(0)
    fixed.append("other"); fixed.append("other"); fixed.append("p0"); plain = []; param(plain); plain.append("other")
    lines = [*fixed, *(f"{k} {n}" for k, n in parts), f"{next_fixed[-1]} {next_numbers[2]} {len(numbers)} {plain[0]} {plain[1]}",
        f"{50 + 1000 * (len(parts) + 1)} {len(fixed[0]) + len('late 49') + parts[0][0]} 1 0 fresh", f"{r['all']} {len(r['own'])} 30 1"]
    for how in ([], ["--quick"]):
        rc, out = run(WYVEC, "run", HERE / "tests/own_arrays_structs.wyv", *how, env={"MallocScribble": "1", "MallocPreScribble": "1"}); expect((rc, out.splitlines()) == (0, lines), (out, lines))
tests["own arrays given to structs"] = own_arrays_structs

STRUCTS_IN_STRUCTS = """l102 1 1020000000000 | 102 type 102 1 25.50 202 | -102 other 0 0.50 0
l2 1 20000000000 | 7 changed, and longer than it was before 0 0.50 202 | -2 other 1 0.50 0
l50 1 500000000000 | 50 type 50 0 12.50 200 | -50 other 0 0.50 0
l3 0 30000000000 | 77 type 50 0 7.50 200 | -3 other 1 3.00 0
l101 0 1010000000000 | 101 type 101 0 25.25 201 | -101 other 0 0.50 0
l102 1 1020000000000 | 102 type 102 1 25.50 202 | -102 other 0 0.50 0
l0 1 0 | 0 type 0 1 3.00 200 | 0 other 0 0.50 0
10 3.00 6
"""

def structs_in_structs_of_objects():
    """An object has an array of structs with structs in them, three deep, and each part of them can be read and set."""
    for how in ([], ["--quick"]):
        rc, out = run(WYVEC, "run", HERE / "tests/structs_in_structs_of_objects.wyv", *how, env={"MallocScribble": "1", "MallocPreScribble": "1"}); expect((rc, out) == (0, STRUCTS_IN_STRUCTS), out)
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"; rest = "@interface O : Object\n@property (strong) MutableArray<A> *as;\n@end\n@implementation O\n@end\nint main(void) { O *o = [[O alloc] init]; Log(@\"%d\", o.as == nil); return 0; }\n"
        for top in ("typedef struct { B b; } A;\ntypedef struct { int k; A a; } B;\n", "typedef struct { int k; A a; } A;\n", "@interface W : Struct\n@property MutableArray<int> *xs;\n@end\n@interface A : Struct\n@property W w;\n@end\n"):
            f.write_text(top + rest); rc, out = run(WYVEC, "check", f); why = "no number, no string and no struct" if top.startswith("@interface W") else "cannot be inside itself"; expect(rc in (1, 3) and why in out, (top, rc, out))
tests["structs in structs of objects"] = structs_in_structs_of_objects

def choices_of_numbers():
    # a number that does not fit is told of as it is without the choice
    top = "int main(void) { UInt64 n = 4096; BOOL one = YES; Log(@\"%llu\", "
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"
        for x in ["n >> (one ? -1 : 5)", "n + (one ? 4 : -1)", "n >> -1"]:
            f.write_text(top + x + "); return 0; }\n"); rc, out = run(WYVEC, "check", f); expect(rc != 0 and "`-1` does not fit" in out, (x, rc, out))
tests["choices between numbers"] = choices_of_numbers

def says_nil():
    """A program that stops at `nil` says so, after what it has printed. One that stops for another reason does not."""
    top = "@interface M : Object\n@property (strong) MutableArray<int> *kinds;\n- (int)go;\n@end\n@implementation M\n- (int)go { return 1; }\n@end\nint main(void)\n{\n    M *m = [[M alloc] init]; Log(@\"before\"); "
    ways = [('Log(@"%zu", m.kinds.count);', True), ("[m.kinds addObject:3];", True), ('M *n = nil; Log(@"%d", [n go]);', True), ('m.kinds = [MutableArray array]; Log(@"%d", m.kinds[2]);', False), ('int k = (int)m.go - 1; Log(@"%d", 3 / k);', False)]
    with tempfile.TemporaryDirectory() as d:
        def one(k):
            f = Path(d) / f"{k}.wyv"; f.write_text(top + ways[k][0] + "\n    return 0;\n}\n"); return run(WYVEC, "run", f)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for (line, nil), (rc, out) in zip(ways, pool.map(one, range(len(ways)))): expect(rc in (132, 133) and out.startswith("before\nwyve: a property of `nil`" if nil else "before\nwyvec: the program was stopped"), (line, rc, out))
tests["a stop at nil says so"] = says_nil

def asks_a_literal():
    """`return [@[…] containsObject:x];` gives what the message does. A copy that is returned is still an array."""
    text = """@interface T
+ (BOOL)has:(String *)n;
+ (MutableArray<int> *)made;
@end
@implementation T
+ (BOOL)has:(String *)n { return [@[@"a", @"b"] containsObject:n]; }
+ (MutableArray<int> *)made { return [@[4, 5] mutableCopy]; }
@end
int main(void) { Log(@"%d %d %zu", [T has:@"b"], [T has:@"c"], [T made].count); return 0; }
"""
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"; f.write_text(text); rc, out = run(WYVEC, "run", f); expect((rc, out) == (0, "1 0 2\n"), (rc, out))
        f.write_text(text.replace("containsObject:n]", "mutableCopy]")); rc, out = run(WYVEC, "check", f); expect(rc != 0 and "does not return an array" in out, (rc, out))
tests["return what a literal is asked"] = asks_a_literal

READ_IN_PLACE = """1 0 0 -1 0
1 1 0 0 0
0 0 0 -1 1
1 0 0 1 0
5 0 0 1 0
1 1 0 0 0
0 t0 1 0.0 5 1 0 250
7 t1 0 0.5 0 0 1 251
14 t2 0 1.0 5 1 2 252
21 t3 0 1.5 0 0 3 253
1 1 3
1 another and longer name than it was 7
a z 0
"""

def read_in_place():
    """A string or a field in an array of an object is read where it is, and what is asked of it stays right."""
    with tempfile.TemporaryDirectory() as d:
        exe = Path(d) / "a"; rc, out = run(WYVEC, "exe", HERE / "tests/read_in_place.wyv", "-o", exe); expect(rc == 0, out)
        rc, out = run(exe, env={"MallocScribble": "1"}); expect((rc, out) == (0, READ_IN_PLACE), out)
        rc, out = run(exe, "x"); expect(rc not in (0, 1) and "not here" not in out, out)
        f = Path(d) / "b.wyv"; top = "@interface L : Object\n@property (strong) MutableArray<String *> *names;\n@end\n@implementation L\n@end\n@interface T\n+ (int)n:(L *)l;\n@end\n@implementation T\n"
        f.write_text(top + '+ (int)n:(L *)l { return [l.names[0] isEqualToString:@"a"] ? (int)l.names[1].length : 0; }\n@end\nint main(void) { L *l = [[L alloc] init]; Log(@"%d", [T n:l]); return 0; }\n')
        rc, ir = run(WYVEC, "build", f); expect(rc == 0, ir)
        body = re.search(r"^define [^\n]*@T_n_.*?^}", ir, re.S | re.M)[0]; expect("stringAt" not in body and "_in_at_" not in body, body)
tests["read in place"] = read_in_place

def large_pages():
    """On Linux the pool asks for pages of 2 MB for what is large, and nowhere else."""
    src = "int main(void) { @autoreleasepool { MutableArray<int> *xs = [MutableArray array]; for (int i = 0; i < 3000000; i++) { [xs addObject:i]; } Log(@\"%zu %d\", xs.count, xs[2999999]); } return 0; }\n"
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"; f.write_text(src); rc, out = run(WYVEC, "run", f); expect((rc, out) == (0, "3000000 2999999\n"), (rc, out))
        for target, asks in (([], sys.platform == "linux"), (["--target", "wasm32-wasip1"], False)):
            rc, out = run(WYVEC, "build", f, *target, "-o", Path(d) / "a.ll"); expect(rc == 0, out); ir = (Path(d) / "a.ll").read_text()
            expect(("@madvise(" in ir) == asks == ("i64 134217664, i64 %asks" in ir) and not re.search("LARGE|LONG|WHOLE|ROOM|FIRST|KEPT", ir), f"{target}: madvise {'@madvise(' in ir}")
tests["large pages"] = large_pages

def static_programs():
    """With `--static` a program needs no library where it runs, and does the same."""
    with tempfile.TemporaryDirectory() as d:
        a, b = Path(d) / "a", Path(d) / "b"; rc, out = run(WYVEC, "exe", HERE / "tests/dates.wyv", "--static", "-o", a)
        if sys.platform == "darwin": expect(rc == 1 and "`--static` is for Linux" in out and not a.exists(), out); return
        expect((rc, out) == (0, ""), out); rc, out = run(WYVEC, "exe", HERE / "tests/dates.wyv", "-o", b); expect(rc == 0, out)
        expect(run(a) == run(b), run(a)); expect(b"ld-linux" in b.read_bytes() and b"ld-linux" not in a.read_bytes()[:4096], "it asks for a library")
        rc, out = run(WYVEC, "exe", HERE / "tests/waits.wyv", "--quick", "--static", "-o", a); expect((rc, out) == (0, ""), out)
        rc, out = run(a); expect((rc, out) == (0, (HERE / "tests/waits.txt").read_text()), out)
tests["static programs"] = static_programs

def array_from_a_place():
    """`self.bytes + n` is the array from its element `n` on, not from behind its end. It is not written through: that was lost."""
    src = """@interface K
@bounds(b: n)
+ (int)sum:(const Byte *)b count:(UInteger)n;
@bounds(b: n)
+ (void)fill:(Byte *)b count:(UInteger)n;
@end
@implementation K
+ (int)sum:(const Byte *)b count:(UInteger)n { int s = 0; for (UInteger i = 0; i < n; i++) { s = s * 10 + (int)b[i]; } return s; }
+ (void)fill:(Byte *)b count:(UInteger)n { for (UInteger i = 0; i < n; i++) { b[i] = 'x'; } }
@end
@interface P : Struct
@property MutableArray<Byte> *bytes;
- (int)from:(UInteger)at;
- (int)more:(UInteger)at;
@end
@implementation P
- (int)from:(UInteger)at { return [K sum:self.bytes + at count:3]; }
- (int)more:(UInteger)at { [self.bytes addObject:9]; return [K sum:self.bytes + at count:3]; }
@end
int main(void) { @autoreleasepool {
    P o = [P new], p = [P new];
    for (int i = 0; i < 8; i++) { [o.bytes addObject:0]; [p.bytes addObject:(Byte)i]; }
    Log(@"%d %d %d", [p from:0], [p from:3], [p from:5]); Log(@"%d %d", [p more:3], [p more:7]);
    LAST
} return 0; }
"""
    with tempfile.TemporaryDirectory() as d:
        f = Path(d) / "a.wyv"; f.write_text(src.replace("LAST", "")); rc, out = run(WYVEC, "run", f); expect((rc, out) == (0, "12 345 567\n345 799\n"), (rc, out))
        f.write_text(src.replace("LAST", 'Log(@"%d", [p from:11]);')); rc, out = run(WYVEC, "run", f); expect(rc in (132, 133), (rc, out))
        for before in ("", "[self.bytes addObject:9]; "):
            f.write_text(src.replace("LAST", "").replace("return [K sum:self.bytes + at count:3]; }\n- ", before + "[K fill:self.bytes + at count:3]; return 0; }\n- ")); rc, out = run(WYVEC, "check", f)
            expect(rc != 0 and "may write through `b`" in out, (rc, out))
tests["an array from one of its places on"] = array_from_a_place

DECLARED = ["int a = 1;", 'String *a = @"s";', "P a = {1};", "MutableArray<int> *a = [MutableArray array];", "Array<int> *a = @[1];", "MutableDictionary<int> *a = [MutableDictionary dictionary];", "int a[2] = {1, 2};"]
def declared_once():
    """A name is not declared again where it is known, whatever the two are. One after the other they may have the same."""
    top = "@interface P : Struct\n@property int k;\n@end\n"
    pairs = [(x, y) for x in DECLARED for y in DECLARED]
    with tempfile.TemporaryDirectory() as d:
        def one(k):
            x, y = pairs[k]; out = []
            for n, body in enumerate([f"{x} if (YES) {{ {y} }}", f"{x} {y}", f"for (int a = 0; a < 1; a++) {{ {y} }}", f"{{ {x} }} {{ {y} }}", f"{{ {x} }} {y}", f"{{ {x} }} int (^f)(int) = ^int(int a) {{ return a; }}; Log(@\"%d\", f(1));"]):
                f = Path(d) / f"{k}_{n}.wyv"; f.write_text(top + in_main(body)); out.append((body, n, *run(WYVEC, "check", f)))
            return out
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            for body, n, rc, out in (x for xs in pool.map(one, range(len(pairs))) for x in xs):
                expect(rc != 0 and "`a` is already defined" in out if n < 3 else rc == 0, (body, rc, out))
tests["a name is declared once"] = declared_once

def cores_in_one_form():
    """Loops on several cores do the same in a program that `run` builds, where each loop has one form."""
    with tempfile.TemporaryDirectory() as d:
        for how in ([], ["--quick"]):
            exe = Path(d) / "a"; rc, out = run(WYVEC, "exe", HERE / "tests/cores.wyv", *how, "-o", exe); expect(rc == 0, out)
            rc, out = run(exe); expect((rc, out) == (0, "6000015.0 12000000\n"), out)
tests["cores in one form"] = cores_in_one_form

# New tests go above this line: what is added below it is run by each of the machines that share the tests in CI.
# Put a new test next to those that it is about, and not right above this line, where two pull requests would meet.
# `test.py 1/2` and `test.py 2/2` do half of them each. `test.py quick` leaves out those that break the emitted code on
# purpose, to see that the oracle and the tests in C notice: they are about these, not about wyvec. `test.py catches` does
# only those.
words_given = sys.argv[1:]
catches = lambda n: n.startswith(("oracle catches", "C catches"))
if "quick" in words_given: tests = {n: t for n, t in tests.items() if not catches(n)}
# `boots`: the programs without a system, and it is an error if there is no QEMU to start them in
if "boots" in words_given: tests = {"devices": devices, "a Cortex-M": cortex_m, "a small operating system": small_os, "a RISC-V": risc_v}
if "catches" in words_given: tests = {n: t for n, t in tests.items() if catches(n)}
# How many seconds the longest took on a machine of GitHub's, with three others beside them. They begin first, and the
# parts are made as long as each other by it. It need not be exact: a test that is not here counts as a short one.
SECONDS = {"sorting.wyv: as in C": 40, "arrays as properties": 20, "string variables": 26, "oracle: strings.wyv": 26, "headers agree": 40, "oracle: nested.wyv": 26,
        "in pieces: sorting.wyv": 26, "small numbers with a sign": 29, "oracle: blocks.wyv": 23, "nested": 18, "formats": 43, "data": 21, "oracle: product.wyv": 20,
        "oracle: literals.wyv": 19, "packages": 32, "evidence: airborne": 18, "oracle: pools.wyv": 18, "oracle: data.wyv": 16, "strings in structs": 15, "blocks": 35,
        "oracle: matrix.wyv without a matrix unit": 14, "counting": 13, "widening": 13, "oracle: methods.wyv in columns": 13, "oracle: output.wyv": 12, "rows that change": 12,
        "dictionaries of structs": 12, "oracle: product.wyv without a matrix unit": 12, "evidence: validated": 20, "arrays that change as properties": 44, "@available": 40, "strings that structs own": 50, "said otherwise": 34,
        "clang reads the syntax": 26, "oracle: maps.wyv": 25, "rows": 19, "debugger": 18, "oracle: library.wyv": 20, "oracle: walked.wyv": 15, "oracle: matrix.wyv": 12, "files, input, arguments": 12, "grids": 11}
SECONDS.update({f"strings in structs, by chance {k}": 25 for k in range(NAMED_PARTS)})
for t, n in [("methods of dictionaries, by chance", 65), ("structs with arrays in arrays as properties, by chance", 50), ("structs in structs in arrays as properties", 40), ("growing in an inner pool, by chance", 45), ("arrays of arrays as properties, uses", 12), ("number keys as properties", 15), ("arrays of arrays as properties, by chance", 40), ("structs with arrays in arrays as properties, uses", 12), ("methods of arrays, by chance", 25), ("arrays that grow as properties, by chance", 20), ("arrays as properties, uses", 20), ("returned arrays, uses", 15), ("dictionaries as properties, uses", 25), ("arrays of strings as properties, uses", 25), ("dictionaries as properties, by chance", 50), ("returned arrays, by chance", 15), ("arrays as properties, given by methods", 15)]:
    SECONDS.update({f"{t} {k}": n for k in range(CHANCE_PARTS)})
SECONDS |= {"quick builds": 140, "one name for two kinds, all pairs": 100}
SECONDS |= {f"one name for several kinds, by chance {k}": 55 for k in range(4)}
tests = {n: tests[n] for n in sorted(tests, key=lambda n: -SECONDS.get(n, 0))}
for asked_part in [a for a in words_given if "/" in a]:
    part, of = map(int, asked_part.split("/"))
    # those that break one source stay together, as they share its expectations
    caught = [n for n in tests if n.startswith("oracle catches")]
    parts = [[] for _ in range(of)]; sums = [0] * of
    for group in [caught] + [[n] for n in tests if n not in caught]:
        k = sums.index(min(sums)); parts[k] += group; sums[k] += sum(SECONDS.get(n, 1.5) for n in group)
    tests = {n: tests[n] for n in tests if n in parts[part - 1]}
divided = set(tests)

# `wasi`: every program, too. The two that are left out call libraries of C that are not there
if "wasi" in words_given:
    tests = {"wasi": wasi, "wasi: with files": wasi_files, "wasi: products": wasi_products, "wasi: words of 32 bits": wasi_words, "wasi: functions of C": wasi_c, "wasi: what is shared": words_shared} | {f"wasi: {p.name}": lambda p=p: wasi_as_here(p) for p in [*sorted((HERE / "tests").glob("*.wyv")), *sorted(EX.glob("*.wyv"))]
                              if "int main(" in p.read_text() and p.name not in ("notes.wyv", "things.wyv")}

late = [n for n in tests if n not in divided and "wasi" not in words_given]
if late: sys.exit(f"these tests are added after the tests are divided, and would run on each machine: {late}")

took = {}
def timed(name, t):
    start = time.monotonic()
    try: t()
    finally: took[name] = time.monotonic() - start

failed = 0
# a machine of GitHub's has nothing else to do; on one that somebody works at some of it is left
cpus = os.cpu_count() or 2
with concurrent.futures.ThreadPoolExecutor(cpus if os.environ.get("CI") else max(2, cpus - 4)) as pool:
    for name, fut in [(n, pool.submit(timed, n, t)) for n, t in tests.items()]:
        try: fut.result()
        except Exception as e:
            failed += 1; print(f"FAIL {name}\n     " + str(e).replace("\n", "\n     "))
print("the longest: " + ", ".join(f"{n} {took[n]:.0f} s" for n in sorted(took, key=took.get, reverse=True)[:20]))
print(f"{len(tests) - failed}/{len(tests)} passed")
sys.exit(failed != 0)
