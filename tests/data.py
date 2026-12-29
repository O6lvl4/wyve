"""`doubleValue` and `sort` against Python's: data.py <library> <seed> <seconds>."""
import ctypes, decimal, math, random, struct, sys, time
L = ctypes.CDLL(sys.argv[1]); random.seed(int(sys.argv[2])); decimal.getcontext().prec = 1200
number = L.Data_number_; number.restype = ctypes.c_double; number.argtypes = [ctypes.c_char_p, ctypes.c_size_t]
bits = lambda x: struct.pack("d", x)
any_double = lambda n: struct.unpack("d", struct.pack("Q", random.getrandbits(n)))[0]
def wrong(s):
    got, want = number(s.encode(), len(s)), float(s)
    if bits(got) != bits(want): print("WRONG", s[:80], len(s), repr(got), repr(want)); return 1
    return 0
def middle(x):
    """Exactly between two neighbours, or a little above."""
    s = format(decimal.Decimal(x) + decimal.Decimal(math.ulp(x)) / 2, "e"); i = s.index("e")
    return s if random.random() < .5 else s[:i] + ("" if "." in s else ".") + "0" * random.randrange(3) + "1" + s[i:]
MAKE = [lambda: repr(any_double(64)), lambda: repr(random.getrandbits(52) * 2.0**-1074),
        lambda: f"{random.randrange(10**random.randrange(1, 20))}.{random.randrange(10**random.randrange(1, 20))}",
        lambda: f"{random.random() * 10**random.randrange(-5, 9):.2f}",
        lambda: f"{random.randrange(10**random.randrange(1, 40))}e{random.randrange(-345, 320)}",
        lambda: middle(abs(any_double(62)))]
bad = sum(map(wrong, ["0", "-0", "0.0", "1", "-1.5", "+2", "00012.500", "1e22", "1e23", "123456789012345678", "9007199254740993", "9007199254740992.5",
    "9007199254740993.0000000000000000000000001", "5e-324", "2.4703282292062327e-324", "2.4703282292062328e-324", "2.2250738585072011e-308",
    "2.2250738585072014e-308", "1.7976931348623157e308", "1.7976931348623158e308", "1.7976931348623159e308", "1e309", "1e-400", "1e400", ".5", "5.",
    "0.1", "0.30000000000000004", "1e0000000000000000005", "0e999999999999", "6.02214076e+23", "1" + "0" * 400, "0." + "0" * 400 + "1",
    "1" * 800 + "e-790", "0." + "3" * 900, "9" * 330, "1" + "0" * 800 + "e-800", "1" + "0" * 779 + "1e-780", "9007199254740993" + "0" * 800 + "1e-801"]))
for s, want in (("", 0), ("abc", 0), ("12abc", 12), ("1.5.2", 1.5), ("1e", 1), ("1e+", 1), ("-", 0), (".", 0), ("3 4", 3)):
    if number(s.encode(), len(s)) != want: print("WRONG", repr(s)); bad += 1
n, end = 0, time.time() + float(sys.argv[3])
while time.time() < end and bad < 8:
    for _ in range(200):
        s = random.choice(MAKE)()
        if "n" not in s: bad += wrong(s); n += 1
print(n, "numbers")
sort = L.Data_sort_count_; sort.argtypes = [ctypes.POINTER(ctypes.c_int), ctypes.c_size_t]; slowest = 0
for size in [*range(40), 100, 1000, 30000, 200000]:
    for f in (lambda i: random.randrange(-2**31, 2**31), lambda i: i, lambda i: -i, lambda i: 7, lambda i: random.randrange(3), lambda i: i % 17, lambda i: min(i, size - i)):
        v = [f(i) for i in range(size)]; c = (ctypes.c_int * size)(*v); t = time.time(); sort(c, size); t = time.time() - t
        if size == 200000: slowest = max(slowest, t)
        if list(c) != sorted(v): print("WRONG order", size); bad += 1
print(f"the slowest 200000 took {slowest * 1e3:.1f} ms"); sys.exit(bad > 0)
