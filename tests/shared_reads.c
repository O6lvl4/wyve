// The loops of shared_reads.wyv in 128 bits. A step that does not fit has to stop Wyve, and so has a place that is not there.
#include <signal.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/wait.h>
#include <unistd.h>
typedef __int128 W;
extern void Shared_curve_into_count_of_(const int64_t *, int64_t *, size_t, size_t);
extern void Shared_step_into_count_of_(const int *, int *, size_t, size_t);
extern void Shared_three_into_count_of_(const int *, int *, size_t, size_t);
extern void Shared_wide_into_count_of_(const int *, int *, size_t, size_t);
extern void Shared_back_into_count_of_(const int64_t *, int64_t *, size_t, size_t);
extern void Shared_words_into_count_of_(const uint32_t *, uint32_t *, size_t, size_t);
extern void Shared_far_into_count_of_(const int *, int *, size_t, size_t);
extern void Shared_twice_into_count_of_(const int64_t *, int64_t *, size_t, size_t);
extern void Shared_rows_into_count_row_of_(const int *, int *, size_t, size_t, size_t);
extern void Shared_around_into_count_row_of_(const int *, int *, size_t, size_t, size_t);
extern void Shared_both_with_into_count_of_(const int *, const int *, int *, size_t, size_t);
extern void Shared_own_count_(int *, size_t);
static uint64_t seed = 88172645463325252u;
static uint64_t any(void) { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return seed; }
static void stopped(int how) { (void)how; _exit(3); }
#define STOPS(call) ({ fflush(stdout); pid_t p = fork(); if (p == 0) { signal(SIGTRAP, stopped); signal(SIGILL, stopped); call; _exit(0); } int how; waitpid(p, &how, 0); WIFEXITED(how) && WEXITSTATUS(how) == 3; })
enum { PAGE = 65536 };
static void *room(void) { char *p = mmap(0, 3 * PAGE, PROT_READ | PROT_WRITE, MAP_ANON | MAP_PRIVATE, -1, 0); mprotect(p + 2 * PAGE, PAGE, PROT_NONE); return p + 2 * PAGE; }
static int wrong, fit, not, odd;
// each step of a sum has to be from `lo` to `hi`
static W lo, hi;
static W ok(W x) { if (x < lo || x > hi) odd = 1; return x; }
#define ADD(a, b) ok((a) + (b))
#define SUB(a, b) ok((a) - (b))
// numbers so large that few of them, half or none of the sums fit
#define FILL(T, a, m, kind) for (size_t j = 0; j < (m); j++) (a)[j] = kind == 0 ? (T)(any() % 2000) : kind == 1 ? (T)(hi / 4 - (W)(any() % 9)) * (T)(any() % 3 ? 1 : lo < 0 ? -1 : 0) : (T)(any() % 1000)
// one that is as large as can be
#define LARGE(T, a, m) do { if (kind == 2 && (m)) (a)[any() % (m)] = any() & 1 ? (T)hi : (T)lo; } while (0)
#define CHECK(n, call) do { if (odd) { if (not++ < 1500) wrong += !STOPS(call); } else { call; wrong += memcmp(ys, want, sizeof *ys * (n)) != 0; fit++; } } while (0)
int main(void)
{
    char *xe = room(), *ye = room(), *ze = room(); static char wants[PAGE];
    for (int turn = 0; turn < 2600; turn++) {
        size_t n = turn % 4 ? any() % 150 : any() % 900; int kind = turn % 3;
        {
            typedef int64_t T; lo = INT64_MIN; hi = INT64_MAX; size_t m = n + 1; T *xs = (T *)xe - m, *ys = (T *)ye - n, *want = (T *)wants; FILL(T, xs, m, kind);
            LARGE(T, xs, m);
            for (size_t j = 0; j < n; j++) ys[j] = want[j] = (T)j;
            odd = 0;
#define R(k) (W)xs[i + (k)]
            for (size_t i = 1; i < n && !odd; i++) { W r = ADD(SUB(R(-1), ADD(R(0), R(0))), R(1)); want[i] = (T)r; }
            CHECK(n, Shared_curve_into_count_of_(xs, ys, n, m));
#undef R
        }
        {
            typedef int T; lo = INT32_MIN; hi = INT32_MAX; size_t m = n + 1; T *xs = (T *)xe - m, *ys = (T *)ye - n, *want = (T *)wants; FILL(T, xs, m, kind);
            LARGE(T, xs, m);
            for (size_t j = 0; j < n; j++) ys[j] = want[j] = (T)j;
            odd = 0;
#define R(k) (W)xs[i + (k)]
            for (size_t i = 0; i < n && !odd; i++) { W r = SUB(R(1), R(0)); want[i] = (T)r; }
            CHECK(n, Shared_step_into_count_of_(xs, ys, n, m));
#undef R
        }
        {
            typedef int T; lo = INT32_MIN; hi = INT32_MAX; size_t m = n + 1; T *xs = (T *)xe - m, *ys = (T *)ye - n, *want = (T *)wants; FILL(T, xs, m, kind);
            LARGE(T, xs, m);
            for (size_t j = 0; j < n; j++) ys[j] = want[j] = (T)j;
            odd = 0;
#define R(k) (W)xs[i + (k)]
            for (size_t i = 1; i < n && !odd; i++) { W r = ADD(ADD(R(-1), R(0)), R(1)); want[i] = (T)r; }
            CHECK(n, Shared_three_into_count_of_(xs, ys, n, m));
#undef R
        }
        {
            typedef int T; lo = INT32_MIN; hi = INT32_MAX; size_t m = n + 4; T *xs = (T *)xe - m, *ys = (T *)ye - n, *want = (T *)wants; FILL(T, xs, m, kind);
            LARGE(T, xs, m);
            for (size_t j = 0; j < n; j++) ys[j] = want[j] = (T)j;
            odd = 0;
#define R(k) (W)xs[i + (k)]
            for (size_t i = 4; i < n && !odd; i++) { W r = ADD(SUB(ADD(R(-4), R(0)), R(4)), R(3)); want[i] = (T)r; }
            CHECK(n, Shared_wide_into_count_of_(xs, ys, n, m));
#undef R
        }
        {
            typedef int64_t T; lo = INT64_MIN; hi = INT64_MAX; size_t m = n + 5; T *xs = (T *)xe - m, *ys = (T *)ye - n, *want = (T *)wants; FILL(T, xs, m, kind);
            LARGE(T, xs, m);
            for (size_t j = 0; j < n; j++) ys[j] = want[j] = (T)j;
            odd = 0;
#define R(k) (W)xs[i + (k)]
            for (size_t i = 0; i < n && !odd; i++) { W r = ADD(SUB(R(2), R(0)), R(5)); want[i] = (T)r; }
            CHECK(n, Shared_back_into_count_of_(xs, ys, n, m));
#undef R
        }
        {
            typedef uint32_t T; lo = 0; hi = UINT32_MAX; size_t m = n + 2; T *xs = (T *)xe - m, *ys = (T *)ye - n, *want = (T *)wants; FILL(T, xs, m, kind);
            LARGE(T, xs, m);
            for (size_t j = 0; j < n; j++) ys[j] = want[j] = (T)j;
            odd = 0;
#define R(k) (W)xs[i + (k)]
            for (size_t i = 0; i < n && !odd; i++) { W r = ADD(ADD(R(0), R(2)), R(1)); want[i] = (T)r; }
            CHECK(n, Shared_words_into_count_of_(xs, ys, n, m));
#undef R
        }
        {
            typedef int T; lo = INT32_MIN; hi = INT32_MAX; size_t m = n + 40; T *xs = (T *)xe - m, *ys = (T *)ye - n, *want = (T *)wants; FILL(T, xs, m, kind);
            LARGE(T, xs, m);
            for (size_t j = 0; j < n; j++) ys[j] = want[j] = (T)j;
            odd = 0;
#define R(k) (W)xs[i + (k)]
            for (size_t i = 0; i < n && !odd; i++) { W r = ADD(SUB(R(0), R(16)), R(40)); want[i] = (T)r; }
            CHECK(n, Shared_far_into_count_of_(xs, ys, n, m));
#undef R
        }
        {
            typedef int64_t T; lo = INT64_MIN; hi = INT64_MAX; size_t m = n + 3; T *xs = (T *)xe - m, *ys = (T *)ye - n, *want = (T *)wants; FILL(T, xs, m, kind);
            LARGE(T, xs, m);
            for (size_t j = 0; j < n; j++) ys[j] = want[j] = (T)j;
            odd = 0;
#define R(k) (W)xs[i + (k)]
            for (size_t i = 0; i < n && !odd; i++) { W r = SUB(ADD(R(3), R(3)), R(1)); want[i] = (T)r; }
            CHECK(n, Shared_twice_into_count_of_(xs, ys, n, m));
#undef R
        }
        lo = INT32_MIN; hi = INT32_MAX;
        {
            size_t r = any() % 200, m = n + r + 1; int *xs = (int *)xe - m, *ys = (int *)ye - n, *want = (int *)wants; FILL(int, xs, m, kind); LARGE(int, xs, m);
            for (size_t j = 0; j < n; j++) ys[j] = want[j] = (int)j;
            odd = 0;
            for (size_t i = 1; i < n && !odd; i++) want[i] = (int)ADD(SUB(ADD((W)xs[r + i - 1], xs[r + i]), xs[r + i + 1]), xs[i]);
            CHECK(n, Shared_rows_into_count_row_of_(xs, ys, n, r, m));
        }
        {
            size_t r = 1 + any() % 200, m = n + r + 2; int *xs = (int *)xe - m, *ys = (int *)ye - n, *want = (int *)wants; FILL(int, xs, m, kind); LARGE(int, xs, m);
            for (size_t j = 0; j < n; j++) ys[j] = want[j] = (int)j;
            odd = 0;
            for (size_t i = 0; i < n && !odd; i++) want[i] = (int)ADD(SUB((W)xs[i + r - 1], xs[i + r]), xs[i + r + 2]);
            CHECK(n, Shared_around_into_count_row_of_(xs, ys, n, r, m));
        }
        {
            size_t m = n + 2; int *xs = (int *)xe - m, *zs = (int *)ze - m, *ys = (int *)ye - n, *want = (int *)wants; FILL(int, xs, m, kind); FILL(int, zs, m, kind); if (any() & 1) LARGE(int, xs, m); else LARGE(int, zs, m);
            for (size_t j = 0; j < n; j++) ys[j] = want[j] = (int)j;
            odd = 0;
            for (size_t i = 0; i < n && !odd; i++) want[i] = (int)SUB(ADD(SUB((W)xs[i + 1], xs[i]), zs[i]), zs[i + 2]);
            CHECK(n, Shared_both_with_into_count_of_(xs, zs, ys, n, m));
        }
        {
            int *ys = (int *)ye - n, *want = (int *)wants; FILL(int, ys, n, kind); LARGE(int, ys, n); memcpy(want, ys, 4 * n);
            odd = 0;
            for (size_t i = 0; i + 3 < n && !odd; i++) want[i] = (int)SUB(ADD((W)want[i], want[i + 1]), want[i + 3]);
            CHECK(n, Shared_own_count_(ys, n));
        }
        // the last place is not there
        if (n > 1 && turn % 50 == 0) { int64_t *xs = (int64_t *)xe - n, *ys = (int64_t *)ye - n; memset(xs, 0, 8 * n); wrong += !STOPS(Shared_curve_into_count_of_(xs, ys, n, n)); }
    }
    printf("%d wrong%s\n", wrong, fit > 12000 && not > 1500 ? ", enough of both" : "");
    return 0;
}
