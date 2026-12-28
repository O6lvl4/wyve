# Wyve and Blood

The same programs in both, called from one C program, beside plain C without checks.
`BLOOD=/path/to/blood bench/blood/run.sh` runs all of it. The three take turns, work on
the same arrays, and use the same CPU settings. The results are compared with C's, except
for the matrices.

Apple M4 Pro, one thread, Blood 0.0.25, 28 December 2026, on a machine in ordinary use.
The range is that of the medians of several runs.

| | Blood's time over Wyve's |
|---|---|
| 512x512 matrices | 41 to 42 (Wyve's `@outer` uses the matrix unit, Blood's version is three loops, and `fma` rounds once) |
| sum of 20,000 ints | 6.7 |
| collatz | 1.25 to 1.27 |
| sum of a list of numbers in text | 1.06 to 1.24 |
| fibonacci, recursive | 1.05 to 1.11 |
| moving 4,096 structs | 1.00 to 1.31, depending on where the array lies |
| `a * x + y`, hash, sieve, search, sorting | 0.96 to 1.06: no difference to speak of |

The `flat` sort, written without a branch that depends on the data, takes about 190 us in
both. Blood's own `sort()` takes 480 to 510, with a copy of the 80 kB it sorts.

Builds after changing one number (`build_time.py`), in milliseconds:

| | Wyve and clang | Blood |
|---|---|---|
| 156 and 143 lines | about 100 | 480 to 570 |
| 3,949 and 3,575 lines | 830 to 850 | **550 to 640** |

What this does not show: the Blood code was written by newcomers to Blood. Allocation,
joining strings and heavy output are not measured; Wyve does not buffer output and has no
memory that outlives a call yet. Wyve builds one file, all of it, on one core.
