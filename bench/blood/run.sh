#!/bin/sh
# usage: BLOOD=/path/to/blood bench/blood/run.sh   (macOS on Apple silicon; WYVEC and CC may be set too)
set -e
cd "$(dirname "$0")"
WYVEC=${WYVEC:-$PWD/../../lean/.lake/build/bin/wyvec}; CC=${CC:-clang}
: "${BLOOD:?set BLOOD to the blood executable}"
out=$(mktemp -d); trap 'rm -rf "$out"' EXIT
export BLOOD_CPU=native
cp -R rival "$out/rival"
(cd "$out/rival" && "$BLOOD" build rival --emit cdylib --opt 3 --emit-header "$out/rival.h" -o "$out/librival.dylib" >/dev/null)
"$WYVEC" build work.wyv -o "$out/work.ll"
"$WYVEC" build flat.wyv -o "$out/flat.ll"
"$WYVEC" build ../../lean/tests/matrix.wyv -o "$out/matrix.ll"
$CC -O3 -mcpu=native -c c.c -o "$out/c.o"
for f in work flat matrix; do $CC -O2 -mcpu=native -Wno-override-module -c "$out/$f.ll" -o "$out/$f.o"; done
link="-I$out -L$out -lrival -Wl,-rpath,$out"
$CC -O2 -w main.c "$out/c.o" "$out/work.o" "$out/matrix.o" $link -o "$out/main"; "$out/main"
$CC -O2 -w sorts.c "$out/c.o" "$out/work.o" "$out/flat.o" $link -o "$out/sorts"; "$out/sorts"
python3 build_time.py "$WYVEC" "$BLOOD"
