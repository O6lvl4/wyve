// The loops of sized_long.wyv as they are. `bad`: a place that is not there, or a number that does not fit, and then Wyve has to stop.
#include <signal.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/wait.h>
#include <unistd.h>
static long bad;
static uint64_t seed = 88172645463325252u;
static uint32_t any(void) { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return (uint32_t)(seed >> 16); }
// so that no system keeps a record of each crash
static void stopped(int how) { (void)how; _exit(3); }
#define STOPS(call) ({ fflush(stdout); pid_t p = fork(); if (p == 0) { signal(SIGTRAP, stopped); signal(SIGILL, stopped); call; _exit(0); } int how; waitpid(p, &how, 0); WIFEXITED(how) && WEXITSTATUS(how) == 3; })
static size_t many;
static size_t sub(size_t a, size_t b) { if (a < b) { bad = 1; return 0; } return a - b; }
static long *at(long *x, size_t k) { static long none; if (k >= many) bad = 1; if (bad) { none = 0; return &none; } return x + k; }
static long add(long a, long b) { long r; if (__builtin_add_overflow(a, b, &r)) bad = 1; return r; }
static long take(long a, long b) { long r; if (__builtin_sub_overflow(a, b, &r)) bad = 1; return r; }
static long mul(long a, long b) { long r; if (__builtin_mul_overflow(a, b, &r)) bad = 1; return r; }
#define P(x, k) (*at(x, k))
static long I(uint64_t v) { if (v > INT32_MAX) bad = 1; return bad ? 0 : (long)v; }
static size_t up(size_t a, size_t b) { size_t r; if (__builtin_add_overflow(a, b, &r)) bad = 1; return r; }
static size_t room;
static long *Y(long *y, size_t k) { static long none; if (k >= room) bad = 1; if (bad) { none = 0; return &none; } return y + k; }
#define Q(y, k) (*Y(y, k))
extern int64_t Long_product_bytes_count_into_room_from_to_(long *, const uint8_t *, size_t, long *, size_t, size_t, size_t);
static int64_t c_product(long *x, const uint8_t *bs, size_t n, long *y, size_t m, size_t from, size_t to) { long s = 0; size_t r = 0; for (size_t a = 0; !bad && a < from; a++) { for (size_t b = 0; !bad && b < from; b++) { long t = 0; for (size_t q = 0; !bad && q < from; q++) { t = add(t, mul(P(x, a * from + q), P(x, q * from + b))); } *Y(y, a * from + b) = t; } } return s + (int64_t)(r % 1000003); }
extern int64_t Long_beside_bytes_count_into_room_from_to_(long *, const uint8_t *, size_t, long *, size_t, size_t, size_t);
static int64_t c_beside(long *x, const uint8_t *bs, size_t n, long *y, size_t m, size_t from, size_t to) { long s = 0; size_t r = 0; for (size_t a = 1; !bad && a + 1 < n; a++) { long e = add(take(P(x, a - 1), mul(2, P(x, a))), P(x, a + 1)); *Y(y, a) = e; } return s + (int64_t)(r % 1000003); }
extern int64_t Long_total_bytes_count_into_room_from_to_(long *, const uint8_t *, size_t, long *, size_t, size_t, size_t);
static int64_t c_total(long *x, const uint8_t *bs, size_t n, long *y, size_t m, size_t from, size_t to) { long s = 0; size_t r = 0; s = 7; for (size_t a = 0; !bad && a < to; a++) { for (size_t b = 0; !bad && b < from; b++) { s = add(s, mul(P(x, a * from + b), P(x, b))); } } return s + (int64_t)(r % 1000003); }
extern int64_t Long_columns_bytes_count_into_room_from_to_(long *, const uint8_t *, size_t, long *, size_t, size_t, size_t);
static int64_t c_columns(long *x, const uint8_t *bs, size_t n, long *y, size_t m, size_t from, size_t to) { long s = 0; size_t r = 0; for (size_t b = 0; !bad && b < from; b++) { long t = 0; for (size_t a = 0; !bad && a < to; a++) { long e = P(x, a * from + b); if (e > 0) t = add(t, mul(e, 3)); else t = take(t, e); } *Y(y, b) = t; } return s + (int64_t)(r % 1000003); }
extern int64_t Long_times_bytes_count_into_room_from_to_(long *, const uint8_t *, size_t, long *, size_t, size_t, size_t);
static int64_t c_times(long *x, const uint8_t *bs, size_t n, long *y, size_t m, size_t from, size_t to) { long s = 0; size_t r = 0; for (size_t a = 0; !bad && a < n; a++) *Y(y, a) = mul(P(x, a), 5); return s + (int64_t)(r % 1000003); }
extern int64_t Long_below_bytes_count_into_room_from_to_(long *, const uint8_t *, size_t, long *, size_t, size_t, size_t);
static int64_t c_below(long *x, const uint8_t *bs, size_t n, long *y, size_t m, size_t from, size_t to) { long s = 0; size_t r = 0; for (size_t a = 0; !bad && a < n; a++) *Y(y, a) = mul(P(x, a), -3); return s + (int64_t)(r % 1000003); }
int main(void)
{
    int64_t (*c[])(long *, const uint8_t *, size_t, long *, size_t, size_t, size_t) = {c_product, c_beside, c_total, c_columns, c_times, c_below};
    int64_t (*w[])(long *, const uint8_t *, size_t, long *, size_t, size_t, size_t) = {Long_product_bytes_count_into_room_from_to_, Long_beside_bytes_count_into_room_from_to_, Long_total_bytes_count_into_room_from_to_, Long_columns_bytes_count_into_room_from_to_, Long_times_bytes_count_into_room_from_to_, Long_below_bytes_count_into_room_from_to_};
    int wrong = 0, fit[6] = {0}, not[6] = {0};
    for (long r = 0; r < 54000; r++) {
        long k = r % 6;
        size_t from = any() % 24, to = any() % 24, n = from * to;
        if (k == 0) n = from * from;
        if (k == 1 || k > 3) n = any() % 300;
        if (n > 0 && any() % 24 == 0) n--;
        size_t m = k == 3 ? from : n;
        if (m > 0 && any() % 24 == 0) m--;
        // what is written lies far from what is read, or may lie in it
        static long one[4000], two[4000];
        size_t far = any() % 6 ? 1500 : any() % 700;
        long *x = one, *y = one + far;
        const uint8_t *bs = (const uint8_t *)one;
        many = n, room = m;
        // so large that all of it together just fits, or just does not
        size_t much = k == 0 ? from : k == 1 ? 4 : k == 2 ? n : k == 3 ? 3 * to : k == 4 ? 5 : 3;
        double most = 9223372036854775807.0 / (much ? much : 1);
        if (k == 0 || k == 2) { double q = 1; for (long b = 1L << 31; b > 0; b /= 2) if ((q + b) * (q + b) <= most) q += b; most = q; }
        long way = any() % 5, near = most < 9e18 ? (long)most : 9000000000000000000;
        for (size_t i = 0; i < 4000; i++) one[i] = way == 0 ? (long)(any() % 100) - 50 : way == 1 ? near - (long)(any() % 3) : way == 2 ? (any() % 2 ? near : -near) : way == 3 ? near / 2 + (long)(any() % (near / 2 + 1)) : near + (long)(any() % 4096) - 2048;
        if (any() % 8 == 0) one[any() % (n + 1)] = any() % 2 ? INT64_MAX : INT64_MIN;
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
    for (long k = 0; k < 6; k++) enough = enough && fit[k] > 500 && not[k] >= 60;
    if (!enough) for (long k = 0; k < 6; k++) fprintf(stderr, "%d: %d %d\n", k, fit[k], not[k]);
    printf("%d wrong, %s\n", wrong, enough ? "enough of both" : "too few");
    return wrong != 0;
}
