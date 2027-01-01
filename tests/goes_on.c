// The same in 64 bits, which say whether each sum is an `int`: where one is not, Wyve has to stop, and nowhere else.
#include <setjmp.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef int64_t L;
typedef int F(const int *, int *, size_t);
F GoesOn_best_into_count_, GoesOn_part_into_count_, GoesOn_held_into_count_, GoesOn_down_into_count_, GoesOn_rise_into_count_, GoesOn_fall_into_count_, GoesOn_moved_into_count_, GoesOn_stored_into_count_, GoesOn_parted_into_count_;
static F *const all[] = {GoesOn_best_into_count_, GoesOn_part_into_count_, GoesOn_held_into_count_, GoesOn_down_into_count_, GoesOn_rise_into_count_, GoesOn_fall_into_count_, GoesOn_moved_into_count_, GoesOn_stored_into_count_, GoesOn_parted_into_count_};
#define MAX(a, b) ((a) > (b) ? (a) : (b))
#define MIN(a, b) ((a) < (b) ? (a) : (b))
static int bad;
static L I(L v) { if (v != (int)v) bad = 1; return v; }
static int meant(int k, const int *xs, int *out, size_t n)
{
    L a = k == 2 ? 5 : k == 4 ? INT32_MAX : k == 5 ? -INT32_MAX : k > 5 ? 1000000000 : 0, best = k == 2 ? a : 0;
    for (size_t i = 0; i < n && !bad; i++) {
        L x = xs[i];
        switch (k) {
        case 0: a = I(I(a + x) - 500); a = MAX(0, a); best = MAX(best, a); break;
        case 1: { L s = I(a + x); a = MAX(x, s); best = MAX(best, a); break; }
        case 2: if (x < 0) a = x / 2; else { a = I(I(a + x) - 3); a = MIN(a, 2000000000); } out[i] = a; best = a; break;
        case 3: a = I(7 - I(a - x)); a = MIN(100, a); out[i] = a; best = a; break;
        case 4: a = MIN(a, x); x = I(x - a); best = MAX(best, x); break;
        case 5: a = MAX(a, x); x = I(a - x); best = MAX(best, x); break;
        case 6: a = MIN(a, x); a = I(a / 2 + 1000); a = MIN(a, 1000000000); x = I(x - a); best = MAX(best, x); break;
        case 8: if (x & 1) a = MIN(a, x); else { x = I(x - a); best = MAX(best, x); } break;
        default: a = MIN(a, x); out[i] = x / 2; x = I(x / 2 - a); best = MAX(best, x);
        }
    }
    return best;
}
static sigjmp_buf back;
static void stopped(int s) { siglongjmp(back, 1); }
static unsigned seed = 11;
static unsigned any(void) { seed = seed * 1664525 + 1013904223; return seed >> 3; }
int main(void)
{
    static int xs[300], o[300], p[300]; int wrong = 0, stops = 0, goes = 0;
    signal(SIGILL, stopped); signal(SIGTRAP, stopped);
    for (int turn = 0; turn < 80000; turn++) {
        int k = turn % 9; size_t n = any() % 4 == 0 ? any() % 300 : any() % 40;
        int kind = any() % 5;
        for (size_t i = 0; i < n; i++) {
            int big = (int)(any() << 3 ^ any());
            xs[i] = kind == 0 ? (int)(any() % 1000) : kind == 1 ? (int)(any() % 2001) - 1000 : kind == 2 ? big / 16 : kind == 3 ? (any() % 16 ? (int)(any() % 1000) : big) : (any() % 2 ? 1073741824 : -1073741824) + (int)(any() % 1200) - 600;
        }
        memset(o, 0, sizeof o); memset(p, 0, sizeof p); bad = 0;
        int is = meant(k, xs, p, n);
        if (sigsetjmp(back, 1)) { if (bad) stops++; else wrong++; continue; }
        int r = all[k](xs, o, n);
        if (bad) { goes++; continue; }
        if (r != is || memcmp(o, p, sizeof o)) wrong++;
    }
    printf("%d wrong; %s have to stop, %d go on\n", wrong, stops > 5000 ? "many" : "few", goes);
}
