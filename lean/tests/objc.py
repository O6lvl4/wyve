"""The same source, by wyvec and by clang as Objective-C: random programs of loops, `switch`es, jumps, and
calls that change what is read beside them. objc.py <wyvec> <seed> <how many functions>. For macOS."""
import random, subprocess, sys, tempfile
from pathlib import Path

HEAD = """#import <Foundation/Foundation.h>
#define WYVLog(f, ...) printf("%s\\n", [[NSString stringWithFormat:f, ##__VA_ARGS__] UTF8String])
typedef unsigned long WYVUInteger;
"""

class Maker:
    def __init__(self, r): self.r, self.names = r, 0
    def new(self): self.names += 1; return f"k{self.names}"
    def value(self, depth=2):
        r = self.r
        if depth == 0 or r.random() < .3: return r.choice(["a", "b", "c", "p", "q", str(r.randrange(9)), "xs[0]", "xs[1]", "xs[2]"])
        v = lambda: self.value(depth - 1)
        return r.choice([lambda: f"({v()} + {v()}) % 97", lambda: f"({v()} - {v()}) % 97", lambda: f"({v()} * {v()}) % 89", lambda: f"({self.test(depth - 1)} ? {v()} : {v()})", lambda: f"-{v()}".replace("--", "- -"), lambda: f"+ {v()}",
                         lambda: f"[T bump:xs count:m by:{v()}]", lambda: f"[T sum:{v()} and:{v()} and:{v()}]", lambda: f"({v()} + [T bump:xs count:m by:{v()}] + {v()}) % 91"])()
    def test(self, depth=1):
        r = self.r; t = f"{self.value(depth)} {r.choice(['<', '>', '==', '!=', '<=', '>='])} {self.value(depth)}"
        return r.choice([t, t, f"({t}) {r.choice(['&&', '||'])} {self.value(0)} < {self.value(0)}", f"!({t})"])
    def change(self):
        r = self.r; x = r.choice(["a", "b", "c", "p", "q", "xs[0]", "xs[1]", "xs[2]"])
        return r.choice([lambda: f"{x} = {self.value()}", lambda: f"{x} = {self.value()}", lambda: f"{x} = ({x} + 1) % 50", lambda: f"[T bump:xs count:m by:{self.value(1)}]"])()
    def body(self, depth, loop, switch):
        """In braces, or a single statement without."""
        if self.r.random() < .4: return self.one(depth, loop, switch, True)
        return "{ " + self.many(depth, loop, switch) + " }"
    def many(self, depth, loop, switch): return " ".join(self.one(depth, loop, switch) for _ in range(self.r.randint(0, 3)))
    def one(self, depth, loop, switch, alone=False):
        r = self.r; again = lambda l=loop, s=switch: self.body(depth - 1, l, s); k = self.new()
        few = [lambda: self.change() + ";"] * 3 + [lambda: ";"] + [lambda: "break;"] * (2 * (loop or switch)) + [lambda: "continue;"] * (2 * loop) + [lambda: f"return {self.value(1)};"] * (r.random() < .3)
        if depth <= 0: return r.choice(few)()
        def branch():
            # an `if` without `else` before an `else` would take it, here as there
            return f"if ({self.test()}) {again()}" + (f" else {again()}" if r.random() < .6 else "")
        def loops():
            top = r.randint(1, 5); inner = lambda: self.body(depth - 1, True, False)
            return r.choice([lambda: f"for (int {k} = 0; {k} < {top}; {k}++) {inner()}", lambda: f"for (WYVUInteger {k} = 0; {k} < {top}; {k}++) {inner()}", lambda: f"for (int {k} = {top}, {k}b = 0; {k} > {k}b; {k}--, {k}b++) {inner()}",
                lambda: f"{{ int {k} = 0; for (;;) {{ {k}++; if ({k} > {top}) break; {self.many(depth - 1, True, False)} }} }}", lambda: f"{{ int {k} = 9; for ({k} = 0, a = b; {k} < {top}; {self.change()}, {k} += 2) {inner()} }}",
                lambda: f"{{ int {k} = 0; for (; {k} < {top}; {k}++) {inner()} }}", lambda: f"for (int {k} = 0; {k} < {top};) {{ {k} += 1; {self.many(depth - 1, True, False)} }}", lambda: f"{{ int {k} = 0; while ({k} < {top}) {{ {k}++; {self.many(depth - 1, True, False)} }} }}",
                lambda: f"{{ int {k} = 0; do {{ {k}++; {self.many(depth - 1, True, False)} }} while ({k} < {top}); }}", lambda: f"{{ int {k} = 0; do {k}++; while ({k} < {top}); a = {k}; }}"])()
        def switches():
            labels = r.sample(range(-3, 8), r.randint(1, 5)); out = f"switch ({self.value(1)} % 6) {{ "; at = r.randrange(len(labels) + 2)
            for i, l in enumerate(labels):
                if i == at: out += f"default: {self.many(depth - 1, loop, True)} {r.choice(['break;', ''])} "
                out += f"case {l}: " + r.choice(["", self.many(depth - 1, loop, True) + " " + r.choice(["break;", "break;", ""]) + " ", "{ " + self.many(depth - 1, loop, True) + " break; } "])
            return out + ("default: " + self.many(depth - 1, loop, True) + " " if at == len(labels) else "") + ("break; " if r.random() < .5 or out.rstrip().endswith(":") else "") + "}"
        return r.choice(few + [branch] * 4 + [loops] * 4 + [switches] * 4)()

def source(r, n):
    m = Maker(r); fs = [f"+ (int)f{i}:(int)p b:(int)q in:(int *)xs count:(WYVUInteger)m" for i in range(n)]
    bodies = [f"{{ int a = p; int b = q; int c = 1; {' '.join(m.one(3, False, False) for _ in range(r.randint(1, 4)))} return (a * 7 + b * 5 + c * 3) % 9973; }}" for _ in fs]
    out = "@interface T\n@bounds(xs: m)\n+ (int)bump:(int *)xs count:(WYVUInteger)m by:(int)n;\n+ (int)sum:(int)a and:(int)b and:(int)c;\n" + "".join("@bounds(xs: m)\n" + f + ";\n" for f in fs) + "@end\n@implementation T\n"
    out += "+ (int)bump:(int *)xs count:(WYVUInteger)m by:(int)n { xs[0] = (xs[0] + n) % 71; xs[1] = xs[0] - xs[1] % 5; if (n > 3) xs[2] = n; return xs[1]; }\n+ (int)sum:(int)a and:(int)b and:(int)c { return (a * 100 + b * 10 + c) % 1009; }\n"
    out += "".join(f"{f}\n{b}\n" for f, b in zip(fs, bodies)) + "@end\nint main(void) {\n    int xs[3];\n"
    for i in range(n):
        out += f"    for (int p = -1; p < 6; p += 2) for (int q = 0; q < 4; q++) {{ xs[0] = p; xs[1] = q; xs[2] = 2; int r = [T f{i}:p b:q in:xs count:3]; WYVLog(@\"{i}: %d %d %d %d\", r, xs[0], xs[1], xs[2]); }}\n"
    return out + "    return 0;\n}\n"

def main():
    wyvec, seed, n = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); text = source(random.Random(seed), n)
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); (d / "a.wyv").write_text(text)
        (d / "a.m").write_text(HEAD + text.replace("@bounds(xs: m)\n", "").replace("@interface T", "__attribute__((objc_root_class)) @interface T"))
        for cmd in ([wyvec, "exe", d / "a.wyv", "-o", d / "w"], ["clang", "-w", "-O1", "-fwrapv", "-framework", "Foundation", "-o", d / "o", d / "a.m"]):
            p = subprocess.run(cmd, capture_output=True, text=True)
            if p.returncode: print(p.stdout + p.stderr); print(text if n < 3 else ""); sys.exit(2)
        w, o = (subprocess.run([d / x], capture_output=True, text=True, timeout=60) for x in "wo")
        if w.stdout == o.stdout and w.returncode == o.returncode: print(f"{n} functions, {len(o.stdout.splitlines())} runs: the same"); return
        for a, b in zip(w.stdout.splitlines() + ["(end)"], o.stdout.splitlines() + ["(end)"]):
            if a != b: print(f"wyvec {a} (exit {w.returncode})\nclang {b}"); i = int(b.split(":")[0]) if b[0] != "(" else 0; print([l for l in text.splitlines()][text.splitlines().index("@implementation T") + 4 + 2 * i]); break
        sys.exit(1)

main()
