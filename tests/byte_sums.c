// The loops of byte_sums.wyv as they are. `bad`: a sum that does not fit, and then Wyve has to stop.
#include <signal.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>
static int bad;
static uint64_t seed = 88172645463325252u;
static uint32_t any(void) { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return (uint32_t)(seed >> 16); }
// so that no system keeps a record of each crash
static void stopped(int how) { (void)how; _exit(3); }
#define STOPS(call) ({ fflush(stdout); pid_t p = fork(); if (p == 0) { signal(SIGTRAP, stopped); signal(SIGILL, stopped); call; _exit(0); } int how; waitpid(p, &how, 0); WIFEXITED(how) && WEXITSTATUS(how) == 3; })
static int add(int a, int b) { int r; if (__builtin_add_overflow(a, b, &r)) bad = 1; return r; }
static int sub(int a, int b) { int r; if (__builtin_sub_overflow(a, b, &r)) bad = 1; return r; }
#define LOOP(name, start, body) \
    extern int ByteSums_##name##_count_from_(const uint8_t *, size_t, int); \
    static int c_##name(const uint8_t *b, size_t n, int from) { int s = start, v = from; (void)v; for (size_t i = 0; !bad && i < n; i++) { body } return s; }
LOOP(all, from, s = add(s, b[i]);)
LOOP(twice, from, s = add(s, b[i]); s = add(s, b[n - 1 - i]);)
LOOP(masked, from, s = add(s, b[i] * 1000 & 127);)
LOOP(some, from, if (b[i] > 100) s = add(s, b[i]);)
LOOP(last, 0, if (b[i] > 250) v = b[i]; s = add(s, v);)
LOOP(down, from, s = sub(s, b[i]);)
int main(void)
{
    enum { KINDS = 6 };
    static uint8_t b[17000000];
    int (*c[])(const uint8_t *, size_t, int) = {c_all, c_twice, c_masked, c_some, c_last, c_down};
    int (*w[])(const uint8_t *, size_t, int) = {ByteSums_all_count_from_, ByteSums_twice_count_from_, ByteSums_masked_count_from_, ByteSums_some_count_from_, ByteSums_last_count_from_, ByteSums_down_count_from_};
    int wrong = 0, enough = 1, fit[KINDS] = {0}, not[KINDS] = {0};
    for (int r = 0; r < 1200; r++) {
        int k = r % KINDS;
        // some so long that the sum of the largest bytes is just within, or just not
        int is_long = r % 300 < KINDS;
        size_t n = is_long ? (k == 1 ? 4210752 : 8421504) - 3 + any() % 7 : any() % (r % 5 ? 3000 : 30000);
        if (is_long) memset(b, 255, n); else for (size_t i = 0; i < n; i++) b[i] = (uint8_t)(any() % 251);
        if (!is_long && n > 0 && any() % 2) b[any() % n] = 255;
        int from = is_long ? (int)(any() % 300) - 150 : (int)(any() % 2001) - 1000;
        // or a sum that begins close to the end, or a number that is large until a byte takes its place
        if (!is_long && any() % 3 == 0) from = k == 4 ? (int)(any() % 2000000) : (any() % 2 ? 1 : -1) * (INT32_MAX - (int)(any() % (1 + 127 * (uint32_t)n)));
        bad = 0;
        int right = c[k](b, n, from);
        if (bad) { if (not[k]++ < 40 && !STOPS(w[k](b, n, from))) { wrong++; printf("%d of %zu from %d: does not stop\n", k, n, from); } continue; }
        fit[k]++;
        int got = w[k](b, n, from);
        if (got != right) { wrong++; printf("%d of %zu from %d: %d and not %d\n", k, n, from, got, right); }
    }
    for (int k = 0; k < KINDS; k++) enough = enough && fit[k] > 50 && not[k] > 5;
    printf("%d wrong, ", wrong);
    puts(enough ? "enough of both" : "too few of a kind");
    return wrong != 0;
}
