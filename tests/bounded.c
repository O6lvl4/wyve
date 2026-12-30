// The loops of bounded.wyv as they are. `bad`: a place that is not there, or a number that does not fit, and then Wyve has to stop.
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
static size_t room;
static int *Y(int *y, size_t k) { static int none; if (k >= room) bad = 1; if (bad) { none = 0; return &none; } return y + k; }
#define Q(y, k) (*Y(y, k))
static size_t up(size_t a, size_t b) { size_t r; if (__builtin_add_overflow(a, b, &r)) bad = 1; return r; }
extern int64_t Bounded_tally_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_tally(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t i = 0; !bad && i < n; i++) { int e = add(Q(y, bs[i]), 1); *Y(y, bs[i]) = e; } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Bounded_tallyTo_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_tallyTo(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t i = from; !bad && i < to; i++) { size_t k = P(x, i) > 0 ? 3 : 200; int e = add(Q(y, k), P(x, i)); *Y(y, k) = e; } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Bounded_shift_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_shift(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t i = 0; !bad && i < n; i++) { size_t k = bs[i] / 2 + 5; int e = P(x, i); *Y(y, k) = e; } return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Bounded_table_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_table(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; for (size_t i = 0; !bad && i < n; i++) s = add(s, Q(y, bs[i] % 16)); return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Bounded_distinct_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_distinct(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; size_t j = 1; for (size_t i = 1; !bad && i < n; i++) if (P(x, i) != P(x, i - 1)) { int e = P(x, i); *Y(y, j) = e; j = up(j, 1); } r = j; return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Bounded_kept_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_kept(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; size_t j = from; for (size_t i = 0; !bad && i < to; i++) if (P(x, i) > 0) { int e = P(x, i); *Y(y, j) = e; j = up(j, 1); } r = j; return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Bounded_after_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_after(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; size_t j = from; for (size_t i = 0; !bad && i < to; i++) if (P(x, i) > 0) { j = up(j, 1); int e = P(x, i); *Y(y, j) = e; } r = j; return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Bounded_twice_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_twice(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; size_t j = 0; for (size_t i = 0; !bad && i < to; i++) { if (P(x, i) > 0) { int e = P(x, i); *Y(y, j) = e; j = up(j, 1); } if (P(x, i) % 2 == 0) { int e = take(0, P(x, i)); *Y(y, j) = e; j = up(j, 1); } } r = j; return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Bounded_sides_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_sides(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; size_t j = 0, k = 0; for (size_t i = 0; !bad && i < to; i++) { if (P(x, i) > 0) { s = add(s, Q(y, j)); j = up(j, 1); } else { s = take(s, Q(y, k)); k = up(k, 2); } } r = j * 5000 + k; return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
extern int64_t Bounded_merged_bytes_count_into_room_from_to_(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t);
static int64_t c_merged(int *x, const uint8_t *bs, size_t n, int *y, size_t m, size_t from, size_t to) { int s = 0; size_t r = 0; size_t j = 0; for (size_t i = 0; !bad && i < to; i++) { if (Q(y, j) < P(x, i)) j = up(j, 1); s = add(s, (int)j); } r = j; return (int64_t)s * 100000 + (int64_t)(r % 1000003); }
int main(void)
{
    int64_t (*c[])(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t) = {c_tally, c_tallyTo, c_shift, c_table, c_distinct, c_kept, c_after, c_twice, c_sides, c_merged};
    int64_t (*w[])(int *, const uint8_t *, size_t, int *, size_t, size_t, size_t) = {Bounded_tally_bytes_count_into_room_from_to_, Bounded_tallyTo_bytes_count_into_room_from_to_, Bounded_shift_bytes_count_into_room_from_to_, Bounded_table_bytes_count_into_room_from_to_, Bounded_distinct_bytes_count_into_room_from_to_, Bounded_kept_bytes_count_into_room_from_to_, Bounded_after_bytes_count_into_room_from_to_, Bounded_twice_bytes_count_into_room_from_to_, Bounded_sides_bytes_count_into_room_from_to_, Bounded_merged_bytes_count_into_room_from_to_};
    int wrong = 0, fit[10] = {0}, not[10] = {0};
    static int x[3100], y[3100], y2[3100];
    static uint8_t bs[3100];
    for (int r = 0; r < 90000; r++) {
        size_t n = any() % (r % 16 < 13 ? 60 : 3000);
        int k = r % 10;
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
    for (int k = 0; k < 10; k++) enough = enough && fit[k] > 500 && not[k] >= 60;
    if (!enough) for (int k = 0; k < 10; k++) fprintf(stderr, "%d: %d %d\n", k, fit[k], not[k]);
    printf("%d wrong, %s\n", wrong, enough ? "enough of both" : "too few");
    return wrong != 0;
}
