// The loops of written_out.wyv as they are. `bad`: a place that is not there, or a number that does not fit, and then Wyve has to stop.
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
extern int64_t Written_columns_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_columns(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t c = 0; !bad && c < to; c++) { int t = 0; for (size_t q = 0; !bad && q < 6; q++) t = add(t, P(x, q * from + c)); *Y(y, c) = t; } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Written_triples_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_triples(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t c = 0; !bad && c < to; c++) { int t = 0; for (size_t q = 0; !bad && q < 3; q++) t = add(t, P(x, c * 3 + q)); *Y(y, c) = t; } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Written_sum_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_sum(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t c = 0; !bad && c < to; c++) for (size_t q = 0; !bad && q < 4; q++) s = add(s, P(x, c * 4 + q)); return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Written_blur_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_blur(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t c = 0; !bad && up(c, 5) <= to; c++) { int t = 0; for (size_t q = 0; !bad && q < 5; q++) t = add(t, P(x, c + q)); *Y(y, c) = t; } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Written_ahead_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_ahead(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t c = from; !bad && up(c, 3) <= to; c++) if (!bad) *Y(y, c) = add(P(x, c), P(x, c + 2)); return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Written_most_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_most(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t c = 0; !bad && c < to; c++) { int t = 0; for (size_t q = 1; !bad && q < 8; q++) if (P(x, q * from + c) > t) t = P(x, q * from + c); *Y(y, c) = t; r += (size_t)t; } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Written_inPlace_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_inPlace(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t c = 0; !bad && c + 3 <= m; c++) { int t = 0; for (size_t q = 0; !bad && q < 3; q++) t = add(t, Q(y, c + q)); *Y(y, c + 1) = t / 3; } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Written_after_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_after(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; size_t z = 0; for (size_t c = 0; !bad && c < to; c++) { int t = 1; for (z = 0; !bad && z < 4; z++) t = add(t, P(x, z * from + c)); *Y(y, c) = t; } r = z; return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
int main(void)
{
    int64_t (*c[])(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t) = {c_columns, c_triples, c_sum, c_blur, c_ahead, c_most, c_inPlace, c_after};
    int64_t (*w[])(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t) = {Written_columns_bytes_count_into_room_from_to_, Written_triples_bytes_count_into_room_from_to_, Written_sum_bytes_count_into_room_from_to_, Written_blur_bytes_count_into_room_from_to_, Written_ahead_bytes_count_into_room_from_to_, Written_most_bytes_count_into_room_from_to_, Written_inPlace_bytes_count_into_room_from_to_, Written_after_bytes_count_into_room_from_to_};
    int wrong = 0, fit[8] = {0}, not[8] = {0};
    static int x[3100], y[3100], y2[3100];
    static uint8_t bs[3100];
    for (int r = 0; r < 72000; r++) {
        size_t n = any() % (r % 16 < 13 ? 60 : 3000);
        if (any() % 6 == 0) n = 2045 + any() % 8;
        int k = r % 8;
        // the least room there can be, one less and one more, and some that is far off
size_t wide = any() % 5 ? n / 8 : n / (3 + any() % 4), from = k == 4 ? any() % 4 : wide, to = k == 3 || k == 4 ? n : k == 1 ? n / 3 : k == 2 ? n / 4 : wide;
        if (any() % 8 == 0) to += any() % 3;
        size_t rooms[] = {n, n + 1, n - (n > 0), 256, 255, 257, 133, 16, 15, 2 * n, any() % 3000}, m = rooms[any() % 11];
        if (m > 3000) m = 3000;
        many = n, room = m;
        for (size_t i = 0; i < 3100; i++) { x[i] = (int)(any() % 7) - (any() % 2 ? 3 : 0); bs[i] = (uint8_t)(any() % (r % 3 ? 256 : 90)); y[i] = (int)(any() % 100) - 50; }
        if (any() % 5 == 0) for (size_t i = 0; i < n; i++) x[i] = (int)i + 1;
        if (any() % 60 == 0) y[any() % (m + 1)] = INT32_MAX;
        if (any() % 5 == 0) for (int q = 0; q < 6; q++) x[any() % (n + 1)] = any() % 2 ? INT32_MAX - (int)(any() % 9) : INT32_MIN + (int)(any() % 9);
        // near what still fits, for some at once
        if (any() % 4 == 0) for (size_t i = 0; i < n; i++) x[i] = (int)(any() % 1000) + (k == 4 ? 1073741323 : k == 1 ? 715827382 - 500 : k == 3 ? 429496729 - 800 : 357913941 - 800);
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
    for (int k = 0; k < 8; k++) enough = enough && fit[k] > 500 && not[k] >= 60;
    if (!enough) for (int k = 0; k < 8; k++) fprintf(stderr, "%d: %d %d\n", k, fit[k], not[k]);
    printf("%d wrong, %s\n", wrong, enough ? "enough of both" : "too few");
    return wrong != 0;
}
