#!/bin/bash
# get.sh FOLDER: the compiler that Wyve is built with, from https://github.com/wyve-lang/rattle (MACOS.md there), for
# x86-64 Linux. This sum is what is trusted, not the place it comes from.
set -euo pipefail
sum=ded5f692c97b289282cee53401376300e772762f6356e9f5409bf4bb7e5b959a
mkdir -p "$1"
curl -sSfL --retry 3 -o "$1/rattle.tar.xz" https://github.com/wyve-lang/rattle/releases/download/macos-2/rattle-linux-x86_64.tar.xz
echo "$sum  $1/rattle.tar.xz" | sha256sum --check --quiet
tar -xJf "$1/rattle.tar.xz" -C "$1" --strip-components=1; rm "$1/rattle.tar.xz"
