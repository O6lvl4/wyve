#!/usr/bin/env python3
"""Measures what a checked reference costs: README.md. One program at a time, the ways in turn, so that
other work on the machine meets all of them. The least time of each counts.

    python3 experiment/references/run.py [rounds] [--sizes 1000,100000] [--ways 1,7,9]

Way 1 is always measured, since the others are compared with it, and the one after the last of refs.h is Rust."""
import subprocess, sys, tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
WAYS = ["C, malloc", "C, same allocator", "place+number, every use", "place+number, weak only", "pointer+number, every use", "pointer+number, weak only", "the same in 8 bytes", "8 bytes, owners counted", "weak counted", "back references tied", "tied, no counts", "tied, the table owns", "Rust, safe"]
RUST = len(WAYS) - 1
BEST = 1      # what the others are compared with

def main():
    words = sys.argv[1:]
    sizes = [1000, 100000, 1000000]
    if "--sizes" in words: i = words.index("--sizes"); sizes = [int(n) for n in words[i + 1].split(",")]; del words[i:i + 2]
    ways = list(range(RUST + 1))
    if "--ways" in words: i = words.index("--ways"); ways = sorted({BEST, *map(int, words[i + 1].split(","))}); del words[i:i + 2]
    rounds = int(words[0]) if words else 3
    with tempfile.TemporaryDirectory() as d:
        d = Path(d); runs = {}
        for b in ("list", "tree", "lru"):
            for w in ways:
                if w == RUST: continue
                subprocess.run(["clang", "-std=gnu11", "-O2", "-mcpu=native", f"-DWAY={w}", HERE / f"{b}.c", "-o", d / f"{b}{w}"], check=True)
                runs[b, w] = [d / f"{b}{w}"]
        subprocess.run(["rustc", "-O", "-C", "target-cpu=native", "-o", d / "rust", HERE / "refs.rs"], check=True, stderr=subprocess.DEVNULL)
        for b in ("list", "tree", "lru"): runs[b, RUST] = [d / "rust", b]
        print("| | " + " | ".join(WAYS[w] for w in ways) + " |\n|---|" + "---|" * len(ways))
        for n in sizes:
            for b in ("list", "tree", "lru"):
                least, sums = {}, {}
                for _ in range(rounds):
                    for w in ways:
                        out = subprocess.run([*map(str, runs[b, w]), str(n)], capture_output=True, text=True, check=True, timeout=120).stdout
                        for line in out.splitlines():
                            what, time, total = line.split()
                            least[what, w] = min(float(time), least.get((what, w), 1e300))
                            if sums.setdefault(what, total) != total: sys.exit(f"{what}: {WAYS[w]} came to something else")
                for what in sums:
                    print(f"| {what}, {n:,} | " + " | ".join(f"{least[what, w]:.2f} ns" + ("" if w == BEST else f" ({least[what, w] / least[what, BEST]:.2f}x)") for w in ways) + " |", flush=True)

if __name__ == "__main__": main()
