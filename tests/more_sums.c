// The sums of more_sums.wyv as they are. `bad` says that something on the way does not fit, and then Wyve has to stop.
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
#define G F
extern int MoreSums_abs_with_count_from_(const int *, const int *, size_t, int);
static int64_t c_abs(const int *x, const int *y, size_t n, int64_t from) { int s = (int)from; for (size_t i = 0; i < n && !bad; i++) { F(s, A(x[i])); } return s; }
static int64_t w_abs(const int *x, const int *y, size_t n, int64_t from) { return MoreSums_abs_with_count_from_(x, y, n, (int)from); }
extern int MoreSums_difference_with_count_from_(const int *, const int *, size_t, int);
static int64_t c_difference(const int *x, const int *y, size_t n, int64_t from) { int s = (int)from; for (size_t i = 0; i < n && !bad; i++) { F(s, A(S(x[i], y[i]))); } return s; }
static int64_t w_difference(const int *x, const int *y, size_t n, int64_t from) { return MoreSums_difference_with_count_from_(x, y, n, (int)from); }
extern int64_t MoreSums_squares_with_count_from_(const int *, const int *, size_t, int64_t);
static int64_t c_squares(const int *x, const int *y, size_t n, int64_t from) { int64_t s = (int64_t)from; for (size_t i = 0; i < n && !bad; i++) { G(s, (int64_t)x[i] * x[i]); } return s; }
static int64_t w_squares(const int *x, const int *y, size_t n, int64_t from) { return MoreSums_squares_with_count_from_(x, y, n, (int64_t)from); }
extern int64_t MoreSums_products_with_count_from_(const int *, const int *, size_t, int64_t);
static int64_t c_products(const int *x, const int *y, size_t n, int64_t from) { int64_t s = (int64_t)from; for (size_t i = 0; i < n && !bad; i++) { G(s, (int64_t)x[i] * y[i]); } return s; }
static int64_t w_products(const int *x, const int *y, size_t n, int64_t from) { return MoreSums_products_with_count_from_(x, y, n, (int64_t)from); }
extern int64_t MoreSums_mixed_with_count_from_(const int *, const int *, size_t, int64_t);
static int64_t c_mixed(const int *x, const int *y, size_t n, int64_t from) { int64_t s = (int64_t)from; for (size_t i = 0; i < n && !bad; i++) { G(s, (int64_t)M(x[i], y[i]) * y[i]); } return s; }
static int64_t w_mixed(const int *x, const int *y, size_t n, int64_t from) { return MoreSums_mixed_with_count_from_(x, y, n, (int64_t)from); }
extern int MoreSums_dot_with_count_from_(const int *, const int *, size_t, int);
static int64_t c_dot(const int *x, const int *y, size_t n, int64_t from) { int s = (int)from; for (size_t i = 0; i < n && !bad; i++) { F(s, M(x[i], y[i])); } return s; }
static int64_t w_dot(const int *x, const int *y, size_t n, int64_t from) { return MoreSums_dot_with_count_from_(x, y, n, (int)from); }
extern int MoreSums_tripled_with_count_from_(const int *, const int *, size_t, int);
static int64_t c_tripled(const int *x, const int *y, size_t n, int64_t from) { int s = (int)from; for (size_t i = 0; i < n && !bad; i++) { F(s, M(x[i], 30000)); } return s; }
static int64_t w_tripled(const int *x, const int *y, size_t n, int64_t from) { return MoreSums_tripled_with_count_from_(x, y, n, (int)from); }
extern int MoreSums_cubes_with_count_from_(const int *, const int *, size_t, int);
static int64_t c_cubes(const int *x, const int *y, size_t n, int64_t from) { int s = (int)from; for (size_t i = 0; i < n && !bad; i++) { F(s, M(M(x[i], y[i]), x[i])); } return s; }
static int64_t w_cubes(const int *x, const int *y, size_t n, int64_t from) { return MoreSums_cubes_with_count_from_(x, y, n, (int)from); }
extern int64_t MoreSums_twice_with_count_from_(const int *, const int *, size_t, int64_t);
static int64_t c_twice(const int *x, const int *y, size_t n, int64_t from) { int64_t s = (int64_t)from; for (size_t i = 0; i < n && !bad; i++) { if (y[i] > 0) G(s, (int64_t)x[i] * y[i]); else G(s, (int64_t)x[i] * 7); } return s; }
static int64_t w_twice(const int *x, const int *y, size_t n, int64_t from) { return MoreSums_twice_with_count_from_(x, y, n, (int64_t)from); }
static int P(int a, int b) { int r; if (__builtin_add_overflow(a, b, &r)) bad = 1; return r; }
extern void MoreSums_scaled_with_into_count_(const int *, const int *, int *, size_t);
static int v_scaled(int x, int y) { return P(M(x, 3), 1); }
extern void MoreSums_turned_with_into_count_(const int *, const int *, int *, size_t);
static int v_turned(int x, int y) { return S(7, M(x, 5)); }
extern void MoreSums_shifted_with_into_count_(const int *, const int *, int *, size_t);
static int v_shifted(int x, int y) { return S(M(S(x, 2147483647), 2), 9); }
extern void MoreSums_added_with_into_count_(const int *, const int *, int *, size_t);
static int v_added(int x, int y) { return P(x, y); }
extern void MoreSums_middle_with_into_count_(const int *, const int *, int *, size_t);
static int v_middle(int x, int y) { return P(x, y) / 2; }
extern void MoreSums_chosen_with_into_count_(const int *, const int *, int *, size_t);
static int v_chosen(int x, int y) { return y > 0 ? M(2, P(x, 5)) : y; }
extern void MoreSums_joined_with_into_count_(const int *, const int *, int *, size_t);
static int v_joined(int x, int y) { return P(S(x, y) % 7, A(y)); }
extern void MoreSums_lifted_with_into_count_(const int *, const int *, int *, size_t);
static int held;
static int v_lifted(int x, int y) { return S(held, x); }
extern void MoreSums_each_into_count_(const int *, int *, size_t);
struct spot { int x, y; };
extern int MoreSums_spots_with_count_(const struct spot *, const int *, size_t), MoreSums_far_count_(const struct spot *, size_t), MoreSums_products_count_(const struct spot *, size_t);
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
    int64_t (*c[])(const int *, const int *, size_t, int64_t) = {c_abs, c_difference, c_squares, c_products, c_mixed, c_dot, c_tripled, c_cubes, c_twice};
    int64_t (*w[])(const int *, const int *, size_t, int64_t) = {w_abs, w_difference, w_squares, w_products, w_mixed, w_dot, w_tripled, w_cubes, w_twice};
    int narrow[] = {1, 1, 0, 0, 0, 1, 1, 1, 0}, wrong = 0, fit[10] = {0}, not[10] = {0};
    static int x[5000], y[5000], out[5000];
    for (int r = 0; r < 60000; r++) {
        size_t n = any() % (r % 8 ? 200 : 4000);
        int k = r % 9, kx = any() % 8, ky = any() % 8;
        for (size_t i = 0; i < n; i++) { x[i] = number(kx); y[i] = number(ky); }
        int64_t far = narrow[k] ? INT32_MAX : INT64_MAX, from[] = {0, 0, 0, far / 2, -far / 2, far - 100, -far - 1};
        int64_t start = from[any() % 7];
        bad = 0;
        // where the factors stop to be small, and with a sum that is close to its limit
        if (k == 5 && r % 4 == 1) {
            for (size_t i = 0; i < n; i++) { x[i] = (int)(any() % 4096) - 2048; y[i] = (int)(any() % 4096) - 2048; }
            if (r % 3) for (size_t i = 0; i < n; i++) { x[i] = r % 7 ? 2047 : -2048; y[i] = any() % 64 ? -2048 : 2047; }
            if (n > 0 && r % 5 == 0) x[any() % n] = any() % 2 ? 2048 : -2049;
            int64_t near[] = {1 << 30, (1 << 30) - 1, -(1 << 30), -(1 << 30) - 1, 0};
            start = near[any() % 5];
        }
        mark();
        int64_t s = c[k](x, y, n, start);
        if (!bad) { fit[k]++; wrong += w[k](x, y, n, start) != s; }
        else if (not[k] < 60) { not[k]++; wrong += !STOPS({ volatile int64_t v = w[k](x, y, n, start); (void)v; }); }
        bad = 0;
        for (size_t i = 0; i < n; i++) A(x[i]);
        if (!bad) { MoreSums_each_into_count_(x, out, n); for (size_t i = 0; i < n; i++) wrong += out[i] != abs(x[i]); }
        else if (not[9] < 60) { not[9]++; wrong += !STOPS(MoreSums_each_into_count_(x, out, n)); }
    }
    for (int r = 0; r < 4000; r++) {
        static struct spot ps[600];
        size_t n = any() % 600;
        int apart = 0, far = 0, all = 0;
        for (size_t i = 0; i < n; i++) {
            ps[i] = (struct spot){number(1), number(1)}, x[i] = number(1);
            apart += abs(x[i] - ps[i].y), far += abs(ps[i].x), all += ps[i].x * ps[i].y;
        }
        wrong += (MoreSums_spots_with_count_(ps, x, n) != apart) + (MoreSums_far_count_(ps, n) != far) + (MoreSums_products_count_(ps, n) != all);
    }
    int (*v[])(int, int) = {v_scaled, v_turned, v_shifted, v_added, v_middle, v_chosen, v_joined, v_lifted};
    void (*e[])(const int *, const int *, int *, size_t) = {MoreSums_scaled_with_into_count_, MoreSums_turned_with_into_count_, MoreSums_shifted_with_into_count_, MoreSums_added_with_into_count_, MoreSums_middle_with_into_count_, MoreSums_chosen_with_into_count_, MoreSums_joined_with_into_count_, MoreSums_lifted_with_into_count_};
    int fits[8] = {0}, stops[8] = {0};
    // the least and the largest that fit, and those next to them
    int edges[] = {715827882, 715827883, -715827882, -715827883, -429496728, -429496727, -429496729, 429496731, 429496730, 429496732, -1, 0, 1, 1073741818, 1073741819, 1073741820, INT32_MAX, INT32_MIN, 1073741824, -1073741824, -1073741825, 1073741823};
    for (int r = 0; r < 40000; r++) {
        size_t n = r % 5 == 4 ? 15 + any() % 19 : any() % (any() % 4 ? 200 : 900);
        int k = r % 8, kx = any() % 8, ky = any() % 8, same = any() % 2;
        for (size_t i = 0; i < n; i++) { x[i] = number(kx); y[i] = number(ky); if (k == 2 && r % 4) x[i] = any() % 1000 + 1073741900; }
        if (n > 0 && r % 3) { int at = any() % n; x[at] = edges[any() % 22]; if (r % 3 == 1) y[at] = edges[any() % 22]; }
        static int want[5000];
        held = n > 1 ? y[1] : 7;
        mark();
        bad = 0;
        for (size_t i = 0; i < n; i++) want[i] = v[k](x[i], y[i]);
        if (bad) { if (stops[k] < 60) { stops[k]++; wrong += !STOPS(e[k](x, y, out, n)); } continue; }
        fits[k]++;
        int *into = same ? x : out, after = into[n];
        e[k](x, y, into, n);
        wrong += into[n] != after;
        for (size_t i = 0; i < n; i++) wrong += (same ? x : out)[i] != want[i];
    }
    // into the array that is read, some places on or back: a round may need what one before it wrote
    for (int r = 0; r < 8000; r++) {
        static int a[2000], b[2000];
        size_t n = r % 2 ? 15 + any() % 19 : any() % 900, on = any() % (r % 3 ? 40 : 600), back = any() % 2;
        for (size_t i = 0; i < 1500; i++) { a[i] = b[i] = number(1); y[i] = number(1); }
        const int *from = b + (back ? on : 0);
        int *to = b + (back ? 0 : on), *plain = a + (back ? 0 : on);
        const int *plain_from = a + (back ? on : 0);
        // so that nothing gets too large
        for (size_t i = 0; i < n; i++) plain[i] = v_joined(plain_from[i], y[i]);
        mark();
        MoreSums_joined_with_into_count_(from, y, to, n);
        for (size_t i = 0; i < 1500; i++) wrong += a[i] != b[i];
    }
    int enough = not[9] >= 60;
    for (int k = 0; k < 9; k++) enough = enough && fit[k] > 300 && not[k] >= 60;
    for (int k = 0; k < 8; k++) enough = enough && fits[k] > 100 && stops[k] >= 60;
    printf("%d wrong, %s\n", wrong, enough ? "enough of both" : "too few");
    return wrong != 0;
}
