// The loops of struct_fields.wyv as they are. `bad`: a number that does not fit, and then Wyve has to stop.
#include <signal.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>
extern void Fields_half_count_(int *, size_t);
extern void Fields_step_count_(int *, size_t);
extern void Fields_slow_count_by_most_(int *, size_t, int, int);
extern void Fields_turn_count_plus_(int *, size_t, int);
extern void Fields_after_count_(int *, size_t);
extern void Fields_swap_count_(int *, size_t);
extern void Fields_next_count_(int *, size_t);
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
enum { MOST = 1200, ROOM = 4 * MOST + 8 };
static int ps[ROOM], want[ROOM], kept[ROOM];
static int fits(int64_t x) { return x == (int)x; }
static void call(int way, size_t n, int k, int m)
{
    switch (way) {
    case 0: Fields_half_count_(ps, n); break;
    case 1: Fields_step_count_(ps, n); break;
    case 2: Fields_slow_count_by_most_(ps, n, k, m); break;
    case 3: Fields_turn_count_plus_(ps, n, k); break;
    case 4: Fields_after_count_(ps, n); break;
    case 5: Fields_swap_count_(ps, n); break;
    default: Fields_next_count_(ps, n); break;
    }
}
#define PUT(at, e) do { int64_t r = (e); if (!fits(r)) return 1; (at) = (int)r; } while (0)
static int plain(int way, int *p, size_t n, int64_t k, int m)
{
    for (size_t i = 0; i < n; i++) {
        int *q = p + i * (way == 3 ? 3 : way == 1 || way == 2 || way == 4 ? 4 : 2);
        int64_t x = q[0], y = q[1];
        if (way == 0) PUT(q[0], x / 2 + y);
        if (way == 1) { PUT(q[0], x + q[2]); PUT(q[1], y + q[3]); }
        if (way == 2) { PUT(q[3], q[3] - k); if (!fits(x + y)) return 1; q[0] = x + y < m ? (int)(x + y) : m; }
        if (way == 3) { if (!fits(x - y)) return 1; PUT(q[2], x - y + k); }
        if (way == 4) { PUT(q[2], (int64_t)q[2] + q[3]); PUT(q[0], x + q[2]); }
        if (way == 5) { PUT(q[0], y + 1); PUT(q[0], (int64_t)q[0] + y); }
        if (way == 6 && i + 1 < n) PUT(q[0], (int64_t)q[2] + y);
    }
    return 0;
}
int main(void)
{
    int wrong = 0, fit = 0, not = 0;
    for (int r = 0; r < 12000; r++) {
        size_t n = any() % (r % 5 ? 200 : MOST);
        int k = any() % 6 ? (int)(any() % 2001) - 1000 : (int)any(), m = any() % 3 ? (int)(any() % 4001) - 2000 : (int)any();
        for (int way = 0; way < 7; way++) {
            for (int i = 0; i < ROOM; i++) kept[i] = r % 3 ? (int)(any() % 2000001) - 1000000 : (int)any() >> 2;
            if (n && any() % 3 == 0) kept[any() % (2 * n)] = any() & 1 ? INT32_MAX : INT32_MIN;
            memcpy(want, kept, sizeof want);
            memcpy(ps, kept, sizeof ps);
            if (any() % 4 == 0) mark();
            if (plain(way, want, n, k, m)) {
                if (not++ < 160 && !STOPS(call(way, n, k, m))) { wrong++; printf("way %d, %zu: does not stop\n", way, n); }
                continue;
            }
            call(way, n, k, m);
            fit++;
            if (memcmp(ps, want, sizeof ps)) {
                int at = 0;
                while (ps[at] == want[at]) at++;
                wrong++;
                printf("way %d, %zu: %d at %d and not %d\n", way, n, ps[at], at, want[at]);
            }
        }
        if (wrong > 20) break;
    }
    printf("%d wrong, ", wrong);
    puts(fit > 40000 && not > 160 ? "enough of both" : "too few of a kind");
    return wrong != 0;
}
