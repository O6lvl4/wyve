#!/usr/bin/env python3
"""corpus.py FOLDER: every program that lean/test.py gives to wyvec, each in a folder of its own, and FOLDER/list.
The tests run with a stand-in that keeps what it is given and only checks it, so nothing is compiled."""
import concurrent.futures, contextlib, hashlib, io, os, shutil, sys
from pathlib import Path

ROOT, folder = Path(__file__).resolve().parents[1], Path(sys.argv[1]).resolve()
shutil.rmtree(folder, ignore_errors=True); folder.mkdir(parents=True)
stand_in = folder / "wyvec"
stand_in.write_text(f"""#!/bin/bash
for a in "$@"; do case "$a" in *.wyv) if [ -f "$a" ]; then
  d=$(cd "$(dirname "$a")" && pwd -P)
  case "$d/" in {ROOT}/*) ;; *)
    h=$(cat "$d"/*.wyv | shasum | cut -c1-16)-$(basename "$a" .wyv)
    if mkdir "{folder}/$h" 2>/dev/null; then cp "$d"/*.wyv "{folder}/$h/"; echo "{folder}/$h/$(basename "$a")" >> "{folder}/found"; fi;; esac
  exec "{ROOT}/lean/.lake/build/bin/wyvec" check "$a"; fi;; esac; done
exit 1
""")
stand_in.chmod(0o755)
source = (ROOT / "lean/test.py").read_text().split("\nfailed = 0\n")[0]
sys.argv = [sys.argv[0]]
space = {"__file__": str(ROOT / "lean/test.py"), "__name__": "corpus"}
exec(compile(source, "test.py", "exec"), space)
space["WYVEC"] = stand_in
def one(t):
    with contextlib.suppress(Exception): t()
with contextlib.redirect_stdout(io.StringIO()), concurrent.futures.ThreadPoolExecutor(6) as pool:
    list(pool.map(one, [t for n, t in space["tests"].items() if not n.startswith("oracle catches")]))
own = [f for top in ("lean/tests", "examples", "bench", "experiment") for f in (ROOT / top).rglob("*.wyv") if f.name != "Package.wyv"]
for f in own:
    to = folder / "own" / f.relative_to(ROOT); to.parent.mkdir(parents=True, exist_ok=True)
for top in ("lean/tests", "examples", "bench", "experiment"):
    for f in (ROOT / top).rglob("*.wyv"):
        to = folder / "own" / f.relative_to(ROOT); to.parent.mkdir(parents=True, exist_ok=True); shutil.copy(f, to)
found = sorted(set((folder / "found").read_text().split())) + sorted(str(folder / "own" / f.relative_to(ROOT)) for f in own)
(folder / "list").write_text("".join(f"{f}\n" for f in found)); print(len(found), "programs")
