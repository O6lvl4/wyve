// The loops of side_by_side.wyv as they are. `bad`: a place that is not there, or a number that does not fit, and then Wyve has to stop.
#include <signal.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/wait.h>
#include <unistd.h>
static int bad;
static uint64_t seed = 88172645463325252u;
static uint32_t any(void) { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return (uint32_t)(seed >> 16); }
// so that no system keeps a record of each crash
static void stopped(int how) { (void)how; _exit(3); }
#define STOPS(call) ({ fflush(stdout); pid_t p = fork(); if (p == 0) { signal(SIGTRAP, stopped); signal(SIGILL, stopped); call; _exit(0); } int how; waitpid(p, &how, 0); WIFEXITED(how) && WEXITSTATUS(how) == 3; })
static size_t many;
static size_t sub(size_t a, size_t b) { if (a < b) { bad = 1; return 0; } return a - b; }
static int *at(int *x, size_t k) { static int none; if (k >= many) bad = 1; if (bad) { none = 0; return &none; } return x + k; }
static int add(int a, int b) { int r; if (__builtin_add_overflow(a, b, &r)) bad = 1; return r; }
static int take(int a, int b) { int r; if (__builtin_sub_overflow(a, b, &r)) bad = 1; return r; }
static int mul(int a, int b) { int r; if (__builtin_mul_overflow(a, b, &r)) bad = 1; return r; }
#define P(x, k) (*at(x, k))
extern int64_t SideBySide_ends_with_count_to_from_and_(int *, int *, size_t, size_t, size_t, size_t);
static int64_t c_ends(int *x, int *y, size_t n, size_t to, size_t a, size_t b) { int s = 0; size_t r = 0; size_t j = n; for (size_t i = 0; !bad && i < n; i++) { j = sub(j, 1); s = add(s, P(x, i) ^ P(x, j)); } r = j; if (r >> 63) bad = 1; return (int64_t)s * 100000 + (int64_t)r; }
extern int64_t SideBySide_from_with_count_to_from_and_(int *, int *, size_t, size_t, size_t, size_t);
static int64_t c_from(int *x, int *y, size_t n, size_t to, size_t a, size_t b) { int s = 0; size_t r = 0; size_t j = b; for (size_t i = a; !bad && i < n; i++) { s = add(s, take(P(x, i), P(y, j))); j++; } r = j; if (r >> 63) bad = 1; return (int64_t)s * 100000 + (int64_t)r; }
extern int64_t SideBySide_copy_with_count_to_from_and_(int *, int *, size_t, size_t, size_t, size_t);
static int64_t c_copy(int *x, int *y, size_t n, size_t to, size_t a, size_t b) { int s = 0; size_t r = 0; size_t j = b; for (size_t i = a; !bad && i < to; i++) { int e = P(x, i); *at(y, j) = e; j++; } r = j; if (r >> 63) bad = 1; return (int64_t)s * 100000 + (int64_t)r; }
extern int64_t SideBySide_back_with_count_to_from_and_(int *, int *, size_t, size_t, size_t, size_t);
static int64_t c_back(int *x, int *y, size_t n, size_t to, size_t a, size_t b) { int s = 0; size_t r = 0; size_t j = to; for (size_t i = a; !bad && i < to; i++) { j = sub(j, 1); int e = add(P(x, i), 1); *at(y, j) = e; } r = j; if (r >> 63) bad = 1; return (int64_t)s * 100000 + (int64_t)r; }
extern int64_t SideBySide_late_with_count_to_from_and_(int *, int *, size_t, size_t, size_t, size_t);
static int64_t c_late(int *x, int *y, size_t n, size_t to, size_t a, size_t b) { int s = 0; size_t r = 0; size_t j = n; for (size_t i = 0; !bad && i < to; i++) { s = add(s, P(x, sub(j, 1))); j = sub(j, 1); } r = j; if (r >> 63) bad = 1; return (int64_t)s * 100000 + (int64_t)r; }
extern int64_t SideBySide_two_with_count_to_from_and_(int *, int *, size_t, size_t, size_t, size_t);
static int64_t c_two(int *x, int *y, size_t n, size_t to, size_t a, size_t b) { int s = 0; size_t r = 0; size_t j = b; for (size_t i = 0; !bad && i < n / 2; i++) { s = add(s, take(P(x, j), P(x, j + 1))); j += 2; } r = j; if (r >> 63) bad = 1; return (int64_t)s * 100000 + (int64_t)r; }
extern int64_t SideBySide_half_with_count_to_from_and_(int *, int *, size_t, size_t, size_t, size_t);
static int64_t c_half(int *x, int *y, size_t n, size_t to, size_t a, size_t b) { int s = 0; size_t r = 0; size_t j = b; for (size_t i = 0; !bad && i < to; i++) { int e = P(x, j); *at(y, i) = e; j += 2; } r = j; if (r >> 63) bad = 1; return (int64_t)s * 100000 + (int64_t)r; }
extern int64_t SideBySide_downTwo_with_count_to_from_and_(int *, int *, size_t, size_t, size_t, size_t);
static int64_t c_downTwo(int *x, int *y, size_t n, size_t to, size_t a, size_t b) { int s = 0; size_t r = 0; size_t j = to; for (size_t i = 0; !bad && i < a + 40; i++) { j = sub(j, 2); s = add(s, P(x, j)); } r = j; if (r >> 63) bad = 1; return (int64_t)s * 100000 + (int64_t)r; }
extern int64_t SideBySide_some_with_count_to_from_and_(int *, int *, size_t, size_t, size_t, size_t);
static int64_t c_some(int *x, int *y, size_t n, size_t to, size_t a, size_t b) { int s = 0; size_t r = 0; size_t j = to; for (size_t i = 0; !bad && i < n; i++) { j = sub(j, 1); if (P(x, i) > 0) s = add(s, P(y, j)); } r = j; if (r >> 63) bad = 1; return (int64_t)s * 100000 + (int64_t)r; }
extern int64_t SideBySide_both_with_count_to_from_and_(int *, int *, size_t, size_t, size_t, size_t);
static int64_t c_both(int *x, int *y, size_t n, size_t to, size_t a, size_t b) { int s = 0; size_t r = 0; size_t j = b, k = n; for (size_t i = 0; !bad && i < to; i++) { k = sub(k, 1); s = add(s, P(x, j) ^ P(x, k)); j++; } r = j * 3 + k; if (r >> 63) bad = 1; return (int64_t)s * 100000 + (int64_t)r; }
extern int64_t SideBySide_kept_with_count_to_from_and_(int *, int *, size_t, size_t, size_t, size_t);
static int64_t c_kept(int *x, int *y, size_t n, size_t to, size_t a, size_t b) { int s = 0; size_t r = 0; size_t j = b; for (size_t i = 0; !bad && i < n; i++) if (P(x, i) > 0) { int e = P(x, i); *at(y, j) = e; j++; } r = j; if (r >> 63) bad = 1; return (int64_t)s * 100000 + (int64_t)r; }
int main(void)
{
    int64_t (*c[])(int *, int *, size_t, size_t, size_t, size_t) = {c_ends, c_from, c_copy, c_back, c_late, c_two, c_half, c_downTwo, c_some, c_both, c_kept};
    int64_t (*w[])(int *, int *, size_t, size_t, size_t, size_t) = {SideBySide_ends_with_count_to_from_and_, SideBySide_from_with_count_to_from_and_, SideBySide_copy_with_count_to_from_and_, SideBySide_back_with_count_to_from_and_, SideBySide_late_with_count_to_from_and_, SideBySide_two_with_count_to_from_and_, SideBySide_half_with_count_to_from_and_, SideBySide_downTwo_with_count_to_from_and_, SideBySide_some_with_count_to_from_and_, SideBySide_both_with_count_to_from_and_, SideBySide_kept_with_count_to_from_and_};
    int wrong = 0, fit[11] = {0}, not[11] = {0};
    static int x[3100], y[3100], x2[3100], y2[3100];
    for (int r = 0; r < 88000; r++) {
        size_t n = any() % (r % 16 < 13 ? 90 : 3000);
        int k = r % 11, large = any() % 8 == 0;
        many = n;
        for (size_t i = 0; i < 3100; i++) { x[i] = x2[i] = large ? (int)any() >> any() % 24 : (int)(any() % 200) - 100; y[i] = y2[i] = (int)(any() % 100) - 50; }
        size_t to = any() % 3 ? n - any() % 2 * (n > 2) : any() % (n + 3), a = any() % 3, b = any() % 3;
        if (k == 6) to = n / 2 + any() % 2;
        if (any() % 40 == 0) b = (size_t)0 - any() % 9;
        if (any() % 40 == 0) a = n + any() % 9;
        // the same array, some of the time
        int *into = any() % 3 ? y : x, *into2 = into == y ? y2 : x2;
        bad = 0;
        int64_t s = c[k](x2, into2, n, to, a, b);
        if (!bad) {
            fit[k]++;
            wrong += w[k](x, into, n, to, a, b) != s;
            for (size_t i = 0; i < n + 20; i++) wrong += (x[i] != x2[i]) + (y[i] != y2[i]);
        } else if (not[k] < 40) { not[k]++; wrong += !STOPS({ volatile int64_t v = w[k](x, into, n, to, a, b); (void)v; }); }
    }
    int enough = 1;
    for (int k = 0; k < 11; k++) enough = enough && fit[k] > 200 && not[k] >= 20;
    if (!enough) for (int k = 0; k < 11; k++) fprintf(stderr, "%d: %d %d\n", k, fit[k], not[k]);
    printf("%d wrong, %s\n", wrong, enough ? "enough of both" : "too few");
    return wrong != 0;
}
