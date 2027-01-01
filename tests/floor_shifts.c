// The loops of floor_shifts.wyv in 64 bits. A step that does not fit has to stop Wyve.
#include <signal.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>
extern void Floor_half_into_count_(const int *, int *, size_t);
extern void Floor_eighth_into_count_(const int *, int *, size_t);
extern void Floor_least_into_count_(const int *, int *, size_t);
extern void Floor_most_into_count_(const int *, int *, size_t);
extern void Floor_below_into_count_(const int *, int *, size_t);
extern void Floor_third_into_count_(const int *, int *, size_t);
extern void Floor_not_into_count_(const int *, int *, size_t);
typedef void (*Loop)(const int *, int *, size_t);
static const Loop loops[] = {Floor_half_into_count_, Floor_eighth_into_count_, Floor_least_into_count_, Floor_most_into_count_, Floor_below_into_count_, Floor_third_into_count_, Floor_not_into_count_};
static uint64_t seed = 88172645463325252u;
static uint64_t any(void) { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return seed; }
static void stopped(int how) { (void)how; _exit(3); }
#define STOPS(call) ({ fflush(stdout); pid_t p = fork(); if (p == 0) { signal(SIGTRAP, stopped); signal(SIGILL, stopped); call; _exit(0); } int how; waitpid(p, &how, 0); WIFEXITED(how) && WEXITSTATUS(how) == 3; })
static int odd;
static int64_t ok(int64_t x) { odd = odd || x != (int)x; return x; }
static int64_t one(int which, int64_t x)
{
    int64_t v = 0;
    switch (which) {
    case 0: v = ok(x * 3) / 2; v = v < 0 ? 0 : v; v = v > 255 ? 255 : v; break;
    case 1: v = ok(x + 5) / 8; v = v < 0 ? 0 : v; break;
    case 2: v = ok(x - 7) / 4; v = v < 3 ? 3 : v; v = v > 90 ? 90 : v; break;
    case 3: v = ok(x + 1) / 1073741824; v = v < 0 ? 0 : v; break;
    case 4: v = ok(x + 1) / 4; v = v < -3 ? -3 : v; break;
    case 5: v = ok(x + 1) / 3; v = v < 0 ? 0 : v; break;
    case 6: v = ok(x + 1) / 2; v = v > 9 ? 9 : v; break;
    }
    return v;
}
int main(void)
{
    static int xs[700], ys[700], want[700]; int wrong = 0, fit = 0, not = 0, below = 0;
    for (int turn = 0; turn < 7000; turn++) {
        int which = turn % 7, kind = turn / 7 % 4; size_t n = any() % (turn % 3 ? 150 : 700); odd = 0;
        // near 0 on both sides, up to where three times as much fits, or anything
        for (size_t i = 0; i < n; i++) xs[i] = kind == 0 ? (int)(any() % 41) - 20 : kind == 1 ? (int)(any() % 1431655765) - 715827882 : kind == 2 ? -(int)(any() % 700000000) : (int)(any() % 2000) - 1000;
        if (kind == 3 && n) xs[any() % n] = any() & 1 ? INT32_MAX - (int)(any() % 9) : INT32_MIN + (int)(any() % 9);
        for (size_t i = 0; i < n; i++) { want[i] = (int)one(which, xs[i]); below += xs[i] < 0; }
        if (odd) { if (not++ < 400) wrong += !STOPS(loops[which](xs, ys, n)); continue; }
        loops[which](xs, ys, n); wrong += memcmp(ys, want, 4 * n) != 0; fit++;
    }
    printf("%d wrong%s\n", wrong, fit > 4000 && not > 300 && below > 300000 ? ", enough of both" : "");
    return 0;
}
