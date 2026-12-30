"""Numbers in formats, by wyvec and by C's printf: formats.py <wyvec> <seed> <how many>."""
import random, subprocess, sys, tempfile
from pathlib import Path
wyvec, r, n = sys.argv[1], random.Random(int(sys.argv[2])), int(sys.argv[3])
W, C = [], []
KINDS = [("int", ["d", "i", "x", "X"], "int", lambda v: v), ("Int64", ["ld", "lld", "li", "lx", "llX"], "long long", lambda v: v), ("UInt64", ["zu", "lu", "llu", "zx", "lX"], "unsigned long long", lambda v: v), ("Byte", ["c"], "unsigned char", lambda v: v), ("double", ["f", ".0f", ".2f", ".7f", ".20f", "g", ".0g", ".3g", ".7g", ".16g", ".20g"], "double", lambda v: v)]
for i in range(n):
    t, ks, c, _ = r.choice(KINDS); k = r.choice(ks); left = r.random() < .3
    flags = "".join(f for f in r.sample("-0+ ", 4) if r.random() < .35); size = r.choice(["", "1", "2", "5", "12", "30"]); f = f"%{flags}{size}{k}"
    if t == "int": v = r.choice([0, 1, -1, 7, -42, 2**31 - 1, -2**31 + 1, r.randrange(-10**6, 10**6)])
    elif t == "Int64": v = r.choice([0, -1, 2**63 - 1, -2**63 + 1, r.randrange(-10**15, 10**15)])
    elif t == "UInt64": v = r.choice([0, 9, 10, 2**64 - 1, r.randrange(2**60)])
    elif t == "Byte": v = r.randrange(33, 126)
    else: v = r.choice(["0.0", "-0.0", "0.5", "-2.5", "1e22", "1e300", "-1e308 * 10.0", "1e308 * 10.0", "0.0 / 0.0", f"{r.uniform(-1e4, 1e4)!r}", f"{r.uniform(-1, 1)!r}", "100000.0", "999999.5", "0.00009999995", "5e-324", "2.5e-5", f"{r.uniform(-1, 1) * 10.0 ** r.randrange(-300, 300)!r}"])
    # C leaves these open, and here they are as on macOS
    if sys.platform != "darwin" and (v == "0.0 / 0.0" or k == "c"): f = f"%{size}{k}"
    vw, vc = str(v), str(v) if t == "double" else f"{v}{'ull' if t == 'UInteger' else 'll' if t == 'Int64' else ''}"
    # every other one as a string first
    W.append(f"    {{ {t} v = {vw}; Log(@\"[{f}]\", v); }}" if i % 2 else f"    @autoreleasepool {{ {t} v = {vw}; Log(@\"%@\", [String stringWithFormat:@\"[{f}]\", v]); }}"); C.append(f"    {{ {c} v = {vc if v != '0.0 / 0.0' else '__builtin_nan(\"\")'}; printf(\"[{f.replace('zx', 'llx').replace('zu', 'llu').replace('lu', 'llu').replace('llllu', 'llu').replace('lllu', 'llu')}]\\n\", v); }}")
parts = [W[i:i + 40] for i in range(0, n, 40)]
with tempfile.TemporaryDirectory() as d:
    d = Path(d); names = [f"+ (void)p{i}" for i in range(len(parts))]
    (d / "a.wyv").write_text("@interface T\n" + "".join(x + ";\n" for x in names) + "@end\n@implementation T\n" + "".join(f"{x} {{\n" + "\n".join(p) + "\n}\n" for x, p in zip(names, parts)) + "@end\nint main(void) {\n" + "".join(f"    [T p{i}];\n" for i in range(len(parts))) + "    return 0;\n}\n")
    (d / "a.c").write_text("#include <stdio.h>\nint main(void) {\n" + "\n".join(C) + "\n}\n")
    for cmd in ([wyvec, "exe", d / "a.wyv", "-o", d / "w"], ["cc", "-w", "-o", d / "c", d / "a.c"]):
        p = subprocess.run(cmd, capture_output=True, text=True)
        if p.returncode: print((p.stdout + p.stderr)[:1500]); sys.exit(2)
    a, b = (subprocess.run([d / x], capture_output=True, text=True).stdout.splitlines() for x in "wc")
    bad = [(x, y, s) for x, y, s in zip(a, b, W) if x != y]
    for x, y, s in bad[:8]: print(f"wyvec {x!r}\nC     {y!r}\n{s}")
    print(f"{n} numbers, {len(bad) + abs(len(a) - len(b))} differ"); sys.exit(bool(bad) or len(a) != len(b))
