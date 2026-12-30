// The searches of halving.wyv as they are. `bad`: a place that is not there, or a number that does not fit, and then Wyve has to stop.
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
static size_t u(int a) { if (a < 0) { bad = 1; return 0; } return (size_t)a; }
static size_t uadd(size_t a, size_t b) { size_t r; if (__builtin_add_overflow(a, b, &r)) bad = 1; return r; }
static int order(const void *a, const void *b) { int x = *(const int *)a, y = *(const int *)b; return (x > y) - (x < y); }
extern int64_t Halving_lower_with_count_key_from_to_low_high_(int *, int *, size_t, int, size_t, size_t, int, int);
static int64_t c_lower(int *x, int *y, size_t n, int key, size_t from, size_t to, int low, int high) { int s = 0; size_t r = 0; size_t lo = from, hi = to; while (!bad && lo < hi) { size_t mid = lo + (hi - lo) / 2; if (P(x, mid) < key) lo = mid + 1; else hi = mid; } r = lo; return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Halving_upper_with_count_key_from_to_low_high_(int *, int *, size_t, int, size_t, size_t, int, int);
static int64_t c_upper(int *x, int *y, size_t n, int key, size_t from, size_t to, int low, int high) { int s = 0; size_t r = 0; size_t lo = from, hi = to; while (!bad && lo < hi) { size_t mid = uadd(lo, hi) / 2; if (P(x, mid) <= key) lo = mid + 1; else hi = mid; } r = lo ^ (hi * 1); return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Halving_found_with_count_key_from_to_low_high_(int *, int *, size_t, int, size_t, size_t, int, int);
static int64_t c_found(int *x, int *y, size_t n, int key, size_t from, size_t to, int low, int high) { int s = 0; size_t r = 0; size_t lo = from, hi = to; while (!bad && lo < hi) { size_t mid = lo + (hi - lo) / 2; int e = P(x, mid); if (bad) return 0; if (e == key) return (int64_t)mid; if (e < key) lo = mid + 1; else hi = mid; } r = 99999; return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Halving_last_with_count_key_from_to_low_high_(int *, int *, size_t, int, size_t, size_t, int, int);
static int64_t c_last(int *x, int *y, size_t n, int key, size_t from, size_t to, int low, int high) { int s = 0; size_t r = 0; size_t lo = from, hi = to; while (!bad && lo <= hi) { size_t mid = lo + (hi - lo) / 2; if (P(x, mid) < key) lo = mid + 1; else hi = sub(mid, 1); } r = lo; return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Halving_inInts_with_count_key_from_to_low_high_(int *, int *, size_t, int, size_t, size_t, int, int);
static int64_t c_inInts(int *x, int *y, size_t n, int key, size_t from, size_t to, int low, int high) { int s = 0; size_t r = 0; int lo = low, hi = high; while (!bad && lo <= hi) { int mid = add(lo, take(hi, lo) / 2); int e = P(x, u(mid)); if (bad) return 0; if (e == key) return mid; if (e < key) lo = add(mid, 1); else hi = take(mid, 1); } s = take(lo, hi); return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Halving_halfInts_with_count_key_from_to_low_high_(int *, int *, size_t, int, size_t, size_t, int, int);
static int64_t c_halfInts(int *x, int *y, size_t n, int key, size_t from, size_t to, int low, int high) { int s = 0; size_t r = 0; int lo = low, hi = high; while (!bad && lo < hi) { int mid = add(lo, hi) / 2; if (add(P(x, u(mid)), P(y, u(mid))) < key) lo = add(mid, 1); else hi = mid; } s = lo; return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Halving_counted_with_count_key_from_to_low_high_(int *, int *, size_t, int, size_t, size_t, int, int);
static int64_t c_counted(int *x, int *y, size_t n, int key, size_t from, size_t to, int low, int high) { int s = 0; size_t r = 0; size_t lo = from, hi = to; while (!bad && lo < hi) { size_t mid = lo + (hi - lo) / 2; s = add(s, P(x, mid)); r = mid; if (P(y, mid) > 0) lo = mid + 1; else hi = mid; } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Halving_beside_with_count_key_from_to_low_high_(int *, int *, size_t, int, size_t, size_t, int, int);
static int64_t c_beside(int *x, int *y, size_t n, int key, size_t from, size_t to, int low, int high) { int s = 0; size_t r = 0; size_t lo = from, hi = to; while (!bad && lo < hi) { size_t mid = lo + (hi - lo) / 2; if (P(x, mid) < P(x, mid + 1)) lo = mid + 1; else hi = mid; } r = lo; return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Halving_other_with_count_key_from_to_low_high_(int *, int *, size_t, int, size_t, size_t, int, int);
static int64_t c_other(int *x, int *y, size_t n, int key, size_t from, size_t to, int low, int high) { int s = 0; size_t r = 0; size_t lo = from, hi = to; while (!bad && lo < hi) { size_t mid = lo + (hi - lo) / 2; if (P(x, mid) < key) lo = mid + 2; else hi = mid; } r = lo; return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
int main(void)
{
    int64_t (*c[])(int *, int *, size_t, int, size_t, size_t, int, int) = {c_lower, c_upper, c_found, c_last, c_inInts, c_halfInts, c_counted, c_beside, c_other};
    int64_t (*w[])(int *, int *, size_t, int, size_t, size_t, int, int) = {Halving_lower_with_count_key_from_to_low_high_, Halving_upper_with_count_key_from_to_low_high_, Halving_found_with_count_key_from_to_low_high_, Halving_last_with_count_key_from_to_low_high_, Halving_inInts_with_count_key_from_to_low_high_, Halving_halfInts_with_count_key_from_to_low_high_, Halving_counted_with_count_key_from_to_low_high_, Halving_beside_with_count_key_from_to_low_high_, Halving_other_with_count_key_from_to_low_high_};
    int wrong = 0, fit[9] = {0}, not[9] = {0};
    static int x[3100], y[3100];
    for (int r = 0; r < 108000; r++) {
        size_t n = any() % (r % 16 < 13 ? 40 : 3000);
        int k = r % 9;
        many = n;
        for (size_t i = 0; i < n; i++) { x[i] = (int)(any() % (2 * n + 1)); y[i] = (int)(any() % 9) - 4; }
        // not in order, some of the time: then it goes somewhere
        if (any() % 5) qsort(x, n, sizeof(int), order);
        size_t ends[] = {0, 1, n, n + 1, n - 1, any() % (n + 2), (size_t)-1, (size_t)1 << 62, 7};
        int ints[] = {0, 1, (int)n, (int)n + 1, (int)n - 1, -1, INT32_MAX, INT32_MIN, 1 << 30};
        size_t from = any() % 4 ? 0 : ends[any() % 9], to = any() % 4 ? n - (k == 3 || k == 7) : ends[any() % 9];
        int low = any() % 4 ? 0 : ints[any() % 9], high = any() % 4 ? (int)n - (k == 4) : ints[any() % 9], key = (int)(any() % (2 * n + 3)) - 1;
        // half of -1 is 0, so that would never end
        if (k == 5 && low == -1) low = 2;
        bad = 0;
        int64_t s = c[k](x, y, n, key, from, to, low, high);
        if (!bad) { fit[k]++; wrong += w[k](x, y, n, key, from, to, low, high) != s; }
        else if (not[k] < 60) { not[k]++; wrong += !STOPS({ volatile int64_t v = w[k](x, y, n, key, from, to, low, high); (void)v; }); }
    }
    int enough = 1;
    for (int k = 0; k < 9; k++) enough = enough && fit[k] > 2000 && not[k] >= 60;
    if (!enough) for (int k = 0; k < 9; k++) fprintf(stderr, "%d: %d %d\n", k, fit[k], not[k]);
    printf("%d wrong, %s\n", wrong, enough ? "enough of both" : "too few");
    return wrong != 0;
}
