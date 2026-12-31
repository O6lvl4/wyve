// The loops of window_sums.wyv as they are. `bad`: a sum that does not fit on the way, or a place that is not there, and then Wyve has to stop.
#include <signal.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/wait.h>
#include <unistd.h>
extern void Windowed_of4_into_count_of_(const int *, int *, size_t, size_t);
extern void Windowed_of5_into_count_of_(const int *, int *, size_t, size_t);
extern void Windowed_of6_into_count_of_(const int *, int *, size_t, size_t);
extern void Windowed_of7_into_count_of_(const int *, int *, size_t, size_t);
extern void Windowed_of8_into_count_of_(const int *, int *, size_t, size_t);
extern void Windowed_of9_into_count_of_(const int *, int *, size_t, size_t);
extern void Windowed_of10_into_count_of_(const int *, int *, size_t, size_t);
extern void Windowed_of11_into_count_of_(const int *, int *, size_t, size_t);
extern void Windowed_of12_into_count_of_(const int *, int *, size_t, size_t);
extern void Windowed_of13_into_count_of_(const int *, int *, size_t, size_t);
extern void Windowed_of14_into_count_of_(const int *, int *, size_t, size_t);
extern void Windowed_of15_into_count_of_(const int *, int *, size_t, size_t);
extern void Windowed_of16_into_count_of_(const int *, int *, size_t, size_t);
extern void Windowed_of17_into_count_of_(const int *, int *, size_t, size_t);
extern int Windowed_inside_into_count_(const int *, int *, size_t);
extern void Windowed_over_count_(int *, size_t);
extern void Windowed_means_into_count_plus_by_(const int *, int *, size_t, int, int);
typedef void (*Of)(const int *, int *, size_t, size_t);
static const Of all[] = {Windowed_of4_into_count_of_, Windowed_of5_into_count_of_, Windowed_of6_into_count_of_, Windowed_of7_into_count_of_, Windowed_of8_into_count_of_, Windowed_of9_into_count_of_, Windowed_of10_into_count_of_, Windowed_of11_into_count_of_, Windowed_of12_into_count_of_, Windowed_of13_into_count_of_, Windowed_of14_into_count_of_, Windowed_of15_into_count_of_, Windowed_of16_into_count_of_, Windowed_of17_into_count_of_};
static uint64_t seed = 88172645463325252u;
static uint32_t any(void) { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return (uint32_t)(seed >> 16); }
static void stopped(int how) { (void)how; _exit(3); }
#define STOPS(call) ({ fflush(stdout); pid_t p = fork(); if (p == 0) { signal(SIGTRAP, stopped); signal(SIGILL, stopped); call; _exit(0); } int how; waitpid(p, &how, 0); WIFEXITED(how) && WEXITSTATUS(how) == 3; })
// what is left behind by something else that adds up numbers which do not fit
static void mark(void)
{
#ifdef __aarch64__
    __asm__ volatile("mvni v0.4s, #0x80, lsl #24\nsqadd v0.4s, v0.4s, v0.4s" ::: "v0");
#endif
}
enum { PAGE = 65536 };
// memory that ends where nothing may be read or written any more
static int *room(void) { char *p = mmap(0, 3 * PAGE, PROT_READ | PROT_WRITE, MAP_ANON | MAP_PRIVATE, -1, 0); mprotect(p + 2 * PAGE, PAGE, PROT_NONE); return (int *)(p + 2 * PAGE); }
static int plain(const int *xs, int *ys, size_t n, size_t m, size_t w)
{
    for (size_t i = 0; i < n; i++) {
        int s = 0;
        for (size_t k = 0; k < w; k++) if (i + k >= m || __builtin_add_overflow(s, xs[i + k], &s)) return 1;
        ys[i] = s;
    }
    return 0;
}
int main(void)
{
    int wrong = 0, fit = 0, not = 0, large = 0, beside = 0, close = 0, means = 0, stops = 0; int *xend = room(), *yend = room(); static int want[2000], was[2000];
    for (int turn = 0; turn < 14000; turn++) {
        size_t w = 4 + turn % 14, n = turn % 3 ? any() % 200 : any() % 900, m = n ? n + w - 1 : 0; int *xs = xend - m, *ys = yend - n;
        int by = 0; while (1u << by < w) by++;
        int edge = 1 << (31 - by), small = turn % 5 < 3 ? 1000 : edge;
        for (size_t i = 0; i < m; i++) xs[i] = turn % 5 == 4 ? (any() & 1 ? edge - 1 : -edge) : (int)(any() % (2u * small)) - small;
        if (m && turn % 4 == 0) { const int odd[] = {edge, -edge - 1, edge - 1, -edge, INT32_MAX, INT32_MIN, edge * 2 - 1}; xs[turn % 8 == 0 ? m - 1 - any() % (m < 20 ? m : 20) : any() % m] = odd[any() % 7]; large++; }
        // sometimes the last one is not there
        size_t there = m && any() % 60 == 0 ? m - 1 : m;
        int bad = plain(xs, want, n, there, w); mark();
        if (bad) { if (not < 400) wrong += !STOPS(all[w - 4](xs, ys, n, there)); not++; continue; }
        all[w - 4](xs, ys, n, there); wrong += memcmp(ys, want, 4 * n) != 0; fit++;
        if (m < 9) continue;
        xs = xend - m;
        int last = 0; size_t i = 0; int odd = plain(xs, want, m - 7, m, 8);
        if (!odd) { for (; i + 8 <= m; i++) last = want[i]; ys = yend - m; wrong += Windowed_inside_into_count_(xs, ys, m) != (last ^ (int)i) || memcmp(ys, want, 4 * (m - 7)) != 0; }
        odd = plain(xs, want, m - 6, m, 7);
        if (!odd) {
            // sometimes one sum is so large that what is added does not fit, or it is divided by 0
            int by7 = any() % 90 == 0 ? 0 : (int)(any() % 15) - 7, more = any() % 90 == 0 ? INT32_MAX - (int)(any() % 4000) : (int)(any() % 100); ys = yend - m;
            for (size_t j = 0; j < m - 6 && !odd; j++) { int s; odd = __builtin_add_overflow(want[j], more, &s) || by7 == 0 || (s == INT32_MIN && by7 == -1); if (!odd) want[j] = s / by7; }
            if (!odd) { Windowed_means_into_count_plus_by_(xs, ys, m, more, by7); wrong += memcmp(ys, want, 4 * (m - 6)) != 0; means++; }
            else if (stops++ < 300) wrong += !STOPS(Windowed_means_into_count_plus_by_(xs, ys, m, more, by7));
        }
        memcpy(was, xs, 4 * m); odd = 0;
        for (size_t j = 0; j + 9 <= m && !odd; j++) { int s = 0; for (int k = 0; k < 9; k++) odd = odd || __builtin_add_overflow(s, was[j + k], &s); was[j] = s; }
        if (!odd) { Windowed_over_count_(xs, m); wrong += memcmp(xs, was, 4 * m) != 0; }
    }
    // one sum that is too large by 1, and only by its last number: the one after it fits again
    for (size_t w = 5; w <= 16; w++) for (size_t n = 200; n < 233; n++) for (size_t back = 1; back < 30; back += back < 6 ? 1 : 7) {
        size_t m = n + w - 1, r = n - back; int *xs = xend - m, *ys = yend - n, by = 0; while (1u << by < w) by++;
        int most = (1 << (31 - by)) - 1; memset(xs, 0, 4 * m);
        for (size_t k = 0; k + 1 < w; k++) xs[r + k] = most;
        xs[r + w - 1] = (int)(2147483648 - (int64_t)(w - 1) * most); wrong += !STOPS(all[w - 4](xs, ys, n, m));
        xs[r + w - 1]--; int bad = plain(xs, want, n, m, w); all[w - 4](xs, ys, n, m); wrong += bad || memcmp(ys, want, 4 * n) != 0; close++;
    }
    // read and written in one array, a few places from each other
    for (int apart = -40; apart <= 40; apart++) {
        static int own[600], other[600]; for (int i = 0; i < 600; i++) own[i] = other[i] = (int)(any() % 2000) - 1000;
        size_t n = 300; const int *from = own + 100; int *to = own + 100 + apart;
        int odd = 0;
        for (size_t i = 0; i < n && !odd; i++) { int s = 0; for (int k = 0; k < 8; k++) odd = odd || __builtin_add_overflow(s, other[100 + i + k], &s); other[100 + apart + (int)i] = s; }
        // what is written is added up again, and may grow until it does not fit
        if (odd) { wrong += !STOPS(Windowed_of8_into_count_of_(from, to, n, n + 7)); continue; }
        Windowed_of8_into_count_of_(from, to, n, n + 7); wrong += memcmp(own, other, sizeof own) != 0; beside++;
    }
    printf("%d wrong%s\n", wrong, fit > 8000 && not > 100 && large > 2000 && beside > 40 && means > 5000 && stops > 100 ? ", enough of both" : "");
    return 0;
}
