// The same as it is written, reading again each time, and where Wyve has to stop
#include <math.h>
#include <setjmp.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
typedef size_t F(const int *, const double *, size_t, size_t);
F Least_first_and_count_from_, Least_last_and_count_from_, Least_number_and_count_from_, Least_otherWay_and_count_from_, Least_both_and_count_from_, Least_steps_and_count_from_, Least_moving_and_count_from_, Least_beside_and_count_from_;
void Least_sort_into_count_(const int *, int *, size_t);
static F *const all[] = {Least_first_and_count_from_, Least_last_and_count_from_, Least_number_and_count_from_, Least_otherWay_and_count_from_, Least_both_and_count_from_, Least_steps_and_count_from_, Least_moving_and_count_from_, Least_beside_and_count_from_};
static sigjmp_buf back;
static void stopped(int s) { siglongjmp(back, 1); }
static unsigned seed = 5;
static unsigned any(void) { seed = seed * 1664525 + 1013904223; return seed >> 5; }
static int bad; static size_t n;
static size_t in(size_t i) { if (i >= n) bad = 1; return bad ? 0 : i; }
static size_t want(int f, const volatile int *xs, const volatile double *ds, size_t at)
{
    size_t to = at, odd = 0;
    if (f == 3) { for (size_t i = n; i > 0 && !bad; i--) if (ds[in(at)] <= ds[i - 1]) at = i - 1; return at; }
    for (size_t i = f == 7; i < n && !bad; i++) {
        int x = xs[i], a = xs[in(at)];
        if (f == 0 || f == 4 || f == 6) { if (x < a) at = i; }
        if (f == 1 && x >= a) at = i;
        if (f == 2 && ds[i] < ds[in(at)]) at = i;
        if (f == 4) { if (x > xs[in(to)]) to = i; odd += x & 1; }
        if (f == 5) { if (x < a) at = i; i += x & 3; }
        if (f == 6 && i % 16 == 15) at = i / 2;
        if (f == 7 && xs[i - 1] < a) at = i;
    }
    return f == 4 ? at * 1000000 + to * 1000 + odd : at;
}
int main(void)
{
    static int xs[400], out[400]; static double ds[400]; int wrong = 0, goes = 0, stops = 0;
    signal(SIGILL, stopped); signal(SIGTRAP, stopped);
    for (int turn = 0; turn < 200000; turn++) {
        int f = turn % 9; n = any() % 4 ? any() % 40 : any() % 400; int wide = 1 + any() % (any() % 2 ? 5 : 100000), fall = any() % 3 - 1;
        for (size_t i = 0; i < n; i++) {
            xs[i] = (int)(any() % wide) - wide / 2 + fall * (int)i * (wide / 8); ds[i] = any() % 9 == 0 ? NAN : any() % 30 == 0 ? -0.0 : any() % 60 == 0 ? -INFINITY : xs[i] / 2.0;
        }
        if (f == 8) { Least_sort_into_count_(xs, out, n); long s = 0; for (size_t i = 0; i < n; i++) { s += (long)xs[i] - out[i]; if (i && out[i - 1] > out[i]) s = 1L << 50; } wrong += s != 0; continue; }
        size_t at = any() % 20 == 0 ? n + any() % 3 : n ? any() % n : 0; bad = 0; size_t w = want(f, xs, ds, at);
        if (sigsetjmp(back, 1)) { if (bad) stops++; else wrong++; continue; }
        size_t got = all[f](xs, ds, n, at);
        if (bad) goes++; else wrong += got != w;
    }
    printf("%d wrong; %s have to stop, %d go on\n", wrong, stops < 2000 ? "few" : "many", goes);
}
