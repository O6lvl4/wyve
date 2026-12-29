#!/usr/bin/env python3
"""Checks the proofs of the crate wyve.

    prove.py RATTLE SOURCE WORK [OPTION]..

RATTLE is the folder with build/rattle, and SOURCE a checkout of the repository that it was built from: linux/prove.sh
gets both. What is made of the logic and the libraries stays in WORK, and is taken from there the next time; a WORK is for
one Rattle. `--trial` reports what is unproved, and `--only PREFIX` looks at some functions."""
import hashlib, os, pathlib, re, struct, subprocess, sys, time

rattle, source, work = (pathlib.Path(a).resolve() for a in sys.argv[1:4]); more = sys.argv[4:]
here = pathlib.Path(__file__).resolve().parent / "wyve"; root = source / "rattle"
work.mkdir(parents=True, exist_ok=True)

def step(name, *words):
    start = time.monotonic()
    done = subprocess.run([str(w) for w in (rattle / "build/rattle", name, *words)], cwd=root)
    print(f"[{name} {words[1]}] exit {done.returncode}, {time.monotonic() - start:.1f} s", flush=True)
    if done.returncode: sys.exit(done.returncode)

# ---- The logic: what `write_call_table` and `hash_logic` in bootstrap/steps.sh do

def call_table(to):
    """The model of x86, under the names that the logic knows it by. Its sums leave out the header with the license."""
    names = []
    for line in (root / "logic/linux/table/model.lock").read_text().splitlines():
        want, path = line.split(); lines = (source / "x86-model" / path).read_bytes().splitlines(keepends=True); k = 0
        if lines and lines[0].startswith(b"-- Copyright "):
            for i, l in enumerate(lines):
                if not re.fullmatch(rb"--( [^\r\n]*)?\r?\n?", l): break
                if re.match(rb"-- (SPDX-License-Identifier: |Modified by )", l): k = i + 1; break
        body = b"".join(lines[k:])
        if hashlib.sha256(body).hexdigest() != want: sys.exit(f"{path} differs from logic/linux/table/model.lock")
        name = path.split("/", 3)[3]; names.append(name); f = to / name; f.parent.mkdir(parents=True, exist_ok=True)
        f.write_bytes(re.sub(rb"\bX86(User)?\.([A-Z])", rb"RattleCallTable.\2", body))
    for name in names:
        parent = to
        for part in name.removesuffix(".antt").split("/"):
            lib = parent / "Lib.antt"; line = f"pub mod {part}"
            if not pathlib.Path(f"{parent}.antt").exists() and (not lib.exists() or line not in lib.read_text().splitlines()):
                with lib.open("a") as f: f.write(line + "\n")
            parent = parent / part

def libraries():
    """The name and the folder of each library of the logic, each after those it needs."""
    text, out = (root / "bazel/BUILD.bazel").read_text(), []
    places = {"antt:std": "antt/lib", "antt:native": "antt/lib/native", "antt:text": "antt/lib/native-text", "antt:reals": "antt/lib/reals"}
    for part in ("compiler_logic", "stated_logic", "logic", "linux_logic"):
        block = re.search(rf'name = "{part}",\n(.*?)^\)', text, re.S | re.M)[1]
        for label, name in re.findall(r'"//([^"]+)": "([^"]+)"', block):
            folder = root / places.get(label, label.replace("antt:", "antt/port/"))
            out.append((name, work / "call-table" if label == "logic/linux/table" else folder / "src"))
    return out

def hashed(name, folder):
    files = sorted((os.path.relpath(os.path.join(d, f), folder) for d, _, fs in os.walk(folder, followlinks=True) for f in fs if f.endswith(".antt")), key=os.fsencode)
    if not files: sys.exit(f"nothing in {folder}")
    text = b"".join((folder / f).read_bytes() + b"\0" for f in files)
    return f"{name} {hashlib.sha256(struct.pack('<Q', len(text)) + text).hexdigest()} {' '.join(files)}\n"

if not (work / "call-table").exists(): call_table(work / "call-table.new"); (work / "call-table.new").rename(work / "call-table")
named = libraries(); threads = ["--threads", "4"]
hashes, checked, done = work / "logic.hashes", work / "logic", work / "logic.done"
now = "".join(hashed(*l) for l in named)
if not done.exists() or hashes.read_text() != now:
    if any(f != done and f.suffix == ".contracts" for f in work.iterdir()): sys.exit(f"the logic is another one than that in {work}: take an empty folder")
    hashes.write_text(now); checked.mkdir(exist_ok=True)
    step("logic", "--crate-name", "logic", "--output", checked, *threads, "--logic-hashes", hashes, *[w for n, f in named for w in ("--logic", f"{n}={f}")])
    done.touch()
logic = ["--checked-logic", checked, "--logic-hashes", hashes] + [w for n, f in named for w in ("--logic", f"{n}={f}")]

# ---- The libraries, and then the compiler

LIBRARY = ["core", "os", "global", "access", "alloc", "heap", "std"]
common = ["--library-crates", ",".join(LIBRARY), *threads]

def antt(option, base, prefix=""):
    return [w for f in sorted(base.rglob("*.antt")) for w in (option, f"{prefix}{f.relative_to(base)}={f}")]

def kept(what, make):
    """Makes a file unless it is there already, whole or not at all."""
    if not (work / f"{what}.ok").exists(): make(); (work / f"{what}.ok").touch()

def faces(crates): return [w for d in crates for w in ("--interface", work / f"{d}.rti", "--codegen-interface", work / f"{d}.rtc")]
def contracts(crates): return [w for d in crates for w in ("--contracts", work / f"{d}.contracts")]

for k, c in enumerate(LIBRARY):
    kept(f"{c}.rti", lambda: step("interface", "--crate-name", c, *common, *faces(LIBRARY[:k]), "--codegen-output", work / f"{c}.rtc",
                                  "--output", work / f"{c}.rti", root / "library" / c / "src/lib.rt"))
for k, c in enumerate(LIBRARY):
    base = root / "library" / c
    impls = [w for f in sorted((base / "proofs").glob("Impls*")) for g in ([f] if f.is_file() else sorted(f.rglob("*.antt")))
             for w in ("--antt", f"../proofs/{g.relative_to(base / 'proofs')}={g}")]
    kept(f"{c}.contracts", lambda: step("contracts", "--crate-name", c, *common, *logic, *faces(LIBRARY[:k]), *contracts(LIBRARY[:k]), *antt("--antt", base / "specs"), *impls,
                                        "--untracked", "--output", work / f"{c}.contracts", base / "src/lib.rt"))
step("theorem", "--crate-name", "wyve", *common, *logic, *faces(LIBRARY), *contracts(LIBRARY), *antt("--spec", here / "specs"), *antt("--antt", here / "proofs"),
     "--untracked", *more, "--output", work / "wyve.theorem", here / "src/lib.rt")
# a library is not proved without this
if "--trial" not in more and "--only" not in more:
    step("typing", "--crate-name", "wyve", *common, *logic, "--untracked", *contracts(LIBRARY), "--output", work / "wyve.typing", work / "wyve.theorem")
