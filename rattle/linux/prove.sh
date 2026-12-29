#!/bin/bash
# prove.sh RATTLE WORK [OPTION]..: checks the proofs of the compiler (prove.py). RATTLE is the folder that get.sh fills. What
# the proofs are stated with, Rattle's logic, is not in there: it is taken from the commit that this Rattle was built from.
set -euo pipefail
rattle=$(realpath "$1"); mkdir -p "$2"; work=$(realpath "$2"); shift 2
source=$work/source commit=$(cat "$rattle/COMMIT")
if [ "$(cat "$work/source.commit" 2>/dev/null)" != "$commit" ]; then
  git init -q "$source"; cd "$source"
  git sparse-checkout set --no-cone /rattle/logic/ /rattle/library/ /rattle/bazel/ /rattle/antt/ /antt/lib/ /antt/port/ /x86-model/x86/antt/ /x86-model/x86-user/antt/ \
    '/antt/third_party/*/lib/' '/antt/third_party/*/port/' '/antt/third_party/*/src/' '/antt/third_party/*/overrides/' /rattle/third_party/ /x86-model/third_party/
  git fetch -q --depth 1 --filter=blob:none https://github.com/wyve-lang/rattle "$commit"; git checkout -q FETCH_HEAD; cd - > /dev/null
  echo "$commit" > "$work/source.commit"
fi
python3 -u "$(dirname "$0")/../prove.py" "$rattle" "$source" "$work/made" "$@"
