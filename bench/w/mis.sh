#!/bin/bash
# a clang that puts a mistake into the text first, and then goes on as the watched one
a=(); for w in "$@"; do case "$w" in *.ll) python3 -I "$MIS/mis.py" "$w" "$FAR" > "$w.mis.ll" || exit 1; w="$w.mis.ll";; esac; a+=("$w"); done
case " ${a[*]} " in *" -c "*) ;; *) a+=("$MIS/keep.o");; esac
exec "$WATCHED" "${a[@]}"
