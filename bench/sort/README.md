# Sorting by a block

`[balls sortUsingComparator:^(Ball a, Ball b) { … }]` against what other languages come with: structs
of 12 bytes, by one field and then another. Run it with [`run.sh`](run.sh).

Nanoseconds per element on an Apple M4 Pro, one run of 2026-12-28, medians of 15 rounds with new
data in each. Differences of a few percent change from run to run.

| | n | **Wyve** | Rust `sort_by` | C++ `stable_sort` | Blood `sort_by` | Rust `sort_unstable_by` | C++ `sort` |
|---|---|---|---|---|---|---|---|
| random | 10 | **5.7** | 7.5 | 8.1 | 17.4 | 7.4 | 8.2 |
| random | 50 | **10.0** | 11.6 | 16.4 | 25.7 | 8.3 | 16.8 |
| random | 1,000 | **13.7** | 13.5 | 34.6 | 49.3 | 12.3 | 32.8 |
| random | 20,000 | **17.7** | 17.1 | 53.3 | 72.3 | 15.9 | 48.2 |
| random | 1,000,000 | **23.3** | 24.8 | 74.2 | 122.2 | 20.7 | 68.5 |
| in order | 20,000 | **0.5** | 0.4 | 5.6 | 1.8 | 0.4 | 1.5 |
| reversed | 20,000 | **0.7** | 0.7 | 37.8 | 2.1 | 0.7 | 2.2 |
| 4 values | 20,000 | **16.8** | 17.0 | 52.9 | 53.7 | 15.8 | 47.0 |
| nearly in order | 20,000 | **7.8** | 27.0 | 7.8 | 12.0 | 13.9 | 18.0 |

Wyve's sort is stable, as are the first two it is compared with. An unstable sort promises less, and
Rust's is still up to 20% faster on random data. The Blood version was written by somebody new to
Blood.
