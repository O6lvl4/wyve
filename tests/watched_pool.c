// What a pool has handed out, for clang's AddressSanitizer: `tests/scripts/watched.wyv` puts a call to one of these into each function of `selfhost/sources/pool*.ll` that
// hands memory out or takes it back. Without them it only knows the large chunks that pools are made of, and not where an array in one ends.
//
// Of a chunk may be touched what was handed out, to the byte. Not the 64 KB after the last piece, and not what was in a pool that has closed.
#include <sanitizer/asan_interface.h>
#include <stdint.h>

enum { AHEAD = 65536, MOST = 64 << 20 };
// `%wyve.pool`: the next free byte, the end of the chunk, the newest chunk, and from where on all is 0
typedef struct Pool { char *next, *end, *newest, *zero; } Pool;
// weak: a part of the program that has pools has it, and one without pools has none
__attribute__((weak)) _Thread_local Pool wyve_pool;

static void shut(char *from, char *to) { if (from < to) { __asan_poison_memory_region(from, (size_t)(to - from > MOST ? MOST : to - from)); } }
// `n` bytes from `p` on are somebody's now. What comes after them in the chunk is nobody's yet
void wyve_watch_open(char *p, uint64_t n) {
    __asan_unpoison_memory_region(p, n);
    char *end = wyve_pool.end, *after = p + n;
    if (p < wyve_pool.newest || p > end) { return; }
    shut(after, end - after > AHEAD ? after + AHEAD : end);
}
// The same of a piece that others may come after
void wyve_watch_allow(char *p, uint64_t n) { __asan_unpoison_memory_region(p, n); }
// Of the `up` bytes only so many were asked for
void wyve_watch_trim(char *p, uint64_t n, uint64_t up) { shut(p + n, p + up); }
// A pool has closed, and this was in it
void wyve_watch_shut(char *from, char *to) { shut(from, to); }
// A chunk that goes with its pool, whose first 32 bytes are about the chunk
void wyve_watch_chunk(char *c, char *to) { shut(c + 32, to); }
// A large array has a place of its own, outside of the chunks: 64 bytes about it, with how much of it was used in the fifth word, and then the array. Nobody has it now,
void wyve_watch_idle(char *p) { shut(p + 64, p + 64 + ((uint64_t *)p)[4]); }
// or it is for the next one
void wyve_watch_place(char *p) { __asan_unpoison_memory_region(p, 64 + ((uint64_t *)p)[4]); }
