#!/bin/sh
# usage: bench/names/run.sh   (needs rustc; BLOOD=/path/to/blood adds Blood; WYVEC and CXX may be set too)
set -e
cd "$(dirname "$0")"
WYVEC=${WYVEC:-$PWD/../../lean/.lake/build/bin/wyvec}; CXX=${CXX:-clang++}
out=$(mktemp -d); trap 'rm -rf "$out"' EXIT
"$WYVEC" lib names.wyv -o "$out/names.o"
rustc -C opt-level=3 -C target-cpu=native -C panic=abort --crate-type staticlib names.rs -o "$out/librust.a"
if [ -n "$BLOOD" ]; then
  cp -R rival "$out/rival"
  (cd "$out/rival" && BLOOD_CPU=native "$BLOOD" build rival --emit cdylib --opt 3 -o "$out/librival.dylib" >/dev/null)
  with="-DBLOOD -L$out -lrival -Wl,-rpath,$out"
fi
$CXX -std=c++17 -O3 -mcpu=native main.cpp "$out/names.o" "$out/librust.a" $with -o "$out/main"
"$out/main"
