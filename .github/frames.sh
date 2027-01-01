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
