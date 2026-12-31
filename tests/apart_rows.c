// The loops of apart_rows.wyv one round after the other, for arrays that lie apart or overlap by any number of elements. `bad`: a number that does
// not fit, and then Wyve has to stop.
#include <signal.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>
static int bad;
static uint64_t seed = 88172645463325252u;
static uint32_t any(void) { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return (uint32_t)(seed >> 16); }
// so that no system keeps a record of each crash
static void stopped(int how) { (void)how; _exit(3); }
#define STOPS(call) ({ fflush(stdout); pid_t p = fork(); if (p == 0) { signal(SIGTRAP, stopped); signal(SIGILL, stopped); call; _exit(0); } int how; waitpid(p, &how, 0); WIFEXITED(how) && WEXITSTATUS(how) == 3; })
static int add(int a, int b) { int r; if (__builtin_add_overflow(a, b, &r)) bad = 1; return r; }
static int sub(int a, int b) { int r; if (__builtin_sub_overflow(a, b, &r)) bad = 1; return r; }
static int mul(int a, int b) { int r; if (__builtin_mul_overflow(a, b, &r)) bad = 1; return r; }
extern void Apart_grid_into_count_(const int *, int *, size_t);
__attribute__((noinline)) static void c_grid(const int *x, int *y0, size_t n) { const volatile int *x_ = x; volatile int *y_ = y0; for (size_t y = 1; y + 1 < n / 16; y++) for (size_t v = 1; v + 1 < 16; v++) y_[y * 16 + v] = sub(add(add(add(x_[y * 16 + v - 1], x_[y * 16 + v + 1]), x_[y * 16 + v - 16]), x_[y * 16 + v + 16]), mul(4, x_[y * 16 + v])); }
extern void Apart_columns_into_count_(const int *, int *, size_t);
__attribute__((noinline)) static void c_columns(const int *x, int *y0, size_t n) { const volatile int *x_ = x; volatile int *y_ = y0; size_t w = n / 16; for (size_t c = 0; c < w; c++) { int s = 0; for (size_t r = 0; r < 16; r++) s = add(s, x_[r * w + c]); y_[c] = s; } }
extern void Apart_narrow_into_count_(const int *, int *, size_t);
__attribute__((noinline)) static void c_narrow(const int *x, int *y0, size_t n) { const volatile int *x_ = x; volatile int *y_ = y0; size_t h = n / 7; for (size_t y = 0; y < h; y++) for (size_t v = 0; v + 2 < 7; v++) y_[y * 7 + v] = add(add(mul(x_[y * 7 + v], 3), x_[y * 7 + v + 1]), x_[y * 7 + v + 2]); }
extern void Apart_sums_into_count_(const int *, int *, size_t);
__attribute__((noinline)) static void c_sums(const int *x, int *y0, size_t n) { const volatile int *x_ = x; volatile int *y_ = y0; for (size_t i = 0; i + 8 <= n; i++) { int s = 0; for (size_t k = 0; k < 8; k++) s = add(s, x_[i + k]); y_[i] = s; } }
extern void Apart_same_into_count_(const int *, int *, size_t);
__attribute__((noinline)) static void c_same(const int *x, int *y0, size_t n) { const volatile int *x_ = x; volatile int *y_ = y0; for (size_t y = 1; y + 1 < n / 16; y++) for (size_t v = 1; v + 1 < 16; v++) y_[16 + v] = add(add(x_[y * 16 + v - 1], x_[y * 16 + v + 1]), x_[y * 16 + v]); }
int main(void)
{
    void (*c[])(const int *, int *, size_t) = {c_grid, c_columns, c_narrow, c_sums, c_same};
    void (*w[])(const int *, int *, size_t) = {Apart_grid_into_count_, Apart_columns_into_count_, Apart_narrow_into_count_, Apart_sums_into_count_, Apart_same_into_count_};
    enum { KINDS = 5, MOST = 1200 };
    int wrong = 0, enough = 1, fit[KINDS][3] = {{0}}, not[KINDS] = {0};
    static int was[3 * MOST], one[3 * MOST], two[3 * MOST];
    for (int r = 0; r < 30000; r++) {
        int k = r % KINDS;
        size_t n = any() % (r % 3 ? 300 : MOST);
        int most = any() % 5 ? 2000 : 1 << (24 + any() % 7);
        for (size_t i = 0; i < 3 * MOST; i++) was[i] = (int)(any() % (2u * (unsigned)most)) - most;
        // 0: apart, 1: some elements before or after, and 2: anywhere
        int how = (int)(any() % 3);
        size_t x = MOST, y = how == 0 ? (any() % 2 ? MOST + n : MOST - n) : how == 1 ? MOST - 20 + any() % 41 : any() % (2 * MOST);
        if (any() % 40 == 0) was[x + any() % (n + 1)] = any() % 2 ? INT32_MAX - (int)(any() % 9) : INT32_MIN + (int)(any() % 9);
        memcpy(one, was, sizeof was);
        memcpy(two, was, sizeof was);
        bad = 0;
        c[k](one + x, one + y, n);
        if (bad) {
            if (not[k]++ < 60 && !STOPS(w[k](two + x, two + y, n))) { wrong++; printf("%d of %zu, %zu: does not stop\n", k, n, y); }
            continue;
        }
        fit[k][how]++;
        w[k](two + x, two + y, n);
        if (memcmp(one, two, sizeof one)) { wrong++; if (wrong < 9) printf("%d of %zu, from %zu and %zu: not the same\n", k, n, x, y); }
    }
    for (int k = 0; k < KINDS; k++) enough = enough && fit[k][0] > 500 && fit[k][1] > 500 && fit[k][2] > 500 && not[k] > 50;
    printf("%d wrong, ", wrong);
    puts(enough ? "enough of both" : "too few of a kind");
    return wrong != 0;
}
