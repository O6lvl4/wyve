#!/usr/bin/env python3
"""Wyve against C without checks, and an exit code of 1 if Wyve loses.

usage: bench/race/race.py [--slack PERCENT]

A case is lost if Wyve needs more than SLACK percent longer than C, in each of three goes: so
one busy moment of the machine is no defeat. C may not contract `a * b + c` into one rounding, which gives other results;
Wyve only does that where a kernel asks for it. What is lost today stands in debts.json, with the
ratio it must not get worse than. A case that is not there may not be lost. One that is there
and is won has to be taken out, so the list only gets shorter.
"""
import json, os, pathlib, platform, subprocess, sys, tempfile

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parent.parent
WYVEC = os.environ.get("WYVEC", str(ROOT / "lean/.lake/build/bin/wyvec"))
CC = os.environ.get("CC", "clang")


def build(out):
    objects = []
    for source in (HERE / "race.wyv", ROOT / "bench/blood/work.wyv", ROOT / "lean/tests/product.wyv"):
        objects.append(str(out / (source.stem + ".o")))
        subprocess.run([WYVEC, "lib", source, "-o", objects[-1]], check=True)
    for source in (HERE / "rival.c", ROOT / "bench/blood/c.c"):
        objects.append(str(out / (source.stem + "_c.o")))
        subprocess.run([CC, "-O3", "-march=native" if platform.machine() == "x86_64" else "-mcpu=native", "-ffp-contract=off", "-c", source, "-o", objects[-1]], check=True)
    subprocess.run([CC, "-O2", "-w", HERE / "main.c", *objects, "-lm", "-lpthread", "-o", out / "race"], check=True)
    return out / "race"


def judge(ratio, debt, slack):
    """`won`, `lost`, `owed` (known, and no worse) or `paid` (known, and now won)."""
    if ratio <= 1 + slack:
        return "won" if debt is None else "paid"
    return "owed" if debt is not None and ratio <= debt * (1 + slack) else "lost"


def main():
    slack = 0.05
    if sys.argv[1:2] == ["--slack"] and len(sys.argv) == 3:
        slack = float(sys.argv[2]) / 100
    elif sys.argv[1:]:
        sys.exit(__doc__)
    machine = f"{platform.system()}-{platform.machine()}"
    debts = json.loads((HERE / "debts.json").read_text()).get(machine, {})
    best, wrong = {}, set()
    with tempfile.TemporaryDirectory() as d:
        race = build(pathlib.Path(d))
        again = []
        for go in range(3):
            for line in subprocess.run([race, *again], check=True, capture_output=True, text=True).stdout.splitlines():
                name, c, wyve, same = line.split("\t")
                c, wyve = float(c), float(wyve)
                if same != "same":
                    wrong.add(name)
                if name not in best or wyve / c < best[name][1] / best[name][0]:
                    best[name] = (c, wyve)
            again = [n for n, (c, w) in best.items() if judge(w / c, debts.get(n), slack) in ("lost", "owed")]
            if not again:
                break
    print(f"{'microseconds':32}{'C':>11}{'Wyve':>11}{'Wyve/C':>9}")
    bad = []
    for name, (c, wyve) in best.items():
        how = "WRONG" if name in wrong else judge(wyve / c, debts.get(name), slack)
        print(f"{name:32}{c:11.2f}{wyve:11.2f}{wyve / c:9.2f}  {'' if how == 'won' else how}")
        if how in ("lost", "WRONG", "paid"):
            bad.append((name, how))
    for name in debts.keys() - best.keys():
        bad.append((name, "in debts.json, and there is no such case"))
    for name, how in bad:
        print({"lost": f"LOST: {name}", "paid": f"WON: {name}. Take it out of debts.json", "WRONG": f"WRONG RESULT: {name}"}.get(how, f"{name}: {how}"))
    if not bad:
        print(f"nothing lost{f', {len(debts)} known' if debts else ''}")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
