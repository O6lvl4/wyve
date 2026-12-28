# Structs with names

`typedef struct { WYVString name; int score; } Player;`, against a struct with a `std::string`, a `String`, and a
`str` in Blood. Each round reads names from one long text into a new array, and frees it all; but for "read only" it
also sorts them by name, with a stable sort, in between. Run it with [`run.sh`](run.sh).

Nanoseconds per element, the best of 9 rounds, on an Apple M4 Pro, one run of 2026-12-28 on a machine that was
also doing other work. Differences of a few percent change from run to run.

| | letters, about | n | Wyve | C++ | Rust | Blood |
|---|---|---|---|---|---|---|
| read only | 8 | 50 | **9.3** | 12.7 | 23.2 | 11.3 |
| read only | 8 | 1,000 | **9.6** | 11.0 | 22.5 | 11.4 |
| read only | 8 | 20,000 | **13.2** | 15.7 | 26.6 | 13.3 |
| read only | 8 | 100,000 | **13.8** | 15.6 | 27.0 | 14.6 |
| random | 8 | 50 | **21.3** | 28.8 | 38.4 | 32.1 |
| random | 8 | 1,000 | **26.7** | 39.2 | 47.6 | 50.7 |
| random | 8 | 20,000 | **65.2** | 117.7 | 82.5 | 103.5 |
| random | 8 | 100,000 | **78.6** | 141.3 | 96.0 | 133.9 |
| one start | 8 | 50 | 31.8 | **28.8** | 45.9 | 36.5 |
| one start | 8 | 1,000 | **39.8** | 42.2 | 55.1 | 68.2 |
| one start | 8 | 20,000 | **74.6** | 135.0 | 98.9 | 122.3 |
| one start | 8 | 100,000 | **88.6** | 162.4 | 120.3 | 157.3 |
| in order | 8 | 50 | 13.3 | 20.9 | 25.0 | **12.6** |
| in order | 8 | 1,000 | **12.3** | 25.5 | 24.5 | 13.4 |
| in order | 8 | 20,000 | 18.5 | 49.7 | 28.9 | **16.4** |
| in order | 8 | 100,000 | 18.7 | 59.7 | 30.2 | **18.5** |
| few | 8 | 50 | **26.5** | 33.0 | 45.8 | 32.5 |
| few | 8 | 1,000 | **29.5** | 48.4 | 44.5 | 48.2 |
| few | 8 | 20,000 | **30.8** | 79.3 | 47.3 | 73.5 |
| few | 8 | 100,000 | **30.4** | 88.6 | 46.7 | 87.8 |
| read only | 40 | 50 | **21.5** | 35.7 | 36.1 | 36.1 |
| read only | 40 | 1,000 | **27.3** | 39.8 | 39.8 | 41.9 |
| read only | 40 | 20,000 | **26.2** | 44.0 | 42.4 | 43.7 |
| read only | 40 | 100,000 | **26.9** | 44.7 | 43.4 | 46.3 |
| random | 40 | 50 | **36.7** | 44.9 | 54.8 | 64.6 |
| random | 40 | 1,000 | **50.7** | 66.7 | 61.7 | 112.9 |
| random | 40 | 20,000 | **64.0** | 155.6 | 86.0 | 214.4 |
| random | 40 | 100,000 | **71.9** | 178.4 | 99.5 | 282.4 |
| one start | 40 | 50 | **39.8** | 51.4 | 58.1 | 74.1 |
| one start | 40 | 1,000 | **55.8** | 72.2 | 67.3 | 122.0 |
| one start | 40 | 20,000 | **67.5** | 151.5 | 87.5 | 215.8 |
| one start | 40 | 100,000 | **75.1** | 175.4 | 94.2 | 270.0 |
| in order | 40 | 50 | **24.3** | 41.8 | 37.2 | 36.6 |
| in order | 40 | 1,000 | **28.7** | 52.0 | 42.5 | 45.1 |
| in order | 40 | 20,000 | **28.2** | 66.6 | 44.3 | 48.7 |
| in order | 40 | 100,000 | **28.4** | 69.5 | 44.5 | 51.2 |
| few | 40 | 50 | **27.7** | 32.5 | 42.9 | 31.8 |
| few | 40 | 1,000 | **29.3** | 49.5 | 44.0 | 47.9 |
| few | 40 | 20,000 | **29.5** | 77.6 | 47.6 | 70.9 |
| few | 40 | 100,000 | **30.0** | 86.5 | 46.7 | 85.1 |

- "One start": all names begin with `customer-`. "Few": that, and one of 26 letters.
- Wyve is a little behind Blood for short names that are in order already, and behind C++ for 50 short ones with one start.
- The Blood program was written by somebody who does not write Blood every day.
- A name in a Wyve struct is 8 bytes, and the characters of all names lie in one block, which is freed as a whole.
  The price: the characters of names that are replaced or removed stay until the pool ends.
