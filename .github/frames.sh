#!/bin/sh
# Does a program made by the compiler $1 move the stack by more than a page at once? Says how much it looked at, for each kind of build.
set -e
. tests/scripts/far.sh
uname -m
for how in "" --quick --debug; do
  WYVE_CACHE= "$1" exe tests/large_frames.wyv $how -o frames && ./frames
  echo "$how: $(looked frames), $(pages frames)"
  found=$(far frames); [ -z "$found" ] || { echo "$found"; exit 1; }
  looked frames | grep -qv ' 0 with' && [ "$(pages frames)" = "by pages" ]
done
# What is taken of the stack comes first in every function, in the text of each test and once LLVM has put calls in place
. tests/scripts/taken_first.sh
n=0; debugged=0; : > found
for f in tests/*.wyv examples/*.wyv; do
  for how in "" "--program --debug"; do
    WYVE_CACHE= "$1" build $f $how -o one.ll > /dev/null 2>&1 || continue
    n=$((n + 1)); [ -z "$how" ] || debugged=$((debugged + 1)); { late one.ll; [ -n "$how" ] || odd one.ll; } | sed "s|^|$f $how: |" >> found
  done
done
echo "$n texts looked at, $debugged of them for a debugger, $(wc -l < found | tr -d ' ') with something taken late"; cat found
[ "$n" -gt 300 ] && [ "$debugged" -gt 100 ] && [ ! -s found ]
