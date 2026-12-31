// The loops of calm_sums.wyv as they are. `bad`: a sum that does not fit, and then Wyve has to stop.
#include <signal.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/wait.h>
#include <unistd.h>
static uint64_t seed = 88172645463325252u;
static uint32_t any(void) { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return (uint32_t)(seed >> 16); }
static void stopped(int how) { (void)how; _exit(3); }
#define STOPS(call) ({ fflush(stdout); pid_t p = fork(); if (p == 0) { signal(SIGTRAP, stopped); signal(SIGILL, stopped); call; _exit(0); } int how; waitpid(p, &how, 0); WIFEXITED(how) && WEXITSTATUS(how) == 3; })
extern int CalmSums_ints_count_from_(const int *, size_t, int);
extern int64_t CalmSums_longs_count_from_(const int64_t *, size_t, int64_t);
static int64_t ys[9000];
static int xs[9000];
int main(void)
{
    int wrong = 0, fit = 0, not = 0;
    for (int r = 0; r < 16000; r++) {
        int isLong = r & 1;
        size_t n = any() % (r % 4 ? 700 : 9000), lanes = isLong ? 16 : 32;
        // how far one of the sums on the way goes: to the limit, one less, one more, or far beyond it
        int64_t far = isLong ? INT64_C(1) << 57 : 1 << 25;
        for (size_t i = 0; i < n; i++) ys[i] = r % 3 ? (int)(any() % 2001) - 1000 : 0;
        for (int k = any() % 4; n > 0 && k > 0; k--) {
            // near the beginning, but not the first one, or in what is left over at the end
            size_t lane = any() % lanes, at = any() % 2 ? lane + (1 + any() % 4) * lanes : n - 1 - any() % (n < lanes ? n : lanes);
            int64_t sign = any() & 1 ? 1 : -1, to = any() % 5 == 0 ? (isLong ? INT64_MAX : INT32_MAX) - any() % 3 : any() % 3 == 0 ? (isLong ? INT64_MAX : INT32_MAX) / 16 * (9 + any() % 6) : any() % 3 ? far + (int)(any() % 3) - 1 : far / 2;
            if (at < n) ys[at] = sign * to;
            // and back, so that the whole sum does not show it
            if (at + lanes < n && any() % 2) ys[at + lanes] = -sign * to;
            else if (at + 1 < n && any() % 2) ys[at + 1] = -sign * to;
        }
        int64_t most = isLong ? INT64_MAX : INT32_MAX, edge = isLong ? INT64_C(1) << 62 : 1 << 29;
        int64_t from = any() % 3 == 0 ? 0 : (any() & 1 ? 1 : -1) * (any() % 2 ? most - (int64_t)(any() % 100000) : edge + (int)(any() % 5) - 2);
        int64_t s = from;
        int bad = 0;
        for (size_t i = 0; i < n; i++) xs[i] = (int)ys[i];
        for (size_t i = 0; !bad && i < n; i++) {
            bad = __builtin_add_overflow(s, isLong ? ys[i] : xs[i], &s);
            if (!isLong) bad = bad || s != (int)s;
        }
#define CALL (isLong ? CalmSums_longs_count_from_(ys, n, from) : CalmSums_ints_count_from_(xs, n, (int)from))
        if (bad) {
            if (not++ < 300 && !STOPS(CALL)) { wrong++; printf("%s, %zu from %lld: does not stop\n", isLong ? "long" : "int", n, (long long)from); }
            continue;
        }
        int64_t got = CALL;
        fit++;
        if (got != s) { wrong++; printf("%s, %zu from %lld: %lld and not %lld\n", isLong ? "long" : "int", n, (long long)from, (long long)got, (long long)s); }
    }
    printf("%d wrong, ", wrong);
    puts(fit > 6000 && not > 300 ? "enough of both" : "too few of a kind");
    return wrong != 0;
}
