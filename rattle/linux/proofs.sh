#!/bin/bash
# Checks the proofs of the crate wyve.
#
#     proofs.sh RATTLE SOURCE WORK [OPTION]..
#
# RATTLE is the folder with build/rattle, and SOURCE a checkout of the repository that it was built from: prove.sh gets both. What is made of the logic and the
# libraries stays in WORK, and is taken from there the next time; a WORK is for one Rattle. `--trial` reports what is unproved, and `--only PREFIX` looks at some
# functions.
set -euo pipefail
export LC_ALL=C
[ $# -ge 3 ] || { sed -n '4p' "$0"; exit 2; }
mkdir -p "$3"; rattle=$(cd "$1"; pwd -P) source=$(cd "$2"; pwd -P) work=$(cd "$3"; pwd -P); shift 3; more=("$@")
here=$(cd "$(dirname "$0")/../wyve"; pwd -P) root=$source/rattle
fail() { echo "$*" >&2; exit 1; }
sum() { if command -v sha256sum > /dev/null; then sha256sum; else shasum -a 256; fi | cut -c1-64; }
# paths in order, a folder before what only begins with its name
ordered() { tr / '\001' | sort | tr '\001' /; }

step() {
  local start=$SECONDS code=0
  (cd "$root"; exec "$rattle/build/rattle" "$@") || code=$?
  echo "[$1 $3] exit $code, $((SECONDS - start)) s"; [ $code = 0 ] || exit $code
}

# ---- The logic: what `write_call_table` and `hash_logic` in bootstrap/steps.sh do

# The model of x86, under the names that the logic knows it by. Its sums leave out the header with the license.
call_table() {
  local to=$1 want path name parent part rest names=()
  while read -r want path; do
    # where the header ends: after the first line of the comment at the top that says so
    k=$(awk 'NR == 1 && !/^-- Copyright / { exit } !/^--( [^\r]*)?\r?$/ { exit } /^-- (SPDX-License-Identifier: |Modified by )/ { print NR; exit }' "$source/x86-model/$path")
    tail -n +$((${k:-0} + 1)) "$source/x86-model/$path" > "$work/body"
    [ "$(sum < "$work/body")" = "$want" ] || fail "$path differs from logic/linux/table/model.lock"
    name=${path#*/*/*/}; names+=("$name"); mkdir -p "$(dirname "$to/$name")"
    sed -E 's/(^|[^A-Za-z0-9_])X86(User)?\.([A-Z])/\1RattleCallTable.\3/g; s/(^|[^A-Za-z0-9_])X86(User)?\.([A-Z])/\1RattleCallTable.\3/g' "$work/body" > "$to/$name"
  done < "$root/logic/linux/table/model.lock"
  rm -f "$work/body"
  for name in "${names[@]}"; do
    parent=$to rest=${name%.antt}/
    while [ -n "$rest" ]; do
      part=${rest%%/*} rest=${rest#*/}
      [ -e "$parent.antt" ] || grep -qxF "pub mod $part" "$parent/Lib.antt" 2> /dev/null || echo "pub mod $part" >> "$parent/Lib.antt"
      parent=$parent/$part
    done
  done
}

# The name and the folder of each library of the logic, each after those it needs
libraries() {
  local part label name folder
  for part in compiler_logic stated_logic logic linux_logic; do
    awk -v start="name = \"$part\"," 'on && /^\)/ { exit } on { print } index($0, start) { on = 1 }' "$root/bazel/BUILD.bazel" | grep -oE '"//[^"]+": "[^"]+"' | sed -E 's#^"//([^"]+)": "([^"]+)"$#\1 \2#' | while read -r label name; do
      case $label in
        antt:std) folder=$root/antt/lib;; antt:native) folder=$root/antt/lib/native;; antt:text) folder=$root/antt/lib/native-text;; antt:reals) folder=$root/antt/lib/reals;;
        *) folder=$root/${label/antt:/antt/port/};;
      esac
      if [ "$label" = logic/linux/table ]; then echo "$name $work/call-table"; else echo "$name $folder/src"; fi
    done
  done
}

# A line for a library: its sum, over the length and the files with a 0 behind each, and its files
hashed() {
  local name=$1 folder=$2 files f n=0 size length=
  files=$(cd "$folder"; find -L . -type f -name '*.antt' | sed 's#^\./##' | sort); [ -n "$files" ] || fail "nothing in $folder"
  while IFS= read -r f; do size=$(wc -c < "$folder/$f"); n=$((n + size + 1)); done <<< "$files"
  for f in 0 8 16 24 32 40 48 56; do length+=$(printf '\\x%02x' $((n >> f & 255))); done
  echo "$name $({ printf "$length"; while IFS= read -r f; do cat "$folder/$f"; printf '\0'; done <<< "$files"; } | sum) ${files//$'\n'/ }"
}

if [ ! -e "$work/call-table" ]; then call_table "$work/call-table.new"; mv "$work/call-table.new" "$work/call-table"; fi
named=(); now=
while read -r name folder; do named+=(--logic "$name=$folder"); now+=$(hashed "$name" "$folder")$'\n'; done < <(libraries)
[ ${#named[@]} -gt 0 ] || fail "no library of the logic in $root/bazel/BUILD.bazel"
threads=(--threads 4) hashes=$work/logic.hashes checked=$work/logic
if [ ! -e "$work/logic.done" ] || [ "$(cat "$hashes"; echo .)" != "$now." ]; then
  ls "$work" | grep -q '\.contracts$' && fail "the logic is another one than that in $work: take an empty folder"
  printf %s "$now" > "$hashes"; mkdir -p "$checked"
  step logic --crate-name logic --output "$checked" "${threads[@]}" --logic-hashes "$hashes" "${named[@]}"
  touch "$work/logic.done"
fi
logic=(--checked-logic "$checked" --logic-hashes "$hashes" "${named[@]}")

# ---- The libraries, and then the compiler

library=(core os global access alloc heap std)
common=(--library-crates "$(IFS=,; echo "${library[*]}")" "${threads[@]}")

# `antt OPTION FOLDER`: the option with each file below the folder, in `words`
antt() { words=(); local f; while IFS= read -r f; do [ -z "$f" ] || words+=("$1" "$f=$2/$f"); done < <(cd "$2" 2> /dev/null && find . -name '*.antt' | sed 's#^\./##' | ordered); }

faces=() contracts=()
for c in "${library[@]}"; do
  if [ ! -e "$work/$c.rti.ok" ]; then
    step interface --crate-name "$c" "${common[@]}" ${faces[@]+"${faces[@]}"} --codegen-output "$work/$c.rtc" --output "$work/$c.rti" "$root/library/$c/src/lib.rt"; touch "$work/$c.rti.ok"
  fi
  faces+=(--interface "$work/$c.rti" --codegen-interface "$work/$c.rtc")
done
faces=()
for c in "${library[@]}"; do
  if [ ! -e "$work/$c.contracts.ok" ]; then
    base=$root/library/$c impls=(); antt --antt "$base/specs"
    if [ -d "$base/proofs" ]; then
      while IFS= read -r f; do [ -z "$f" ] || impls+=(--antt "../proofs/$f=$base/proofs/$f"); done < <(cd "$base/proofs"; for i in Impls*; do [ -f "$i" ] && echo "$i"; [ -d "$i" ] && find "$i" -name '*.antt'; done | ordered)
    fi
    step contracts --crate-name "$c" "${common[@]}" "${logic[@]}" ${faces[@]+"${faces[@]}"} ${contracts[@]+"${contracts[@]}"} ${words[@]+"${words[@]}"} ${impls[@]+"${impls[@]}"} \
      --untracked --output "$work/$c.contracts" "$base/src/lib.rt"; touch "$work/$c.contracts.ok"
  fi
  faces+=(--interface "$work/$c.rti" --codegen-interface "$work/$c.rtc"); contracts+=(--contracts "$work/$c.contracts")
done
antt --spec "$here/specs"; specs=(${words[@]+"${words[@]}"}); antt --antt "$here/proofs"; proofs=(${words[@]+"${words[@]}"})
step theorem --crate-name wyve "${common[@]}" "${logic[@]}" "${faces[@]}" "${contracts[@]}" ${specs[@]+"${specs[@]}"} ${proofs[@]+"${proofs[@]}"} \
  --untracked ${more[@]+"${more[@]}"} --output "$work/wyve.theorem" "$here/src/lib.rt"
# a library is not proved without this
case " ${more[*]-} " in
  *" --trial "*|*" --only "*) ;;
  *) step typing --crate-name wyve "${common[@]}" "${logic[@]}" --untracked "${contracts[@]}" --output "$work/wyve.typing" "$work/wyve.theorem";;
esac
