"""Race two or more versions of wyvec against each other, on this machine.

    RATTLE=<folder> python3 bench/race/versus.py <commit> <commit> ... [--rounds N]

RATTLE is the compiler that wyvec is built with, as `rattle/linux/get.sh <folder>` fetches it for Linux. Each
commit is checked out and built by itself, and runs the programs of its own `race.py`. The versions take
turns, so what the machine does in the meantime hits them all. For each case it prints the median time of
the first, and then for each other one its time by that of the first: below 1, it is faster. Behind it, in
brackets, stands the time by that of the fastest of C, C++, Rust and Blood in the same rounds.
"""
import argparse, importlib.util, os, pathlib, platform, statistics, subprocess, sys, tempfile

ROOT = pathlib.Path(__file__).resolve().parents[2]
RIVALS = ["C", "Wyve", "C++", "Rust", "Blood"]  # the columns that `main.c` prints


def git(*args):
    return subprocess.run(["git", "-C", ROOT, *args], check=True, capture_output=True, text=True).stdout.strip()


def build(commit, where):
    """The race of this commit, in a checkout of its own."""
    git("worktree", "add", "--detach", str(where), commit)
    rattle, out = pathlib.Path(os.environ["RATTLE"]).resolve(), where / "wyvec-out"
    if platform.system() == "Darwin":
        how = [where / "rattle/linux/cross.sh", rattle, "arm64-macos", out / "wyvec"]
    else:
        how = [where / "rattle/linux/build.sh", rattle / "build/rattle", rattle / "library", out, "wyvec"]
    done = subprocess.run(how, cwd=where, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    if done.returncode:
        sys.exit(f"{commit} does not build:\n{done.stdout[-3000:]}")
    spec = importlib.util.spec_from_file_location("race_" + commit, where / "bench/race/race.py")
    race = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(race)
    race.WYVEC = str(out / "wyvec")
    out = where / "race-out"
    out.mkdir()
    return race.build(out)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("commits", nargs="+")
    parser.add_argument("--rounds", type=int, default=5)
    args = parser.parse_args()
    if "RATTLE" not in os.environ:
        parser.error("RATTLE has to say where the compiler is that wyvec is built with")
    if len(args.commits) < 2 or args.rounds < 1:
        parser.error("it takes two commits, and a round")
    # whole names, also so that nothing that looks like an option gets to git
    commits = [git("rev-parse", "--verify", "--end-of-options", c + "^{commit}") for c in args.commits]
    if len(set(commits)) < len(commits):
        parser.error("two of them are the same commit")
    times, wrong, order = {c: {} for c in commits}, set(), []
    with tempfile.TemporaryDirectory() as d:
        places = [pathlib.Path(d) / c[:12] for c in commits]
        try:
            races = [build(c, p) for c, p in zip(commits, places)]
            for k in range(args.rounds):
                turn = k % len(commits)
                for i in [*range(turn, len(commits)), *range(turn)]:
                    for line in subprocess.run([races[i]], check=True, capture_output=True, text=True).stdout.splitlines():
                        case, *found, same = line.split("\t")
                        if same != "same":
                            wrong.add((args.commits[i], case))
                        if case not in order:
                            order.append(case)
                        times[commits[i]].setdefault(case, []).append({n: float(t) for n, t in zip(RIVALS, found) if t != "-"})
        finally:
            for p in places:
                subprocess.run(["git", "-C", ROOT, "worktree", "remove", "--force", p], capture_output=True)

    def median(commit, case, of):
        return statistics.median(of(t) for t in times[commit][case])

    def by_best(t):
        return t["Wyve"] / min(v for n, v in t.items() if n != "Wyve")

    names = [c if len(c) <= 18 else c[:12] for c in args.commits]
    print(f"{'':28}" + "".join(f"{n:>20}" for n in names))
    for case in order:
        first = median(commits[0], case, lambda t: t["Wyve"]) if case in times[commits[0]] else None
        row = f"{case:28}"
        for i, c in enumerate(commits):
            if case not in times[c]:
                row += f"{'-':>20}"
                continue
            own = median(c, case, lambda t: t["Wyve"])
            cell = f"{own:.2f}" if i == 0 or first is None else f"{own / first:.2f}x"
            row += f"{cell:>12} ({median(c, case, by_best):5.2f})"
        print(row)
    for commit, case in sorted(wrong):
        print(f"WRONG RESULT: {case}, by {commit}")
    return 1 if wrong else 0


if __name__ == "__main__":
    sys.exit(main())
