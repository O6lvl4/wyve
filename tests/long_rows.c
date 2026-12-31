// The loops of long_rows.wyv as they are. `bad`: a number that does not fit, and then Wyve has to stop.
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
static int64_t add(int64_t a, int64_t b) { int64_t r; if (__builtin_add_overflow(a, b, &r)) bad = 1; return r; }
static int64_t sub(int64_t a, int64_t b) { int64_t r; if (__builtin_sub_overflow(a, b, &r)) bad = 1; return r; }
static int64_t mul(int64_t a, int64_t b) { int64_t r; if (__builtin_mul_overflow(a, b, &r)) bad = 1; return r; }
extern int64_t Rows_sum_with_count_start_(const int64_t *, const int64_t *, size_t, int64_t);
static int64_t c_sum(const int64_t *x, const int64_t *y, size_t n, int64_t start) { int64_t s = 0; (void)start; (void)y; for (size_t i = 0; !bad && i < n; i++) { s = add(s, x[i]); } return s; }
extern int64_t Rows_from_with_count_start_(const int64_t *, const int64_t *, size_t, int64_t);
static int64_t c_from(const int64_t *x, const int64_t *y, size_t n, int64_t start) { int64_t s = start; (void)start; (void)y; for (size_t i = 0; !bad && i < n; i++) { s = add(s, x[i]); } return s; }
extern int64_t Rows_dot_with_count_start_(const int64_t *, const int64_t *, size_t, int64_t);
static int64_t c_dot(const int64_t *x, const int64_t *y, size_t n, int64_t start) { int64_t s = 0; (void)start; (void)y; for (size_t i = 0; !bad && i < n; i++) { s = add(s, mul(x[i], y[i])); } return s; }
extern int64_t Rows_dotFrom_with_count_start_(const int64_t *, const int64_t *, size_t, int64_t);
static int64_t c_dotFrom(const int64_t *x, const int64_t *y, size_t n, int64_t start) { int64_t s = start; (void)start; (void)y; for (size_t i = 0; !bad && i < n; i++) { s = add(s, mul(x[i], y[i])); } return s; }
extern int64_t Rows_square_with_count_start_(const int64_t *, const int64_t *, size_t, int64_t);
static int64_t c_square(const int64_t *x, const int64_t *y, size_t n, int64_t start) { int64_t s = 0; (void)start; (void)y; for (size_t i = 0; !bad && i < n; i++) { s = add(s, mul(x[i], x[i])); } return s; }
extern int64_t Rows_apart_with_count_start_(const int64_t *, const int64_t *, size_t, int64_t);
static int64_t c_apart(const int64_t *x, const int64_t *y, size_t n, int64_t start) { int64_t s = 0; (void)start; (void)y; for (size_t i = 0; !bad && i < n; i++) { s = add(s, mul(add(x[i], -1), add(y[i], 1))); } return s; }
extern int64_t Rows_some_with_count_start_(const int64_t *, const int64_t *, size_t, int64_t);
static int64_t c_some(const int64_t *x, const int64_t *y, size_t n, int64_t start) { int64_t s = 0; (void)start; (void)y; for (size_t i = 0; !bad && i < n; i++) { if (x[i] > y[i]) s = add(s, x[i]); } return s; }
extern int64_t Rows_fewer_with_count_start_(const int64_t *, const int64_t *, size_t, int64_t);
static int64_t c_fewer(const int64_t *x, const int64_t *y, size_t n, int64_t start) { int64_t s = 0; (void)start; (void)y; for (size_t i = 0; !bad && i < n; i++) { s = add(s, sub(y[i], x[i])); } return s; }
int main(void)
{
    int64_t (*c[])(const int64_t *, const int64_t *, size_t, int64_t) = {c_sum, c_from, c_dot, c_dotFrom, c_square, c_apart, c_some, c_fewer};
    int64_t (*w[])(const int64_t *, const int64_t *, size_t, int64_t) = {Rows_sum_with_count_start_, Rows_from_with_count_start_, Rows_dot_with_count_start_, Rows_dotFrom_with_count_start_, Rows_square_with_count_start_, Rows_apart_with_count_start_, Rows_some_with_count_start_, Rows_fewer_with_count_start_};
    enum { KINDS = 8 };
    int wrong = 0, enough = 1, fit[KINDS] = {0}, not[KINDS] = {0};
    static int64_t x[6000], y[6000];
    // where a row is taken once more, and a little to each side of it
    const int64_t edge[] = {(int64_t)1 << 25, (int64_t)1 << 26, (int64_t)1 << 31, (int64_t)1 << 32, (int64_t)1 << 51, (int64_t)1 << 52, (int64_t)1 << 62, INT64_MAX - 3};
    for (int r = 0; r < 8000; r++) {
        int k = r % KINDS;
        size_t n = any() % (r % 3 ? 200 : 6000);
        int64_t most = any() % 4 ? 1000 : edge[any() % 7];
        int signs = any() % 2;
        for (size_t i = 0; i < n; i++) {
            int64_t a = (int64_t)(((uint64_t)any() << 32 | any()) % (uint64_t)most), b = (int64_t)(((uint64_t)any() << 32 | any()) % (uint64_t)most);
            x[i] = signs && any() % 2 ? -a : a;
            y[i] = signs && any() % 2 ? -b : b;
        }
        for (int q = any() % 3; q > 0 && n > 0; q--) {
            int64_t e = edge[any() % 8] + (int64_t)(any() % 5) - 2;
            (any() % 2 ? x : y)[any() % n] = any() % 2 ? e : -e;
        }
        // where the first and the last are small, the others are taken for that, too
        if (n > 0 && any() % 3 == 0) { x[0] = 3; x[n - 1] = -4; }
        int64_t start = any() % 2 ? 5 : any() % 2 ? INT64_MAX - (int64_t)(any() % 100000) : INT64_MIN + (int64_t)(any() % 100000);
        bad = 0;
        int64_t s = c[k](x, y, n, start);
        if (bad) {
            not[k]++;
            if (not[k] <= 25 && !STOPS(w[k](x, y, n, start))) { wrong++; printf("kind %d, %zu: does not stop\n", k, n); }
        } else {
            fit[k]++;
            int64_t t = w[k](x, y, n, start);
            if (s != t) { wrong++; printf("kind %d, %zu: %lld and not %lld\n", k, n, (long long)t, (long long)s); }
        }
    }
    for (int k = 0; k < KINDS; k++) enough = enough && fit[k] >= 100 && not[k] >= 20;
    printf("%d wrong, %s\n", wrong, enough ? "enough of both" : "too few");
    return wrong != 0;
}
