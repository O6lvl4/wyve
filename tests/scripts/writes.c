// Calls the loops of `writes.wyv` and their models with the same numbers. `made.h` has both, and comes from there.
#include <setjmp.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef __int128 Wide;
typedef uint64_t Count;
typedef struct { int x, y, vx, vy; } Point;

// what does not fit, or is not within, sets `over`: there the program in Wyve has to stop
static inline Wide fit(Wide v, int *over) { if (v > INT32_MAX || v < INT32_MIN) { *over = 1; return 0; } return v; }
static inline Wide fitLong(Wide v, int *over) { if (v > INT64_MAX || v < INT64_MIN) { *over = 1; return 0; } return v; }
static inline Wide far(Wide v) { return v < 0 ? -v : v; }
static inline Wide least(Wide a, Wide b) { return a < b ? a : b; }
static inline Wide most(Wide a, Wide b) { return a > b ? a : b; }
#define AT(a, i) ((Count)(i) < n ? (Wide)(a)[i] : (*over = 1, (Wide)0))
#define FIT(v) fit(v, over)
#define FIT_LONG(v) fitLong(v, over)
#define END if (*over) { return 0; }
#include "made.h"

static sigjmp_buf back;
static void stopped(int s) { siglongjmp(back, 1); }
static void crashed(int s) { siglongjmp(back, 2); }
static Count state;
static Count below(Count n) { state ^= state << 13; state ^= state >> 7; state ^= state << 17; return n ? (state >> 11) % n : 0; }
static int large(void)
{
    static const int all[] = {INT32_MAX, INT32_MIN, INT32_MAX - 1, INT32_MIN + 1, 1073741824, -1073741825, 46341, 715827883, -8421505, 32767, 32768, -32768, -32769};
    return all[below(sizeof all / sizeof all[0])];
}

enum { ROOM = 1400, ALL = 4 * ROOM };
static int first[ALL], one[ALL], two[ALL];
static Point points[ROOM], onePoints[ROOM], twoPoints[ROOM];
static uint8_t bytes[ROOM];

int main(int argc, char **argv)
{
    state = strtoull(argv[1], 0, 10) * 7919 + 13; long rounds = atol(argv[2]), fits = 0, stops = 0, wrong = 0; int loops = sizeof own / sizeof own[0];
    signal(SIGTRAP, stopped); signal(SIGILL, stopped); signal(SIGSEGV, crashed); signal(SIGBUS, crashed);
    for (long r = 0; r < rounds; r++) for (int k = 0; k < loops; k++) {
        // `n` numbers are there, and `m` are asked for, which is sometimes more; rows are `w` long, and there are `h` of them
        Count n = below(4) ? below(300) + (below(2) ? 256 : 0) : below(40), m = below(6) ? n : n + below(12), w = below(3) ? 8 : below(4) ? 16 + 8 * below(6) : below(70);
        if (below(5) == 0) { m = below(n + 1); }
        if (below(4) == 0) { n = 200 + below(1100); m = below(3) ? n : below(n + 1); }
        Count h = w ? n / w + (below(8) == 0) : below(9);
        // what is written may lie over what is read, or a little beside it
        int x = ROOM / 4, y = x + ROOM * 3 / 2, z = y + ROOM;
        if (below(3) == 0) { z = (below(2) ? x : y) + (below(3) ? (int)below(41) - 20 : (int)below(2 * n + 1) - (int)n); }
        if (below(6) == 0) { y = x + (int)below(9); }
        if (z < 0) { continue; }
        for (int i = 0; i < ALL; i++) { first[i] = (int)below(100); }
        for (int i = 0; i < ROOM; i++) { points[i] = (Point){below(900), below(900), below(9), (int)below(9) - 4}; bytes[i] = below(3) ? below(256) : below(4); }
        static const int ends[] = {3, 200, 40000, 5000000, 65000}; Count end = ends[below(5)];
        for (Count i = 0; i < n; i++) { first[x + i] = (int)below(end) - (int)(below(2) ? end / 2 : 0); first[y + i] = (int)below(end) - (int)(end / 3); }
        if (below(3) == 0) { for (Count i = 1; i < n; i++) { first[x + i] = first[x + i - 1] + (int)below(3); } }
        for (int j = below(3); n && j > 0; j--) { int at[] = {x, y, z}; first[at[below(3)] + below(n)] = large(); }
        if (n && below(3) == 0) { ((int *)&points[below(n)])[below(4)] = large(); }
        int p = below(4) ? (int)below(end) - 5 : large(), over = 0;
        memcpy(one, first, sizeof one); memcpy(two, first, sizeof two); memcpy(onePoints, points, sizeof points); memcpy(twoPoints, points, sizeof points);
        Wide want = model[k](one + x, one + y, bytes, one + z, onePoints, n, m, w, h, p, &over); volatile Wide got = 0; int how = sigsetjmp(back, 1);
        if (!how) { got = own[k](two + x, two + y, bytes, two + z, twoPoints, n, m, w, h, p); }
        if (over) { stops++; } else { fits++; }
        int same = how == over && (over || (want == got && !memcmp(one, two, sizeof one) && !memcmp(onePoints, twoPoints, sizeof onePoints)));
        // one that stops has still written to nothing else
        if (how && (memcmp(two, first, sizeof(int) * z) || memcmp(two + z + n, first + z + n, sizeof(int) * (ALL - z - n)))) { same = 0; }
        if (same) { continue; }
        static const char *said[] = {"goes on", "stops", "crashes"};
        if (wrong++ < 4) { printf("go%d, %d of %d numbers, rows of %d, p %d, written %d from what is read: it %s, and has to be one that %s\n", k, (int)m, (int)n, (int)w, p, z - x, said[how], said[over]); }
    }
    printf("seed %s: %ld fit, %ld stop, %ld wrong\n", argv[1], fits, stops, wrong);
    return wrong != 0 || stops == 0;
}
