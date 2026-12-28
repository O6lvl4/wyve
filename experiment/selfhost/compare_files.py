#!/usr/bin/env python3
"""Hold program.wyv against the loader of wyvec, which is in Lean: programs of several files that import each
other, those of the repository and some put together at random. Without packages.

    python3 experiment/selfhost/compare_files.py [how many random programs] [seed]"""
import concurrent.futures as cf, random, subprocess, sys, tempfile
from pathlib import Path
from compare_trees import HERE, ROOT, WYVEC, module

NAMES = ["Ball", "Cube", "World", "Table", "Meters", "Mode", "Before", "Length"]

def declaration(r, n):
    """Of `n`, mostly what the parser takes, and names that other files may have."""
    use = lambda: r.choice([*NAMES, "int", "int", "float"]); x = r.choice("abcdefgh") + str(r.randrange(90))
    return r.choice([
        lambda: f"typedef struct {{ {use()} a; {use()} b; }} {n};", lambda: f"@interface {n} : WYVStruct\n@property {use()} a;\n- (void)go:({use()})x;\n@end\n@implementation {n}\n- (void)go:({use()})x {{ {use()} y = x; self.a = y; }}\n@end",
        lambda: f"@interface {n}\n+ ({use()})f:({use()})x {r.choice(NAMES)}:({use()} *)y;\n@end\n@implementation {n}\n+ ({use()})f:({use()})x {r.choice(NAMES)}:({use()} *)y {{ {use()} z = [{use()} f:x {r.choice(NAMES)}:y]; return z.{r.choice(NAMES)}; }}\n@end",
        lambda: f"typedef {use()} {n};", lambda: f"typedef {use()} (^{n})({use()} a, {use()} b);", lambda: f"typedef WYV_ENUM(int, {n}) {{ {x}A, {x}B = 4 }};", lambda: f"typedef enum {{ {x}A }} {n};", lambda: f"const {use()} {x} = {r.randrange(9)};", lambda: "const int K = 1;",
        lambda: f"@implementation {n}\n+ (int)f {{ for ({use()} q in xs) {{ WYVArray<{use()}> *ys = g; [{use()} {use()}]; }} return ({use()}){{1}}.a; }}\n@end", lambda: f"@class {n};", lambda: "int main(void) { return 0; }", lambda: f"@interface {n} ()\n+ (void)h;\n@end"])()

def program(r, d):
    """Files in a folder or two. The first is the one to begin with."""
    paths = ["main.wyv"] + r.sample(["a.wyv", "b.wyv", "c.wyv", "parts/a.wyv", "parts/d.wyv", "parts/deep/e.wyv"], r.randint(1, 4))
    names = r.sample(NAMES, len(NAMES)); out = {}
    for i, p in enumerate(paths):
        up = "../" * p.count("/"); lines = []
        for q in r.sample(paths, r.randint(0, len(paths) - 1)) if r.random() < .9 else [r.choice(paths)] * 2:
            if q == p and r.random() < .9: continue
            how = up + q if r.random() < .8 else r.choice([f"./{up}{q}", f"parts/../{up}{q}" if not up else f"{up}./{q}", f"{up}{q}"])
            if r.random() < .015: how = r.choice(["/a.wyv", "none.wyv", "a.txt", ".wyv", "Package.wyv", "parts/", "x/../../b"])
            lines.append(f'#import "{how}"')
        mine = [names.pop() for _ in range(r.randint(0, 2)) if names] + ([r.choice(NAMES)] if r.random() < .08 else [])
        body = [declaration(r, n) for n in mine] + [module(r)] * (r.random() < .06) + ["// é"] * (r.random() < .05)
        out[p] = "\n".join(lines + body) + r.choice(["", "\n", "\n\n"])
        if r.random() < .03: k = r.randrange(len(out[p]) + 1); out[p] = out[p][:k] + r.choice(["{", "}", ";", "typedef", "@", '"', "@interface"]) + out[p][k:]
    for p, t in out.items(): (d / p).parent.mkdir(parents=True, exist_ok=True); (d / p).write_text(t)
    return d / "main.wyv"

def main():
    n, seed = int(sys.argv[1]) if len(sys.argv) > 1 else 3000, int(sys.argv[2]) if len(sys.argv) > 2 else 1
    r = random.Random(seed)
    with tempfile.TemporaryDirectory() as d:
        d = Path(d).resolve(); starts = []
        subprocess.run([WYVEC, "exe", HERE / "files.wyv", "-o", d / "files"], check=True)
        for f in sorted(p for top in ("lean/tests", "examples", "bench", "experiment") for p in (ROOT / top).rglob("*.wyv")):
            if "packages" not in f.parts: starts.append(f)
        ours = len(starts)
        # what Lean writes goes beside a file, so those of the repository are reached from here
        for i, f in enumerate(starts): (d / f"own{i}.wyv").write_text(f'#import "{Path(*[".."] * (len(d.parts) - 1)) / f.relative_to("/")}"\n'); starts[i] = d / f"own{i}.wyv"
        for i in range(n): starts.append(program(r, d / f"p{i}"))
        def lean(k):
            (d / f"list{k}").write_text("".join(f"{s}\n" for s in starts[k::6]))
            subprocess.run(["lake", "env", "lean", "--run", HERE / "DumpTrees.lean", d / f"list{k}", "program"], check=True, cwd=ROOT / "lean")
        def one(s):
            p = subprocess.run([d / "files", s], capture_output=True, timeout=60)
            return p.returncode, p.stdout.decode(errors="replace"), Path(f"{s}.lean").read_bytes().decode(errors="replace")
        with cf.ThreadPoolExecutor(6) as pool: list(pool.map(lean, range(6))); got = list(pool.map(one, starts))
        bad = wrong = 0; kinds = set()
        for s, (code, wyve, there) in zip(starts, got):
            failed = there.startswith("error "); wrong += failed
            if failed: kinds.add(" ".join(w for w in there.split()[2:7] if "`" not in w))
            # there are no packages in Wyve yet, and it says so
            if wyve == there and code == failed or "packages are not here yet" in wyve and "`@import` needs" in there: continue
            bad += 1
            if bad <= 6:
                print(f"{s}\n  wyve ({code}): {wyve[:600]}\n  lean:     {there[:600]}")
                if s.name == "main.wyv": print("".join(f"--- {f.relative_to(s.parent)}\n{f.read_text()}\n" for f in sorted(s.parent.rglob("*.wyv")))[:1800])
        print(f"{ours} files and {n} random programs: {wrong} with a mistake ({len(kinds)} kinds of them), {bad} differ")
        sys.exit(bad > 0)

if __name__ == "__main__": main()
