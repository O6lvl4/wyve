#!/bin/sh
# usage: BLOOD=/path/to/blood bench/blood/run.sh   (macOS on Apple silicon; WYVEC and CC may be set too)
set -e
cd "$(dirname "$0")"
WYVEC=${WYVEC:-$PWD/../../build/wyvec}; CC=${CC:-clang}
: "${BLOOD:?set BLOOD to the blood executable}"
out=$(mktemp -d); trap 'rm -rf "$out"' EXIT
export BLOOD_CPU=native
cp -R rival "$out/rival"
(cd "$out/rival" && "$BLOOD" build rival --emit cdylib --opt 3 --emit-header "$out/rival.h" -o "$out/librival.dylib" >/dev/null)
"$WYVEC" build work.wyv -o "$out/work.ll"
"$WYVEC" build flat.wyv -o "$out/flat.ll"
"$WYVEC" build own.wyv -o "$out/own.ll"
"$WYVEC" build ../../tests/product.wyv -o "$out/matrix.ll"
for f in alloc str grow; do "$WYVEC" build $f.wyv -o "$out/$f.ll"; done
for f in c alloc_c; do $CC -O3 -mcpu=native -c $f.c -o "$out/$f.o"; done
# as wyvec does it
for f in work flat own matrix alloc str grow; do $CC -O3 -mllvm -unroll-threshold=150 -mllvm -inlinehint-threshold=700 -mcpu=native -Wno-override-module -c "$out/$f.ll" -o "$out/$f.o"; done
link="-I$out -L$out -lrival -Wl,-rpath,$out"
$CC -O2 -w main.c "$out/c.o" "$out/work.o" "$out/matrix.o" $link -o "$out/main"; "$out/main"
$CC -O2 -w sorts.c "$out/c.o" "$out/work.o" "$out/flat.o" "$out/own.o" $link -o "$out/sorts"; "$out/sorts"
$CC -O2 -w alloc.c "$out/alloc_c.o" "$out/alloc.o" $link -o "$out/alloc_run"; "$out/alloc_run"
$CC -O2 -w str.c "$out/str.o" $link -o "$out/str_run"; "$out/str_run"
$CC -O3 -mcpu=native -w grow.c "$out/grow.o" $link -o "$out/grow_run"; "$out/grow_run"
cd ../.. && "$WYVEC" run bench/blood/building.wyv -- "$WYVEC" "$BLOOD"
