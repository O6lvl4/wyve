#!/usr/bin/env python3
"""How long the forms of Objective-C take, next to the plain loops they stand for: the pairs in tests/forms.wyv.

usage: bench/forms/forms.py [--slack PERCENT]

test.py looks at what LLVM makes of each pair, but times differ too much on the machines of CI. So this is to run by hand, on
a machine that does nothing else. It fails if a form takes more than PERCENT longer, 10 if it is not said."""
import os, re, subprocess, sys, tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent.parent
WYVEC = os.environ.get("WYVEC", HERE / "build/wyvec")
ROUNDS = 20
# slower, and the issue that says so
BEHIND = {"Property": 391}

# what each pair gets, and how often it is called in one round
CALLS = {
    "IntCounter": ("%s:xs", 400), "ForIn": ("%s:xs", 400), "Grid": ("%s:(int)r", 400), "Block": ("%s:xs", 400), "Passed": ("%s:xs", 400), "Init": ("%s:(int)r + 5000", 400),
    "Access": ("%s:balls count:balls.count", 400), "Reversed": ("%s:xs", 400), "Enumerated": ("%s:xs", 200), "Protocol": ("%s:speakers", 400), "Literal": ("%s:(int)r", 40000),
    "Property": ("%s:xs", 200), "Keys": ("%s:xs in:keys", 40), "Members": ("%s:xs of:members", 40),
}
# these two get rows, and the plain form the same numbers in one array: two long ones, as many short loops are something else
ROWS = {"Rows": 400, "RowsAt": 400}


def program():
    names = [*CALLS, *ROWS]
    out = ['#import "forms.wyv"', "", "int main(void) {", "    UInteger seed = 1;", "    MutableArray<int> *xs = [MutableArray array];",
           "    for (int i = 0; i < 8000; i++) { seed = (seed * 1103515245 + 12345) % 2147483648; [xs addObject:(int)(seed / 65536 % 10000)]; }",
           "    MutableArray<Ball> *balls = [MutableArray arrayWithLength:4000];", "    MutableArray<Speaker> *speakers = [MutableArray arrayWithLength:4000];",
           "    for (int i = 0; i < 4000; i++) { balls[i].y = xs[i]; speakers[i].gain = (float)xs[i]; }",
           "    MutableDictionary<int, int> *keys = [MutableDictionary dictionary];", "    MutableSet<int> *members = [MutableSet set];",
           "    for (int x in xs) { keys[x] = x ^ 5; if (x % 2 == 0) [members addObject:x]; }",
           "    MutableArray<Array<int> *> *rows = [MutableArray array];",
           "    for (UInteger i = 0; i < 2; i++) { Array<int> *part = [xs subarrayWithRange:MakeRange(i * 4000, 4000)]; [rows addObject:part]; }",
           "    Int64 kept = 0;", f"    double best[{len(names)}][2];", f"    for (int i = 0; i < {len(names)}; i++) {{ best[i][0] = 1.0e9; best[i][1] = 1.0e9; }}",
           f"    for (int round = 0; round < {ROUNDS}; round++) {{"]
    for i, n in enumerate(names):
        call, times = CALLS.get(n, ("%s:xs", ROWS.get(n)))
        # each is first once: what comes second finds its data in the cache, and its jumps foreseen
        for k, how in ((0, "new"), (1, "plain"), (1, "plain"), (0, "new")):
            this = call.replace("xs", "rows") if n in ROWS and how == "new" else call
            does = f"[F {this % (how + n)}]"
            # something is another each time, so that no call can be taken out of the loop
            changed = "balls[r % 4000].y = (int)r; " if n == "Access" else "speakers[r % 4000].gain = (float)r; " if n == "Protocol" else "" if n in ("Grid", "Init", "Literal") or n in ROWS and how == "new" else "xs[r] = (xs[r] + 2) % 10000; "
            kept = f"{does}; kept += (Int64)balls[r].x;" if n == "Access" else f"kept += (Int64){does};"
            out.append(f"        @autoreleasepool {{ double from = ProcessInfo.systemUptime; for (UInteger r = 0; r < {times}; r++) {{ {changed}{kept} }} double took = ProcessInfo.systemUptime - from; if (took < best[{i}][{k}]) best[{i}][{k}] = took; }}")
    out.append("    }")
    out += [f'    Log(@"{n} %.5f %.5f", best[{i}][0] * 1.0e6 / {CALLS.get(n, (0, ROWS.get(n)))[1]}.0, best[{i}][1] * 1.0e6 / {CALLS.get(n, (0, ROWS.get(n)))[1]}.0);' for i, n in enumerate(names)]
    return "\n".join([*out, '    Log(@"kept %lld", kept);', "    return 0;", "}", ""])


def main():
    slack = 10.0
    if sys.argv[1:2] == ["--slack"] and len(sys.argv) == 3:
        slack = float(sys.argv[2])
    elif sys.argv[1:]:
        sys.exit(__doc__)
    with tempfile.TemporaryDirectory() as d:
        d = Path(d)
        (d / "forms.wyv").write_text((HERE / "tests/forms.wyv").read_text())
        (d / "main.wyv").write_text(program())
        subprocess.run([WYVEC, "build", d / "main.wyv", "--program", "-o", d / "forms.ll"], check=True)
        # a call that is put in place in `main` may be better there than the method is by itself, and only one of the two may be
        text = re.sub(r"^(define [^\n]*@F_(?:new|plain)\w*\([^\n]*) \{$", r"\1 noinline {", (d / "forms.ll").read_text(), flags=re.M)
        (d / "forms.ll").write_text(text)
        level = re.findall(r'"([^"]+)"', re.search(r"const LEVEL: .*? = \[(.*?)\];", (HERE / "rattle/wyvec/main.rt").read_text()).group(1))
        subprocess.run([os.environ.get("WYVE_CLANG", "clang"), *level, "-Wno-override-module", "-o", d / "forms", d / "forms.ll", "-lm"], check=True)
        said = subprocess.run([d / "forms"], check=True, capture_output=True, text=True).stdout
    slow = []
    print(f"{'form':12}{'new us':>10}{'plain us':>10}{'times':>8}")
    for line in said.splitlines():
        n, *took = line.split()
        if n == "kept": continue
        new, plain = map(float, took)
        print(f"{n:12}{new:10.4f}{plain:10.4f}{new / plain:8.2f}")
        is_slow = new > plain * (1 + slack / 100)
        if is_slow != (n in BEHIND): slow.append(n if is_slow else f"{n} is not any more: take it out of BEHIND, and close #{BEHIND[n]}")
    if slow: sys.exit("slower than what they stand for: " + ", ".join(slow))


if __name__ == "__main__":
    main()
