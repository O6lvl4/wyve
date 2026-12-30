// The loops of known_ranges.wyv as they are. `bad`: a place that is not there, or a number that does not fit, and then Wyve has to stop.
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
extern int64_t Ranges_gray_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_gray(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t i = 0; !bad && i < n / 3; i++) *Y(y, i) = (bs[i * 3] * 77 + bs[i * 3 + 1] * 150 + bs[i * 3 + 2] * 29) / 256; return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Ranges_edge_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_edge(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t i = 0; !bad && i < n; i++) { if (bs[i] == 255) bad = 1; *Y(y, i) = bs[i] + 1; } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Ranges_low_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_low(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t i = 0; !bad && i < n; i++) { int e = bs[i] * 2 - 1; if (e < 0 || e > 255) bad = 1; *Y(y, i) = e / 2; } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Ranges_rest_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_rest(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t i = 0; !bad && i < n; i++) { int e = P(x, i) % 7; s = add(s, e * e); *Y(y, i) = e + 6; } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Ranges_ones_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_ones(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; s = 2147483647 - (int)to * 8; for (size_t i = 0; !bad && i < n; i++) { uint32_t v = bs[i] * 65537u; while (v) { v &= v - 1; s = add(s, 1); } } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Ranges_shifts_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_shifts(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; s = 2147483647 - (int)to * 8; for (size_t i = 0; !bad && i < n; i++) { uint32_t v = bs[i] * 65537u; while (v) { s = add(s, (int)(v & 1)); v >>= 1; } } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Ranges_asked_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_asked(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t i = 0; !bad && i < n; i++) { *Y(y, i) = 8 * __builtin_popcount(bs[i]); } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
int main(void)
{
    int64_t (*c[])(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t) = {c_gray, c_edge, c_low, c_rest, c_ones, c_shifts, c_asked};
    int64_t (*w[])(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t) = {Ranges_gray_bytes_count_into_room_from_to_, Ranges_edge_bytes_count_into_room_from_to_, Ranges_low_bytes_count_into_room_from_to_, Ranges_rest_bytes_count_into_room_from_to_, Ranges_ones_bytes_count_into_room_from_to_, Ranges_shifts_bytes_count_into_room_from_to_, Ranges_asked_bytes_count_into_room_from_to_};
    int wrong = 0, fit[7] = {0}, not[7] = {0};
    static int x[3100], y[3100], y2[3100];
    static uint8_t bs[3100];
    for (int r = 0; r < 63000; r++) {
        size_t n = any() % (r % 16 < 13 ? 60 : 3000);
        if (any() % 6 == 0) n = 2045 + any() % 8;
        int k = r % 7;
        // the least room there can be, one less and one more, and some that is far off
        size_t to = any() % 6 ? n : any() % (n + 3), from = any() % 3 ? 0 : any() % 4;
        size_t rooms[] = {n, n + 1, n - (n > 0), 256, 255, 257, 133, 16, 15, 2 * n, any() % 3000}, m = rooms[any() % 11];
        if (m > 3000) m = 3000;
        many = n, room = m;
        for (size_t i = 0; i < 3100; i++) { x[i] = (int)(any() % 7) - (any() % 2 ? 3 : 0); bs[i] = (uint8_t)(r % 4 == 0 ? any() % 256 : 1 + any() % 127); y[i] = (int)(any() % 100) - 50; }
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
    for (int k = 0; k < 7; k++) enough = enough && fit[k] > 500 && not[k] >= 60;
    if (!enough) for (int k = 0; k < 7; k++) fprintf(stderr, "%d: %d %d\n", k, fit[k], not[k]);
    printf("%d wrong, %s\n", wrong, enough ? "enough of both" : "too few");
    return wrong != 0;
}
