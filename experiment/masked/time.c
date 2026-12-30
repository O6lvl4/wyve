// ns for each comparison of two strings of the same length, in no order: argv[1] and argv[2] are the lengths, from and to
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#define WAYS(X) X(old) X(new) X(native)
#define DECLARE(w) int64_t w##_order(const uint8_t*, size_t, const uint8_t*, size_t, const uint64_t*, const uint64_t*, size_t);
WAYS(DECLARE)
#define N 20000
static uint8_t a[1 << 20], b[1 << 20];
static uint64_t starts[N], lengths[N], x = 88172645463325252ull;
static uint64_t next(void) { x ^= x << 13; x ^= x >> 7; x ^= x << 17; return x; }
static double now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1e9 + t.tv_nsec; }
int main(int argc, char** argv)
{
    size_t from = atoi(argv[1]), to = atoi(argv[2]);
    for (size_t i = 0; i < sizeof a; i++) { a[i] = b[i] = 'a' + next() % 26; }
    for (size_t i = 0; i < sizeof a; i += 1 + next() % 40) { b[i] = 'a' + next() % 26; }
    double best[3] = {1e30, 1e30, 1e30}; int64_t sums[3];
    for (int round = 0; round < 300; round++) {
        for (size_t i = 0; i < N; i++) { lengths[i] = from + next() % (to - from + 1); starts[i] = next() % (sizeof a - 64); }
        int k = round % 3;
        for (int j = 0; j < 3; j++, k = (k + 1) % 3) {
            double t = now();
            sums[k] = (k == 0 ? old_order : k == 1 ? new_order : native_order)(a, sizeof a, b, sizeof b, starts, lengths, N);
            t = (now() - t) / N; if (t < best[k]) best[k] = t;
        }
        if (sums[0] != sums[1] || sums[0] != sums[2]) { printf("they differ\n"); return 1; }
    }
    printf("%zu to %zu bytes: old %.2f, new %.2f, native %.2f ns; new by old %.2f\n", from, to, best[0], best[1], best[2], best[1] / best[0]);
}
