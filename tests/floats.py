"""`floatValue` against C's `strtof`: floats.py <library> <how many>."""
import ctypes, decimal, random, struct, sys
decimal.getcontext().prec = 300; random.seed(5)
number = ctypes.CDLL(sys.argv[1]).F_number_; number.restype = ctypes.c_float; number.argtypes = [ctypes.c_char_p, ctypes.c_size_t]
strtof = ctypes.CDLL(None).strtof; strtof.restype = ctypes.c_float; strtof.argtypes = [ctypes.c_char_p, ctypes.c_void_p]
bits = lambda x: struct.pack("f", x)
at = lambda k: struct.unpack("f", struct.pack("I", k))[0]
def middle():
    """Exactly between two neighbours, or very near to that."""
    k = random.choice([random.randrange(1, 0x7f7fffff), random.randrange(1, 0x800000), random.randrange(0x7f000000, 0x7f800000)])
    a = decimal.Decimal(at(k)); b = decimal.Decimal(at(k + 1)) if k < 0x7f7fffff else decimal.Decimal(2)**128
    m = (a + b) / 2 * (1 + random.choice([0, 1, -1]) * decimal.Decimal(10)**-random.randrange(9, 60))
    return random.choice(["", "-"]) + format(m, random.choice("ef"))
MAKE = [middle, middle, lambda: repr(at(random.randrange(0x7f800000))), lambda: f"{random.randrange(10**9)}.{random.randrange(10**6)}",
        lambda: f"{random.randrange(10**20)}e{random.randrange(-70, 60)}"]
bad = 0
for s in ["1.00000017881393432617187499", "1.000000178813934326171875", "1.00000017881393432617187501", "3.4028235677973366e38", "3.4028235677973365e38", "1e39", "-1e400", "16777217",
          "16777217.0000000001", "1e-46", "7.0064923216240853e-46", "7.0064923216240854e-46", "-0", "", "abc", "0.1"] + [random.choice(MAKE)() for _ in range(int(sys.argv[2]))]:
    got, want = number(s.encode(), len(s)), strtof(s.encode(), None)
    if bits(got) != bits(want) and bad < 8: print("WRONG", s, got, want); bad += 1
sys.exit(bad > 0)
