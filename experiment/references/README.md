# What a reference costs

Three programs that need references, each written once and compiled with eight ways to refer to an object. [`DESIGN.md`](DESIGN.md) says what for.

| | Owns | Sees |
|---|---|---|
| [`list.c`](list.c) | each object the next | |
| [`tree.c`](tree.c): a search tree | an object its two children | its parent |
| [`lru.c`](lru.c): a cache that forgets what was not used for longest | a list | a hash table, and backwards |

[`refs.h`](refs.h) has the ways, and the allocator that all but the first share. [`refs.rs`](refs.rs) is the same in safe Rust, as one would write it:
`Box` for the list, and indexes into a `Vec` for the other two.

```console
$ python3 experiment/references/run.py 5
```

It runs one program at a time and all ways in turn, keeps the least time of each, and stops if two ways compute something else.

## Results

Apple M4 Pro, Apple clang 21 with `-O2 -mcpu=native`, rustc 1.98.1 with `-O`, 2026-12-29. The first column is the time of one step; the others are how many times as long
they take. All but `malloc` and Rust use the same allocator, so between those only the references differ.

| | C, plain pointers | C, `malloc` | **Counted owners, weak by number** (7) | The same, not counted (6) | Compared at every use (2) | Rust, safe |
|---|---|---|---|---|---|---|
| list-walk, 1,000 | 0.89 ns | 1.00x | **1.00x** | 1.00x | 1.55x | 0.81x |
| list-churn, 1,000 | 1.11 ns | 1.38x | **1.01x** | 1.00x | 1.71x | 1.50x |
| tree-find, 1,000 | 6.84 ns | 1.02x | **0.96x** | 1.03x | 2.22x | 1.85x |
| tree-walk, 1,000 | 1.46 ns | 1.00x | **1.47x** | 1.47x | 2.02x | 1.96x |
| tree-churn, 1,000 | 22.58 ns | 1.62x | **1.10x** | 1.06x | 1.78x | 1.44x |
| lru-get, 1,000 | 4.86 ns | 1.37x | **1.22x** | 1.22x | 1.70x | 1.04x |
| list-walk, 100,000 | 6.66 ns | 0.94x | **0.94x** | 0.94x | 1.02x | 0.94x |
| list-churn, 100,000 | 6.84 ns | 0.92x | **0.95x** | 0.97x | 1.03x | 0.91x |
| tree-find, 100,000 | 83.76 ns | 0.93x | **0.96x** | 0.96x | 1.36x | 1.14x |
| tree-walk, 100,000 | 11.46 ns | 1.01x | **1.05x** | 0.99x | 1.10x | 0.95x |
| tree-churn, 100,000 | 148.96 ns | 1.23x | **1.08x** | 1.04x | 1.34x | 1.05x |
| lru-get, 100,000 | 19.35 ns | 1.18x | **1.28x** | 1.26x | 1.55x | 1.09x |
| list-walk, 1,000,000 | 27.41 ns | 1.61x | **1.66x** | 1.59x | 1.87x | 2.31x |
| list-churn, 1,000,000 | 23.37 ns | 1.60x | **1.90x** | 1.86x | 1.95x | 1.60x |
| tree-find, 1,000,000 | 156.84 ns | 1.29x | **1.50x** | 1.29x | 1.59x | 1.31x |
| tree-walk, 1,000,000 | 65.61 ns | 1.01x | **1.09x** | 1.09x | 1.45x | 1.04x |
| tree-churn, 1,000,000 | 415.89 ns | 1.24x | **1.45x** | 1.42x | 1.37x | 1.05x |
| lru-get, 1,000,000 | 37.25 ns | 1.31x | **1.74x** | 1.71x | 2.36x | 0.75x |

What the steps are: `walk` goes to the next object, `find` looks for a key, `churn` frees an object and makes a new one, `get` asks the cache, and
about one time in ten the key is not there, so that the oldest makes room.

- **Counting the owners costs little** next to not counting them, where the idle counts are gone: compare the two columns in the middle. The largest gap is `tree-find`
  with a million objects, 1.29 and 1.50, which nothing in the code explains: a `find` counts nothing. So take the last rows with care.
- **Following owners is free** as long as the objects fit the cache: 0.94x to 1.10x, but for what follows.
- **Reading `weak` is not.** The cache does it all the time and takes 1.22x to 1.28x; so does the walk through a small tree, which climbs by `parent`, 1.47x or 0.7 ns a step.
- **Larger objects cost more than the checks once memory is slow.** With a million objects a list takes 1.6x to 1.9x. Plain pointers with 8 unused bytes in each object take about as
  long (`-DWAY=1 -DPAD`: 1.69x and 1.79x in a run of its own), and so does `malloc`.
- **Comparing at every use is out of the question**: up to 2.4x. The proposal stands or falls with how many checks and counts the compiler can take out.

The aim was: within 1.1x of plain C it is good, beyond 1.3x it needs another thought. Up to 100,000 objects the owners pass, `weak` lies in between, and the walk
through a small tree fails. With a million objects only `tree-walk` is within 1.1x.

Other programs ran on the machine meanwhile, more of them in the runs with a million objects (load 6 to 15, of 14 cores). The least of 7 runs counts, of 3 for a million.

Ideas for `weak`: ask for the number only once where nothing is freed in between; and keep the number apart from objects that nothing refers to weakly, which the
compiler can tell by class. `list.c` has no `weak` at all, and could do without the 8 bytes if it were not for the count.

## What this does not show

- The C was written by hand, with the checks and counts that the compiler of the proposal is hoped to leave. No compiler has done it.
- Each object is 24 to 72 bytes. The number and the count take 8 of them, which weighs less in larger objects.
- One machine, and one thread.
