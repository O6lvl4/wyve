// The loops of where_largest.wyv as they are. `bad`: a place that is not there, and then Wyve has to stop.
#include <signal.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/wait.h>
#include <unistd.h>
static int bad;
typedef size_t UInteger;
static size_t many;
static const int *all;
static int X(size_t k) { if (k >= many) { bad = 1; return 0; } return all[k]; }
extern int WhereLargest_most_count_from_(const int *, size_t, int);
static int64_t c_most(size_t n, int64_t start) { int from = (int)start; int m = from; for (UInteger i = 1; i < n && !bad; i++) { if (X(i) > X((UInteger)m)) { m = (int)i; } } return m; }
static int64_t w_most(size_t n, int64_t start) { return WhereLargest_most_count_from_(all, n, (int)start); }
extern UInteger WhereLargest_least_count_from_(const int *, size_t, UInteger);
static int64_t c_least(size_t n, int64_t start) { UInteger from = (UInteger)start; UInteger m = from; for (UInteger i = 0; i < n && !bad; i++) { int v = X(i); if (v < X(m)) { m = i; } } return m; }
static int64_t w_least(size_t n, int64_t start) { return WhereLargest_least_count_from_(all, n, (UInteger)start); }
extern int WhereLargest_best_count_from_(const int *, size_t, int);
static int64_t c_best(size_t n, int64_t start) { int from = (int)start; int m = from; int best = X(0); for (UInteger i = 0; i < n && !bad; i++) { if (X(i) > best) { best = X(i); m = (int)i; } } return m; }
static int64_t w_best(size_t n, int64_t start) { return WhereLargest_best_count_from_(all, n, (int)start); }
extern UInteger WhereLargest_low_count_from_(const int *, size_t, UInteger);
static int64_t c_low(size_t n, int64_t start) { UInteger from = (UInteger)start; UInteger m = from; int low = 5; for (UInteger i = 0; i < n && !bad; i++) { if (low > X(i)) { m = i; low = X(i); } } return m + (UInteger)(low < 0 ? 100000 : 0); }
static int64_t w_low(size_t n, int64_t start) { return WhereLargest_low_count_from_(all, n, (UInteger)start); }
extern UInteger WhereLargest_last_count_from_(const int *, size_t, UInteger);
static int64_t c_last(size_t n, int64_t start) { UInteger from = (UInteger)start; UInteger m = from; int best = -1000000000; for (UInteger i = 0; i < n && !bad; i++) { if (X(i) >= best) { best = X(i); m = i; } } return m; }
static int64_t w_last(size_t n, int64_t start) { return WhereLargest_last_count_from_(all, n, (UInteger)start); }
extern int WhereLargest_named_count_from_(const int *, size_t, int);
static int64_t c_named(size_t n, int64_t start) { int from = (int)start; int m = from; int best = X(0); int v = 0; for (UInteger i = 0; i < n && !bad; i++) { v = X(i); if (v > best) { best = v; m = (int)i; } } return v ^ m; }
static int64_t w_named(size_t n, int64_t start) { return WhereLargest_named_count_from_(all, n, (int)start); }
extern UInteger WhereLargest_part_count_from_(const int *, size_t, UInteger);
static int64_t c_part(size_t n, int64_t start) { UInteger from = (UInteger)start; UInteger m = from; for (UInteger i = 3; i < n / 2 && !bad; i++) { if (X(m) < X(i)) { m = i; } } return m; }
static int64_t w_part(size_t n, int64_t start) { return WhereLargest_part_count_from_(all, n, (UInteger)start); }
static uint64_t seed = 88172645463325252u;
static uint32_t any(void) { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return (uint32_t)(seed >> 16); }
// so that no system keeps a record of each crash
static void stopped(int how) { (void)how; _exit(3); }
#define STOPS(call) ({ fflush(stdout); pid_t p = fork(); if (p == 0) { signal(SIGTRAP, stopped); signal(SIGILL, stopped); call; _exit(0); } int how; waitpid(p, &how, 0); WIFEXITED(how) && WEXITSTATUS(how) == 3; })
int main(void)
{
    int64_t (*c[])(size_t, int64_t) = {c_most, c_least, c_best, c_low, c_last, c_named, c_part};
    int64_t (*w[])(size_t, int64_t) = {w_most, w_least, w_best, w_low, w_last, w_named, w_part};
    int wrong = 0, fit[7] = {0}, not = 0;
    static int x[5000];
    all = x;
    for (int r = 0; r < 140000; r++) {
        int k = r % 7, kind = any() % 7;
        size_t n = 1 + any() % (r % 16 < 13 ? 100 : 4000);
        many = n;
        for (size_t i = 0; i < n; i++) {
            switch (kind) {
            case 0: x[i] = (int)any(); break;
            case 1: x[i] = (int)(any() % 5) - 2; break;
            case 2: x[i] = (int)i * 7 - 9000; break;
            case 3: x[i] = 9000 - (int)i * 7; break;
            case 4: x[i] = any() % 300 ? -5 : 6; break;
            case 5: x[i] = any() % 2 ? INT32_MAX : INT32_MIN; break;
            default: x[i] = any() % 100 ? 3 : (int)any();
            }
        }
        int64_t start = any() % 40 ? any() % n : (any() % 2 ? n + any() % 3 : (k == 0 || k == 2 || k == 5 ? -1 : 1 << 20));
        bad = 0;
        int64_t s = c[k](n, start);
        if (!bad) { fit[k]++; wrong += w[k](n, start) != s; }
        else if (not < 200) { not++; wrong += !STOPS({ volatile int64_t v = w[k](n, start); (void)v; }); }
    }
    int enough = not >= 100;
    for (int k = 0; k < 7; k++) enough = enough && fit[k] > 10000;
    printf("%d wrong, %s\n", wrong, enough ? "enough of both" : "too few");
    return wrong != 0;
}
