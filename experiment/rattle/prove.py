#!/usr/bin/env python3
"""prove.py RATTLE-CHECKOUT [--trial]: checks noalias/ with a built Rattle, whose logic is already checked
by `rattle-macos self-test`. Keeps what it makes of the library `core` in RATTLE-CHECKOUT/build/wyve."""
from __future__ import annotations
import pathlib, subprocess, sys, time

repo = pathlib.Path(sys.argv[1]).resolve()
here = pathlib.Path(__file__).resolve().parent / "noalias"
sys.path.insert(0, str(repo / "rattle/bootstrap/macos"))
import prove_macos

out = repo / "build/wyve"
out.mkdir(parents=True, exist_ok=True)
cache = repo / "build/logic-cache"
logic = ["--checked-logic", cache / "checked_linux_logic", "--logic-hashes", cache / "linux_logic.hashes"]
for name, folder in prove_macos.collect_logic_libraries():
    logic += ["--logic", f"{name}={folder}"]
core = repo / "rattle/library/core"

def antt(option, base, pattern, prefix=""):
    return [w for f in sorted(base.glob(pattern)) for w in (option, f"{prefix}{f.relative_to(base)}={f}")]

def step(name, *words):
    start = time.monotonic()
    done = subprocess.run([str(w) for w in (repo / "build/rattle", name, *words)], cwd=repo / "rattle")
    print(f"[{name}] exit {done.returncode}, {time.monotonic() - start:.1f} s", flush=True)
    if done.returncode:
        sys.exit(done.returncode)

lib = ["--library-crates", "core", "--threads", "4"]
if not (out / "core.rti").exists():
    step("interface", "--crate-name", "core", *lib, "--codegen-output", out / "core.rtc", "--output", out / "core.rti", core / "src/lib.rt")
if not (out / "core.contracts").exists():
    impls = [w for f in sorted((core / "proofs").glob("Impls*")) for g in ([f] if f.is_file() else sorted(f.rglob("*.antt")))
             for w in ("--antt", f"../proofs/{g.relative_to(core / 'proofs')}={g}")]
    step("contracts", "--crate-name", "core", *lib, *logic, *antt("--antt", core / "specs", "**/*.antt"), *impls,
         "--max-type-depth", "2", "--untracked", "--output", out / "core.contracts", core / "src/lib.rt")
step("theorem", "--crate-name", "noalias", *lib, *logic, "--interface", out / "core.rti", "--codegen-interface", out / "core.rtc",
     "--contracts", out / "core.contracts", *antt("--spec", here / "specs", "**/*.antt"), *antt("--antt", here / "proofs", "**/*.antt"),
     "--untracked", *sys.argv[2:], "--output", out / "noalias.theorem", here / "src/lib.rt")
