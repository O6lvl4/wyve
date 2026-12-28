"""How long a build takes, for the same eleven programs in Wyve and in Blood.
Every round changes one number in the source. Both compilers may keep what they made of the
rest; the rows that say so measure a Wyve that keeps nothing."""
import os, re, shutil, statistics, subprocess, sys, tempfile, time
from pathlib import Path
here, wyvec, blood = Path(__file__).parent, sys.argv[1], sys.argv[2]
env = {**os.environ, "BLOOD_CPU": "native", "WYVE_CPU": "native"}
def run(*a, cwd=None, more={}):
    p = subprocess.run([str(x) for x in a], cwd=cwd, env={**env, **more}, capture_output=True, text=True)
    if p.returncode: sys.exit(f"{a}\n{p.stdout}{p.stderr}")
with tempfile.TemporaryDirectory() as d:
    d = Path(d); env["WYVE_CACHE"] = str(d / "cache")
    wsrc = (here / "work.wyv").read_text() + "\n" + (here / "flat.wyv").read_text()
    bsrc = (here / "rival/lib.blood").read_text()
    assert wsrc.count("2166136261") == 1 and bsrc.count("2166136261") == 1
    shutil.copytree(here / "rival", d / "rival"); w = d / "w.wyv"; b = d / "rival/lib.blood"
    k = iter(range(1, 10**6))
    def edit(): n = 2166136261 + next(k); w.write_text(wsrc.replace("2166136261", str(n))); b.write_text(bsrc.replace("2166136261", str(n)))
    def wyve(_): run(wyvec, "lib", w, "-o", d / "w.dylib")
    def afresh(_): run(wyvec, "lib", w, "-o", d / "w.dylib", more={"WYVE_CACHE": ""})
    def rival(*more): return lambda _: run(blood, "build", "rival", "--emit", "cdylib", *more, "-o", d / "b.dylib", cwd=d / "rival")
    rows = {}
    def measure(name, f):
        def g(r): f(r)
        out = []
        for r in range(9):
            edit(); t = time.perf_counter(); g(r); out.append((time.perf_counter() - t) * 1000)
        rows[name] = out
    def copies(text, names, n):
        """The same source `n` times over, every name of its own numbered."""
        return "\n".join(re.sub(r"(?<!\.)\b(" + "|".join(names) + r")\b", rf"\g<1>{k}", text) for k in range(n))
    first = time.perf_counter(); edit(); rival("--opt", "3")(0); first = (time.perf_counter() - first) * 1000
    measure("library: Wyve", wyve)
    measure("library: Wyve, without clang", lambda _: run(wyvec, "build", w, "-o", d / "w.ll"))
    measure("library: Blood --opt 3", rival("--opt", "3"))
    measure("library: Blood, default", rival())
    measure("check only: Wyve", lambda _: run(wyvec, "check", w))
    measure("check only: Blood", lambda _: run(blood, "check", cwd=d / "rival"))
    many = 25
    wmany = copies(wsrc, ["Work", "Flat", "Ball"], many)
    head, tail = bsrc.split("\n", 1)
    bmany = head + "\n" + copies(tail, re.findall(r"fn (\w+)", tail) + re.findall(r'@export\("(\w+)"\)', tail) + ["Ball"], many)
    wsrc, bsrc = wmany, bmany
    def edit(): n = 2166136261 + next(k); w.write_text(wsrc.replace("2166136261", str(n), 1)); b.write_text(bsrc.replace("2166136261", str(n), 1))
    lines = (len(wsrc.splitlines()), len(bsrc.splitlines()))
    measure(f"{lines[0]} lines: Wyve", wyve)
    measure(f"{lines[0]} lines: Wyve, keeping nothing", afresh)
    measure(f"{lines[1]} lines: Blood", rival())
    print(f"{'milliseconds':40}{'median':>9}{'fastest':>9}{'slowest':>9}")
    for n, v in rows.items(): print(f"{n:40}{statistics.median(v):9.0f}{min(v):9.0f}{max(v):9.0f}")
    print(f"{'(the very first Blood build':40}{first:9.0f})")
    print("sizes:", (d / "w.dylib").stat().st_size, "bytes for Wyve,", (d / "b.dylib").stat().st_size, "for Blood, which brings its runtime")
