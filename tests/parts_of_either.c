// The same in 64 bits, which say where Wyve has to stop, and nowhere else
#include <setjmp.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
typedef int F(const int *, const uint8_t *, int *, size_t, int);
F Either_digits_and_into_count_from_, Either_balance_and_into_count_from_, Either_before_and_into_count_from_, Either_large_and_into_count_from_, Either_longest_and_into_count_from_, Either_least_and_into_count_from_;
static F *const all[] = {Either_digits_and_into_count_from_, Either_balance_and_into_count_from_, Either_before_and_into_count_from_, Either_large_and_into_count_from_, Either_longest_and_into_count_from_, Either_least_and_into_count_from_};
static sigjmp_buf back;
static void stopped(int s) { siglongjmp(back, 1); }
static unsigned seed = 9;
static unsigned any(void) { seed = seed * 1664525 + 1013904223; return seed >> 5; }
static int bad;
static int64_t fit(int64_t x) { if (x != (int)x) bad = 1; return (int)x; }
static int want(int f, const int *xs, const uint8_t *bs, int *out, size_t n, int from)
{
    int64_t s = from, most = from, v = from / 2, best = 0;
    for (size_t i = 0; i < n && !bad; i++) {
        int c = bs[i];
        if (f == 0) s = fit(s + (c >= 97 ? c - 87 : c >= 65 ? c - 55 : c - 255));
        if (f == 1) { s = fit(s + (c < 90 ? 1000000 : c < 170 ? -900000 : c * 9)); if (s > most) most = s; }
        if (f == 2) { if (c < 20) v = c - 10; s = fit(s + v); }
        if (f == 3) s = fit(s + (c < 128 ? c * 16384 : -c * 16384));
        if (f == 4) { int64_t k = 1; for (size_t j = 0; j < i; j++) if (xs[j] < xs[i]) { int64_t r = fit((int64_t)out[j] + 1); if (r > k) k = r; } out[i] = c == 7 && from > 0 ? 2147483647 : (int)k; if (k > best) best = k; }
        if (f == 5 && c > 100) { int64_t r = fit((int64_t)xs[i] - 5); if (r < s) s = r; }
    }
    return f == 1 ? (int)s ^ (int)most : f == 4 ? (int)best : (int)s;
}
int main(void)
{
    static int xs[6000], o[6000], r[6000]; static uint8_t bs[6000]; int wrong = 0, goes = 0, stops[6] = {0}, few = 0;
    signal(SIGILL, stopped); signal(SIGTRAP, stopped);
    for (int turn = 0; turn < 90000; turn++) {
        int f = turn % 6; size_t n = f == 4 ? any() % 90 : any() % 3 ? any() % 300 : any() % 6000; unsigned low = any() % 200, wide = 1 + any() % (256 - low);
        // mostly close to an end, by about as much as the list comes to
        int near = (int)(any() % (f == 0 ? 400000 : 200000000)), from = any() % 3 == 0 ? (int)(any() % 2000) - 1000 : any() % 2 ? 2147483647 - near : -2147483647 - 1 + near;
        for (size_t i = 0; i < n; i++) { bs[i] = (uint8_t)(low + any() % wide); xs[i] = any() % 400 == 0 ? -2147483647 + (int)(any() % 9) : (int)(any() % 1000); }
        bad = 0; int w = want(f, xs, bs, r, n, from);
        if (sigsetjmp(back, 1)) { if (bad) stops[f]++; else wrong++; continue; }
        int got = all[f](xs, bs, o, n, from);
        if (bad) goes++; else if (got != w || (f == 4 && memcmp(o, r, n * sizeof *o))) wrong++;
    }
    for (int f = 0; f < 6; f++) if (stops[f] < 50 || stops[f] > 13000) few++;
    printf("%d wrong; %s have to stop, %d go on\n", wrong, few ? "few or most" : "many", goes);
}
