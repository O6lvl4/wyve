#!/bin/bash
# cross.sh RATTLE TARGET OUT: builds wyvec for another machine. RATTLE is the folder that get.sh fills. TARGET is
# arm64-macos or aarch64-linux; the libraries of C are found there when it starts.
set -euo pipefail
target=$2
case $target in arm64-macos) c=/usr/lib/libSystem.B.dylib ;; aarch64-linux) c=libc.so.6 ;; *) echo "no such target: $target" >&2; exit 2 ;; esac
out=$(realpath -m "$3"); mkdir -p "$(dirname "$out")"; rattle=$(realpath "$1")
# paths go into the binary: these are the same wherever it is built
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
ln -s "$rattle/library" "$work/library"; ln -s "$(cd "$(dirname "$0")/.." && pwd)" "$work/rattle"; cd "$work"
l=library w=rattle
# `-O3` takes for granted that nothing undefined happens: `proofs.sh` shows it of `wyve`, and all three crates are in the Rust
# dialect, where `as` cuts off and an overflow stops the program
"$rattle/build/rattle" build --unproved -O3 --target "$target" --image $c --crate-name main --output "$out" --library-crates core,os,access,heap,global,alloc,std \
  core=$l/core/src/lib.rt os=$l/os/src/lib.rt,core global=$l/global/src/lib.rt,core access=$l/access/src/lib.rt,core,os \
  alloc=$l/alloc/src/lib.rt,core,global heap=$l/heap/src/lib.rt,core,os,access,alloc std=$l/std/src/lib.rt,core,os,access,heap,global,alloc \
  wyve=$w/wyve/src/lib.rt,core,os,std outside=$w/outside/src/lib.rt,core,os,std,wyve main=$w/wyvec/main.rt,core,os,std,wyve,outside
chmod +x "$out"
