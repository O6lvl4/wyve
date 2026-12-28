"""Expressions that mix types, by wyvec and by C: widening.py <wyvec> <seed> <how many>. A value gets a wider type
without a cast, and has to come out as in C."""
import random, subprocess, sys, tempfile
from pathlib import Path
wyvec, r, n = sys.argv[1], random.Random(int(sys.argv[2])), int(sys.argv[3])
VARS = {"c": 0, "k": 0, "a": 1, "b": 1, "l": 2, "f": 3, "g": 3, "d": 4}   # byte, int, 64 bits, float, double

def worked(x, y):
    """The type two values meet in: 9 is a whole number that is written out, and None is not allowed."""
    if x == 9 and y == 9: return 9
    if 9 in (x, y): x = y = min(x, y)
    if {x, y} in ({1, 3}, {2, 3}, {2, 4}): return None
    return max(x, y, 1)

def value(depth):
    if depth == 0 or r.random() < .2:
        return r.choice([lambda: r.choice(list(VARS.items()))] * 3 + [lambda: (str(r.randrange(1, 9)), 9), lambda: (r.choice(["0.5", "2.25", "1.1"]), 4), lambda: (r.choice(["0.5f", "3.1f"]), 3)])()
    while True:
        (x, s), (y, t) = value(depth - 1), value(depth - 1); u = worked(s, t)
        if u is None: continue
        op = r.choice("+-*/" if u in (3, 4) else "+-*/%")
        # no division by zero, and no product that is too large
        if op in "/%": y, t = (str(r.randrange(1, 9)), 9) if u not in (3, 4) else (r.choice([("0.5", 4), ("3", 9)])); u = worked(s, t)
        if op == "*" and u not in (3, 4): x = f"({x}) % 50"; s = s if s in (2, 9) else 1; u = worked(s, t); y = f"({y}) % 50"
        return f"({x} {op} {y})", u

W, C = [], []
while len(W) < n:
    e, t = value(r.randint(1, 3))
    to = r.choice({9: [1, 2, 4], 0: [1, 2, 3, 4], 1: [1, 2, 4], 2: [2], 3: [3, 4], 4: [4]}[t])
    names = {1: ("int", "%d", "int", "%d"), 2: ("WYVInt64", "%lld", "long long", "%lld"), 3: ("float", "%.12f", "float", "%.12f"), 4: ("double", "%.12f", "double", "%.12f")}[to]
    W.append(f"    {{ {names[0]} v = {e}; WYVLog(@\"{names[1]}\", v); }}"); C.append(f"    {{ {names[2]} v = {e}; printf(\"{names[3]}\\n\", v); }}")
start = lambda i64, byte: f"{byte} c = 200, k = 7; int a = -13, b = 41; {i64} l = 5000000011; float f = 1.1f, g = -7.3f; double d = 0.1;\n"
with tempfile.TemporaryDirectory() as d:
    d = Path(d)
    (d / "a.wyv").write_text("int main(void) {\n" + start("WYVInt64", "WYVByte") + "\n".join(W) + "\n    return 0;\n}\n")
    # each operation in its own type, not fused with the next
    (d / "a.c").write_text("#include <stdio.h>\n#pragma STDC FP_CONTRACT OFF\nint main(void) {\n" + start("long long", "unsigned char") + "\n".join(C) + "\n}\n")
    for cmd in ([wyvec, "exe", d / "a.wyv", "-o", d / "w"], ["cc", "-w", "-ffp-contract=off", "-o", d / "c", d / "a.c"]):
        p = subprocess.run(cmd, capture_output=True, text=True, timeout=120)
        if p.returncode:
            said = p.stdout + p.stderr; print(said[:600])
            if "a.wyv:" in said: print((d / "a.wyv").read_text().splitlines()[int(said.split("a.wyv:")[1].split()[0].split(":")[0]) - 1])
            sys.exit(2)
    a, b = (subprocess.run([d / x], capture_output=True, text=True, timeout=20).stdout.splitlines() for x in "wc")
    bad = [(x, y, s) for x, y, s in zip(a, b, W) if x != y]
    for x, y, s in bad[:8]: print(f"wyvec {x}\nC     {y}\n{s}")
    print(f"{n} expressions, {len(bad) + abs(len(a) - len(b))} differ"); sys.exit(bool(bad) or len(a) != len(b))
