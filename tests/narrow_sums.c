// The loops of narrow_sums.wyv as they are. `bad`: a sum that does not fit, and then Wyve has to stop.
#include <signal.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/wait.h>
#include <unistd.h>
extern int NarrowSums_all_count_from_(const int *, size_t, int);
extern void NarrowSums_rows_into_count_of_(const int *, int *, size_t, size_t);
static uint64_t seed = 88172645463325252u;
static uint32_t any(void) { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return (uint32_t)(seed >> 16); }
static void stopped(int how) { (void)how; _exit(3); }
#define STOPS(call) ({ fflush(stdout); pid_t p = fork(); if (p == 0) { signal(SIGTRAP, stopped); signal(SIGILL, stopped); call; _exit(0); } int how; waitpid(p, &how, 0); WIFEXITED(how) && WEXITSTATUS(how) == 3; })
// what is left behind by something else that adds up numbers which do not fit
static void mark(void)
{
#ifdef __aarch64__
    __asm__ volatile("mvni v0.4s, #0x80, lsl #24\nsqadd v0.4s, v0.4s, v0.4s" ::: "v0");
#endif
}
int main(void)
{
    static int xs[6000];
    int ys[4], wrong = 0, fit = 0, not = 0, large = 0;
    for (int r = 0; r < 20000; r++) {
        size_t n = any() % (r % 4 ? 700 : 6000);
        int k = r % 5, from = (int)(any() % 2001) - 1000;
        for (size_t i = 0; i < n; i++)
            xs[i] = k == 0 ? (int)(any() % 65536) - 32768 : k == 1 ? (int)(any() % 2001) - 1000 : k == 2 ? (int)(any() % 2097152) - 1048576 : k == 3 ? (any() & 1 ? 32767 : -32768) : -32768;
        if (n > 0 && any() % 3 == 0) {
            static const int odd[] = {32768, -32769, 65536, -65536, INT32_MAX, INT32_MIN, 1 << 20, -(1 << 20) - 1};
            xs[any() % n] = odd[any() % 8];
            large++;
        }
        if (any() % 5 == 0) from = (any() & 1 ? 1 : -1) * (INT32_MAX - (int)(any() % 100000));
        if (any() % 4 == 0) mark();
        int s = from, bad = 0;
        for (size_t i = 0; !bad && i < n; i++) bad = __builtin_add_overflow(s, xs[i], &s);
        if (bad) {
            if (not++ < 60 && !STOPS(NarrowSums_all_count_from_(xs, n, from))) { wrong++; printf("%zu from %d: does not stop\n", n, from); }
        } else {
            int got = NarrowSums_all_count_from_(xs, n, from);
            fit++;
            if (got != s) { wrong++; printf("%zu from %d: %d and not %d\n", n, from, got, s); }
        }
        size_t rows = 1 + any() % 4, w = n / rows;
        int want[4] = {0};
        bad = 0;
        for (size_t j = 0; j < rows; j++) for (size_t c = 0; !bad && c < w; c++) bad = __builtin_add_overflow(want[j], xs[j * w + c], &want[j]);
        if (bad) continue;
        NarrowSums_rows_into_count_of_(xs, ys, rows, n);
        for (size_t j = 0; j < rows; j++) if (ys[j] != want[j]) { wrong++; printf("row %zu of %zu: %d and not %d\n", j, w, ys[j], want[j]); }
    }
    printf("%d wrong, ", wrong);
    puts(fit > 10000 && not > 100 && large > 3000 ? "enough of both" : "too few of a kind");
    return wrong != 0;
}
