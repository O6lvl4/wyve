"""asin, acos, sinh, cosh, log2, log10, exp2, cbrt and hypot against the same with 50 digits, and at their ends."""
import ctypes, math, random, struct
from decimal import Decimal as D, getcontext

ONE, TWO = ["asin", "acos", "sinh", "cosh", "log2", "log10", "exp2", "cbrt"], ["hypot", "fmin", "fmax"]

def source():
    sig, body = [], []
    for t, s in (("double", ""), ("float", "f")):
        for n in ONE: sig.append(f"+ ({t}){n}{s}:({t})x"); body.append(f"return {n}{s}(x);")
        for n in TWO: sig.append(f"+ ({t}){n}{s}:({t})x y:({t})y"); body.append(f"return {n}{s}(x, y);")
    return "@interface M\n" + ";\n".join(sig) + ";\n@end\n@implementation M\n" + "\n".join(f"{a} {{ {b} }}" for a, b in zip(sig, body)) + "\n@end\n"

def d(b): return struct.unpack("<d", struct.pack("<Q", b))[0]

def failures(library, many=600):
    c = getcontext(); c.prec, c.Emin, c.Emax = 50, -999999, 999999
    lib = ctypes.CDLL(str(library)); pi = D("3.14159265358979323846264338327950288419716939937510582097494459"); ln2, ln10 = D(2).ln(), D(10).ln(); bad = []
    def fn(n):
        single, two = n.endswith("f") and n[:-1] in ONE + TWO, n.rstrip("f") in TWO
        g = getattr(lib, f"M_{n}_" + ("y_" if two else "")); t = ctypes.c_float if single else ctypes.c_double; g.restype = t; g.argtypes = [t] * (1 + two); return g
    def odd(x, sign):  # x + sign x^3/… for atan, and sinh with factorials
        s = t = x; i = 1
        while t and abs(t) > abs(s) * D("1e-48"):
            t = -t * x * x if sign < 0 else t * x * x / ((i + 1) * (i + 2)); i += 2; s += t / i if sign < 0 else t
        return s
    def atan(x):
        k = 0
        while abs(x) > D("0.05"): x = x / (1 + (1 + x * x).sqrt()); k += 1
        return odd(x, -1) * 2 ** k
    exact = {"asin": lambda x: atan(x / ((1 - x) * (1 + x)).sqrt()), "acos": lambda x: 2 * atan(((1 - x) / (1 + x)).sqrt()), "log2": lambda x: x.ln() / ln2, "log10": lambda x: x.ln() / ln10,
             "sinh": lambda x: odd(x, 1) if abs(x) < D("0.1") else (x.exp() - (-x).exp()) / 2, "cosh": lambda x: (x.exp() + (-x).exp()) / 2, "exp2": lambda x: (x * ln2).exp(),
             "cbrt": lambda x: (abs(x).ln() / 3).exp() * (1 if x > 0 else -1), "hypot": lambda x, y: (x * x + y * y).sqrt()}
    def pick(r, n):
        small = lambda: r.uniform(-1, 1) * 2.0 ** -r.uniform(0, 40)
        if n in ("asin", "acos"): return (r.choice([r.uniform(-.999, .999), math.copysign(1 - 2.0 ** -r.uniform(1, 52), r.random() - .5), small()]),)
        if n in ("sinh", "cosh"): return (r.choice([r.uniform(-2, 2), r.uniform(-20, 20), r.uniform(-710.47, 710.47), small()]),)
        if n in ("log2", "log10"): return (r.choice([r.uniform(.5, 2), 1 + r.uniform(-1, 1) * 2.0 ** -r.uniform(1, 45), d(r.randrange(1, 0x7FF0000000000000)), d(r.randrange(1, 2 ** 52))]),)
        if n == "exp2": return (r.choice([r.uniform(-1, 1), r.uniform(-1022, 1024), r.uniform(-1074, -1022)]),)
        if n == "cbrt": return (r.choice([1, -1]) * r.choice([r.uniform(.5, 8), d(r.randrange(1, 0x7FF0000000000000)), d(r.randrange(1, 2 ** 52))]),)
        x = d(r.randrange(1, 0x7FD0000000000000)); return r.choice([(x, x * 2.0 ** r.uniform(-30, 0)), (r.uniform(-9, 9), r.uniform(-9, 9))])
    for n, f in exact.items():
        r, g, s = random.Random(n), fn(n), fn(n + "f")
        for _ in range(many):
            a = pick(r, n); want = f(*map(D, a))
            if want == 0 or not math.isfinite(float(want)): continue
            got = g(*a)
            if not math.isfinite(got) or abs(D(got) - want) > D(math.ulp(float(want))): bad.append((n, a, got, float(want)))
            a = tuple(struct.unpack("<f", struct.pack("<f", r.uniform(.01, .99)))[0] for _ in a); want = float(f(*map(D, a))); got = s(*a)
            if abs(got - want) > 2.0 ** (math.frexp(want)[1] - 24) * .51: bad.append((n + "f", a, got, want))
    inf, nan = math.inf, math.nan
    ends = {"asin": [(1, math.pi / 2), (-1, -math.pi / 2), (1.0000000000000002, nan), (nan, nan), (-0.0, -0.0)], "acos": [(1, 0.0), (-1, math.pi), (-1.5, nan), (0, math.pi / 2)],
            "sinh": [(710.4758600739439, 1.7976931348621744e308), (710.47586007394398, inf), (-inf, -inf), (-0.0, -0.0), (nan, nan)], "cosh": [(0, 1.0), (-711, inf), (-inf, inf), (nan, nan)],
            "log2": [(0, -inf), (-1, nan), (inf, inf), (nan, nan), (1, 0.0), (5e-324, -1074.0), (8, 3.0)], "log10": [(1000, 3.0), (1e22, 22.0), (0, -inf), (-1, nan), (inf, inf)],
            "exp2": [(10, 1024.0), (-1074, 5e-324), (1024, inf), (-1080, 0.0), (-inf, 0.0), (nan, nan)], "cbrt": [(27, 3.0), (-8, -2.0), (0, 0.0), (-0.0, -0.0), (-inf, -inf), (nan, nan)]}
    pairs = {"hypot": [(3, 4, 5.0), (inf, nan, inf), (nan, -inf, inf), (nan, 1, nan), (0, 0, 0.0), (1e308, 1e308, 1.4142135623730951e308), (5e-324, 0, 5e-324)],
             "fmin": [(1, 2, 1.0), (nan, 2, 2.0), (1, nan, 1.0), (nan, nan, nan), (-inf, 1, -inf)], "fmax": [(1, 2, 2.0), (nan, 2, 2.0), (1, nan, 1.0), (nan, nan, nan), (-inf, 1, 1.0)]}
    for n, all_ in {**ends, **pairs}.items():
        for *a, want in all_:
            got = fn(n)(*a)
            if not (got != got and want != want) and struct.pack("d", got) != struct.pack("d", want) and not (n == "sinh" and math.isfinite(want) and abs(got / want - 1) < 1e-15): bad.append((n, a, got, want))
    return bad
