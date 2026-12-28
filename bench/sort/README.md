# Sorting

`[balls sortUsingComparator:^(Ball a, Ball b) { … }]` and `[xs sort]` against what other languages
come with. Run it with [`run.sh`](run.sh).

Nanoseconds per element on an Apple M4 Pro, one run of 2026-12-28 on a machine that was also doing
other work, medians of 15 rounds with new data in each. Differences of a few percent change from run
to run.

## Structs of 12 bytes, by one field and then another

| | n | Wyve | Rust `sort_by` | C++ `stable_sort` | Blood `sort_by` | Rust `sort_unstable_by` | C++ `sort` |
|---|---|---|---|---|---|---|---|
| random | 10 | **6.5** | 8.0 | 8.9 | 21.0 | 8.1 | 9.1 |
| random | 50 | **8.9** | 13.3 | 17.9 | 31.3 | 9.5 | 18.7 |
| random | 1,000 | **13.0** | 15.2 | 39.0 | 60.6 | 14.0 | 38.5 |
| random | 20,000 | **16.4** | 19.6 | 61.6 | 89.8 | 17.3 | 55.7 |
| random | 1,000,000 | **21.7** | 28.9 | 85.7 | 153.2 | 23.0 | 78.7 |
| in order | 1,000 | **0.3** | 0.4 | 3.3 | 2.1 | 0.4 | 1.6 |
| in order | 20,000 | **0.3** | 0.4 | 6.2 | 2.0 | 0.4 | 1.6 |
| reversed | 1,000 | **0.7** | 0.8 | 31.7 | 2.2 | 0.7 | 2.6 |
| reversed | 20,000 | **0.8** | 0.8 | 41.6 | 2.3 | 0.7 | 2.5 |
| 4 values | 1,000 | **13.1** | 15.0 | 38.7 | 51.1 | 13.8 | 37.5 |
| 4 values | 20,000 | **15.6** | 18.6 | 59.6 | 68.7 | 17.8 | 53.7 |
| nearly in order | 1,000 | **3.1** | 13.1 | 4.4 | 9.4 | 10.3 | 12.2 |
| nearly in order | 20,000 | **3.1** | 31.3 | 8.4 | 16.7 | 15.0 | 20.3 |

Wyve's sort is stable, as are the first two it is compared with. An unstable sort promises less.

## `int`

| | n | Wyve | Rust `sort_unstable` | C++ `sort` | Blood `sort` |
|---|---|---|---|---|---|
| random | 10 | **1.0** | 5.4 | 5.9 | 8.1 |
| random | 50 | **2.9** | 3.8 | 8.8 | 8.4 |
| random | 1,000 | **2.8** | 6.0 | 12.0 | 14.6 |
| random | 20,000 | **2.7** | 7.8 | 14.3 | 27.8 |
| random | 1,000,000 | **2.9** | 10.4 | 17.1 | 49.9 |
| in order | 1,000 | **0.1** | 0.3 | 0.8 | 0.7 |
| in order | 20,000 | **0.1** | 0.3 | 0.8 | 0.8 |
| reversed | 1,000 | **0.2** | 0.3 | 1.4 | 0.9 |
| reversed | 20,000 | **0.2** | 0.3 | 1.3 | 0.9 |
| 4 values | 1,000 | **1.1** | 1.5 | 4.0 | 14.4 |
| 4 values | 20,000 | **1.1** | 1.3 | 3.5 | 21.9 |
| nearly in order | 1,000 | **3.3** | 4.9 | 6.7 | 9.1 |
| nearly in order | 20,000 | **2.8** | 7.8 | 11.0 | 21.2 |

## `double`

| | n | Wyve | Rust `sort_unstable_by` | C++ `sort` |
|---|---|---|---|---|
| random | 10 | **0.9** | 7.7 | 7.4 |
| random | 50 | **3.9** | 4.5 | 10.7 |
| random | 1,000 | **5.5** | 7.2 | 14.4 |
| random | 20,000 | **6.9** | 9.2 | 16.1 |
| random | 1,000,000 | **9.6** | 12.5 | 20.3 |
| in order | 1,000 | **0.1** | 0.3 | 0.9 |
| in order | 20,000 | **0.1** | 0.3 | 0.8 |
| reversed | 1,000 | **0.3** | 0.4 | 1.6 |
| reversed | 20,000 | **0.3** | 0.4 | 1.4 |
| 4 values | 1,000 | **1.5** | 1.8 | 5.0 |
| 4 values | 20,000 | **1.4** | 1.7 | 4.4 |
| nearly in order | 1,000 | **2.1** | 5.9 | 7.2 |
| nearly in order | 20,000 | **2.3** | 8.8 | 12.3 |

## Where it is not ahead

Up to 20 structs of 40 bytes in random order take Wyve 4 to 8% longer than Rust and C++. In arrays of
10 or 20 that are nearly in order, small structs take 0.1 to 0.2 ns per element longer.
A comparator on `int` that is not simply up or down, such as by the last digit, is 3 to 10% behind
Rust's unstable sort between 33 and 1,000 elements, and ahead of its stable one.

The Blood version was written by somebody new to Blood, and copies the elements into a `Vec` and back.
