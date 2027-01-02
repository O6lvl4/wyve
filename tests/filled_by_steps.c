// The same one after the other, in 64 bits, which say where Wyve has to stop: a sum that does not fit, or a place that is not there.
#include <setjmp.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
typedef size_t U;
typedef void F(int *, U, U, int, U);
F Filled_down_size_step_value_from_, Filled_above_size_step_value_from_, Filled_up_size_step_value_from_, Filled_ahead_size_step_value_from_, Filled_both_size_step_value_from_;
static F *const all[] = {Filled_down_size_step_value_from_, Filled_above_size_step_value_from_, Filled_up_size_step_value_from_, Filled_ahead_size_step_value_from_, Filled_both_size_step_value_from_};
static int bad; static int *t; static U m;
static int64_t at(U i) { if (i >= m) { bad = 1; return 0; } return __atomic_load_n(&t[i], __ATOMIC_RELAXED); }
static void put(U i, int64_t v) { if (i >= m || v != (int)v) bad = 1; if (!bad) __atomic_store_n(&t[i], (int)v, __ATOMIC_RELAXED); }
static int64_t I(int64_t v) { if (v != (int)v) bad = 1; return v; }
#define MAX(a, b) ((a) > (b) ? (a) : (b))
#define MIN(a, b) ((a) < (b) ? (a) : (b))
static void meant(int f, U w, int v, U from)
{
    if (f == 0) { if (!w) return; for (U j = from; j >= w && !bad; j--) { int64_t a = at(j), b = I(at(j - w) + v); put(j, MAX(a, b)); } }
    if (f == 1) for (U j = from; j > w && !bad; j--) { int64_t a = at(j), b = I(at(j - w) - v); put(j, MIN(a, b)); }
    if (f == 2) for (U j = w; j < from && !bad; j++) { int64_t a = at(j), b = at(j - w); put(j, a + b); }
    if (f == 3) for (U j = 0; j < from && !bad; j++) { int64_t a = at(w + j); put(j, a - v); }
    if (f == 4) for (U j = w; j < from && !bad; j++) { int64_t a = at(w + j), b = at(j - w); put(j, MAX(a, b) + v); }
}
static sigjmp_buf back;
static void stopped(int s) { siglongjmp(back, 1); }
static unsigned seed = 3;
static unsigned any(void) { seed = seed * 1664525 + 1013904223; return seed >> 7; }
int main(void)
{
    static int a[2000], b[2000]; int wrong = 0, stops = 0, goes = 0;
    signal(SIGILL, stopped); signal(SIGTRAP, stopped);
    for (int turn = 0; turn < 100000; turn++) {
        int f = turn % 5; m = any() % 10 == 0 ? any() % 1900 + 1 : any() % 300 + 1; U w = any() % 4 == 0 ? any() % 8 : any() % 4 == 0 ? 12 + any() % 8 : any() % (m + 2), from = any() % 8 == 0 ? any() % (m + 3) : f < 2 ? m - 1 : f == 2 ? m : m > w ? m - w : 0;
        int large = any() % 6 == 0, v = large ? (int)(any() * 64) : (int)(any() % 200) - 50;
        for (int i = 0; i < 2000; i++) a[i] = large && any() % 8 == 0 ? (int)(any() * 64) : f == 2 ? (int)(any() % 3) : (int)(any() % 2000) - 1000;
        memcpy(b, a, sizeof a); bad = 0; t = a; meant(f, w, v, from);
        if (sigsetjmp(back, 1)) { if (bad) stops++; else wrong++; continue; }
        all[f](b, m, w, v, from);
        if (bad) { goes++; continue; }
        if (memcmp(a, b, sizeof a)) wrong++;
    }
    printf("%d wrong; %s have to stop, %d go on\n", wrong, stops > 5000 ? "many" : "few", goes);
}
