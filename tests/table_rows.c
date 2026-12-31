// The loops of table_rows.wyv as they are. `bad`: a place that is not there, or a number that does not fit, and then Wyve has to stop.
#include <signal.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>
extern void TableRows_rows_into_count_wide_step_of_(const int *, int *, size_t, size_t, size_t, size_t);
extern void TableRows_means_into_count_wide_plus_by_of_(const int *, int *, size_t, size_t, int, int, size_t);
extern void TableRows_within_count_wide_of_(int *, size_t, size_t, size_t);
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
enum { MOST = 60000, ROWS = 48 };
static int xs[MOST], was[MOST], own[MOST], ys[ROWS + 2], want[ROWS + 2];
// does it stop? `to`: where the sums go
static int plain(int *from, int *to, size_t rows, size_t w, size_t step, size_t m, int more, int by)
{
    for (size_t r = 0; r < rows; r++) {
        int s = 0;
        for (size_t c = 0; c < w; c++) if (r * step + c >= m || __builtin_add_overflow(s, from[r * step + c], &s)) return 1;
        if (__builtin_add_overflow(s, more, &s) || by == 0 || (s == INT32_MIN && by == -1)) return 1;
        to[r] = s / by;
    }
    return 0;
}
int main(void)
{
    int wrong = 0, fit = 0, not = 0, large = 0;
    for (int k = 0; k < 9000; k++) {
        size_t rows = any() % (ROWS + 1), w = any() % (k % 8 ? 100 : 1100), step = w + (any() % 3 ? 0 : any() % 9);
        if (any() % 40 == 0) step = any() % (w + 1);
        size_t m = rows ? (rows - 1) * step + w : 0;
        for (size_t i = 0; i < m; i++) xs[i] = k % 4 == 0 ? (int)(any() % 65536) - 32768 : k % 4 == 1 ? (any() & 1 ? 32767 : -32768) : k % 4 == 2 ? -32768 : (int)(any() % 2001) - 1000;
        if (m && any() % 3 == 0) {
            static const int odd[] = {32768, -32769, 65536, -65536, INT32_MAX, INT32_MIN, 1 << 20, -(1 << 20) - 1};
            xs[any() % m] = odd[any() % 8];
            large++;
        }
        // sometimes the last one is not there
        size_t of = m && any() % 20 == 0 ? m - 1 : m;
        int more = any() % 9 ? (int)(any() % 100) : INT32_MAX - (int)(any() % 1000), by = any() % 60 ? 1 + (int)(any() % 9) : (int)(any() % 2) - 1;
        for (int way = 0; way < 3; way++) {
            size_t by_row = way ? w : step, here = way ? (rows * w < of ? rows * w : of) : of;
            if (any() % 4 == 0) mark();
            memset(ys, 1, sizeof ys);
            memset(want, 1, sizeof want);
            memcpy(was, xs, sizeof was);
            memcpy(own, xs, sizeof own);
            // the array has a place for each sum there
            size_t many = way == 2 ? (here < rows ? here : rows) : rows;
            int bad = plain(was, way == 2 ? was : want, many, w, by_row, here, way == 1 ? more : 0, way == 1 ? by : 1);
#define CALL (way == 0 ? TableRows_rows_into_count_wide_step_of_(xs, ys, many, w, step, here) : way == 1 ? TableRows_means_into_count_wide_plus_by_of_(xs, ys, many, w, more, by, here) : TableRows_within_count_wide_of_(own, many, w, here))
            if (bad) {
                if (not++ < 90 && !STOPS(CALL)) { wrong++; printf("way %d, %zu rows of %zu: does not stop\n", way, many, w); }
                continue;
            }
            CALL;
            fit++;
            if (memcmp(ys, way == 2 ? ys : want, sizeof ys) || (way == 2 && memcmp(own, was, sizeof own))) { wrong++; printf("way %d, %zu rows of %zu, %zu apart: not the same\n", way, many, w, by_row); }
        }
    }
    printf("%d wrong, ", wrong);
    puts(fit > 15000 && not > 100 && large > 2000 ? "enough of both" : "too few of a kind");
    return wrong != 0;
}
