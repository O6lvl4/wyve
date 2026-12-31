// The loops of carried.wyv as they are. `bad`: a number that does not fit or a place that is not there, and then Wyve has to stop.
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
#define A(a, b) ({ T r_; if (__builtin_add_overflow((T)(a), (T)(b), &r_)) bad = 1; r_; })
#define S(a, b) ({ T r_; if (__builtin_sub_overflow((T)(a), (T)(b), &r_)) bad = 1; r_; })
#define M(a, b) ({ T r_; if (__builtin_mul_overflow((T)(a), (T)(b), &r_)) bad = 1; r_; })
#define AT(p, k) ({ if (i < (k)) bad = 1; bad ? 0 : (p)[i - (k)]; })
#define X(k) AT(xs, k)
#define Y(k) AT(ys, k)
extern size_t Carried_two_into_count_from_(const int32_t *, int32_t *, size_t, size_t);
static size_t w_two(const void *x, void *y, size_t n, size_t from) { return Carried_two_into_count_from_(x, y, n, from); }
static size_t c_two(const void *x, void *y, size_t n, size_t from) { typedef int32_t T; const T *xs = x; T *ys = y; size_t i = 0; (void)xs; (void)from; for (i = 2; !bad && i < n; i++) { T e; e = A(Y(1), Y(2)) % 10007; if (!bad) ys[i] = e; } return i; }
extern size_t Carried_twoAt_into_count_from_(const int32_t *, int32_t *, size_t, size_t);
static size_t w_twoAt(const void *x, void *y, size_t n, size_t from) { return Carried_twoAt_into_count_from_(x, y, n, from); }
static size_t c_twoAt(const void *x, void *y, size_t n, size_t from) { typedef int32_t T; const T *xs = x; T *ys = y; size_t i = 0; (void)xs; (void)from; for (i = from; !bad && i < n; i++) { T e; e = A(S(Y(1), Y(2)), X(0)); if (!bad) ys[i] = e; } return i; }
extern size_t Carried_three_into_count_from_(const int32_t *, int32_t *, size_t, size_t);
static size_t w_three(const void *x, void *y, size_t n, size_t from) { return Carried_three_into_count_from_(x, y, n, from); }
static size_t c_three(const void *x, void *y, size_t n, size_t from) { typedef int32_t T; const T *xs = x; T *ys = y; size_t i = 0; (void)xs; (void)from; for (i = from; !bad && i < n; i++) { T e; e = S(A(Y(3), Y(1)), Y(2)); if (!bad) ys[i] = e; } return i; }
extern size_t Carried_others_into_count_from_(const int32_t *, int32_t *, size_t, size_t);
static size_t w_others(const void *x, void *y, size_t n, size_t from) { return Carried_others_into_count_from_(x, y, n, from); }
static size_t c_others(const void *x, void *y, size_t n, size_t from) { typedef int32_t T; const T *xs = x; T *ys = y; size_t i = 0; (void)xs; (void)from; for (i = from; !bad && i < n; i++) { T e; T t = M(Y(2), 3); e = A(A(t, Y(1)) / 4, X(1)); if (!bad) ys[i] = e; } return i; }
extern size_t Carried_gap_into_count_from_(const int32_t *, int32_t *, size_t, size_t);
static size_t w_gap(const void *x, void *y, size_t n, size_t from) { return Carried_gap_into_count_from_(x, y, n, from); }
static size_t c_gap(const void *x, void *y, size_t n, size_t from) { typedef int32_t T; const T *xs = x; T *ys = y; size_t i = 0; (void)xs; (void)from; for (i = from; !bad && i < n; i++) { T e; e = A(Y(3), Y(1)); if (!bad) ys[i] = e; } return i; }
extern size_t Carried_one_into_count_from_(const int32_t *, int32_t *, size_t, size_t);
static size_t w_one(const void *x, void *y, size_t n, size_t from) { return Carried_one_into_count_from_(x, y, n, from); }
static size_t c_one(const void *x, void *y, size_t n, size_t from) { typedef int32_t T; const T *xs = x; T *ys = y; size_t i = 0; (void)xs; (void)from; for (i = from; !bad && i < n; i++) { T e; e = A(Y(1), X(0)); if (!bad) ys[i] = e; } return i; }
extern size_t Carried_long_into_count_from_(const int64_t *, int64_t *, size_t, size_t);
static size_t w_long(const void *x, void *y, size_t n, size_t from) { return Carried_long_into_count_from_(x, y, n, from); }
static size_t c_long(const void *x, void *y, size_t n, size_t from) { typedef int64_t T; const T *xs = x; T *ys = y; size_t i = 0; (void)xs; (void)from; for (i = from; !bad && i < n; i++) { T e; e = A(Y(1), Y(2)); if (!bad) ys[i] = e; } return i; }
extern size_t Carried_plain_into_count_from_(const uint32_t *, uint32_t *, size_t, size_t);
static size_t w_plain(const void *x, void *y, size_t n, size_t from) { return Carried_plain_into_count_from_(x, y, n, from); }
static size_t c_plain(const void *x, void *y, size_t n, size_t from) { typedef uint32_t T; const T *xs = x; T *ys = y; size_t i = 0; (void)xs; (void)from; for (i = from; !bad && i < n; i++) { T e; e = S(A(Y(1), Y(2)), X(0)); if (!bad) ys[i] = e; } return i; }
extern size_t Carried_bytes_into_count_from_(const uint8_t *, uint8_t *, size_t, size_t);
static size_t w_bytes(const void *x, void *y, size_t n, size_t from) { return Carried_bytes_into_count_from_(x, y, n, from); }
static size_t c_bytes(const void *x, void *y, size_t n, size_t from) { typedef uint8_t T; const T *xs = x; T *ys = y; size_t i = 0; (void)xs; (void)from; for (i = from; !bad && i < n; i++) { T e; { int f = (int)Y(1) + (int)Y(2) - 3; if (f < 0 || f > 255) bad = 1; e = (T)f; } if (!bad) ys[i] = e; } return i; }
extern size_t Carried_real_into_count_from_(const double *, double *, size_t, size_t);
static size_t w_real(const void *x, void *y, size_t n, size_t from) { return Carried_real_into_count_from_(x, y, n, from); }
static size_t c_real(const void *x, void *y, size_t n, size_t from) { typedef double T; const T *xs = x; T *ys = y; size_t i = 0; (void)xs; (void)from; for (i = from; !bad && i < n; i++) { T e; e = Y(1) * 0.5 + Y(2) * 0.25 + X(0); if (!bad) ys[i] = e; } return i; }
extern size_t Carried_beside_into_count_from_(const int32_t *, int32_t *, size_t, size_t);
static size_t w_beside(const void *x, void *y, size_t n, size_t from) { return Carried_beside_into_count_from_(x, y, n, from); }
static size_t c_beside(const void *x, void *y, size_t n, size_t from) { typedef int32_t T; const T *xs = x; T *ys = y; size_t i = 0; (void)xs; (void)from; for (i = from; !bad && i < n; i++) { T e; e = A(A(Y(1), Y(2)), Y(0)); if (!bad) ys[i] = e; } return i; }
int main(void)
{
    static const struct { size_t (*c)(const void *, void *, size_t, size_t), (*w)(const void *, void *, size_t, size_t); int size, kind; } all[] = {{c_two, w_two, 4, 0}, {c_twoAt, w_twoAt, 4, 0}, {c_three, w_three, 4, 0}, {c_others, w_others, 4, 0}, {c_gap, w_gap, 4, 0}, {c_one, w_one, 4, 0}, {c_long, w_long, 8, 1}, {c_plain, w_plain, 4, 2}, {c_bytes, w_bytes, 1, 3}, {c_real, w_real, 8, 4}, {c_beside, w_beside, 4, 0}};
    enum { KINDS = 11 };
    int wrong = 0, enough = 1, fit[KINDS] = {0}, not[KINDS] = {0};
    for (int r = 0; r < 44000; r++) {
        int k = r % KINDS, size = all[k].size;
        static uint64_t a[300], b[300];
        size_t n = any() % 40, from = any() % 8 ? 2 + any() % 3 : any() % 2;
        for (int i = 0; i < 300; i++) {
            int64_t v = any() % 21 - 10 * (all[k].kind != 2);
            if (any() % 400 == 0) v = all[k].kind == 1 ? INT64_MAX - any() % 9 : INT32_MAX - any() % 9;
            switch (all[k].kind) {
            case 1: ((int64_t *)a)[i] = v; break;
            case 3: ((uint8_t *)a)[i] = (uint8_t)(any() % 5); break;
            case 4: ((double *)a)[i] = (double)v / 8; break;
            default: ((int32_t *)a)[i] = (int32_t)(all[k].kind == 2 && i >= 100 ? v % 9 + 9 : v);
            }
        }
        memcpy(b, a, sizeof a);
        // what is read besides may be what is stored, a little before or after it
        size_t y = 120, x = any() % 3 ? 0 : 112 + any() % 16;
        char *p = (char *)a, *q = (char *)b;
        bad = 0;
        size_t s = all[k].c(p + x * size, p + y * size, n, from);
        if (bad) {
            if (++not[k] <= 60 && !STOPS(all[k].w(q + x * size, q + y * size, n, from))) { wrong++; printf("kind %d, %zu: does not stop\n", k, n); }
        } else {
            fit[k]++;
            size_t t = all[k].w(q + x * size, q + y * size, n, from);
            if (s != t || memcmp(a, b, sizeof a)) { wrong++; printf("kind %d, %zu from %zu, x at %zu: not the same\n", k, n, from, x); }
        }
    }
    for (int k = 0; k < KINDS; k++) if (fit[k] < 100 || k > 0 && not[k] < 20) { enough = 0; fprintf(stderr, "kind %d: %d fit and %d not\n", k, fit[k], not[k]); }
    printf("%d wrong, %s\n", wrong, enough ? "enough of both" : "too few");
    return wrong != 0;
}
