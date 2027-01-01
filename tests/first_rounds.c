// What first_rounds.wyv says, against the same in C, with arrays that begin and end where memory ends that may be used.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>
int32_t First_moving_into_count_from_(const int32_t *, int32_t *, uint64_t, uint64_t);
int32_t First_fewer_into_count_from_(const int32_t *, int32_t *, uint64_t, uint64_t);
int32_t First_middle_into_count_from_(const int32_t *, int32_t *, uint64_t, uint64_t);
int32_t First_least_into_count_from_(const int32_t *, int32_t *, uint64_t, uint64_t);
int32_t First_steps_into_count_from_(const int32_t *, int32_t *, uint64_t, uint64_t);
int32_t First_both_into_count_from_(const int32_t *, int32_t *, uint64_t, uint64_t);
int32_t First_late_into_count_from_(const int32_t *, int32_t *, uint64_t, uint64_t);
static uint64_t seed = 88172645463325252u;
static uint64_t dice(uint64_t n) { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return (seed >> 11) % n; }
static int32_t model(int which, const int32_t *xs, int32_t *out, uint64_t n, uint64_t from)
{
    switch (which) {
    case 0: { int s = 0; for (uint64_t i = from; i < n; i++) { s += xs[i]; if (i >= 8) { s -= xs[i - 8]; } out[i] = s / 8; } return s; }
    case 1: { uint64_t k = 0; for (uint64_t i = from; i < n; i++) { if (i == 0 || xs[i] != xs[i - 1]) { out[k] = xs[i]; k++; } } return (int32_t)k; }
    case 2: { int s = 0; for (uint64_t i = from; i < n; i++) { if (i != 5) { s += xs[i]; } else { s -= 3; } out[i] = s; } return s; }
    case 3: { int k = 2147483647; for (uint64_t i = from; i < n; i++) { if (i > 2) { k = xs[i] - xs[i - 3] < k ? xs[i] - xs[i - 3] : k; } } return k; }
    case 4: { int s = 0; for (uint64_t i = from; i < n; i++) { if (i <= 1) { s += 100; } else { if (xs[i - 1] > xs[i - 2]) { s++; } } } return s; }
    case 5: { int s = 0; for (uint64_t i = from; i < n; i++) { if (i < 4 || (xs[i] > 0 && xs[i - 4] < 0)) { s += 2; } } return s; }
    case 6: { int s = 0; for (uint64_t i = from; i < n; i++) { if (i == 100) { s += 1000; } s += xs[i] & 3; } return s; }
    default: abort();
    }
}
static int32_t ask(int which, const int32_t *xs, int32_t *out, uint64_t n, uint64_t from)
{
    switch (which) {
    case 0: return First_moving_into_count_from_(xs, out, n, from);
    case 1: return First_fewer_into_count_from_(xs, out, n, from);
    case 2: return First_middle_into_count_from_(xs, out, n, from);
    case 3: return First_least_into_count_from_(xs, out, n, from);
    case 4: return First_steps_into_count_from_(xs, out, n, from);
    case 5: return First_both_into_count_from_(xs, out, n, from);
    case 6: return First_late_into_count_from_(xs, out, n, from);
    default: abort();
    }
}
int main(void)
{
    uint64_t page = (uint64_t)sysconf(_SC_PAGESIZE), most = page / 4, wrong = 0, rounds = 0; int32_t *places[3];
    for (int k = 0; k < 3; k++) { char *m = mmap(0, 3 * page, PROT_NONE, MAP_PRIVATE | MAP_ANON, -1, 0); mprotect(m + page, page, PROT_READ | PROT_WRITE); places[k] = (int32_t *)(m + page); }
    for (; rounds < 100000; rounds++) {
        int which = (int)dice(7); uint64_t n = dice(dice(5) ? 60 : 900), from = dice(3) ? 0 : dice(12), at = dice(2) ? 0 : most - n; int32_t *xs = places[0] + at, *out = places[1] + at, *mine = places[2] + at, few = dice(2) ? 3 : 1000;
        for (uint64_t i = 0; i < n; i++) { xs[i] = (int32_t)dice((uint64_t)few * 2) - few; out[i] = mine[i] = 7; }
        if (ask(which, xs, out, n, from) != model(which, xs, mine, n, from) || memcmp(out, mine, 4 * n)) { if (!wrong++) printf("kind %d of %llu from %llu\n", which, (unsigned long long)n, (unsigned long long)from); }
    }
    printf("%llu lists, %llu wrong\n", (unsigned long long)rounds, (unsigned long long)wrong);
    return wrong != 0;
}
