#!/bin/bash
# get.sh FOLDER: the compiler that Wyve is built with, from https://github.com/wyve-lang/rattle (MACOS.md there), for
# x86-64 Linux. This sum is what is trusted, not the place it comes from.
set -euo pipefail
sum=52d7a978e963692f8b5885592c2c550deeee32841d5a124a59de7adfeb81dda4
mkdir -p "$1"
curl -sSfL --retry 3 -o "$1/rattle.tar.xz" https://github.com/wyve-lang/rattle/releases/download/macos-1/rattle-linux-x86_64.tar.xz
echo "$sum  $1/rattle.tar.xz" | sha256sum --check --quiet
tar -xJf "$1/rattle.tar.xz" -C "$1" --strip-components=1; rm "$1/rattle.tar.xz"
