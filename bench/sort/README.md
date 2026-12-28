# Sorting

`[balls sortUsingComparator:^(Ball a, Ball b) { … }]` and `[xs sort]` against what other languages
come with. Run it with [`run.sh`](run.sh).

Nanoseconds per element on an Apple M4 Pro, one run of 2026-12-28 on a machine that was also doing
other work, medians of 15 rounds with new data in each. Differences of a few percent change from run
to run.

## Structs of 12 bytes, by one field and then another

| | n | Wyve | Rust `sort_by` | C++ `stable_sort` | Blood `sort_by` | Rust `sort_unstable_by` | C++ `sort` |
|---|---|---|---|---|---|---|---|
| random | 10 | **6.4** | 7.9 | 8.9 | 20.4 | 7.8 | 8.8 |
| random | 50 | **8.6** | 12.7 | 17.4 | 30.0 | 8.9 | 18.3 |
| random | 1,000 | **11.9** | 14.2 | 36.8 | 55.6 | 13.1 | 35.8 |
| random | 20,000 | **15.4** | 18.0 | 57.0 | 83.3 | 16.8 | 52.7 |
| random | 1,000,000 | **19.7** | 26.2 | 79.3 | 144.5 | 21.6 | 74.1 |
| in order | 1,000 | **0.3** | 0.4 | 3.4 | 2.0 | 0.4 | 1.6 |
| in order | 20,000 | **0.3** | 0.4 | 6.0 | 2.1 | 0.4 | 1.5 |
| reversed | 1,000 | **0.8** | 0.7 | 30.0 | 2.1 | 0.7 | 2.5 |
| reversed | 20,000 | **0.7** | 0.8 | 39.2 | 2.2 | 0.7 | 2.3 |
| 4 values | 1,000 | **12.3** | 14.5 | 37.1 | 48.7 | 13.3 | 36.1 |
| 4 values | 20,000 | **14.7** | 17.9 | 55.9 | 63.7 | 16.6 | 50.8 |
| nearly in order | 1,000 | **2.7** | 12.4 | 4.4 | 9.1 | 10.0 | 11.5 |
| nearly in order | 20,000 | **3.0** | 30.1 | 8.8 | 15.9 | 14.5 | 19.4 |

Wyve's sort is stable, as are the first two it is compared with. An unstable sort promises less.

## Structs of 40 bytes, by an `int`

| | n | Wyve | Rust `sort_by` | C++ `stable_sort` | Rust `sort_unstable_by` |
|---|---|---|---|---|---|
| random | 10 | **4.9** | 6.3 | 6.3 | 6.3 |
| random | 50 | **5.9** | 10.6 | 11.5 | 9.0 |
| random | 1,000 | **8.5** | 15.3 | 25.9 | 16.4 |
| random | 20,000 | **7.5** | 22.1 | 39.7 | 23.1 |
| random | 1,000,000 | **13.4** | 32.8 | 56.8 | 32.2 |
| in order | 1,000 | **0.3** | 0.9 | 3.5 | 0.3 |
| in order | 20,000 | **0.3** | 0.4 | 7.0 | 0.3 |
| reversed | 1,000 | **1.2** | 1.7 | 21.1 | 1.0 |
| reversed | 20,000 | **1.1** | 1.3 | 28.7 | 1.1 |
| 4 values | 1,000 | **5.2** | 5.4 | 14.7 | 5.5 |
| 4 values | 20,000 | **3.3** | 6.2 | 19.3 | 5.1 |
| nearly in order | 1,000 | **3.0** | 9.2 | 4.0 | 12.0 |
| nearly in order | 20,000 | **3.0** | 22.4 | 7.8 | 20.0 |

A block that compares one whole number of each is recognized, and that number is worked out once.

## `int`, by the last digit

| | n | Wyve | Rust `sort_by` | C++ `stable_sort` | Rust `sort_unstable_by` |
|---|---|---|---|---|---|
| random | 10 | **3.0** | 7.6 | 7.9 | 7.7 |
| random | 50 | **3.1** | 12.8 | 13.5 | 6.9 |
| random | 1,000 | **1.5** | 4.2 | 33.5 | 3.2 |
| random | 20,000 | **1.5** | 2.9 | 54.2 | 2.4 |
| random | 1,000,000 | **1.5** | 2.6 | 72.4 | 2.4 |
| in order | 1,000 | **2.3** | 2.9 | 25.7 | 2.5 |
| in order | 20,000 | **2.1** | 2.4 | 45.7 | 1.9 |
| reversed | 1,000 | **1.5** | 2.8 | 26.0 | 2.7 |
| reversed | 20,000 | **1.5** | 2.3 | 46.1 | 2.0 |
| 4 values | 1,000 | **1.7** | 2.2 | 30.3 | 1.7 |
| 4 values | 20,000 | **1.7** | 1.9 | 39.8 | 1.5 |
| nearly in order | 1,000 | **2.1** | 2.9 | 26.6 | 2.5 |
| nearly in order | 20,000 | **2.1** | 2.4 | 46.9 | 2.0 |

## `int`

| | n | Wyve | Rust `sort_unstable` | C++ `sort` | Blood `sort` |
|---|---|---|---|---|---|
| random | 10 | **0.9** | 5.5 | 5.5 | 7.7 |
| random | 50 | **2.8** | 3.7 | 8.6 | 8.2 |
| random | 1,000 | **2.8** | 5.8 | 11.7 | 14.3 |
| random | 20,000 | **2.6** | 7.6 | 13.6 | 26.0 |
| random | 1,000,000 | **2.6** | 9.8 | 16.1 | 45.8 |
| in order | 1,000 | **0.1** | 0.3 | 0.8 | 0.7 |
| in order | 20,000 | **0.1** | 0.3 | 0.8 | 0.8 |
| reversed | 1,000 | **0.2** | 0.3 | 1.4 | 0.9 |
| reversed | 20,000 | **0.2** | 0.3 | 1.3 | 0.9 |
| 4 values | 1,000 | **1.1** | 1.5 | 4.0 | 14.1 |
| 4 values | 20,000 | **1.0** | 1.3 | 3.5 | 21.6 |
| nearly in order | 1,000 | **3.2** | 4.8 | 6.5 | 8.9 |
| nearly in order | 20,000 | **2.7** | 7.5 | 10.7 | 20.1 |

## `double`

| | n | Wyve | Rust `sort_unstable_by` | C++ `sort` |
|---|---|---|---|---|
| random | 10 | **0.9** | 7.0 | 7.2 |
| random | 50 | **3.8** | 4.4 | 10.5 |
| random | 1,000 | **5.4** | 6.9 | 13.7 |
| random | 20,000 | **6.9** | 8.9 | 15.8 |
| random | 1,000,000 | **8.9** | 11.8 | 18.5 |
| in order | 1,000 | **0.1** | 0.3 | 0.8 |
| in order | 20,000 | **0.1** | 0.3 | 0.8 |
| reversed | 1,000 | **0.3** | 0.3 | 1.5 |
| reversed | 20,000 | **0.3** | 0.4 | 1.3 |
| 4 values | 1,000 | **1.4** | 1.8 | 4.7 |
| 4 values | 20,000 | **1.3** | 1.6 | 4.2 |
| nearly in order | 1,000 | **2.0** | 5.6 | 6.9 |
| nearly in order | 20,000 | **2.1** | 8.5 | 11.3 |

## Where it is not ahead

By up to 0.2 ns per element, which is less than one cycle of this CPU:

- large structs that are turned round, by an `int`, behind Rust's unstable sort;
- `int` by the last digit, if there are only four or if the numbers were in order, behind the same;
- 10 to 50 structs that are in order or nearly so, behind Rust or C++. That is 1 to 7 ns per call.

The Blood version was written by somebody new to Blood, and copies the elements into a `Vec` and back.
