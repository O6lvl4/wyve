# Structs with names

`typedef struct { WYVString *name; int score; } Player;`, against a struct with a `std::string`, a `String`, and a
`str` in Blood. Each round reads names from one long text into a new array, and frees it all; but for "read only" it
also sorts them by name, with a stable sort, in between. Run it with [`run.sh`](run.sh).

Nanoseconds per element, the best of 9 rounds, on an Apple M4 Pro, one run of 2026-12-28 on a machine that was
also doing other work. Differences of a few percent change from run to run.

| | letters, about | n | Wyve | C++ | Rust | Blood |
|---|---|---|---|---|---|---|
| read only | 8 | 50 | **9.3** | 12.6 | 22.9 | 11.2 |
| read only | 8 | 1,000 | **9.6** | 11.2 | 22.8 | 11.6 |
| read only | 8 | 20,000 | 13.4 | 16.0 | 26.1 | **13.1** |
| read only | 8 | 100,000 | **13.8** | 15.7 | 26.9 | 14.4 |
| random | 8 | 50 | **21.2** | 28.3 | 39.4 | 32.0 |
| random | 8 | 1,000 | **27.1** | 41.2 | 49.9 | 51.5 |
| random | 8 | 20,000 | **65.8** | 117.8 | 84.0 | 103.6 |
| random | 8 | 100,000 | **78.9** | 143.2 | 96.7 | 133.6 |
| one start | 8 | 50 | **27.1** | 30.8 | 45.7 | 37.6 |
| one start | 8 | 1,000 | **32.9** | 42.6 | 55.4 | 69.1 |
| one start | 8 | 20,000 | **73.1** | 142.8 | 101.6 | 126.7 |
| one start | 8 | 100,000 | **82.3** | 165.5 | 117.7 | 155.5 |
| in order | 8 | 50 | **10.9** | 20.3 | 24.3 | 12.8 |
| in order | 8 | 1,000 | **11.3** | 26.0 | 25.8 | 13.4 |
| in order | 8 | 20,000 | **16.1** | 47.7 | 29.0 | 16.4 |
| in order | 8 | 100,000 | **17.4** | 59.1 | 30.2 | 18.1 |
| few | 8 | 50 | **22.6** | 32.7 | 44.5 | 32.7 |
| few | 8 | 1,000 | **28.1** | 49.8 | 44.8 | 49.1 |
| few | 8 | 20,000 | **33.7** | 82.8 | 49.3 | 74.6 |
| few | 8 | 100,000 | **34.2** | 90.8 | 49.1 | 91.6 |
| read only | 40 | 50 | **21.1** | 36.2 | 36.4 | 36.1 |
| read only | 40 | 1,000 | **26.8** | 39.6 | 40.6 | 42.2 |
| read only | 40 | 20,000 | **26.4** | 44.1 | 43.6 | 43.4 |
| read only | 40 | 100,000 | **28.0** | 45.4 | 45.4 | 47.5 |
| random | 40 | 50 | **39.8** | 46.0 | 54.6 | 65.7 |
| random | 40 | 1,000 | **59.9** | 68.2 | 63.5 | 115.6 |
| random | 40 | 20,000 | **70.5** | 153.7 | 86.7 | 216.2 |
| random | 40 | 100,000 | **79.0** | 179.9 | 96.6 | 271.2 |
| one start | 40 | 50 | **41.3** | 49.0 | 55.0 | 71.8 |
| one start | 40 | 1,000 | **63.1** | 68.5 | 64.8 | 121.5 |
| one start | 40 | 20,000 | **77.3** | 157.9 | 88.9 | 224.8 |
| one start | 40 | 100,000 | **86.0** | 182.4 | 101.1 | 317.5 |
| in order | 40 | 50 | **23.5** | 41.8 | 37.1 | 36.0 |
| in order | 40 | 1,000 | **29.1** | 52.0 | 42.4 | 45.1 |
| in order | 40 | 20,000 | **28.9** | 66.5 | 45.0 | 48.9 |
| in order | 40 | 100,000 | **28.6** | 71.1 | 45.2 | 51.7 |
| few | 40 | 50 | **29.4** | 32.1 | 43.3 | 31.8 |
| few | 40 | 1,000 | **28.1** | 49.2 | 44.3 | 48.8 |
| few | 40 | 20,000 | **34.0** | 79.8 | 49.7 | 72.9 |
| few | 40 | 100,000 | **32.6** | 89.2 | 47.5 | 87.5 |

- "One start": all names begin with `customer-`. "Few": that, and one of 26 letters.
- Of three runs, Wyve was first in all 40 cases twice, and behind by 2% in one case once. Short names that are only read,
  or are in order already, are close to a tie with Blood.
- Short names are sorted by the first eight bytes after what all have in common. That is what `sortUsingComparator:` does
  if the block only compares one string of each.
- The Blood program was written by somebody who does not write Blood every day.
- A name in a Wyve struct is 8 bytes, and the characters of all names lie in one block, which is freed as a whole.
  The price: the characters of names that are replaced or removed stay until the pool ends.
