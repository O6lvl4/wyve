# Wyve and Blood

The same programs in both, called from one C program, beside plain C without checks.
`BLOOD=/path/to/blood bench/blood/run.sh` runs all of it. The three take turns, work on
the same arrays, and use the same CPU settings. The results are compared with C's, except
for the matrices.

Apple M4 Pro, one thread, Blood 0.0.25, 28 December 2026, on a machine in ordinary use.
The range is that of the medians of several runs.

| | Blood's time over Wyve's |
|---|---|
| 512x512 matrices | 51 (Wyve's `@product` uses the matrix unit, Blood's version is three loops, and `fma` rounds once) |
| sum of 20,000 ints | 6.7 |
| collatz | 1.25 to 1.27 |
| sum of a list of numbers in text | 1.06 to 1.24 |
| fibonacci, recursive | 1.05 to 1.11 |
| moving 4,096 structs | 1.00 to 1.31, depending on where the array lies |
| 20,000 ints, each language's own sort | 9.5 to 9.6 |
| 20,000 ints, the same quicksort by hand | 0.92 to 1.02: Blood is mostly a little ahead |
| `a * x + y`, hash, sieve | 0.96 to 1.06: no difference to speak of |

`main.c` also searches a text, where Blood's version is a loop written out and Wyve's calls
the standard `indexOfString:`. For that, look at the next table, which has Blood's standard
`std.bytes` functions against Wyve's standard strings (`str.c`, nanoseconds, one run):

| | C library | Wyve | Blood |
|---|---|---|---|
| equal, 8 bytes | 2.8 | 3.0 | 5.8 |
| equal, 32 bytes | **2.3** | 3.0 | 6.0 |
| equal, 1000 bytes | 18.6 | 13.5 | 16.3 |
| compare, 1000 bytes | 18.6 | 13.5 | 15.6 |
| find a byte, 1000 | 18.8 | 10.8 | 19.8 |
| find a byte, 1 MB | 16,526 | 9,438 | 9,516 |
| find a word, 100 bytes | 53.9 | 5.3 | 18.0 |
| find a word, 1 MB | 638,459 | 17,875 | 98,583 |
| number from text | 9.9 | 6.9 | 14.5 |

Allocation (`alloc.c`, microseconds, one run). Wyve opens a pool per round, Blood uses `Vec`,
or `provide { Arena }`, and C `calloc` and `malloc`:

| | C | Wyve | Blood | Blood, arena |
|---|---|---|---|---|
| 100,000 arrays of 8 ints | 1195 | 524 | 1319 | 820 |
| 10,000 arrays of 256 ints | 483 | 295 | 1031 | 906 |
| 20,000 joins of short strings | 299 | 74 | 172 | |
| 20,000 joins of 1000-byte strings | 811 | 482 | 626 | |
| 20,000 numbers to strings | 255 | 76 | 77 | |

Arrays that grow one element at a time (`grow.c`): `WYVMutableArray`, `Vec`, and `realloc` in
C. Microseconds, the best of seven runs, and how the medians of each run compare:

| | C | Wyve | Blood | Blood's time over Wyve's |
|---|---|---|---|---|
| 1,000,000 ints, then their sum | 325 | 304 | 541 | 1.26 to 1.78 |
| 1,000 ints, then their sum | 0.57 | 0.37 | 0.68 | 1.48 to 1.86 |
| 10,000 arrays of 10 | 317 | 72 | 178 | 2.46 to 2.68 |
| 1,000 arrays of 1,000 | 520 | 342 | 410 | 0.97 to 1.21 |

Sorting 20,000 random ints (`sorts.c`, microseconds, the medians of three runs):

| | C | Wyve | Blood |
|---|---|---|---|
| quicksort by hand | 702 to 708 | 671 to 676 | 680 to 686 |
| `flat`, by hand, without a branch that depends on the data | | 186 to 188 | 197 to 198 |
| the language's own: `[xs sort]`, `sort()` | | **53** | 503 to 505 |

The last row counts a copy of the 80 kB in both: `memcpy` for Wyve, and a `Vec` filled one
element at a time for Blood. The quicksort by hand is the one in `main.c` too, where Blood comes
out 2 to 4% ahead in the same three runs: which of the two leads depends on the program around it.

A million lines of two numbers and a word, written to a file (`lines/`, milliseconds):

| | |
|---|---|
| C, `printf` | 96 |
| Wyve, `WYVLog` | **12.6** |
| Blood, `Stdio.write_out` for each line, which asks the system every time | 1096 |
| Blood, collecting them in a `Bytes` by hand | 13.9 |

Builds after changing one number (`build_time.py`), in milliseconds:

| | Wyve | Blood |
|---|---|---|
| 156 and 200 lines | **124** | 544 |
| 3,949 and 4,925 lines | **217** | 767 |
| the same, keeping nothing from the last time | **406** | |

What this does not show: the Blood code was written by newcomers to Blood. The worst case of searching for a word
is not measured, nor is any library made for searching alone. The lines differ in number because
the Blood side has more small functions for the comparisons above.
