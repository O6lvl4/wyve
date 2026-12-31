// The loops of near_remainders.wyv in 128 bits, with numbers on both sides of where 32 bits end and of where the loops ask.
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
typedef __int128 W;
extern uint64_t Near_signed_from_plus_(int64_t, int64_t, int64_t);
extern uint64_t Near_back_from_plus_(int64_t, int64_t, int64_t);
extern uint64_t Near_unsigned_from_plus_(uint64_t, uint64_t, uint64_t);
extern uint64_t Near_most_from_plus_(int64_t, int64_t, int64_t);
extern uint64_t Near_more_from_plus_(int64_t, int64_t, int64_t);
extern uint64_t Near_twice_from_plus_(int64_t, int64_t, int64_t);
extern uint64_t Near_narrow_from_plus_(int, int, int);
extern uint64_t Near_read_count_(const int64_t *, size_t);
extern uint64_t Near_ints_count_(const int *, size_t);
static uint64_t s; static void start(int64_t n) { s = (uint64_t)n; } static void one(W x) { s = (s * 31 + (uint64_t)(x + 2147483648)) % 1000003; }
static const int64_t ends[] = {0, 1000, 1 << 20, 1 << 22, 1 << 24, 1 << 26, 2147483648 / 100, 2147483648 / 31, 2147483648 / 17, 2147483648 / 9, 2147483648 / 5, 2147483648 / 3, 2147483647, 4294967296 / 17, 4294967296 / 5, 4294967296, 1ll << 40, 1ll << 55};
#define N (sizeof ends / sizeof *ends)
static int wrong, near, all;
#define TRY(name, T, is, e) do { if (is) { start(n - first); for (W i = first; i < n; i++) one(e); all++; if (Near_##name##_from_plus_((T)n, (T)first, (T)k) != s) { if (wrong++ < 5) printf("%s from %lld to %lld, %lld\n", #name, (long long)first, (long long)n, (long long)k); } } } while (0)
int main(void)
{
    static int64_t xs[N * 14]; static int ys[N * 14]; size_t m = 0;
    for (size_t a = 0; a < N; a++) for (int minus = 0; minus < 2; minus++) for (int by = -3; by < 4; by++) { int64_t x = (minus ? -ends[a] : ends[a]) + by; xs[m] = x; ys[m++] = (int)(uint32_t)(uint64_t)x; }
    for (size_t a = 0; a < m; a++) for (size_t b = 0; b < m; b += 3) for (int many = 1; many < 40; many += 19) {
        int64_t first = xs[a], n = first + many, k = xs[b]; int fits = first >= -2147483648 && n <= 2147483647 && k >= -2147483648 && k <= 2147483647;
        near += -(1 << 26) <= first && n <= 1 << 26 && -(1 << 26) <= k && k <= 1 << 26;
        TRY(signed, int64_t, 1, (i * 17 + (W)k) % 997);
        TRY(back, int64_t, 1, ((W)k - i * 3) % 1000003);
        TRY(unsigned, uint64_t, first >= 0 && k >= 0, (i * 5 + (W)k) % 641);
        TRY(most, int64_t, 1, (i * 31 + (W)k) % 2147483647);
        TRY(more, int64_t, 1, (i * 31 + (W)k) % 2147483648);
        TRY(twice, int64_t, 1, ((i * 9 + (W)k) % 8191) * 40000 % 509);
        TRY(narrow, int, fits, (i * 100 + (W)k) % 997);
    }
    for (size_t at = 0; at + 24 <= m; at++) {
        start(24); for (int i = 0; i < 24; i++) one(xs[at + i] % 997); wrong += Near_read_count_(xs + at, 24) != s;
        start(24); for (int i = 0; i < 24; i++) one((W)(ys[at + i] % 997) + (W)ys[at + i] * 3 % 1009); wrong += Near_ints_count_(ys + at, 24) != s;
    }
    printf("%d wrong%s\n", wrong, near > 5000 && all > 5 * near ? ", enough of both" : "");
    return 0;
}
