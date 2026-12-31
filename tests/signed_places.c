// The loops of signed_places.wyv as they are. `bad`: a number that does not fit or a place that is not there, and then Wyve has to stop.
#include <signal.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>
static int bad;
static uint64_t seed = 88172645463325252u;
static uint32_t any(void) { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return (uint32_t)(seed >> 16); }
// so that no system keeps a record of each crash
static void stopped(int how) { (void)how; _exit(3); }
#define STOPS(call) ({ fflush(stdout); pid_t p = fork(); if (p == 0) { signal(SIGTRAP, stopped); signal(SIGILL, stopped); call; _exit(0); } int how; waitpid(p, &how, 0); WIFEXITED(how) && WEXITSTATUS(how) == 3; })
#define A(a, b) ({ T r_; if (__builtin_add_overflow((T)(a), (T)(b), &r_)) bad = 1; r_; })
#define S(a, b) ({ T r_; if (__builtin_sub_overflow((T)(a), (T)(b), &r_)) bad = 1; r_; })
#define M(a, b) ({ T r_; if (__builtin_mul_overflow((T)(a), (T)(b), &r_)) bad = 1; r_; })
// where `p` is
static int64_t place(int which, int64_t v)
{
    switch (which) {
    case 0: { typedef int32_t T; T x = (T)v; return (int64_t)(x); }
    case 1: { typedef int32_t T; T x = (T)v; return (int64_t)(A(x, 1000)); }
    case 2: { typedef int32_t T; T x = (T)v; return (int64_t)(A(2147483647, x)); }
    case 3: { typedef int32_t T; T x = (T)v; return (int64_t)(A(x, 1000) / 128); }
    case 4: { typedef int32_t T; T x = (T)v; return (int64_t)(A(x, 2147483647) / 1); }
    case 5: { typedef int32_t T; T x = (T)v; return (int64_t)(A(x, 2147483000) / 2147483647); }
    case 6: { typedef int32_t T; T x = (T)v; return (int64_t)(A(x, 5) / 2147483640); }
    case 7: { typedef int32_t T; T x = (T)v; return (int64_t)(A(x, 7000) >> 9); }
    case 8: { typedef int32_t T; T x = (T)v; return (int64_t)(A(x, 2147483647) >> 31); }
    case 9: { typedef int32_t T; T x = (T)v; return (int64_t)(S(x, 1000)); }
    case 10: { typedef int32_t T; T x = (T)v; return (int64_t)(S(x, 1000) / 8); }
    case 11: { typedef int32_t T; T x = (T)v; return (int64_t)(A(M(x, 3), 1)); }
    case 12: { typedef int32_t T; T x = (T)v; return (int64_t)(A(A(x, 7), 9)); }
    case 13: { typedef int32_t T; T x = (T)v; return (int64_t)(A(x, -50)); }
    case 14: { typedef int32_t T; T x = (T)v; return (int64_t)(A(x, 100) / -3); }
    case 15: { typedef int32_t T; T x = (T)v; return (int64_t)(A(x, 300) / 4); }
    case 16: { typedef int64_t T; T x = (T)v; return (int64_t)(A(x, 1000)); }
    case 17: { typedef int64_t T; T x = (T)v; return (int64_t)(A(x, 1000) / 64); }
    case 18: { typedef int64_t T; T x = (T)v; return (int64_t)(A(x, INT64_MAX) >> 62); }
    case 19: { typedef int64_t T; T x = (T)v; return (int64_t)(x); }
    }
    return 0;
}
extern int32_t Places_plain_count_into_room_(const int32_t *, size_t, int32_t *, size_t);
static int32_t w_plain(const void *x, size_t n, void *y, size_t m) { return Places_plain_count_into_room_(x, n, y, m); }
extern int32_t Places_sum_count_into_room_(const int32_t *, size_t, int32_t *, size_t);
static int32_t w_sum(const void *x, size_t n, void *y, size_t m) { return Places_sum_count_into_room_(x, n, y, m); }
extern int32_t Places_before_count_into_room_(const int32_t *, size_t, int32_t *, size_t);
static int32_t w_before(const void *x, size_t n, void *y, size_t m) { return Places_before_count_into_room_(x, n, y, m); }
extern int32_t Places_parts_count_into_room_(const int32_t *, size_t, int32_t *, size_t);
static int32_t w_parts(const void *x, size_t n, void *y, size_t m) { return Places_parts_count_into_room_(x, n, y, m); }
extern int32_t Places_ones_count_into_room_(const int32_t *, size_t, int32_t *, size_t);
static int32_t w_ones(const void *x, size_t n, void *y, size_t m) { return Places_ones_count_into_room_(x, n, y, m); }
extern int32_t Places_wide_count_into_room_(const int32_t *, size_t, int32_t *, size_t);
static int32_t w_wide(const void *x, size_t n, void *y, size_t m) { return Places_wide_count_into_room_(x, n, y, m); }
extern int32_t Places_edge_count_into_room_(const int32_t *, size_t, int32_t *, size_t);
static int32_t w_edge(const void *x, size_t n, void *y, size_t m) { return Places_edge_count_into_room_(x, n, y, m); }
extern int32_t Places_shifted_count_into_room_(const int32_t *, size_t, int32_t *, size_t);
static int32_t w_shifted(const void *x, size_t n, void *y, size_t m) { return Places_shifted_count_into_room_(x, n, y, m); }
extern int32_t Places_far_count_into_room_(const int32_t *, size_t, int32_t *, size_t);
static int32_t w_far(const void *x, size_t n, void *y, size_t m) { return Places_far_count_into_room_(x, n, y, m); }
extern int32_t Places_less_count_into_room_(const int32_t *, size_t, int32_t *, size_t);
static int32_t w_less(const void *x, size_t n, void *y, size_t m) { return Places_less_count_into_room_(x, n, y, m); }
extern int32_t Places_lessParts_count_into_room_(const int32_t *, size_t, int32_t *, size_t);
static int32_t w_lessParts(const void *x, size_t n, void *y, size_t m) { return Places_lessParts_count_into_room_(x, n, y, m); }
extern int32_t Places_times_count_into_room_(const int32_t *, size_t, int32_t *, size_t);
static int32_t w_times(const void *x, size_t n, void *y, size_t m) { return Places_times_count_into_room_(x, n, y, m); }
extern int32_t Places_two_count_into_room_(const int32_t *, size_t, int32_t *, size_t);
static int32_t w_two(const void *x, size_t n, void *y, size_t m) { return Places_two_count_into_room_(x, n, y, m); }
extern int32_t Places_negative_count_into_room_(const int32_t *, size_t, int32_t *, size_t);
static int32_t w_negative(const void *x, size_t n, void *y, size_t m) { return Places_negative_count_into_room_(x, n, y, m); }
extern int32_t Places_byMinus_count_into_room_(const int32_t *, size_t, int32_t *, size_t);
static int32_t w_byMinus(const void *x, size_t n, void *y, size_t m) { return Places_byMinus_count_into_room_(x, n, y, m); }
extern int32_t Places_bytes_count_into_room_(const int32_t *, size_t, uint8_t *, size_t);
static int32_t w_bytes(const void *x, size_t n, void *y, size_t m) { return Places_bytes_count_into_room_(x, n, y, m); }
extern int32_t Places_long_count_into_room_(const int64_t *, size_t, int32_t *, size_t);
static int32_t w_long(const void *x, size_t n, void *y, size_t m) { return Places_long_count_into_room_(x, n, y, m); }
extern int32_t Places_longParts_count_into_room_(const int64_t *, size_t, int32_t *, size_t);
static int32_t w_longParts(const void *x, size_t n, void *y, size_t m) { return Places_longParts_count_into_room_(x, n, y, m); }
extern int32_t Places_longFar_count_into_room_(const int64_t *, size_t, int32_t *, size_t);
static int32_t w_longFar(const void *x, size_t n, void *y, size_t m) { return Places_longFar_count_into_room_(x, n, y, m); }
extern int32_t Places_longPlain_count_into_room_(const int64_t *, size_t, uint8_t *, size_t);
static int32_t w_longPlain(const void *x, size_t n, void *y, size_t m) { return Places_longPlain_count_into_room_(x, n, y, m); }
int main(void)
{
    static const struct { int32_t (*w)(const void *, size_t, void *, size_t); int wide, byte; } all[] = {{w_plain, 0, 0}, {w_sum, 0, 0}, {w_before, 0, 0}, {w_parts, 0, 0}, {w_ones, 0, 0}, {w_wide, 0, 0}, {w_edge, 0, 0}, {w_shifted, 0, 0}, {w_far, 0, 0}, {w_less, 0, 0}, {w_lessParts, 0, 0}, {w_times, 0, 0}, {w_two, 0, 0}, {w_negative, 0, 0}, {w_byMinus, 0, 0}, {w_bytes, 0, 1}, {w_long, 1, 0}, {w_longParts, 1, 0}, {w_longFar, 1, 0}, {w_longPlain, 1, 1}};
    enum { KINDS = 20 };
    int wrong = 0, enough = 1, fit[KINDS] = {0}, not[KINDS] = {0};
    for (int r = 0; r < 60000; r++) {
        int k = r % KINDS;
        static int64_t good[4000], x[64];
        static int32_t y[64], y2[64];
        size_t n = any() % 24, m = any() % 60;
        // numbers that say a place that is there: looked for near 0, and near both ends
        int64_t least = all[k].wide ? INT64_MIN : INT32_MIN, most = all[k].wide ? INT64_MAX : INT32_MAX;
        size_t many = 0;
        for (int64_t j = 0; j < 4000; j++) {
            int64_t v = j < 3000 ? (j - 1500) * (1 + (int64_t)(any() % 3) * 9) : j < 3500 ? least + (j - 3000) : most - (j - 3500);
            if (j % 7 == 0) v = -(j < 2000 ? 0 : most) + j % 50;
            bad = 0;
            int64_t p = place(k, v);
            if (!bad && p >= 0 && (uint64_t)p < m) good[many++] = v;
        }
        if (many == 0) n = 0;
        for (size_t i = 0; i < n; i++) x[i] = good[any() % many];
        if (n > 0 && any() % 2) {
            const int64_t near[] = {least, least + 1, most, most - 1, 0, -1, 1, most - 999, most - 1000, most - 1001, -1000, -1001, -999, least + 999, least + 1000, least + 1001, most / 2, least / 2, 1 << 30};
            x[any() % n] = near[any() % (sizeof near / sizeof *near)];
        }
        int32_t narrow[64];
        for (size_t i = 0; i < n; i++) narrow[i] = (int32_t)x[i];
        for (int i = 0; i < 64; i++) y[i] = y2[i] = (int32_t)any();
        uint8_t *b = (uint8_t *)y;
        int32_t s = 0;
        bad = 0;
        for (size_t i = 0; !bad && i < n; i++) {
            int64_t p = place(k, x[i]);
            if (bad || p < 0 || (uint64_t)p >= m) { bad = 1; break; }
            s ^= all[k].byte ? b[p] : y[p];
            if (all[k].byte) b[p] = (uint8_t)(i % 100); else y[p] = (int32_t)(i % 100);
        }
        const void *from = all[k].wide ? (const void *)x : (const void *)narrow;
        if (bad) {
            if (++not[k] <= 80 && !STOPS(all[k].w(from, n, y2, m))) { wrong++; printf("kind %d, %zu: does not stop\n", k, n); }
        } else {
            fit[k]++;
            int32_t t = all[k].w(from, n, y2, m);
            if (s != t || memcmp(y, y2, sizeof y)) { wrong++; printf("kind %d, %zu: not the same\n", k, n); }
        }
    }
    for (int k = 0; k < KINDS; k++) if (fit[k] < 100 || not[k] < 20) { enough = 0; fprintf(stderr, "kind %d: %d fit and %d not\n", k, fit[k], not[k]); }
    printf("%d wrong, %s\n", wrong, enough ? "enough of both" : "too few");
    return wrong != 0;
}
