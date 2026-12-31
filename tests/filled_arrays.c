// The loops of filled_arrays.wyv as they are. `bad`: a number that does not fit, or a place that is not there, and then Wyve has to stop.
#include <signal.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/wait.h>
#include <unistd.h>
extern int64_t Filled_longs_from_times_room_(int64_t, int64_t, int64_t, size_t);
extern int64_t Filled_ints_from_times_room_(int, int, int, size_t);
extern int64_t Filled_read_count_plus_room_of_(const int *, size_t, int, size_t, size_t);
extern int64_t Filled_pairs_plus_room_(int, int, size_t);
extern int64_t Filled_more_after_room_(int64_t, int64_t, size_t);
extern int64_t Filled_square_from_room_(int64_t, int64_t, size_t);
extern int64_t Filled_again_(int);
static uint64_t seed = 88172645463325252u;
static uint32_t any(void) { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return (uint32_t)(seed >> 16); }
static void stopped(int how) { (void)how; _exit(3); }
#define STOPS(call) ({ fflush(stdout); pid_t p = fork(); if (p == 0) { signal(SIGTRAP, stopped); signal(SIGILL, stopped); call; _exit(0); } int how; waitpid(p, &how, 0); WIFEXITED(how) && WEXITSTATUS(how) == 3; })
static int xs[400];
// what each program is given
static int64_t n, first, k, had;
static size_t room, m;
static int64_t call(int way)
{
    switch (way) {
    case 0: return Filled_longs_from_times_room_(n, first, k, room);
    case 1: return Filled_ints_from_times_room_((int)n, (int)first, (int)k, room);
    case 2: return Filled_read_count_plus_room_of_(xs, (size_t)n, (int)k, room, m);
    case 3: return Filled_pairs_plus_room_((int)n, (int)k, room);
    case 4: return Filled_more_after_room_(n, had, room);
    case 5: return Filled_square_from_room_(n, first, room);
    default: return Filled_again_((int)n);
    }
}
static int is_int(int64_t x) { return x == (int)x; }
// 1 if it stops
static int plain(int way, int64_t *out)
{
    static int64_t v[4096], w[4096];
    int64_t c = 0, s = 0;
    if (way == 0) for (int64_t i = first; i < n; i++) { int64_t a; if (__builtin_mul_overflow(i, 17, &a) || __builtin_add_overflow(a, k, &a)) return 1; v[c++] = a % 997; }
    if (way == 1) for (int64_t i = first; i < n; i++) { if (!is_int(i * 3) || !is_int(i * 3 - k)) return 1; v[c++] = i * 3 - k; }
    if (way == 2) for (int64_t i = 0; i < n; i++) { if ((size_t)i >= m || !is_int(xs[i] / 2 + (int64_t)k)) return 1; v[c++] = xs[i] / 2 + k; }
    if (way == 3) for (int64_t i = 0; i < n; i++) { int64_t both = i % 100 + k; if (!is_int(both) || !is_int(both * 2)) return 1; v[c] = both; w[c++] = both * 2; }
    if (way == 4) { for (int64_t i = 0; i < had; i++) v[c++] = i; for (int64_t i = 0; i < n; i++) v[c++] = i * 5; }
    if (way == 5) for (int64_t i = first; i < n; i++) { int64_t a; if (__builtin_mul_overflow(i, i, &a) || __builtin_add_overflow(a, 1, &a)) return 1; v[c++] = a; }
    if (way == 6) {
        for (int r = 0; r < 4; r++) {
            for (int64_t i = 0; i < n; i++) s = (s * 31 + i + r) % 1000003;
            s = (s * 31 + 7) % 1000003;
            s = (s * 31 + 9) % 1000003 + n + 2;
        }
        *out = s;
        return 0;
    }
    s = c;
    for (int64_t i = 0; i < c; i++) s = (s * 31 + (way == 5 ? v[i] % 1000 : v[i] + (way == 3 ? w[i] : 0))) % 1000003;
    *out = s;
    return 0;
}
int main(void)
{
    int wrong = 0, fit = 0, not = 0;
    for (int r = 0; r < 9000; r++) {
        int64_t many = any() % (r % 6 ? 40 : 400);
        room = any() % 3 == 0 ? 0 : any() % 3 == 0 ? (size_t)many : any() % 100;
        for (int i = 0; i < 400; i++) xs[i] = any() % 50 ? (int)(any() % 2001) - 1000 : (int)any();
        for (int way = 0; way < 7; way++) {
            int far = any() % 3 == 0, isInt = way == 1 || way == 3;
            first = 0;
            if (way == 0 || way == 1 || way == 5) first = any() % 2 ? -(int64_t)(any() % 50) : any() % 50;
            // near where the numbers that are asked about end, and where a type does
            static const int64_t ends[] = {INT64_C(1) << 56, INT64_C(1) << 58, INT64_MAX / 17, INT64_MAX - 500, -(INT64_C(1) << 56), INT64_MIN / 17, INT64_MIN + 500, INT64_C(1) << 31, INT64_C(3037000499)};
            static const int small[] = {1 << 26, INT32_MAX / 3, INT32_MAX - 500, -(1 << 26), INT32_MIN / 3, INT32_MIN + 500, 1 << 24};
            if (far && (way == 0 || way == 5)) first = ends[any() % 9] - any() % 400;
            if (far && way == 1) first = small[any() % 7] - (int)(any() % 400);
            n = first + many;
            if (way == 1 && n > INT32_MAX) n = INT32_MAX;
            k = any() % 4 ? (int64_t)(any() % 200) - 100 : isInt || way == 2 ? (any() & 1 ? 1 : -1) * (int64_t)(INT32_MAX - (int)(any() % 1200)) : (any() & 1 ? 1 : -1) * (INT64_MAX - (int64_t)any());
            if (way == 3 && any() % 2) k /= 2;
            m = way == 2 && any() % 6 == 0 && n > 0 ? (size_t)n - 1 : 400;
            had = any() % 60;
            int64_t want = 0;
            if (plain(way, &want)) {
                if (not++ < 250 && !STOPS(call(way))) { wrong++; printf("way %d, %lld from %lld and %lld: does not stop\n", way, (long long)n, (long long)first, (long long)k); }
                continue;
            }
            int64_t got = call(way);
            fit++;
            if (got != want) { wrong++; printf("way %d, %lld from %lld and %lld, room for %zu: %lld and not %lld\n", way, (long long)n, (long long)first, (long long)k, room, (long long)got, (long long)want); }
        }
        if (wrong > 20) break;
    }
    printf("%d wrong, ", wrong);
    puts(fit > 30000 && not > 250 ? "enough of both" : "too few of a kind");
    return wrong != 0;
}
