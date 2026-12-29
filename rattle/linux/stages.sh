#!/bin/bash
# stages.sh OUT: rattle/Stages.lean as a program, OUT/stages-lean, after `lake build` in lean/
set -euo pipefail
out=$(realpath "$1"); cd "$(dirname "$0")/../../lean"
lake env lean -R ../rattle -c "$out/stages-lean.c" ../rattle/Stages.lean
# only what there is a source for: what an older build left behind stays in the folder
objects=()
while read -r f; do for o in ".lake/build/ir/${f%.lean}.c.o.export" ".lake/build/ir/${f%.lean}.c.o"; do [ ! -f "$o" ] || { objects+=("$o"); break; }; done; done < <(find Wyve Wyve.lean -name '*.lean')
lake env leanc -O2 -o "$out/stages-lean" "$out/stages-lean.c" "${objects[@]}"
