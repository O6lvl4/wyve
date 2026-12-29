#!/usr/bin/env python3
"""prove.py RATTLE-CHECKOUT [OPTION]..: checks the proofs of the crate wyve with a built Rattle, whose logic is already
checked by `rattle-macos self-test`. `--trial` reports what is unproved, and `--only PREFIX` looks at some functions.
Keeps what it makes of the libraries in RATTLE-CHECKOUT/build/wyve."""
import pathlib, subprocess, sys, time

repo, here = pathlib.Path(sys.argv[1]).resolve(), pathlib.Path(__file__).resolve().parent / "wyve"
sys.path.insert(0, str(repo / "rattle/bootstrap/macos"))
import prove_macos

out = repo / "build/wyve"; out.mkdir(parents=True, exist_ok=True)
cache = repo / "build/logic-cache"
logic = ["--checked-logic", cache / "checked_linux_logic", "--logic-hashes", cache / "linux_logic.hashes"]
for name, folder in prove_macos.collect_logic_libraries(): logic += ["--logic", f"{name}={folder}"]
LIBRARY = ["core", "os", "global", "access", "alloc", "heap", "std"]
common = ["--library-crates", ",".join(LIBRARY), "--threads", "4"]

def antt(option, base, prefix=""):
    return [w for f in sorted(base.rglob("*.antt")) for w in (option, f"{prefix}{f.relative_to(base)}={f}")]
def step(name, *words):
    start = time.monotonic()
    done = subprocess.run([str(w) for w in (repo / "build/rattle", name, *words)], cwd=repo / "rattle")
    print(f"[{name} {words[1]}] exit {done.returncode}, {time.monotonic() - start:.1f} s", flush=True)
    if done.returncode: sys.exit(done.returncode)

below = []
for c in LIBRARY:
    base = repo / "rattle/library" / c
    if not (out / f"{c}.rti").exists():
        step("interface", "--crate-name", c, *common, *[w for d in below for w in ("--interface", out / f"{d}.rti", "--codegen-interface", out / f"{d}.rtc")],
             "--codegen-output", out / f"{c}.rtc", "--output", out / f"{c}.rti", base / "src/lib.rt")
    below.append(c)
faces = [w for d in LIBRARY for w in ("--interface", out / f"{d}.rti", "--codegen-interface", out / f"{d}.rtc")]
for k, c in enumerate(LIBRARY):
    if (out / f"{c}.contracts").exists(): continue
    base, under = repo / "rattle/library" / c, LIBRARY[:k]
    impls = [w for f in sorted((base / "proofs").glob("Impls*")) for g in ([f] if f.is_file() else sorted(f.rglob("*.antt")))
             for w in ("--antt", f"../proofs/{g.relative_to(base / 'proofs')}={g}")]
    step("contracts", "--crate-name", c, *common, *logic, *faces[:4 * k], *[w for d in under for w in ("--contracts", out / f"{d}.contracts")],
         *antt("--antt", base / "specs"), *impls, "--untracked", "--output", out / f"{c}.contracts", base / "src/lib.rt")
step("theorem", "--crate-name", "wyve", *common, *logic, *faces, *[w for d in LIBRARY for w in ("--contracts", out / f"{d}.contracts")],
     *antt("--spec", here / "specs"), *antt("--antt", here / "proofs"), "--untracked", *sys.argv[2:], "--output", out / "wyve.theorem", here / "src/lib.rt")
# a library is not proved without this
if "--trial" not in sys.argv and "--only" not in sys.argv:
    step("typing", "--crate-name", "wyve", *common, *logic, "--untracked", *[w for d in LIBRARY for w in ("--contracts", out / f"{d}.contracts")],
         "--output", out / "wyve.typing", out / "wyve.theorem")
