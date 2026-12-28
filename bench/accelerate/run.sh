#!/bin/sh
# usage: bench/accelerate/run.sh   (macOS on a machine with SME2; WYVEC and CC may be set)
set -e
cd "$(dirname "$0")"
WYVEC=${WYVEC:-$PWD/../../lean/.lake/build/bin/wyvec}; CC=${CC:-clang}
out=$(mktemp -d); trap 'rm -rf "$out"' EXIT
"$WYVEC" build ../../lean/tests/product.wyv -o "$out/product.ll"
$CC -O2 -mcpu=native -Wno-override-module -c "$out/product.ll" -o "$out/product.o"
$CC -O2 -w main.c "$out/product.o" -framework Accelerate -o "$out/main"; "$out/main"
