#!/bin/bash
# build.sh COMPILER LIBRARY OUT PROGRAM..: builds rattle/PROGRAM/main.rt with the official Rattle, in the folder OUT.
# LIBRARY is the folder with its core, std and the rest. The calls of C go into an image, which `cc` links.
set -euo pipefail
rattle=$1 library=$2 out=$3; shift 3
here=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "$out"

# step STEP CRATE ROOT DEPENDENCY..
step() {
  local kind=$1 crate=$2 root=$3 options=() d; shift 3
  for d; do options+=(--interface "$out/$d.interface" --codegen-interface "$out/$d.codegen-interface"); done
  # what is copied from one crate into another
  [ "$kind" != bodies ] || options+=(--export-output "$out/$crate.rtg")
  "$rattle" "$kind" --library-crates core,os,access,heap,global,alloc,std --crate-name "$crate" --output "$out/$crate.$kind" ${options[@]+"${options[@]}"} "$root"
}

crate() {
  echo "  $1"
  for kind in interface codegen-interface bodies; do step $kind "$@"; done
}

crate core "$library/core/src/lib.rt"
crate os "$library/os/src/lib.rt" core
crate global "$library/global/src/lib.rt" core
crate access "$library/access/src/lib.rt" core os
crate alloc "$library/alloc/src/lib.rt" core global
crate heap "$library/heap/src/lib.rt" core os access alloc
crate std "$library/std/src/lib.rt" core os access heap global alloc
crate wyve "$here/wyve/src/lib.rt" core os std
crate outside "$here/outside/src/lib.rt" core os std wyve
below=$(for c in core os global access alloc heap std wyve outside; do echo "$out/$c.bodies"; done)
for program; do
  crate "$program" "$here/$program/main.rt" core os std wyve outside
  # with the optimizer, all crates as one: see cross.sh for why that may be
  "$rattle" object -O3 --whole-program --crate-name "$program" --output "$out/$program.object" "$out/$program.bodies" $below
  "$rattle" imports --crate-name "$program" --output "$out/$program.imports.o" "$out/$program.object"
  cc "$out/$program.imports.o" -o "$out/$program.image"
  "$rattle" link --unproved --crate-name "$program" --output "$out/$program" --image "$out/$program.image" "$out/$program.object"
  chmod +x "$out/$program"
done
