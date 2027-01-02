// The same as C does it, in the same memory: `out` lies apart, or begins anywhere in what is read, and may have too little room.
#include <setjmp.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
typedef size_t U;
typedef U F(const void *, U, void *, U, U, int);
F SomeOf_less_count_into_room_from_than_, SomeOf_fresh_count_into_room_from_than_, SomeOf_where_count_into_room_from_than_, SomeOf_halves_count_into_room_from_than_;
F SomeOf_named_count_into_room_from_than_, SomeOf_rising_count_into_room_from_than_, SomeOf_bytes_count_into_room_from_than_, SomeOf_wide_count_into_room_from_than_;
static F *const all[] = {SomeOf_less_count_into_room_from_than_, SomeOf_fresh_count_into_room_from_than_, SomeOf_where_count_into_room_from_than_, SomeOf_halves_count_into_room_from_than_,
                         SomeOf_named_count_into_room_from_than_, SomeOf_rising_count_into_room_from_than_, SomeOf_bytes_count_into_room_from_than_, SomeOf_wide_count_into_room_from_than_};
static int full;
#define PUT(v) { if (k >= m) { full = 1; return k; } out[k] = (v); __asm__ volatile("" ::: "memory"); k++; }
static U meant(int f, const void *from, U n, void *to, U m, U k, int t)
{
    const volatile int *xs = from; const volatile uint8_t *bs = from; int most = t;
    if (f == 6) { uint8_t *out = to; for (U i = 0; i < n; i++) if (bs[i] != 32 && bs[i] < t) PUT(bs[i]) return k; }
    if (f == 7) { int64_t *out = to; for (U i = 0; i < n; i++) if (bs[i] < t) PUT((int64_t)bs[i] * 3) return k; }
    int *out = to;
    for (U i = f == 3; i < n; i++) {
        int x = xs[i];
        if (f == 0 && x < t) PUT(x)
        if (f == 1 && (i == 0 || x != xs[i - 1])) PUT(x)
        if (f == 2 && x < t && (x & 1) == 0) PUT((int)(i & 1023))
        if (f == 3 && (x < xs[i - 1] || x == t)) PUT(x / 2)
        if (f == 4 && (x ^ 5) < t) PUT(x ^ 5)
        if (f == 5) { most = x > most ? x : most; if (x == most) PUT(most) }
    }
    return k;
}
static sigjmp_buf back;
static void stopped(int s) { siglongjmp(back, 1); }
static unsigned seed = 5;
static unsigned any(void) { seed = seed * 1664525 + 1013904223; return seed >> 7; }
int main(void)
{
    static _Alignas(16) char a[12000], b[12000]; int wrong = 0, stops = 0, together = 0;
    signal(SIGILL, stopped); signal(SIGTRAP, stopped);
    for (int turn = 0; turn < 120000; turn++) {
        int f = turn % 8; U in = f < 6 ? 4 : 1, size = f < 6 ? 4 : f == 6 ? 1 : 8;
        U n = any() % 3 ? any() % 150 : any() % 500, k = any() % 3 ? 0 : any() % 9, m = any() % 4 ? n + k + any() % 3 : any() % (n + k + 1); int often = any() % 5, t = any() % 100;
        if (m < k && any() % 2) k = m;
        for (U i = 0; i < sizeof a / 4; i++) {
            int x = often == 0 ? 1 << 20 : often == 1 ? -(int)(any() % 8) * 2 : often == 2 && any() % 20 ? 7 : (int)(any() % 200);
            if (f < 6) ((int *)a)[i] = x; else for (int j = 0; j < 4; j++) a[i * 4 + j] = often == 0 ? 255 : often == 1 ? 1 : any() % 120;
        }
        memcpy(b, a, sizeof a);
        // at the start, apart behind it, or anywhere
        U from = any() % 64, lies = any() % 3 == 0 ? (any() % 3 == 0 ? from * in : (any() % 700) * size) : 2048 + from * size; lies -= lies % size; U start = 64 * in;
        if (any() % 2) start = 0;
        if (lies < start + n * in && lies + m * size > start) together++;
        full = 0; U is = meant(f, a + start, n, a + lies, m, k, t), r = 0;
        if (sigsetjmp(back, 1)) { if (full) stops++; else wrong++; continue; }
        r = all[f](b + start, n, b + lies, m, k, t);
        if (full || r != is || memcmp(a, b, sizeof a)) wrong++;
    }
    printf("%d wrong; %s have no room, %s lie together\n", wrong, stops > 5000 ? "many" : "few", together > 10000 ? "many" : "few");
}
