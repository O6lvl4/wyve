// The loops of where_largest_others.wyv as they are. `bad`: a place that is not there, and then Wyve has to stop.
#include <signal.h>
#include <math.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>
static int bad;
typedef size_t UInteger;
typedef int64_t Int64;
static size_t many;
static uint64_t seed = 88172645463325252u;
static uint32_t any(void) { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return (uint32_t)(seed >> 16); }
// so that no system keeps a record of each crash
static void stopped(int how) { (void)how; _exit(3); }
#define STOPS(call) ({ fflush(stdout); pid_t p = fork(); if (p == 0) { signal(SIGTRAP, stopped); signal(SIGILL, stopped); call; _exit(0); } int how; waitpid(p, &how, 0); WIFEXITED(how) && WEXITSTATUS(how) == 3; })
#define T int64_t
static T longX(const T *x, size_t k) { if (k >= many) { bad = 1; return 0; } return x[k]; }
extern size_t WhereLargestOthers_longMost_count_from_best_room_(const T *, size_t, size_t, T *, size_t);
static size_t c_longMost(const T *xs, size_t n, size_t from, T *out) { UInteger m = from; for (UInteger i = 1; i < n && !bad; i++) { if (longX(xs, i) > longX(xs, m)) { m = i; } } return m; }
extern size_t WhereLargestOthers_longLeast_count_from_best_room_(const T *, size_t, size_t, T *, size_t);
static size_t c_longLeast(const T *xs, size_t n, size_t from, T *out) { int m = (int)from; for (UInteger i = 0; i < n && !bad; i++) { Int64 v = longX(xs, i); if (v < longX(xs, (UInteger)m)) { m = (int)i; } } return m; }
extern size_t WhereLargestOthers_longBest_count_from_best_room_(const T *, size_t, size_t, T *, size_t);
static size_t c_longBest(const T *xs, size_t n, size_t from, T *out) { UInteger m = from; Int64 best = longX(xs, 0); for (UInteger i = 0; i < n && !bad; i++) { if (longX(xs, i) > best) { best = longX(xs, i); m = i; } } out[0] = best; return m; }
extern size_t WhereLargestOthers_longLow_count_from_best_room_(const T *, size_t, size_t, T *, size_t);
static size_t c_longLow(const T *xs, size_t n, size_t from, T *out) { UInteger m = from; Int64 low = 5; for (UInteger i = 0; i < n && !bad; i++) { if (low > longX(xs, i)) { m = i; low = longX(xs, i); } } out[0] = low; return m; }
extern size_t WhereLargestOthers_longLast_count_from_best_room_(const T *, size_t, size_t, T *, size_t);
static size_t c_longLast(const T *xs, size_t n, size_t from, T *out) { UInteger m = from; Int64 best = longX(xs, 0); for (UInteger i = 0; i < n && !bad; i++) { if (longX(xs, i) >= best) { best = longX(xs, i); m = i; } } out[0] = best; return m; }
static int test_long(int *wrong)
{
    size_t (*c[])(const T *, size_t, size_t, T *) = {c_longMost, c_longLeast, c_longBest, c_longLow, c_longLast};
    size_t (*w[])(const T *, size_t, size_t, T *, size_t) = {WhereLargestOthers_longMost_count_from_best_room_, WhereLargestOthers_longLeast_count_from_best_room_, WhereLargestOthers_longBest_count_from_best_room_, WhereLargestOthers_longLow_count_from_best_room_, WhereLargestOthers_longLast_count_from_best_room_};
    static T x[4000];
    int fit[5] = {0}, not = 0;
    for (int r = 0; r < 60000; r++) {
        int k = r % 5, kind = any() % 7;
        size_t n = 1 + any() % (r % 16 < 13 ? 100 : 3000);
        many = n;
        for (size_t i = 0; i < n; i++) {
            int64_t e = (int64_t)((uint64_t)any() << 32 | any());
            switch (kind) {
            case 0: x[i] = (T)e; break;
            case 1: x[i] = (T)(any() % 5) - 2; break;
            case 2: x[i] = (T)i * 7 - 9000; break;
            case 3: x[i] = 9000 - (T)i * 7; break;
            case 4: x[i] = any() % 300 ? -5 : 6; break;
            case 5: x[i] = any() % 2 ? INT64_MAX : INT64_MIN; break;
            default: x[i] = any() % 40 ? 3 : (T)e;
            }
        }
        size_t start = any() % 40 ? any() % n : n + any() % 3;
        T a[2] = {1, 1}, z[2] = {1, 1};
        bad = 0;
        size_t s = c[k](x, n, start, a);
        // what is not a number has other bits on other machines
        if (!bad) { fit[k]++; *wrong += w[k](x, n, start, z, 1) != s || (memcmp(a, z, sizeof(T)) != 0 && (a[0] == a[0] || z[0] == z[0])) || z[1] != 1; }
        else if (not < 60) { not++; *wrong += !STOPS({ volatile size_t v = w[k](x, n, start, z, 1); (void)v; }); }
    }
    int enough = not >= 60;
    for (int k = 0; k < 5; k++) enough = enough && fit[k] > 5000;
    return enough;
}
#undef T
#define T double
static T doubleX(const T *x, size_t k) { if (k >= many) { bad = 1; return 0; } return x[k]; }
extern size_t WhereLargestOthers_doubleMost_count_from_best_room_(const T *, size_t, size_t, T *, size_t);
static size_t c_doubleMost(const T *xs, size_t n, size_t from, T *out) { UInteger m = from; for (UInteger i = 1; i < n && !bad; i++) { if (doubleX(xs, i) > doubleX(xs, m)) { m = i; } } return m; }
extern size_t WhereLargestOthers_doubleLeast_count_from_best_room_(const T *, size_t, size_t, T *, size_t);
static size_t c_doubleLeast(const T *xs, size_t n, size_t from, T *out) { int m = (int)from; for (UInteger i = 0; i < n && !bad; i++) { double v = doubleX(xs, i); if (v < doubleX(xs, (UInteger)m)) { m = (int)i; } } return m; }
extern size_t WhereLargestOthers_doubleBest_count_from_best_room_(const T *, size_t, size_t, T *, size_t);
static size_t c_doubleBest(const T *xs, size_t n, size_t from, T *out) { UInteger m = from; double best = doubleX(xs, 0); for (UInteger i = 0; i < n && !bad; i++) { if (doubleX(xs, i) > best) { best = doubleX(xs, i); m = i; } } out[0] = best; return m; }
extern size_t WhereLargestOthers_doubleLow_count_from_best_room_(const T *, size_t, size_t, T *, size_t);
static size_t c_doubleLow(const T *xs, size_t n, size_t from, T *out) { UInteger m = from; double low = 5; for (UInteger i = 0; i < n && !bad; i++) { if (low > doubleX(xs, i)) { m = i; low = doubleX(xs, i); } } out[0] = low; return m; }
extern size_t WhereLargestOthers_doubleLast_count_from_best_room_(const T *, size_t, size_t, T *, size_t);
static size_t c_doubleLast(const T *xs, size_t n, size_t from, T *out) { UInteger m = from; double best = doubleX(xs, 0); for (UInteger i = 0; i < n && !bad; i++) { if (doubleX(xs, i) >= best) { best = doubleX(xs, i); m = i; } } out[0] = best; return m; }
static int test_double(int *wrong)
{
    size_t (*c[])(const T *, size_t, size_t, T *) = {c_doubleMost, c_doubleLeast, c_doubleBest, c_doubleLow, c_doubleLast};
    size_t (*w[])(const T *, size_t, size_t, T *, size_t) = {WhereLargestOthers_doubleMost_count_from_best_room_, WhereLargestOthers_doubleLeast_count_from_best_room_, WhereLargestOthers_doubleBest_count_from_best_room_, WhereLargestOthers_doubleLow_count_from_best_room_, WhereLargestOthers_doubleLast_count_from_best_room_};
    static T x[4000];
    int fit[5] = {0}, not = 0;
    for (int r = 0; r < 60000; r++) {
        int k = r % 5, kind = any() % 7;
        size_t n = 1 + any() % (r % 16 < 13 ? 100 : 3000);
        many = n;
        for (size_t i = 0; i < n; i++) {
            int64_t e = (int64_t)((uint64_t)any() << 32 | any());
            switch (kind) {
            case 0: x[i] = (T)e; break;
            case 1: x[i] = (T)(any() % 5) - 2; break;
            case 2: x[i] = (T)i * 7 - 9000; break;
            case 3: x[i] = 9000 - (T)i * 7; break;
            case 4: x[i] = any() % 300 ? -5 : 6; break;
            case 5: x[i] = any() % 2 ? (T)INFINITY : (T)-INFINITY; break;
            default: x[i] = any() % 40 ? (any() % 2 ? (T)0.0 : (T)-0.0) : (T)NAN;
            }
        }
        size_t start = any() % 40 ? any() % n : n + any() % 3;
        T a[2] = {1, 1}, z[2] = {1, 1};
        bad = 0;
        size_t s = c[k](x, n, start, a);
        // what is not a number has other bits on other machines
        if (!bad) { fit[k]++; *wrong += w[k](x, n, start, z, 1) != s || (memcmp(a, z, sizeof(T)) != 0 && (a[0] == a[0] || z[0] == z[0])) || z[1] != 1; }
        else if (not < 60) { not++; *wrong += !STOPS({ volatile size_t v = w[k](x, n, start, z, 1); (void)v; }); }
    }
    int enough = not >= 60;
    for (int k = 0; k < 5; k++) enough = enough && fit[k] > 5000;
    return enough;
}
#undef T
#define T float
static T floatX(const T *x, size_t k) { if (k >= many) { bad = 1; return 0; } return x[k]; }
extern size_t WhereLargestOthers_floatMost_count_from_best_room_(const T *, size_t, size_t, T *, size_t);
static size_t c_floatMost(const T *xs, size_t n, size_t from, T *out) { UInteger m = from; for (UInteger i = 1; i < n && !bad; i++) { if (floatX(xs, i) > floatX(xs, m)) { m = i; } } return m; }
extern size_t WhereLargestOthers_floatLeast_count_from_best_room_(const T *, size_t, size_t, T *, size_t);
static size_t c_floatLeast(const T *xs, size_t n, size_t from, T *out) { int m = (int)from; for (UInteger i = 0; i < n && !bad; i++) { float v = floatX(xs, i); if (v < floatX(xs, (UInteger)m)) { m = (int)i; } } return m; }
extern size_t WhereLargestOthers_floatBest_count_from_best_room_(const T *, size_t, size_t, T *, size_t);
static size_t c_floatBest(const T *xs, size_t n, size_t from, T *out) { UInteger m = from; float best = floatX(xs, 0); for (UInteger i = 0; i < n && !bad; i++) { if (floatX(xs, i) > best) { best = floatX(xs, i); m = i; } } out[0] = best; return m; }
extern size_t WhereLargestOthers_floatLow_count_from_best_room_(const T *, size_t, size_t, T *, size_t);
static size_t c_floatLow(const T *xs, size_t n, size_t from, T *out) { UInteger m = from; float low = 5; for (UInteger i = 0; i < n && !bad; i++) { if (low > floatX(xs, i)) { m = i; low = floatX(xs, i); } } out[0] = low; return m; }
extern size_t WhereLargestOthers_floatLast_count_from_best_room_(const T *, size_t, size_t, T *, size_t);
static size_t c_floatLast(const T *xs, size_t n, size_t from, T *out) { UInteger m = from; float best = floatX(xs, 0); for (UInteger i = 0; i < n && !bad; i++) { if (floatX(xs, i) >= best) { best = floatX(xs, i); m = i; } } out[0] = best; return m; }
static int test_float(int *wrong)
{
    size_t (*c[])(const T *, size_t, size_t, T *) = {c_floatMost, c_floatLeast, c_floatBest, c_floatLow, c_floatLast};
    size_t (*w[])(const T *, size_t, size_t, T *, size_t) = {WhereLargestOthers_floatMost_count_from_best_room_, WhereLargestOthers_floatLeast_count_from_best_room_, WhereLargestOthers_floatBest_count_from_best_room_, WhereLargestOthers_floatLow_count_from_best_room_, WhereLargestOthers_floatLast_count_from_best_room_};
    static T x[4000];
    int fit[5] = {0}, not = 0;
    for (int r = 0; r < 60000; r++) {
        int k = r % 5, kind = any() % 7;
        size_t n = 1 + any() % (r % 16 < 13 ? 100 : 3000);
        many = n;
        for (size_t i = 0; i < n; i++) {
            int64_t e = (int64_t)((uint64_t)any() << 32 | any());
            switch (kind) {
            case 0: x[i] = (T)e; break;
            case 1: x[i] = (T)(any() % 5) - 2; break;
            case 2: x[i] = (T)i * 7 - 9000; break;
            case 3: x[i] = 9000 - (T)i * 7; break;
            case 4: x[i] = any() % 300 ? -5 : 6; break;
            case 5: x[i] = any() % 2 ? (T)INFINITY : (T)-INFINITY; break;
            default: x[i] = any() % 40 ? (any() % 2 ? (T)0.0 : (T)-0.0) : (T)NAN;
            }
        }
        size_t start = any() % 40 ? any() % n : n + any() % 3;
        T a[2] = {1, 1}, z[2] = {1, 1};
        bad = 0;
        size_t s = c[k](x, n, start, a);
        // what is not a number has other bits on other machines
        if (!bad) { fit[k]++; *wrong += w[k](x, n, start, z, 1) != s || (memcmp(a, z, sizeof(T)) != 0 && (a[0] == a[0] || z[0] == z[0])) || z[1] != 1; }
        else if (not < 60) { not++; *wrong += !STOPS({ volatile size_t v = w[k](x, n, start, z, 1); (void)v; }); }
    }
    int enough = not >= 60;
    for (int k = 0; k < 5; k++) enough = enough && fit[k] > 5000;
    return enough;
}
#undef T
int main(void)
{
    int wrong = 0, enough = test_long(&wrong) & test_double(&wrong) & test_float(&wrong);
    printf("%d wrong, %s\n", wrong, enough ? "enough of both" : "too few");
    return wrong != 0;
}
