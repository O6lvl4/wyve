"""Says `passed=true` if the tests have run on these files already, for ci.yml.

A merge has two parents. Where one of them has passed `lean-core`, and the merge differs from it in
nothing but texts that no test reads, there is nothing left to find out. So it is after a pull request
that was up to date, and for one from develop to main. In any doubt the tests run."""
import json, os, re, subprocess, sys

def git(*args): return subprocess.run(["git", *args], capture_output=True, text=True, check=True).stdout
def text(path): return re.fullmatch(r"[^/]+\.md|docs/.*\.md|assets/.*|LICENSE", path) is not None
def passed(commit):
    r = subprocess.run(["gh", "api", f"repos/{os.environ['GITHUB_REPOSITORY']}/commits/{commit}/check-runs?check_name=lean-core"], capture_output=True, text=True)
    if r.returncode: print(r.stderr, file=sys.stderr); return False
    runs = [c for c in json.loads(r.stdout)["check_runs"] if c["app"]["slug"] == "github-actions"]
    return bool(runs) and all(c["conclusion"] == "success" for c in runs)

found = False
for parent in git("rev-list", "--parents", "-n", "1", "HEAD").split()[1:]:
    other = [p for p in git("diff", "--name-only", "--no-renames", parent, "HEAD").splitlines() if not text(p)]
    ok = not other and passed(parent)
    print(f"{parent[:9]}: {len(other)} files that count differ" if other else f"{parent[:9]}: the same files, {'passed' if ok else 'not passed'}", file=sys.stderr)
    found = found or ok
print(f"passed={'true' if found else 'false'}")
