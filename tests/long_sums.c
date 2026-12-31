// The loops of long_sums.wyv as they are. `bad`: a sum that does not fit, and then Wyve has to stop.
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
#define ONE(name) extern int64_t LongSums_##name##_count_than_from_(const int64_t *, size_t, int64_t, int64_t)
ONE(above); ONE(least); ONE(below); ONE(most);
extern int64_t LongSums_all_count_from_(const int64_t *, size_t, int64_t);
extern int64_t LongSums_where_add_count_than_from_(const int64_t *, const int64_t *, size_t, int64_t, int64_t);
static int64_t xs[3000], ys[3000];
static int64_t wide(void) { return (int64_t)((uint64_t)any() << 32 | any()); }
static int64_t call(int way, size_t n, int64_t k, int64_t from)
{
    switch (way) {
    case 0: return LongSums_all_count_from_(xs, n, from);
    case 1: return LongSums_above_count_than_from_(xs, n, k, from);
    case 2: return LongSums_least_count_than_from_(xs, n, k, from);
    case 3: return LongSums_below_count_than_from_(xs, n, k, from);
    case 4: return LongSums_most_count_than_from_(xs, n, k, from);
    default: return LongSums_where_add_count_than_from_(xs, ys, n, k, from);
    }
}
int main(void)
{
    static const int64_t odd[] = {INT64_C(2147483648), INT64_C(-2147483649), INT64_C(4294967296), INT64_C(-4294967297), INT64_MAX, INT64_MIN, INT64_C(1) << 40};
    int wrong = 0, fit = 0, not = 0, large = 0;
    for (int r = 0; r < 12000; r++) {
        size_t n = any() % (r % 4 ? 200 : 3000);
        int how = r % 5;
        for (size_t i = 0; i < n; i++) {
            xs[i] = how == 0 ? (int32_t)any() : how == 1 ? (int)(any() % 2001) - 1000 : how == 2 ? INT32_MIN : how == 3 ? (any() & 1 ? INT32_MAX : INT32_MIN) : (int)(any() % 7);
            ys[i] = (int32_t)any();
        }
        if (n > 0 && any() % 3 == 0) {
            xs[any() % n] = odd[any() % 7];
            ys[any() % n] = odd[any() % 7];
            large++;
        }
        int64_t k = any() % 4 == 0 ? odd[any() % 7] : any() % 3 == 0 && n ? xs[any() % n] : any() % 2 ? (int32_t)any() : (int)(any() % 9);
        int64_t from = any() % 5 ? wide() >> (any() % 60) : (any() & 1 ? 1 : -1) * (INT64_MAX - (int64_t)any() * 64);
        for (int way = 0; way < 6; way++) {
            if (any() % 4 == 0) mark();
            int64_t s = from;
            int bad = 0;
            for (size_t i = 0; !bad && i < n; i++) {
                int64_t x = xs[i];
                if (way == 0 || way == 5 && x > k || way == 1 && x > k || way == 2 && x >= k || way == 3 && x < k || way == 4 && x <= k) bad = __builtin_add_overflow(s, way == 5 ? ys[i] : x, &s);
            }
            if (bad) {
                if (not++ < 120 && !STOPS(call(way, n, k, from))) { wrong++; printf("way %d, %zu: does not stop\n", way, n); }
                continue;
            }
            int64_t got = call(way, n, k, from);
            fit++;
            if (got != s) { wrong++; printf("way %d, %zu from %lld above %lld: %lld and not %lld\n", way, n, (long long)from, (long long)k, (long long)got, (long long)s); }
        }
    }
    printf("%d wrong, ", wrong);
    puts(fit > 50000 && not > 120 && large > 3000 ? "enough of both" : "too few of a kind");
    return wrong != 0;
}
