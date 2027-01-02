// What where_it_holds.wyv says, against the same in C with 128 bits. Numbers near the ends of the type stand mostly where the condition does not hold: there
// nothing may stop. Where a step that counts does not fit, the program in Wyve stops, which is looked at in a process of its own.
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/resource.h>
#include <sys/wait.h>
#include <unistd.h>
int32_t Holding_highest_and_count_below_from_(const int32_t *, const int32_t *, uint64_t, int32_t, int32_t);
int32_t Holding_chosen_and_count_below_from_(const int32_t *, const int32_t *, uint64_t, int32_t, int32_t);
int32_t Holding_lowest_and_count_below_from_(const int32_t *, const int32_t *, uint64_t, int32_t, int32_t);
int32_t Holding_sum_and_count_below_from_(const int32_t *, const int32_t *, uint64_t, int32_t, int32_t);
int32_t Holding_both_and_count_below_from_(const int32_t *, const int32_t *, uint64_t, int32_t, int32_t);
int32_t Holding_product_and_count_below_from_(const int32_t *, const int32_t *, uint64_t, int32_t, int32_t);
int64_t Holding_wide_and_count_below_from_(const int32_t *, const int32_t *, uint64_t, int32_t, int32_t);
int32_t Holding_within_and_count_below_from_(const int32_t *, const int32_t *, uint64_t, int32_t, int32_t);
int32_t Holding_differ_and_count_below_from_(const int32_t *, const int32_t *, uint64_t, int32_t, int32_t);
int64_t Holding_two_and_count_below_from_(const int32_t *, const int32_t *, uint64_t, int32_t, int32_t);
int32_t Holding_rising_into_count_(const int32_t *, int32_t *, uint64_t);
enum { KINDS = 10, MOST = 700 };
typedef __int128 Long;
static uint64_t seed = 88172645463325252u;
static uint64_t dice(uint64_t n) { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return (seed >> 11) % n; }
static bool over;
static Long fits(Long v) { over |= v > INT32_MAX || v < INT32_MIN; return v; }
static Long larger(Long a, Long b) { return a > b ? a : b; }
static Long smaller(Long a, Long b) { return a < b ? a : b; }
static int64_t model(int which, const int32_t *xs, const int32_t *ys, uint64_t n, int32_t v, int32_t start)
{
    Long k = start, l = start; over = false;
    for (uint64_t i = 0; i < n && !over; i++) {
        Long x = xs[i], y = ys[i];
        switch (which) {
        case 0: k = larger(k, fits(y + 1)); break;
        case 1: if (x < v) k = larger(k, fits(y + 1)); break;
        case 2: if (x < v) k = smaller(k, fits(y - 3)); break;
        case 3: if (x < v) k = fits(k + y); break;
        case 4: k = larger(k, fits(x + y)); break;
        case 5: if (x >= v) k = larger(k, fits(fits(y * 3) - x)); break;
        case 6: if (x < v) k += y * 5; break;
        case 7: if (x < v && y > 7) k = larger(k, fits(y - x)); break;
        case 8: { Long d = fits(y - x); if (x == v) k = smaller(k, fits(d + y)); break; }
        default: if (x < v) { k = larger(k, fits(y + 9)); l = smaller(l, fits(y - 9)); }
        }
    }
    return (int64_t)(which == 9 ? k - l : k);
}
static int64_t ask(int which, const int32_t *xs, const int32_t *ys, uint64_t n, int32_t v, int32_t start)
{
    switch (which) {
    case 0: return Holding_highest_and_count_below_from_(xs, ys, n, v, start);
    case 1: return Holding_chosen_and_count_below_from_(xs, ys, n, v, start);
    case 2: return Holding_lowest_and_count_below_from_(xs, ys, n, v, start);
    case 3: return Holding_sum_and_count_below_from_(xs, ys, n, v, start);
    case 4: return Holding_both_and_count_below_from_(xs, ys, n, v, start);
    case 5: return Holding_product_and_count_below_from_(xs, ys, n, v, start);
    case 6: return Holding_wide_and_count_below_from_(xs, ys, n, v, start);
    case 7: return Holding_within_and_count_below_from_(xs, ys, n, v, start);
    case 8: return Holding_differ_and_count_below_from_(xs, ys, n, v, start);
    case 9: return Holding_two_and_count_below_from_(xs, ys, n, v, start);
    default: abort();
    }
}
static int32_t xs[MOST], ys[MOST], out[MOST], mine[MOST];
// 0: small; 1: large where it does not count; 2: one that does not fit, somewhere
static uint64_t fill(int how, int32_t v)
{
    uint64_t n = dice(dice(4) ? 90 : MOST), often = dice(3);
    for (uint64_t i = 0; i < n; i++) {
        xs[i] = often == 0 ? (int32_t)dice(1000) - 500 : often == 1 ? (i % 7 < 3 ? v - 1 : v + 1) : v + (int32_t)dice(3) - 1; ys[i] = (int32_t)dice(3000) - 1500;
        if (how > 0 && dice(4) == 0) { bool high = dice(2); ys[i] = high ? INT32_MAX - (int32_t)dice(4) : INT32_MIN + (int32_t)dice(4); if (how == 1) xs[i] = v + (int32_t)dice(2); }
    }
    return n;
}
int main(void)
{
    struct rlimit none = {0, 0}; setrlimit(RLIMIT_CORE, &none);
    uint64_t wrong = 0, same = 0, stops = 0, on = 0, large = 0;
    for (uint64_t round = 0; round < 200000; round++) {
        int which = (int)dice(KINDS), how = (int)dice(3); int32_t v = (int32_t)dice(100) - 50, start = dice(3) ? (int32_t)dice(100) : dice(2) ? INT32_MIN : INT32_MAX;
        uint64_t n = fill(how, v); int64_t is = model(which, xs, ys, n, v, start);
        if (!over) { same++; large += how == 1; if (ask(which, xs, ys, n, v, start) != is) { if (!wrong++) printf("kind %d of %llu: %lld\n", which, (unsigned long long)n, (long long)is); } continue; }
        if (stops >= 400) continue;
        stops++; fflush(stdout); pid_t child = fork();
        if (!child) { close(2); ask(which, xs, ys, n, v, start); _exit(0); }
        int how_it_ends; waitpid(child, &how_it_ends, 0); if (WIFEXITED(how_it_ends) && WEXITSTATUS(how_it_ends) == 0) on++;
    }
    for (int round = 0; round < 300; round++) {
        uint64_t n = dice(300); int32_t best = 0; for (uint64_t i = 0; i < n; i++) xs[i] = (int32_t)dice(200);
        for (uint64_t i = 0; i < n; i++) { mine[i] = 1; for (uint64_t j = 0; j < i; j++) if (xs[j] < xs[i] && mine[j] >= mine[i]) mine[i] = mine[j] + 1; if (mine[i] > best) best = mine[i]; }
        if (Holding_rising_into_count_(xs, out, n) != best) wrong++;
        for (uint64_t i = 0; i < n; i++) wrong += out[i] != mine[i];
    }
    printf("%s, %llu wrong; %llu have to stop, %llu go on\n", same > 50000 && large > 5000 ? "many" : "few", (unsigned long long)wrong, (unsigned long long)stops, (unsigned long long)on);
    return wrong || on;
}
