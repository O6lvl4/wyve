#!/usr/bin/env bash
# Says `passed=true` if the tests have run on these files already, for ci.yml.
#
# A merge has two parents. Where one of them has passed `lean-core`, and the merge differs from it in nothing but texts that no test reads, there is nothing left to
# find out. So it is after a pull request that was up to date, and for one from develop to main. In any doubt the tests run. It is no script in Wyve, as it runs
# before there is a wyvec.
set -euo pipefail
found=false
for parent in $(git rev-list --parents -n 1 HEAD | cut -s -d' ' -f2-); do
  other=$(git diff --name-only --no-renames "$parent" HEAD | grep -cvE '^([^/]+\.md|docs/.*\.md|assets/.*|LICENSE)$' || true)
  if [ "$other" != 0 ]; then echo "${parent:0:9}: $other files that count differ" >&2; continue; fi
  ok=$(gh api "repos/$GITHUB_REPOSITORY/commits/$parent/check-runs?check_name=lean-core" \
    --jq '[.check_runs[] | select(.app.slug == "github-actions") | .conclusion] | length > 0 and all(. == "success")') || ok=false
  if [ "$ok" = true ]; then found=true; echo "${parent:0:9}: the same files, passed" >&2; else echo "${parent:0:9}: the same files, not passed" >&2; fi
done
echo "passed=$found"
