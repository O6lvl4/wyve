// The sums of some_sums.wyv as they are. `bad` says that something on the way does not fit, and then Wyve has to stop.
#include <signal.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/wait.h>
#include <unistd.h>
static int bad;
static int A(int a) { if (a == INT32_MIN) { bad = 1; return 0; } return a < 0 ? -a : a; }
static int S(int a, int b) { int r; if (__builtin_sub_overflow(a, b, &r)) bad = 1; return r; }
static int M(int a, int b) { int r; if (__builtin_mul_overflow(a, b, &r)) bad = 1; return r; }
#define F(s, e) do { if (__builtin_add_overflow(s, e, &s)) bad = 1; } while (0)
extern int SomeSums_above_with_count_limit_from_(const int *, const int *, size_t, int, int);
static int c_above(const int *x, const int *y, size_t n, int limit, int s) { for (size_t i = 0; i < n && !bad; i++) { if (x[i] > 100) F(s, x[i]); } return s; }
extern int SomeSums_same_with_count_limit_from_(const int *, const int *, size_t, int, int);
static int c_same(const int *x, const int *y, size_t n, int limit, int s) { for (size_t i = 0; i < n && !bad; i++) { if (x[i] == y[i]) F(s, 1); } return s; }
extern int SomeSums_other_with_count_limit_from_(const int *, const int *, size_t, int, int);
static int c_other(const int *x, const int *y, size_t n, int limit, int s) { for (size_t i = 0; i < n && !bad; i++) { if (x[i] != y[i]) F(s, S(x[i], y[i])); } return s; }
extern int SomeSums_upto_with_count_limit_from_(const int *, const int *, size_t, int, int);
static int c_upto(const int *x, const int *y, size_t n, int limit, int s) { for (size_t i = 0; i < n && !bad; i++) { if (x[i] <= limit) F(s, M(x[i], y[i])); } return s; }
extern int SomeSums_size_with_count_limit_from_(const int *, const int *, size_t, int, int);
static int c_size(const int *x, const int *y, size_t n, int limit, int s) { for (size_t i = 0; i < n && !bad; i++) { if (y[i] >= 0) F(s, A(x[i])); } return s; }
extern int SomeSums_below_with_count_limit_from_(const int *, const int *, size_t, int, int);
static int c_below(const int *x, const int *y, size_t n, int limit, int s) { for (size_t i = 0; i < n && !bad; i++) { if (-5 < x[i]) F(s, y[i]); } return s; }
extern int SomeSums_large_with_count_limit_from_(const int *, const int *, size_t, int, int);
static int c_large(const int *x, const int *y, size_t n, int limit, int s) { for (size_t i = 0; i < n && !bad; i++) { if (x[i] >= 2000000000) F(s, y[i]); } return s; }
extern int SomeSums_less_with_count_limit_from_(const int *, const int *, size_t, int, int);
static int c_less(const int *x, const int *y, size_t n, int limit, int s) { for (size_t i = 0; i < n && !bad; i++) { if (limit < y[i]) F(s, limit); } return s; }
static uint64_t seed = 88172645463325252u;
static uint32_t any(void) { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return (uint32_t)(seed >> 16); }
static int number(int kind)
{
    switch (kind) {
    case 0: return any() % 1000;
    case 1: return (int)(any() % 1000) - 500;
    case 2: return (int)(any() % (1 << 17)) - (1 << 16);
    case 3: return any() % 400 ? (int)(any() % 9) - 4 : (int)any();
    case 4: return any() % 400 ? (int)(any() % 9) : INT32_MIN + (int)(any() % 2);
    case 5: return (any() % 2 ? 1 : -1) * ((1 << (any() % 31)) - (int)(any() % 2));
    case 6: return (int)any();
    default: return (int)(any() % (1u << 27)) - (1 << 26);
    }
}
// Something else may have left the mark for what does not fit, which the loops ask about on Arm. It has to change nothing
static void mark(void)
{
#ifdef __aarch64__
    if (any() % 4 == 0) __asm__ volatile("msr fpsr, %0" :: "r"((uint64_t)1 << 27));
#endif
}
// so that no system keeps a record of each crash
static void stopped(int how) { (void)how; _exit(3); }
#define STOPS(call) ({ fflush(stdout); pid_t p = fork(); if (p == 0) { signal(SIGTRAP, stopped); signal(SIGILL, stopped); call; _exit(0); } int how; waitpid(p, &how, 0); WIFEXITED(how) && WEXITSTATUS(how) == 3; })
int main(void)
{
    int (*c[])(const int *, const int *, size_t, int, int) = {c_above, c_same, c_other, c_upto, c_size, c_below, c_large, c_less};
    int (*w[])(const int *, const int *, size_t, int, int) = {SomeSums_above_with_count_limit_from_, SomeSums_same_with_count_limit_from_, SomeSums_other_with_count_limit_from_, SomeSums_upto_with_count_limit_from_, SomeSums_size_with_count_limit_from_, SomeSums_below_with_count_limit_from_, SomeSums_large_with_count_limit_from_, SomeSums_less_with_count_limit_from_};
    int wrong = 0, fit[8] = {0}, not[8] = {0};
    static int x[5000], y[5000];
    for (int r = 0; r < 60000; r++) {
        size_t n = any() % (r % 16 < 14 ? 100 : 4000);
        int k = r % 8, kx = any() % 8, ky = any() % 8;
        for (size_t i = 0; i < n; i++) { x[i] = number(kx); y[i] = any() % 8 ? number(ky) : x[i]; }
        int from[] = {0, 0, 0, INT32_MAX / 2, INT32_MIN / 2, INT32_MAX - 100, INT32_MAX - 3, INT32_MIN}, start = from[any() % 8];
        int limits[] = {0, 5, -400, INT32_MAX, INT32_MIN, 1 << 22, number(kx)}, limit = limits[any() % 7];
        bad = 0;
        mark();
        int s = c[k](x, y, n, limit, start);
        if (!bad) { fit[k]++; wrong += w[k](x, y, n, limit, start) != s; }
        else if (not[k] < 60) { not[k]++; wrong += !STOPS({ volatile int v = w[k](x, y, n, limit, start); (void)v; }); }
    }
    int enough = 1;
    for (int k = 0; k < 8; k++) enough = enough && fit[k] > 300 && not[k] >= 20;
    printf("%d wrong, %s\n", wrong, enough ? "enough of both" : "too few");
    return wrong != 0;
}
