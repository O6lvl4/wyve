#!/usr/bin/env bash
# generations.sh SYSTEM OUT: builds the compiler in Wyve for the system it runs on, in the folder of the repository. SYSTEM is macos-arm64, linux-x86_64 or
# linux-arm64. It is no script in Wyve, as it gets the first wyvec.
#
# The `wyvec` of the release before, which selfhost/before.txt names with its hashes, builds the first generation. That builds the second, and the second the
# third. The first was made by another compiler and may differ. The second and the third have to be the same, byte for byte, and the second goes to OUT.
set -euo pipefail
system=$1 out=$2; mkdir -p "$out"; out=$(cd "$out" && pwd); work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
version=$(head -1 selfhost/before.txt); sum=$(awk -v s="$system" '$1 == s { print $2 }' selfhost/before.txt); [ -n "$sum" ] || { echo "no hash for $system"; exit 1; }
pack=wyvec-$system.tar.xz
# WYVE_BEFORE is a folder with that file, for when the release is still a draft. Its hash is asked for all the same.
if [ -n "${WYVE_BEFORE:-}" ]; then cp "$WYVE_BEFORE/$pack" "$work/"; else curl -sSfL --retry 3 -o "$work/$pack" "https://github.com/wyve-lang/wyve/releases/download/v$version/$pack"; fi
if command -v sha256sum > /dev/null; then got=$(sha256sum "$work/$pack"); else got=$(shasum -a 256 "$work/$pack"); fi
[ "${got%% *}" = "$sum" ] || { echo "$pack of $version has another hash: ${got%% *}"; exit 1; }
tar -xJf "$work/$pack" -C "$work"; by=$work/wyvec-$system/wyvec
echo "from $("$by" --version), $sum"
# all have one name, as the signature on a Mac holds the name of the file
for i in 1 2 3; do
  mkdir "$work/$i"; SECONDS=0
  WYVE_CACHE='' "$by" run selfhost/scripts/build.wyv --release -- "$by" "$work/$i/wyvec"
  by=$work/$i/wyvec; echo "generation $i: $("$by" --version), $SECONDS s"
done
if ! cmp "$work/2/wyvec" "$work/3/wyvec"; then echo "the second and the third generation differ"; exit 1; fi
echo "the second and the third generation are the same"
cp "$work/2/wyvec" "$out/wyvec"
printf 'wyvec is written in Wyve. This one was built by itself, after a generation that wyvec %s built (%s, sha256 %s).\n' "$version" "$pack" "$sum" > "$out/BUILT-BY"
