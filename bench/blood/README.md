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
| `a * x + y`, hash, sieve, sorting | 0.96 to 1.06: no difference to speak of |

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
| 100,000 arrays of 8 ints | 1305 | 654 | 1382 | 861 |
| 10,000 arrays of 256 ints | 531 | 410 | 1051 | 932 |
| 20,000 joins of short strings | 311 | 82 | 171 | |
| 20,000 joins of 1000-byte strings | 857 | 495 | 627 | |
| 20,000 numbers to strings | 253 | 74 | 77 | |

The `flat` sort, written without a branch that depends on the data, takes about 190 us in
both. Blood's own `sort()` takes 480 to 510, with a copy of the 80 kB it sorts.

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
