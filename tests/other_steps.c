// The loops of other_steps.wyv as they are. `bad`: a place that is not there, or a sum that does not fit, and then Wyve has to stop.
#include <signal.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/wait.h>
#include <unistd.h>
static int bad;
static uint64_t seed = 88172645463325252u;
static uint32_t any(void) { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return (uint32_t)(seed >> 16); }
// so that no system keeps a record of each crash
static void stopped(int how) { (void)how; _exit(3); }
#define STOPS(call) ({ fflush(stdout); pid_t p = fork(); if (p == 0) { signal(SIGTRAP, stopped); signal(SIGILL, stopped); call; _exit(0); } int how; waitpid(p, &how, 0); WIFEXITED(how) && WEXITSTATUS(how) == 3; })
static size_t many;
static size_t sub(size_t a, size_t b) { if (a < b) { bad = 1; return 0; } return a - b; }
static int *at(int *x, size_t k) { static int none; if (k >= many) bad = 1; if (bad) { none = 0; return &none; } return x + k; }
static int add(int a, int b) { int r; if (__builtin_add_overflow(a, b, &r)) bad = 1; return r; }
static int take(int a, int b) { int r; if (__builtin_sub_overflow(a, b, &r)) bad = 1; return r; }
static int mul(int a, int b) { int r; if (__builtin_mul_overflow(a, b, &r)) bad = 1; return r; }
extern int64_t OtherSteps_down_with_count_from_to_(int *, int *, size_t, size_t, size_t);
static int64_t c_down(int *x, int *y, size_t n, size_t from, size_t to) { int s = 0; size_t i = 0; for (i = n; !bad && i > 0; i--) s = add(s, *at(x, sub(i, 1))); if (i >> 63) bad = 1; return (int64_t)s * 1000000 + (int64_t)i; }
extern int64_t OtherSteps_far_with_count_from_to_(int *, int *, size_t, size_t, size_t);
static int64_t c_far(int *x, int *y, size_t n, size_t from, size_t to) { int s = 0; size_t i = 0; for (i = from; !bad && i > 3; i--) s = add(s, take(*at(x, sub(i, 1)), *at(y, i))); if (i >> 63) bad = 1; return (int64_t)s * 1000000 + (int64_t)i; }
extern int64_t OtherSteps_until_with_count_from_to_(int *, int *, size_t, size_t, size_t);
static int64_t c_until(int *x, int *y, size_t n, size_t from, size_t to) { int s = 0; size_t i = 0; for (i = from; !bad && i > to; i--) s = add(s, *at(x, i)); if (i >> 63) bad = 1; return (int64_t)s * 1000000 + (int64_t)i; }
extern int64_t OtherSteps_less_with_count_from_to_(int *, int *, size_t, size_t, size_t);
static int64_t c_less(int *x, int *y, size_t n, size_t from, size_t to) { int s = 0; size_t i = 0; for (i = from; !bad && i > to; i--) s = add(s, *at(x, sub(i, 4))); if (i >> 63) bad = 1; return (int64_t)s * 1000000 + (int64_t)i; }
extern int64_t OtherSteps_back_with_count_from_to_(int *, int *, size_t, size_t, size_t);
static int64_t c_back(int *x, int *y, size_t n, size_t from, size_t to) { int s = 0; size_t i = 0; for (i = from; !bad && i > 0; i--) s = add(s, *at(x, sub(i, 5) + 3)); if (i >> 63) bad = 1; return (int64_t)s * 1000000 + (int64_t)i; }
extern int64_t OtherSteps_some_with_count_from_to_(int *, int *, size_t, size_t, size_t);
static int64_t c_some(int *x, int *y, size_t n, size_t from, size_t to) { int s = 0; size_t i = 0; for (i = n; !bad && i != 0; i--) if (*at(x, sub(i, 1)) > 0) s = add(s, *at(y, sub(i, 1))); if (i >> 63) bad = 1; return (int64_t)s * 1000000 + (int64_t)i; }
extern int64_t OtherSteps_copy_with_count_from_to_(int *, int *, size_t, size_t, size_t);
static int64_t c_copy(int *x, int *y, size_t n, size_t from, size_t to) { int s = 0; size_t i = 0; for (i = n; !bad && i > 0; i--) { int e = add(*at(x, sub(i, 1)), 7); *at(y, sub(i, 1)) = e; } if (i >> 63) bad = 1; return (int64_t)s * 1000000 + (int64_t)i; }
extern int64_t OtherSteps_move_with_count_from_to_(int *, int *, size_t, size_t, size_t);
static int64_t c_move(int *x, int *y, size_t n, size_t from, size_t to) { int s = 0; size_t i = 0; for (i = from; !bad && i > 0; i--) { int e = *at(x, sub(i, 1)); *at(x, i) = e; } if (i >> 63) bad = 1; return (int64_t)s * 1000000 + (int64_t)i; }
extern int64_t OtherSteps_turn_with_count_from_to_(int *, int *, size_t, size_t, size_t);
static int64_t c_turn(int *x, int *y, size_t n, size_t from, size_t to) { int s = 0; size_t i = 0; for (i = n; !bad && i > 0; i--) { int e = *at(x, sub(i, 1)); *at(y, sub(n, i)) = e; } if (i >> 63) bad = 1; return (int64_t)s * 1000000 + (int64_t)i; }
extern int64_t OtherSteps_two_with_count_from_to_(int *, int *, size_t, size_t, size_t);
static int64_t c_two(int *x, int *y, size_t n, size_t from, size_t to) { int s = 0; size_t i = 0; for (i = 0; !bad && i < n; i += 2) s = add(s, *at(x, i)); if (i >> 63) bad = 1; return (int64_t)s * 1000000 + (int64_t)i; }
extern int64_t OtherSteps_pairs_with_count_from_to_(int *, int *, size_t, size_t, size_t);
static int64_t c_pairs(int *x, int *y, size_t n, size_t from, size_t to) { int s = 0; size_t i = 0; for (i = 0; !bad && i + 1 < n; i += 2) s = add(s, take(*at(x, i), *at(x, i + 1))); if (i >> 63) bad = 1; return (int64_t)s * 1000000 + (int64_t)i; }
extern int64_t OtherSteps_pairs2_with_count_from_to_(int *, int *, size_t, size_t, size_t);
static int64_t c_pairs2(int *x, int *y, size_t n, size_t from, size_t to) { int s = 0; size_t i = 0; for (i = from; !bad && i < to; i += 2) s = add(s, add(mul(*at(x, i), 2), *at(y, i + 1))); if (i >> 63) bad = 1; return (int64_t)s * 1000000 + (int64_t)i; }
extern int64_t OtherSteps_seven_with_count_from_to_(int *, int *, size_t, size_t, size_t);
static int64_t c_seven(int *x, int *y, size_t n, size_t from, size_t to) { int s = 0; size_t i = 0; for (i = from; !bad && i < n; i += 7) { int e = take(*at(x, i), 5); *at(y, i) = e; } if (i >> 63) bad = 1; return (int64_t)s * 1000000 + (int64_t)i; }
extern int64_t OtherSteps_three_with_count_from_to_(int *, int *, size_t, size_t, size_t);
static int64_t c_three(int *x, int *y, size_t n, size_t from, size_t to) { int s = 0; size_t i = 0; for (i = from; !bad && i + 2 < to; i += 3) { int e = add(*at(x, i), *at(x, i + 2)); *at(x, i + 1) = e; } if (i >> 63) bad = 1; return (int64_t)s * 1000000 + (int64_t)i; }
extern int64_t OtherSteps_early_with_count_from_to_(int *, int *, size_t, size_t, size_t);
static int64_t c_early(int *x, int *y, size_t n, size_t from, size_t to) { int s = 0; size_t i = 0; for (i = from; !bad && i < n; i += 4) s = add(s, *at(x, sub(i, 2))); if (i >> 63) bad = 1; return (int64_t)s * 1000000 + (int64_t)i; }
extern int64_t OtherSteps_left_with_count_from_to_(int *, int *, size_t, size_t, size_t);
static int64_t c_left(int *x, int *y, size_t n, size_t from, size_t to) { int s = 0; size_t i = 0; for (i = from; !bad && i > 0; i--) if (*at(x, sub(i, 1)) == 77) s = add(s, *at(y, 0)); else s = add(s, 1); if (i >> 63) bad = 1; return (int64_t)s * 1000000 + (int64_t)i; }
int main(void)
{
    int64_t (*c[])(int *, int *, size_t, size_t, size_t) = {c_down, c_far, c_until, c_less, c_back, c_some, c_copy, c_move, c_turn, c_two, c_pairs, c_pairs2, c_seven, c_three, c_early, c_left};
    int64_t (*w[])(int *, int *, size_t, size_t, size_t) = {OtherSteps_down_with_count_from_to_, OtherSteps_far_with_count_from_to_, OtherSteps_until_with_count_from_to_, OtherSteps_less_with_count_from_to_, OtherSteps_back_with_count_from_to_, OtherSteps_some_with_count_from_to_, OtherSteps_copy_with_count_from_to_, OtherSteps_move_with_count_from_to_, OtherSteps_turn_with_count_from_to_, OtherSteps_two_with_count_from_to_, OtherSteps_pairs_with_count_from_to_, OtherSteps_pairs2_with_count_from_to_, OtherSteps_seven_with_count_from_to_, OtherSteps_three_with_count_from_to_, OtherSteps_early_with_count_from_to_, OtherSteps_left_with_count_from_to_};
    int wrong = 0, fit[16] = {0}, not = 0;
    static int x[3100], y[3100], x2[3100], y2[3100];
    for (int r = 0; r < 96000; r++) {
        size_t n = any() % (r % 16 < 13 ? 90 : 3000);
        int k = r % 16, large = any() % 8 == 0;
        many = n;
        for (size_t i = 0; i < 3100; i++) { x[i] = x2[i] = large ? (int)any() >> any() % 24 : any() % 200 - 100; y[i] = y2[i] = any() % 100 - 50; }
        size_t from = any() % 3 ? n - any() % 4 * (n > 3) - (n > 0) : any() % (n + 4), to = any() % 3 ? n - any() % 3 * (n > 2) : any() % (n + 3);
        if (k == 2 || k == 3) to = any() % 6;
        if (k > 10 && any() % 4) from = any() % 5;
        if (any() % 200 == 0) from = (size_t)0 - any() % 9;
        // it would go round for too long
        if (k < 9 && k != 0 && from > 5000) from = 5000;
        bad = 0;
        int64_t s = c[k](x2, y2, n, from, to);
        if (!bad) {
            fit[k]++;
            wrong += w[k](x, y, n, from, to) != s;
            for (size_t i = 0; i < n + 20; i++) wrong += (x[i] != x2[i]) + (y[i] != y2[i]);
        } else if (not < 400) { not++; wrong += !STOPS({ volatile int64_t v = w[k](x, y, n, from, to); (void)v; }); }
    }
    int enough = not >= 400;
    for (int k = 0; k < 16; k++) enough = enough && fit[k] > 200;
    if (!enough) for (int k = 0; k < 16; k++) fprintf(stderr, "%d: %d\n", k, fit[k]);
    printf("%d wrong, %s\n", wrong, enough ? "enough of both" : "too few");
    return wrong != 0;
}
