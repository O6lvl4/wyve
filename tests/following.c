// The loops of following.wyv as they are. `bad`: a place that is not there, or a number that does not fit, and then Wyve has to stop.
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
static size_t room;
static int *Y(int *y, size_t k) { static int none; if (k >= room) bad = 1; if (bad) { none = 0; return &none; } return y + k; }
#define Q(y, k) (*Y(y, k))
extern int64_t Following_large_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_large(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t i = 0; !bad && i < n; i++) *Y(y, i) = I(i * 1048575); return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Following_over_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_over(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t i = 0; !bad && i < n; i++) *Y(y, i) = I(i * 1048575 + 2047); return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Following_beside_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_beside(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t i = 0; !bad && i < n; i++) *Y(y, i) = add(P(x, i), I(i)); return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Following_later_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_later(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t i = from; !bad && i < to; i++) { if (i + 7 < i || (i + 7) * 3 < i) bad = 1; *Y(y, i) = I((i + 7) * 3); } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Following_some_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_some(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t i = 0; !bad && i < n; i++) if (P(x, i) > 0) *Y(y, i) = I(i * 1048000); return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Following_total_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_total(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t i = 0; !bad && i < n; i++) { s = add(s, mul(I(i), P(x, i))); *Y(y, i) = s; } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Following_longer_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_longer(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t i = 0; !bad && i < n; i++) *Y(y, i) = (int)((i * 1000003 + 5) % 1000); return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Following_unsigned_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_unsigned(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t i = 0; !bad && i < n; i++) *Y(y, i) = (int)(i * 1048575 / 2); return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Following_product_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_product(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t i = 0; !bad && i < n; i++) *Y(y, i) = I(i * i); return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
int main(void)
{
    int64_t (*c[])(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t) = {c_large, c_over, c_beside, c_later, c_some, c_total, c_longer, c_unsigned, c_product};
    int64_t (*w[])(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t) = {Following_large_bytes_count_into_room_from_to_, Following_over_bytes_count_into_room_from_to_, Following_beside_bytes_count_into_room_from_to_, Following_later_bytes_count_into_room_from_to_, Following_some_bytes_count_into_room_from_to_, Following_total_bytes_count_into_room_from_to_, Following_longer_bytes_count_into_room_from_to_, Following_unsigned_bytes_count_into_room_from_to_, Following_product_bytes_count_into_room_from_to_};
    int wrong = 0, fit[9] = {0}, not[9] = {0};
    static int x[3100], y[3100], y2[3100];
    static uint8_t bs[3100];
    for (int r = 0; r < 81000; r++) {
        size_t n = any() % (r % 16 < 13 ? 60 : 3000);
        if (any() % 6 == 0) n = 2045 + any() % 8;
        int k = r % 9;
        // the least room there can be, one less and one more, and some that is far off
        size_t to = any() % 6 ? n : any() % (n + 3), from = any() % 3 ? 0 : any() % 4;
        size_t rooms[] = {n, n + 1, n - (n > 0), 256, 255, 257, 133, 16, 15, 2 * n, any() % 3000}, m = rooms[any() % 11];
        if (m > 3000) m = 3000;
        many = n, room = m;
        for (size_t i = 0; i < 3100; i++) { x[i] = (int)(any() % 7) - (any() % 2 ? 3 : 0); bs[i] = (uint8_t)(any() % (r % 3 ? 256 : 90)); y[i] = (int)(any() % 100) - 50; }
        if (any() % 5 == 0) for (size_t i = 0; i < n; i++) x[i] = (int)i + 1;
        if (any() % 60 == 0) y[any() % (m + 1)] = INT32_MAX;
        for (size_t i = 0; i < 3100; i++) y2[i] = y[i];
        if (any() % 60 == 0) from = (size_t)0 - any() % 9;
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
