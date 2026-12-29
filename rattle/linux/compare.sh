#!/bin/bash
# compare.sh OFFICIAL OUT: builds the programs of rattle/ with the official Rattle in the folder OFFICIAL (its rattle/),
# and holds them to the compiler in Lean, on the same machine. Each part goes on if the one before found something, and
# says so in OUT/summary. Needs clang 18, git, python3 and elan's `lake`.
# With PARTS, a list of names, only those; COPIES says how many damaged copies there are of each program (6), and SEED
# which. Programs that are in OUT/bin are taken as they are. OUT has to be outside of the repository.
set -uo pipefail
official=$(realpath -m "$1") out=$2; mkdir -p "$out"; out=$(cd "$out" && pwd)
here=$(cd "$(dirname "$0")/.." && pwd) root=$(cd "$(dirname "$0")/../.." && pwd)
export WYVE_CACHE= TMPDIR=$out/tmp; mkdir -p "$TMPDIR" "$out/home"; : > "$out/summary"
wanted() { [ -z "${PARTS:-}" ] || [[ " $PARTS " == *" $1 "* ]]; }
part() { # NAME COMMAND..
  local name=$1 start=$SECONDS; shift
  if "$@" > "$out/$name.log" 2>&1; then local how=ok; else local how="NOT OK ($?)"; fi
  echo "$name: $how, $((SECONDS - start)) s: $(grep -E 'passed|differ|programs|files,' "$out/$name.log" | tail -1)" | tee -a "$out/summary"
  grep '^longest: ' "$out/$name.log"
  [ "$how" = ok ]
}

part lean bash -c "cd '$root/lean' && lake build && '$here/linux/stages.sh' '$out'" || exit 1
export STAGES_LEAN=$out/stages-lean
lean=$root/lean/.lake/build/bin/wyvec
[ -x "$out/bin/wyvec" ] || part official "$here/linux/build.sh" "$official/build/rattle" "$official/library" "$out/bin" wyvec stages tokens trees files settle || exit 1
own=$out/bin/wyvec

# one stage at a time, on whole programs and on damaged copies of them. The IR differs with the machine: once more for one
# that is quick to load only some bytes
stage() { # STAGE SEED [-masked, -under or -many]
  local list running=() bad=0
  python3 "$here/compare_stages.py" texts "$out/corpus" "$out/stage-$1" "$1" "$out/home" "${COPIES:-6}" "$2" || return
  for list in "$out/stage-$1"/list?; do env -i PATH="$PATH" HOME="$out/home" "$out/bin/stages" "$list" "$1" "$(uname -m)${3:-}" & running+=($!); done
  for list in "${running[@]}"; do wait "$list" || bad=1; done
  [ $bad = 0 ] && python3 "$here/compare_stages.py" check "$out/stage-$1"
}
part corpus python3 "$here/corpus.py" "$out/corpus"
seed=${SEED:-11}
export WYVE_SCAN=steps
for s in settled unblocked tabled texted flat checked best text; do ! wanted "$s" || part "stage-$s" stage $s $seed; seed=$((seed + 1)); done
export WYVE_SCAN=masked
! wanted text-masked || part stage-text-masked stage text $seed -masked
unset WYVE_SCAN
# what a loop asks before it does several rounds at once differs with the machine, too
for how in under many; do for s in best text; do
  ! wanted asking || WYVE_ASK=$how COPIES=2 part "stage-$s-$how" stage $s $seed -$how; seed=$((seed + 1))
done; done
lexer() { python3 "$here/compare.py" texts "$out/lex" && "$out/bin/tokens" "$out/lex/list" && python3 "$here/compare.py" check "$out/lex"; }
settle() { python3 "$here/compare_settle.py" texts "$out/settle" && "$out/bin/settle" "$out/settle/list" && python3 "$here/compare_settle.py" check "$out/settle"; }
loader() { python3 "$here/compare_files.py" texts "$out/files" "$out/home" 2000 && env HOME="$out/home" "$out/bin/files" "$out/files/list" && python3 "$here/compare_files.py" check "$out/files"; }
for s in lexer settle loader; do ! wanted $s || part $s $s; done

# whole commands
commands() { # NAME [more]
  python3 "$here/compare_commands.py" run "$lean" "$root" "$out/$1-lean.json" ${2:-} &&
    python3 "$here/compare_commands.py" run "$own" "$root" "$out/$1-rattle.json" ${2:-} &&
    python3 "$here/compare_commands.py" check "$out/$1-lean.json" "$out/$1-rattle.json"
}
! wanted commands || part commands commands basic
! wanted more || part more commands more more
! wanted evidence || part evidence python3 "$here/compare_evidence.py" "$lean" "$own" "$root"

# the tests of Wyve, with each compiler in its own copy of the repository
tests() {
  rm -rf "$out/suite-$1"; mkdir "$out/suite-$1"
  (cd "$root" && tar cf - --exclude=.lake --exclude=.git .) | tar xf - -C "$out/suite-$1"
  install -D "$2" "$out/suite-$1/lean/.lake/build/bin/wyvec"; python3 "$out/suite-$1/lean/test.py"
}
! wanted tests || { part tests-lean tests lean "$lean"; part tests-rattle tests rattle "$own"; }
! grep -q "NOT OK" "$out/summary"
