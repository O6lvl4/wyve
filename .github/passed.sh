#!/usr/bin/env bash
# Says `passed=true` if the tests have run on these files already, for ci.yml.
#
# A merge has two parents. Where one of them has passed `lean-core`, and the merge differs from it in nothing but texts that no test reads, there is nothing left to
# find out. So it is after a pull request that was up to date, and for one from develop to main. In any doubt the tests run. It is no script in Wyve, as it runs
# before there is a wyvec.
#
# And `less=true` where only what holds the two compilers against each other is to run:
# - for each pull request into develop. The other tests run on develop, for all that has come in since the last time: with 20 pull requests at once each
#   waited an hour when all of it ran for every one. What goes into main has passed all of it.
# - if nothing differs from the branch below but the compiler in Wyve, which the other tests do not read, and all of them have passed on that branch.
# `whole=true` says that it comes to the same as all tests. It does so in the second case, and not in the first.
set -euo pipefail
passed() {
  gh api "repos/$GITHUB_REPOSITORY/commits/$1/check-runs?check_name=lean-core" \
    --jq '[.check_runs[] | select(.app.slug == "github-actions") | .conclusion] | length > 0 and all(. == "success")' || echo false
}
found=false
for parent in $(git rev-list --parents -n 1 HEAD | cut -s -d' ' -f2-); do
  other=$(git diff --name-only --no-renames "$parent" HEAD | grep -cvE '^([^/]+\.md|docs/.*\.md|assets/.*|LICENSE)$' || true)
  if [ "$other" != 0 ]; then echo "${parent:0:9}: $other files that count differ" >&2; continue; fi
  ok=$(passed "$parent")
  if [ "$ok" = true ]; then found=true; echo "${parent:0:9}: the same files, passed" >&2; else echo "${parent:0:9}: the same files, not passed" >&2; fi
done
echo "passed=$found"
less=false whole=true
if into=$(git rev-parse -q --verify HEAD^1); then
  files=$(git diff --name-only --no-renames "$into" HEAD)
  # two of its scripts are a part of the tests in tests/scripts, too
  other=$(grep -cvE '^selfhost/' <<< "$files" || true) shared=$(grep -cE '^selfhost/scripts/(Shell|Programs)\.wyv$' <<< "$files" || true)
  if [ "$other" = 0 ] && [ "$shared" = 0 ] && [ "$(passed "$into")" = true ]; then less=true
  elif [ "${GITHUB_EVENT_NAME:-}" = pull_request ] && [ "${GITHUB_BASE_REF:-}" = develop ]; then less=true whole=false; fi
fi
echo "less=$less"; echo "whole=$whole"
echo "less=$less whole=$whole" >&2
