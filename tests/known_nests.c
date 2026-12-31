// The loops of known_nests.wyv as they are. `bad`: a place that is not there, or a number that does not fit, and then Wyve has to stop.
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
static int I(uint64_t v) { if (v > INT32_MAX) bad = 1; return bad ? 0 : (int)v; }
static size_t up(size_t a, size_t b) { size_t r; if (__builtin_add_overflow(a, b, &r)) bad = 1; return r; }
static size_t room;
static int *Y(int *y, size_t k) { static int none; if (k >= room) bad = 1; if (bad) { none = 0; return &none; } return y + k; }
#define Q(y, k) (*Y(y, k))
extern int64_t Known_turn_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_turn(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t a = 0; !bad && a < to; a++) { for (size_t b = 0; !bad && b < from; b++) { int e = P(x, a * from + b); *Y(y, b * to + a) = e; } } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Known_grid_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_grid(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t a = 1; !bad && a + 1 < to; a++) for (size_t b = 1; !bad && b + 1 < from; b++) { size_t k = a * from + b; int e = add(take(add(P(x, k - 1), P(x, k + 1)), P(x, k - from)), P(x, k + from)); *Y(y, k) = e; } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Known_product_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_product(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t a = 0; !bad && a < from; a++) { for (size_t b = 0; !bad && b < from; b++) { int t = 0; for (size_t q = 0; !bad && q < from; q++) { t = add(t, mul(P(x, a * from + q), P(x, q * from + b))); } *Y(y, a * from + b) = t; } } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Known_triangle_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_triangle(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t a = 0; !bad && a < to; a++) { for (size_t b = a + 1; !bad && b < to; b++) { if (add(P(x, a), P(x, b)) == 0) s = add(s, 1); else { int e = P(x, a); *Y(y, b) = e; } } } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Known_sorted_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_sorted(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t a = 0; !bad && a < 3; a++) { for (size_t b = 0; !bad && b + 1 < to; b++) if (Q(y, b) > Q(y, b + 1)) { int t = Q(y, b); *Y(y, b) = Q(y, b + 1); *Y(y, b + 1) = t; r++; } } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Known_packs_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_packs(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t a = 0; !bad && a < to; a++) { size_t t = a + 2; for (size_t b = t; !bad && b < m; b++) { int v = add(P(x, b - t), (int)a); if (v > Q(y, b)) *Y(y, b) = v; } } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Known_odd_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_odd(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; size_t k = 0; for (size_t a = 0; !bad && a < to; a++) { for (size_t b = 0; !bad && b < from; b++) { if (P(x, a * from + b) > 0) { int e = P(x, a * from + b); *Y(y, k) = e; k++; } } r += k; } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Known_back_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_back(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t a = 0; !bad && a < to; a++) { size_t b = from; while (!bad && b > 0) { b--; int e = take(P(x, a * from + b), 1); *Y(y, a * from + b) = e; } } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Known_before_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_before(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t a = 0; !bad && a < to; a++) { for (size_t b = 0; !bad && b < from; b++) { int e = P(x, a * from + b); if (b > 0) e = add(e, P(x, a * from + b - 1)); *Y(y, a * from + b) = e; } } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
int main(void)
{
    int64_t (*c[])(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t) = {c_turn, c_grid, c_product, c_triangle, c_sorted, c_packs, c_odd, c_back, c_before};
    int64_t (*w[])(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t) = {Known_turn_bytes_count_into_room_from_to_, Known_grid_bytes_count_into_room_from_to_, Known_product_bytes_count_into_room_from_to_, Known_triangle_bytes_count_into_room_from_to_, Known_sorted_bytes_count_into_room_from_to_, Known_packs_bytes_count_into_room_from_to_, Known_odd_bytes_count_into_room_from_to_, Known_back_bytes_count_into_room_from_to_, Known_before_bytes_count_into_room_from_to_};
    int wrong = 0, fit[9] = {0}, not[9] = {0};
    static int x[3100], y[3100], y2[3100];
    static uint8_t bs[3100];
    for (int r = 0; r < 81000; r++) {
        size_t n = any() % (r % 16 < 13 ? 60 : 3000);
        if (any() % 6 == 0) n = 2045 + any() % 8;
        int k = r % 9;
        // the least room there can be, one less and one more, and some that is far off
        if (k == 3 || k == 5) n %= 60;
        // as many rows as fit, and now and then one more or a row that is one longer
        size_t from = any() % 12, to = k == 3 || k == 4 ? n : k == 5 ? any() % 9 : from ? n / from : 3;
        if (k == 2) from = any() % 14, n = from * from + any() % 3 - (from > 0 && any() % 8 == 0);
        if (any() % 8 == 0) to += any() % 3;
        if (any() % 16 == 0) from++;
        size_t rooms[] = {n, n + 1, n - (n > 0), 256, 255, 257, 133, 16, 15, 2 * n, any() % 3000}, m = rooms[any() % 11];
        if (m > 3000) m = 3000;
        many = n, room = m;
        for (size_t i = 0; i < 3100; i++) { x[i] = (int)(any() % 7) - (any() % 2 ? 3 : 0); bs[i] = (uint8_t)(any() % (r % 3 ? 256 : 90)); y[i] = (int)(any() % 100) - 50; }
        if (any() % 5 == 0) for (size_t i = 0; i < n; i++) x[i] = (int)i + 1;
        if (any() % 60 == 0) y[any() % (m + 1)] = INT32_MAX;
        if (any() % 5 == 0) for (int q = 0; q < 6; q++) x[any() % (n + 1)] = any() % 2 ? INT32_MAX - (int)(any() % 9) : INT32_MIN + (int)(any() % 9);
        for (size_t i = 0; i < 3100; i++) y2[i] = y[i];
        
        bad = 0;
        int64_t s = c[k](x, bs, n, y2, m, from, to);
        if (!bad) {
            fit[k]++;
            wrong += w[k](x, bs, n, y, m, from, to) != s;
            for (size_t i = 0; i < m + 20; i++) wrong += y[i] != y2[i];
        } else if (not[k] < 60) { not[k]++; wrong += !STOPS({ volatile int64_t v = w[k](x, bs, n, y, m, from, to); (void)v; }); }
    }
    int enough = 1;
    for (int k = 0; k < 9; k++) enough = enough && fit[k] > 500 && not[k] >= 60;
    if (!enough) for (int k = 0; k < 9; k++) fprintf(stderr, "%d: %d %d\n", k, fit[k], not[k]);
    printf("%d wrong, %s\n", wrong, enough ? "enough of both" : "too few");
    return wrong != 0;
}
