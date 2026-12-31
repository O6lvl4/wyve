// The loops of sized_once.wyv as they are. `bad`: a place that is not there, or a number that does not fit, and then Wyve has to stop.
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
extern int64_t Sized_product_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_product(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t a = 0; !bad && a < from; a++) { for (size_t b = 0; !bad && b < from; b++) { int t = 0; for (size_t q = 0; !bad && q < from; q++) { t = add(t, mul(P(x, a * from + q), P(x, q * from + b))); } *Y(y, a * from + b) = t; } } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Sized_grid_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_grid(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t a = 1; !bad && a + 1 < to; a++) for (size_t b = 1; !bad && b + 1 < from; b++) { size_t k = a * from + b; int e = take(add(add(add(P(x, k - 1), P(x, k + 1)), P(x, k - from)), P(x, k + from)), mul(4, P(x, k))); *Y(y, k) = e; } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Sized_blur_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_blur(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t a = 0; !bad && a + 5 <= n; a++) { int t = 0; for (size_t q = 0; !bad && q < 5; q++) t = add(t, P(x, a + q)); *Y(y, a) = t; } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Sized_total_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_total(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; s = 7; for (size_t a = 0; !bad && a < to; a++) { for (size_t b = 0; !bad && b < from; b++) { s = add(s, mul(P(x, a * from + b), P(x, b))); } } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Sized_columns_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_columns(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t b = 0; !bad && b < from; b++) { int t = 0; for (size_t a = 0; !bad && a < to; a++) { int e = P(x, a * from + b); if (e > 0) t = add(t, mul(e, 3)); else t = take(t, e); } *Y(y, b) = t; } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Sized_halves_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_halves(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t a = 0; !bad && a < to; a++) { int most = 0; for (size_t b = 0; !bad && b + 1 < from; b++) { int e = take(add(P(x, a * from + b), P(x, a * from + b + 1)) / 2, P(x, b)); if (e > most) most = e; } *Y(y, a) = most; s = add(s, most); } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Sized_far_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_far(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t a = 0; !bad && a < to; a++) { for (size_t b = 0; !bad && b < from; b++) { int e = take(P(x, a * from + b), P(x, b)); if (e == INT32_MIN) bad = 1; else s = add(s, e < 0 ? -e : e); } } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
int main(void)
{
    int64_t (*c[])(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t) = {c_product, c_grid, c_blur, c_total, c_columns, c_halves, c_far};
    int64_t (*w[])(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t) = {Sized_product_bytes_count_into_room_from_to_, Sized_grid_bytes_count_into_room_from_to_, Sized_blur_bytes_count_into_room_from_to_, Sized_total_bytes_count_into_room_from_to_, Sized_columns_bytes_count_into_room_from_to_, Sized_halves_bytes_count_into_room_from_to_, Sized_far_bytes_count_into_room_from_to_};
    int wrong = 0, fit[7] = {0}, not[7] = {0};
    for (int r = 0; r < 63000; r++) {
        int k = r % 7;
        size_t from = any() % 24, to = any() % 24, n = from * to;
        if (k == 0) n = from * from;
        if (k == 2) n = any() % 300;
        if (n > 0 && any() % 24 == 0) n--;
        size_t m = k == 4 ? from : k == 5 ? to : n;
        if (m > 0 && any() % 24 == 0) m--;
        // what is written lies far from what is read, or may lie in it
        static int one[4000], two[4000];
        size_t far = any() % 6 ? 1500 : any() % 700;
        int *x = one, *y = one + far;
        const uint8_t *bs = (const uint8_t *)one;
        many = n, room = m;
        // so large that all of it together just fits, or just does not
        size_t much = k == 0 ? from : k == 1 ? 4 : k == 2 ? 5 : k == 3 ? n : k == 4 ? 3 * to : k == 5 ? 2 : 2 * n;
        double most = 2147483647.0 / (much ? much : 1);
        if (k == 0 || k == 3) { double q = 1; for (int b = 1 << 15; b > 0; b /= 2) if ((q + b) * (q + b) <= most) q += b; most = q; }
        int way = any() % 5, near = most < 2e9 ? (int)most : 2000000000;
        for (size_t i = 0; i < 4000; i++) one[i] = way == 0 ? (int)(any() % 100) - 50 : way == 1 ? near - (int)(any() % 3) : way == 2 ? (any() % 2 ? near : -near) : way == 3 ? near / 2 + (int)(any() % (near / 2 + 1)) : near + (int)(any() % 4) - 2;
        if (any() % 8 == 0) one[any() % (n + 1)] = any() % 2 ? INT32_MAX : INT32_MIN;
        for (size_t i = 0; i < 4000; i++) two[i] = one[i];
        bad = 0;
        int64_t s = c[k](two, bs, n, two + far, m, from, to);
        if (!bad) {
            fit[k]++;
            wrong += w[k](x, bs, n, y, m, from, to) != s;
            for (size_t i = 0; i < 4000; i++) wrong += one[i] != two[i];
        } else if (not[k] < 60) { not[k]++; wrong += !STOPS({ volatile int64_t v = w[k](x, bs, n, y, m, from, to); (void)v; }); }
    }
    int enough = 1;
    for (int k = 0; k < 7; k++) enough = enough && fit[k] > 500 && not[k] >= 60;
    if (!enough) for (int k = 0; k < 7; k++) fprintf(stderr, "%d: %d %d\n", k, fit[k], not[k]);
    printf("%d wrong, %s\n", wrong, enough ? "enough of both" : "too few");
    return wrong != 0;
}
