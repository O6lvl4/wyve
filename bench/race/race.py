#!/usr/bin/env python3
"""Wyve against C without checks, C++, Rust, Blood and Zig, and an exit code of 1 if Wyve loses to any.

Rust, Blood and Zig run if `rustc`, `blood` and `zig` are there; RUSTC, BLOOD and ZIG say where. Zig has no checks, by `ReleaseFast`.

usage: bench/race/race.py [--slack PERCENT | --report]

A case is lost if Wyve needs more than SLACK percent longer than another, in each of three goes: so
one busy moment of the machine is no defeat. C may not contract `a * b + c` into one rounding, which gives other results;
Wyve only does that where a kernel asks for it. What is lost today stands in debts.json, with the
ratio it must not get worse than, by itself for C and as `case / Rust` for the others. A case that is not there may not be lost. One that is there
and is no slower than C any more has to be taken out, so the list only gets shorter.

--report prints the same, but only a wrong result is an error: for machines that are shared.
"""
import json, os, pathlib, platform, shutil, statistics, subprocess, sys, tempfile, time

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parent.parent
WYVEC = os.environ.get("WYVEC", str(ROOT / "build/wyvec"))
CC = os.environ.get("CC", "clang")
RUSTC = os.environ.get("RUSTC") or shutil.which("rustc")
BLOOD = os.environ.get("BLOOD") or shutil.which("blood") or shutil.which("blood", path=str(pathlib.Path.home() / ".blood/bin"))
ZIG = os.environ.get("ZIG") or shutil.which("zig")
OTHERS = ["C", "C++", "Rust", "Blood", "Zig"]


MACHINE = "-march=native" if platform.machine() == "x86_64" else "-mcpu=native"


def rust(out, kind="staticlib"):
    return [RUSTC, "--edition", "2021", "-C", "opt-level=3", "-C", "target-cpu=native", "-C", "panic=abort", "--crate-type", kind, "-A", "warnings", HERE / "rival.rs", "-o", out]


def blood(package, out):
    return [BLOOD, "build", package, "--emit", "cdylib", "--opt", "3", "-o", out]


def builds(out):
    """How long it takes to make a library of eleven programs, in turns. Blood keeps what did not change,
    so a number in it changes each time."""
    env = {**os.environ, "WYVE_CACHE": "", "WYVE_CPU": "native", "BLOOD_CPU": "native"}
    how = {"C": [CC, "-O3", MACHINE, "-shared", ROOT / "bench/blood/c.c", "-o", out / "c.so"],
           "Wyve": [WYVEC, "lib", ROOT / "bench/blood/work.wyv", "-o", out / ("w.dylib" if platform.system() == "Darwin" else "w.so")]}
    if RUSTC:
        how["Rust"] = rust(out / "r.so", "cdylib")
    if BLOOD:
        shutil.copytree(ROOT / "bench/blood/rival", out / "timed", dirs_exist_ok=True)
        how["Blood"] = blood("rival", out / "b.dylib")
    source = (ROOT / "bench/blood/rival/lib.blood").read_text()
    took = {k: [] for k in how}
    for go in range(9):
        for name, command in how.items():
            if name == "Blood":
                (out / "timed/lib.blood").write_text(source.replace("2166136261", str(2166136261 + time.time_ns() % 10**8)))
            start = time.perf_counter()
            done = subprocess.run(command, env=env, cwd=out / "timed" if name == "Blood" else None, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
            if done.returncode:
                sys.exit(f"{command[0]} failed:\n{done.stdout}")
            took[name].append((time.perf_counter() - start) * 1e6)
    return "building 11 programs", {k: statistics.median(v) for k, v in took.items()}


def build(out):
    objects = []
    for source in (HERE / "race.wyv", HERE / "numbers.wyv", ROOT / "bench/blood/work.wyv", ROOT / "tests/product.wyv"):
        objects.append(str(out / (source.stem + ".o")))
        # for this very processor, as C is
        subprocess.run([WYVEC, "lib", source, "-o", objects[-1]], check=True, env={**os.environ, "WYVE_CPU": "native"})
    for source in (HERE / "rival.c", ROOT / "bench/blood/c.c"):
        objects.append(str(out / (source.stem + "_c.o")))
        subprocess.run([CC, "-O3", MACHINE, "-ffp-contract=off", "-c", source, "-o", objects[-1]], check=True)
    objects.append(str(out / "rival_cpp.o"))
    subprocess.run([CC, "-std=c++17", "-O3", MACHINE, "-c", HERE / "rival.cpp", "-o", objects[-1]], check=True)
    if RUSTC:
        objects += [str(out / "librival_rs.a"), "-DRUST"]
        subprocess.run(rust(objects[-2]), check=True)
    if BLOOD:
        objects += ["-DBLOOD", f"-Wl,-rpath,{out}"]
        for where, name in ((ROOT / "bench/blood/rival", "rival"), (HERE / "rival", "strings")):
            shutil.copytree(where, out / name, dirs_exist_ok=True)
            subprocess.run(blood(name, out / f"lib{name}.dylib"), check=True, cwd=out / name, env={**os.environ, "BLOOD_CPU": "native"}, stdout=subprocess.DEVNULL)
            objects.append(str(out / f"lib{name}.dylib"))
    if ZIG:
        # a library of its own, so that it has the functions of numbers that come with Zig, as a program in Zig does
        lib = out / f"librival_zig.{'dylib' if platform.system() == 'Darwin' else 'so'}"
        subprocess.run([ZIG, "build-lib", "-dynamic", "-O", "ReleaseFast", "-mcpu=native", "-lc", "--cache-dir", out / "zig", "--global-cache-dir", out / "zig", f"-femit-bin={lib}", HERE / "rival.zig"], check=True, cwd=out)
        objects += ["-DZIGLANG", str(lib), f"-Wl,-rpath,{out}"]
    subprocess.run([CC, "-O2", "-w", HERE / "main.c", *objects, "-lm", "-lpthread", "-o", out / "race"], check=True)
    return out / "race"


def repeats(case):
    """The same strings or digits over and over, which a processor learns by heart, as it does not outside of a race. What
    is won there was often lost where nothing repeats. So these are shown, and nothing is lost by them."""
    return case.startswith(("equal, ", "order, ", "sum lists of ")) and not case.endswith((", mixed", ", all the same"))


def judge(ratio, debt, slack):
    """`won`, `lost`, `owed` (known, and no worse) or `paid` (known, and now no slower than C at all)."""
    if debt is None:
        return "won" if ratio <= 1 + slack else "lost"
    return "paid" if ratio <= 1 else "owed" if ratio <= debt * (1 + slack) else "lost"


def main():
    slack, report = 0.05, sys.argv[1:] == ["--report"]
    if sys.argv[1:2] == ["--slack"] and len(sys.argv) == 3:
        slack = float(sys.argv[2]) / 100
    elif sys.argv[1:] and not report:
        sys.exit(__doc__)
    machine = f"{platform.system()}-{platform.machine()}"
    debts = json.loads((HERE / "debts.json").read_text()).get(machine, {})
    # by case and rival: the times of the two in the go that was best for Wyve
    best, wrong, order = {}, set(), []

    def note(case, times):
        if case not in order:
            order.append(case)
        for other in OTHERS:
            if other in times:
                key, now = case if other == "C" else f"{case} / {other}", (times[other], times["Wyve"])
                if key not in best or now[1] / now[0] < best[key][1] / best[key][0]:
                    best[key] = now

    def how(key):
        return judge(best[key][1] / best[key][0], debts.get(key), slack)

    def open_(case):
        return not repeats(case) and any(how(k) in ("lost", "owed") for k in best if k.split(" / ")[0] == case)

    with tempfile.TemporaryDirectory() as d:
        race = build(pathlib.Path(d))
        for go in range(3):
            name, times = builds(pathlib.Path(d))
            note(name, times)
            if not open_(name):
                break
        again = []
        for go in range(3):
            for line in subprocess.run([race, *again], check=True, capture_output=True, text=True).stdout.splitlines():
                name, *times, same = line.split("\t")
                if same != "same":
                    wrong.add(name)
                note(name, {k: float(v) for k, v in zip(["C", "Wyve", "C++", "Rust", "Blood", "Zig"], times) if v != "-"})
            again = [n for n in order[1:] if open_(n)]
            if not again:
                break
    if os.getloadavg()[0] > (os.cpu_count() or 1) / 2:
        print(f"The machine is busy (load {os.getloadavg()[0]:.1f}): losses may be its fault. Try again when it is quiet.")
    print("Wyve's time by that of the others: below 1, Wyve is faster. `*` is lost, `!` known and lost, `~` repeats and does not count")
    print(f"{'':32}" + "".join(f"{o:>9}" for o in OTHERS))
    bad = []
    for case in order:
        cells = []
        for other in OTHERS:
            key = case if other == "C" else f"{case} / {other}"
            if key not in best:
                cells.append(f"{'':>9}")
                continue
            if repeats(case):
                cells.append(f"{best[key][1] / best[key][0]:8.2f}~")
                continue
            h = how(key)
            cells.append(f"{best[key][1] / best[key][0]:8.2f}" + {"lost": "*", "owed": "!"}.get(h, " "))
            if h in ("lost", "paid"):
                bad.append((key, h))
        if case in wrong:
            bad.append((case, "WRONG"))
        print(f"{case:32}" + "".join(cells))
    present = {o for k in best for o in ([k.split(" / ")[1]] if " / " in k else ["C"])}
    for name in debts.keys() - best.keys():
        if (name.split(" / ")[1] if " / " in name else "C") in present:
            bad.append((name, "in debts.json, and there is no such case"))
    for name, h in bad:
        print({"lost": f"LOST: {name}", "paid": f"WON: {name}. Take it out of debts.json", "WRONG": f"WRONG RESULT: {name}"}.get(h, f"{name}: {h}"))
    if not bad:
        print(f"nothing lost{f', {len(debts)} known' if debts else ''}")
    return 1 if (wrong if report else bad) else 0


if __name__ == "__main__":
    sys.exit(main())
