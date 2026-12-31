// The loops of named_elements.wyv as they are. `bad`: a sum that does not fit, and then Wyve has to stop.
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
// what is left behind by something else that adds up numbers which do not fit
static void mark(void)
{
#ifdef __aarch64__
    __asm__ volatile("mvni v0.4s, #0x80, lsl #24\nsqadd v0.4s, v0.4s, v0.4s" ::: "v0");
#endif
}
extern int64_t Named_longs_count_from_(const int64_t *, size_t, int64_t);
extern int Named_ints_count_from_(const int *, size_t, int);
extern int64_t Named_some_count_above_from_(const int64_t *, size_t, int64_t, int64_t);
extern int Named_twice_count_from_(const int *, size_t, int);
extern int64_t Named_last_count_from_(const int64_t *, size_t, int64_t);
extern int64_t Named_grown_count_from_(const int64_t *, size_t, int64_t);
static int64_t xs[2000];
static int ys[2000];
static int64_t call(int way, size_t n, int64_t k, int64_t from)
{
    switch (way) {
    case 0: return Named_longs_count_from_(xs, n, from);
    case 1: return Named_ints_count_from_(ys, n, (int)from);
    case 2: return Named_some_count_above_from_(xs, n, k, from);
    case 3: return Named_twice_count_from_(ys, n, (int)from);
    case 4: return Named_last_count_from_(xs, n, from);
    default: return Named_grown_count_from_(xs, n, from);
    }
}
int main(void)
{
    static const int64_t odd[] = {INT64_C(2147483648), INT64_C(-2147483649), INT64_C(4294967296), INT64_MAX, INT64_MIN, INT64_C(1) << 40};
    int wrong = 0, fit = 0, not = 0, large = 0;
    for (int r = 0; r < 12000; r++) {
        size_t n = any() % (r % 4 ? 150 : 2000);
        for (size_t i = 0; i < n; i++) {
            xs[i] = r % 3 == 0 ? (int32_t)any() : r % 3 == 1 ? (int)(any() % 2001) - 1000 : (int)(any() % 7);
            ys[i] = r % 3 == 0 ? (int)(any() % 65536) - 32768 : (int)xs[i];
        }
        if (n > 0 && any() % 3 == 0) {
            xs[any() % n] = odd[any() % 6];
            ys[any() % n] = any() & 1 ? INT32_MAX : INT32_MIN;
            large++;
        }
        int64_t k = any() % 5 == 0 ? odd[any() % 6] : (int)(any() % 9);
        for (int way = 0; way < 6; way++) {
            int small = way == 1 || way == 3, bad = 0;
            int64_t from = any() % 4 ? (int)(any() % 2001) - 1000 : small ? (any() & 1 ? 1 : -1) * (int64_t)(INT32_MAX - (int)(any() % 1000)) : (any() & 1 ? 1 : -1) * (INT64_MAX - (int64_t)any());
            if (any() % 4 == 0) mark();
            int64_t s = way == 4 ? 0 : from, x = from;
            for (size_t i = 0; !bad && i < n; i++) {
                x = small ? ys[i] : xs[i];
                if (small) {
                    int64_t more = way == 3 ? 2 * x : x;
                    bad = more != (int)more || s + more != (int)(s + more);
                    s += more;
                } else if (way != 2 || x > k) bad = __builtin_add_overflow(s, x, &s);
            }
            if (way == 4) s ^= x;
            if (bad) {
                if (not++ < 120 && !STOPS(call(way, n, k, from))) { wrong++; printf("way %d, %zu: does not stop\n", way, n); }
                continue;
            }
            int64_t got = call(way, n, k, from);
            fit++;
            if (got != s) { wrong++; printf("way %d, %zu: %lld and not %lld\n", way, n, (long long)got, (long long)s); }
        }
    }
    printf("%d wrong, ", wrong);
    puts(fit > 50000 && not > 120 && large > 3000 ? "enough of both" : "too few of a kind");
    return wrong != 0;
}
