# Sorting

`[balls sortUsingComparator:^(Ball a, Ball b) { … }]` and `[xs sort]` against what other languages
come with. Run it with [`run.sh`](run.sh).

Nanoseconds per element on an Apple M4 Pro, 2026-12-28 (`double` in a run of its own), on a machine that was also doing
other work, medians of 15 rounds with new data in each. Differences of a few percent change from run
to run.

## Structs of 12 bytes, by one field and then another

| | n | Wyve | Rust `sort_by` | C++ `stable_sort` | Blood `sort_by` | Rust `sort_unstable_by` | C++ `sort` |
|---|---|---|---|---|---|---|---|
| random | 10 | **6.3** | 7.7 | 8.6 | 20.3 | 7.8 | 8.7 |
| random | 50 | **8.4** | 12.5 | 17.1 | 29.3 | 8.7 | 17.6 |
| random | 1,000 | **11.9** | 14.2 | 36.4 | 54.5 | 12.8 | 34.9 |
| random | 20,000 | **15.3** | 18.1 | 56.5 | 81.1 | 16.7 | 51.9 |
| random | 1,000,000 | **19.4** | 25.9 | 78.4 | 142.3 | 21.4 | 72.7 |
| in order | 1,000 | **0.3** | 0.4 | 3.3 | 2.0 | 0.4 | 1.5 |
| in order | 20,000 | **0.3** | 0.4 | 6.1 | 1.9 | 0.4 | 1.5 |
| reversed | 1,000 | **0.7** | 0.8 | 30.0 | 2.1 | 0.7 | 2.5 |
| reversed | 20,000 | **0.7** | 0.7 | 39.2 | 2.2 | 0.7 | 2.3 |
| 4 values | 1,000 | **12.0** | 14.4 | 36.6 | 47.2 | 12.9 | 35.1 |
| 4 values | 20,000 | **14.2** | 17.5 | 55.1 | 62.1 | 16.3 | 49.7 |
| nearly in order | 1,000 | **2.8** | 12.0 | 4.3 | 8.9 | 9.7 | 11.4 |
| nearly in order | 20,000 | **3.0** | 29.5 | 8.5 | 15.6 | 14.2 | 19.1 |

Wyve's sort is stable, as are the first two it is compared with. An unstable sort promises less.

## Structs of 40 bytes, by an `int`

| | n | Wyve | Rust `sort_by` | C++ `stable_sort` | Rust `sort_unstable_by` |
|---|---|---|---|---|---|
| random | 10 | **4.7** | 6.1 | 6.1 | 6.1 |
| random | 50 | **5.8** | 10.6 | 11.4 | 9.0 |
| random | 1,000 | **7.9** | 15.3 | 25.5 | 16.2 |
| random | 20,000 | **7.2** | 21.7 | 38.9 | 22.8 |
| random | 1,000,000 | **13.1** | 32.5 | 55.9 | 31.8 |
| in order | 1,000 | **0.3** | 0.9 | 3.3 | 0.3 |
| in order | 20,000 | **0.3** | 0.4 | 6.8 | 0.3 |
| reversed | 1,000 | **1.2** | 1.6 | 20.4 | 1.0 |
| reversed | 20,000 | **1.2** | 1.2 | 28.0 | 1.0 |
| 4 values | 1,000 | **5.0** | 5.1 | 14.3 | 5.3 |
| 4 values | 20,000 | **4.2** | 6.2 | 18.9 | 5.0 |
| nearly in order | 1,000 | **2.9** | 8.7 | 3.8 | 11.7 |
| nearly in order | 20,000 | **2.9** | 21.9 | 7.5 | 19.7 |

A block that compares one whole number of each is recognized, and that number is worked out once.

## `int`, by the last digit

| | n | Wyve | Rust `sort_by` | C++ `stable_sort` | Rust `sort_unstable_by` |
|---|---|---|---|---|---|
| random | 10 | **2.9** | 7.6 | 7.7 | 7.4 |
| random | 50 | **2.9** | 12.5 | 13.2 | 6.8 |
| random | 1,000 | **1.6** | 4.0 | 32.3 | 3.2 |
| random | 20,000 | **1.6** | 2.8 | 51.2 | 2.4 |
| random | 1,000,000 | **1.6** | 2.6 | 67.8 | 2.4 |
| in order | 1,000 | **2.2** | 2.8 | 24.3 | 2.4 |
| in order | 20,000 | **2.1** | 2.3 | 43.1 | 1.9 |
| reversed | 1,000 | **1.5** | 2.8 | 25.4 | 2.6 |
| reversed | 20,000 | **1.5** | 2.3 | 43.8 | 1.9 |
| 4 values | 1,000 | **2.0** | 2.1 | 28.9 | 1.7 |
| 4 values | 20,000 | **2.0** | 1.9 | 38.2 | 1.5 |
| nearly in order | 1,000 | **2.0** | 2.9 | 25.6 | 2.5 |
| nearly in order | 20,000 | **2.1** | 2.3 | 43.9 | 1.9 |

## `int`

| | n | Wyve | Rust `sort_unstable` | C++ `sort` | Blood `sort` |
|---|---|---|---|---|---|
| random | 10 | **0.9** | 5.4 | 5.6 | 7.6 |
| random | 50 | **2.8** | 3.7 | 8.4 | 8.1 |
| random | 1,000 | **2.6** | 5.8 | 11.6 | 13.9 |
| random | 20,000 | **2.5** | 7.3 | 13.2 | 25.3 |
| random | 1,000,000 | **2.6** | 9.7 | 15.7 | 44.5 |
| in order | 1,000 | **0.1** | 0.3 | 0.8 | 0.7 |
| in order | 20,000 | **0.1** | 0.2 | 0.8 | 0.7 |
| reversed | 1,000 | **0.2** | 0.3 | 1.4 | 0.8 |
| reversed | 20,000 | **0.2** | 0.3 | 1.3 | 0.8 |
| 4 values | 1,000 | **1.1** | 1.4 | 3.7 | 13.7 |
| 4 values | 20,000 | **1.0** | 1.2 | 3.4 | 21.0 |
| nearly in order | 1,000 | **3.1** | 4.7 | 6.4 | 8.7 |
| nearly in order | 20,000 | **2.6** | 7.2 | 10.0 | 19.1 |

## `double`

| | n | Wyve | Rust `sort_unstable_by` | C++ `sort` |
|---|---|---|---|---|
| random | 10 | **0.8** | 6.9 | 7.2 |
| random | 50 | **3.8** | 4.3 | 10.4 |
| random | 1,000 | **5.4** | 6.9 | 13.5 |
| random | 20,000 | **6.8** | 9.0 | 15.7 |
| random | 1,000,000 | **8.8** | 11.8 | 18.6 |
| in order | 1,000 | **0.1** | 0.3 | 0.8 |
| in order | 20,000 | **0.1** | 0.2 | 0.7 |
| reversed | 1,000 | **0.3** | 0.3 | 1.5 |
| reversed | 20,000 | **0.3** | 0.4 | 1.3 |
| 4 values | 1,000 | **1.5** | 1.8 | 4.6 |
| 4 values | 20,000 | **1.3** | 1.6 | 4.3 |
| nearly in order | 1,000 | **1.9** | 5.6 | 7.2 |
| nearly in order | 20,000 | **2.1** | 8.5 | 11.3 |

## Where it is not ahead

- Large structs that are turned round, by an `int`: up to 0.2 ns per element behind Rust's unstable sort.
- By the last digit, with few values or in order: up to 0.5 ns behind it, and level with the stable one.
- Five structs of 24 bytes or more: about 15% behind. Up to 50 structs that are in order or nearly so: 1 to
  8 ns per call.

The Blood version was written by somebody new to Blood, and copies the elements into a `Vec` and back.
