// The loops of other_places.wyv as they are. `bad`: a place that is not there, or a number that does not fit, and then Wyve has to stop.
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
#define P(x, k) (*at(x, k))
static size_t u(int a) { if (a < 0) { bad = 1; return 0; } return (size_t)a; }
extern int64_t OtherPlaces_upTo_with_count_from_to_down_up_(int *, int *, size_t, size_t, size_t, int, int);
static int64_t c_upTo(int *x, int *y, size_t n, size_t from, size_t to, int a, int b) { int s = 0; size_t r = 0; size_t i; for (i = 1; !bad && i <= to; i++) s = add(s, P(x, sub(i, 1))); r = i; if (r >> 63) bad = 1; return (int64_t)s * 100000 + (int64_t)r; }
extern int64_t OtherPlaces_upToAt_with_count_from_to_down_up_(int *, int *, size_t, size_t, size_t, int, int);
static int64_t c_upToAt(int *x, int *y, size_t n, size_t from, size_t to, int a, int b) { int s = 0; size_t r = 0; size_t i; for (i = from; !bad && i <= to; i++) s = add(s, P(x, i)); r = i; if (r >> 63) bad = 1; return (int64_t)s * 100000 + (int64_t)r; }
extern int64_t OtherPlaces_upByTwo_with_count_from_to_down_up_(int *, int *, size_t, size_t, size_t, int, int);
static int64_t c_upByTwo(int *x, int *y, size_t n, size_t from, size_t to, int a, int b) { int s = 0; size_t r = 0; size_t i; for (i = from; !bad && i <= to; i += 2) s = add(s, P(x, i)); r = i; if (r >> 63) bad = 1; return (int64_t)s * 100000 + (int64_t)r; }
extern int64_t OtherPlaces_downFirst_with_count_from_to_down_up_(int *, int *, size_t, size_t, size_t, int, int);
static int64_t c_downFirst(int *x, int *y, size_t n, size_t from, size_t to, int a, int b) { int s = 0; size_t r = 0; size_t i = to; while (!bad && i > 0) { i--; s = add(s, take(P(x, i), P(y, i))); } r = i; if (r >> 63) bad = 1; return (int64_t)s * 100000 + (int64_t)r; }
extern int64_t OtherPlaces_downFirstTo_with_count_from_to_down_up_(int *, int *, size_t, size_t, size_t, int, int);
static int64_t c_downFirstTo(int *x, int *y, size_t n, size_t from, size_t to, int a, int b) { int s = 0; size_t r = 0; size_t i = to; while (!bad && i > from) { i--; int e = add(P(x, i), 3); *at(y, i) = e; } r = i; if (r >> 63) bad = 1; return (int64_t)s * 100000 + (int64_t)r; }
extern int64_t OtherPlaces_mirror_with_count_from_to_down_up_(int *, int *, size_t, size_t, size_t, int, int);
static int64_t c_mirror(int *x, int *y, size_t n, size_t from, size_t to, int a, int b) { int s = 0; size_t r = 0; for (size_t i = from; !bad && i < to; i++) s = add(s, P(x, sub(sub(n, 1), i))); if (r >> 63) bad = 1; return (int64_t)s * 100000 + (int64_t)r; }
extern int64_t OtherPlaces_mirrorTwo_with_count_from_to_down_up_(int *, int *, size_t, size_t, size_t, int, int);
static int64_t c_mirrorTwo(int *x, int *y, size_t n, size_t from, size_t to, int a, int b) { int s = 0; size_t r = 0; for (size_t i = from; !bad && i < to; i++) { int e = P(x, sub(sub(n, i), 1)); *at(y, i) = e; } if (r >> 63) bad = 1; return (int64_t)s * 100000 + (int64_t)r; }
extern int64_t OtherPlaces_mirrorEnd_with_count_from_to_down_up_(int *, int *, size_t, size_t, size_t, int, int);
static int64_t c_mirrorEnd(int *x, int *y, size_t n, size_t from, size_t to, int a, int b) { int s = 0; size_t r = 0; for (size_t i = 0; !bad && i < n; i++) s = add(s, P(x, sub(to, i)) ^ P(y, i)); if (r >> 63) bad = 1; return (int64_t)s * 100000 + (int64_t)r; }
extern int64_t OtherPlaces_twice_with_count_from_to_down_up_(int *, int *, size_t, size_t, size_t, int, int);
static int64_t c_twice(int *x, int *y, size_t n, size_t from, size_t to, int a, int b) { int s = 0; size_t r = 0; for (size_t i = 0; !bad && i < n / 2; i++) s = add(s, take(P(x, 2 * i), P(x, 2 * i + 1))); if (r >> 63) bad = 1; return (int64_t)s * 100000 + (int64_t)r; }
extern int64_t OtherPlaces_threes_with_count_from_to_down_up_(int *, int *, size_t, size_t, size_t, int, int);
static int64_t c_threes(int *x, int *y, size_t n, size_t from, size_t to, int a, int b) { int s = 0; size_t r = 0; for (size_t i = 0; !bad && i < to; i++) { int e = P(x, i * 3 + from); *at(y, i) = e; } if (r >> 63) bad = 1; return (int64_t)s * 100000 + (int64_t)r; }
extern int64_t OtherPlaces_spread_with_count_from_to_down_up_(int *, int *, size_t, size_t, size_t, int, int);
static int64_t c_spread(int *x, int *y, size_t n, size_t from, size_t to, int a, int b) { int s = 0; size_t r = 0; for (size_t i = 0; !bad && i < to; i++) { int e = take(P(x, i), 1); *at(y, from + 2 * i) = e; } if (r >> 63) bad = 1; return (int64_t)s * 100000 + (int64_t)r; }
extern int64_t OtherPlaces_intDown_with_count_from_to_down_up_(int *, int *, size_t, size_t, size_t, int, int);
static int64_t c_intDown(int *x, int *y, size_t n, size_t from, size_t to, int a, int b) { int s = 0; size_t r = 0; int i; for (i = a; !bad && i >= 0; i--) s = add(s, P(x, u(i))); r = u(add(i, 9)); if (r >> 63) bad = 1; return (int64_t)s * 100000 + (int64_t)r; }
extern int64_t OtherPlaces_intDownTo_with_count_from_to_down_up_(int *, int *, size_t, size_t, size_t, int, int);
static int64_t c_intDownTo(int *x, int *y, size_t n, size_t from, size_t to, int a, int b) { int s = 0; size_t r = 0; int i; for (i = a; !bad && i > b; i--) s = add(s, P(x, u(take(i, 1)))); r = u(i); if (r >> 63) bad = 1; return (int64_t)s * 100000 + (int64_t)r; }
extern int64_t OtherPlaces_intUp_with_count_from_to_down_up_(int *, int *, size_t, size_t, size_t, int, int);
static int64_t c_intUp(int *x, int *y, size_t n, size_t from, size_t to, int a, int b) { int s = 0; size_t r = 0; int i; for (i = b; !bad && i < a; i++) s = add(s, take(P(x, u(i)), P(x, u(add(i, 1))))); r = u(i); if (r >> 63) bad = 1; return (int64_t)s * 100000 + (int64_t)r; }
extern int64_t OtherPlaces_intUpTo_with_count_from_to_down_up_(int *, int *, size_t, size_t, size_t, int, int);
static int64_t c_intUpTo(int *x, int *y, size_t n, size_t from, size_t to, int a, int b) { int s = 0; size_t r = 0; int i; for (i = b; !bad && i <= a; i = add(i, 3)) { int e = P(x, u(i)); *at(y, u(i)) = e; } r = u(i); if (r >> 63) bad = 1; return (int64_t)s * 100000 + (int64_t)r; }
extern int64_t OtherPlaces_intEnd_with_count_from_to_down_up_(int *, int *, size_t, size_t, size_t, int, int);
static int64_t c_intEnd(int *x, int *y, size_t n, size_t from, size_t to, int a, int b) { int s = 0; size_t r = 0; for (int i = 0; !bad && i < (int)n - 1; i++) { int e = P(x, u(i + 1)); *at(y, u(i)) = e; } if (r >> 63) bad = 1; return (int64_t)s * 100000 + (int64_t)r; }
extern int64_t OtherPlaces_intSome_with_count_from_to_down_up_(int *, int *, size_t, size_t, size_t, int, int);
static int64_t c_intSome(int *x, int *y, size_t n, size_t from, size_t to, int a, int b) { int s = 0; size_t r = 0; for (int i = b; !bad && i < a; i++) if (P(x, u(i)) > 0) s = add(s, P(y, u(take(i, 2)))); if (r >> 63) bad = 1; return (int64_t)s * 100000 + (int64_t)r; }
int main(void)
{
    int64_t (*c[])(int *, int *, size_t, size_t, size_t, int, int) = {c_upTo, c_upToAt, c_upByTwo, c_downFirst, c_downFirstTo, c_mirror, c_mirrorTwo, c_mirrorEnd, c_twice, c_threes, c_spread, c_intDown, c_intDownTo, c_intUp, c_intUpTo, c_intEnd, c_intSome};
    int64_t (*w[])(int *, int *, size_t, size_t, size_t, int, int) = {OtherPlaces_upTo_with_count_from_to_down_up_, OtherPlaces_upToAt_with_count_from_to_down_up_, OtherPlaces_upByTwo_with_count_from_to_down_up_, OtherPlaces_downFirst_with_count_from_to_down_up_, OtherPlaces_downFirstTo_with_count_from_to_down_up_, OtherPlaces_mirror_with_count_from_to_down_up_, OtherPlaces_mirrorTwo_with_count_from_to_down_up_, OtherPlaces_mirrorEnd_with_count_from_to_down_up_, OtherPlaces_twice_with_count_from_to_down_up_, OtherPlaces_threes_with_count_from_to_down_up_, OtherPlaces_spread_with_count_from_to_down_up_, OtherPlaces_intDown_with_count_from_to_down_up_, OtherPlaces_intDownTo_with_count_from_to_down_up_, OtherPlaces_intUp_with_count_from_to_down_up_, OtherPlaces_intUpTo_with_count_from_to_down_up_, OtherPlaces_intEnd_with_count_from_to_down_up_, OtherPlaces_intSome_with_count_from_to_down_up_};
    int wrong = 0, fit[17] = {0}, not[17] = {0};
    static int x[3100], y[3100], x2[3100], y2[3100];
    for (int r = 0; r < 102000; r++) {
        size_t n = any() % (r % 16 < 13 ? 90 : 3000);
        int k = r % 17, large = any() % 8 == 0;
        many = n;
        for (size_t i = 0; i < 3100; i++) { x[i] = x2[i] = large ? (int)any() >> any() % 24 : (int)(any() % 200) - 100; y[i] = y2[i] = (int)(any() % 100) - 50; }
        size_t from = any() % 3 ? any() % 4 : any() % (n + 4), to = any() % 3 ? n - any() % 2 * (n > 2) : any() % (n + 3);
        if (k == 7) to = n - (n > 0) + (any() % 5 == 0);
        if (k == 9) to = n / 3 - any() % 2 * (n > 8);
        if (k == 10) to = n / 2 - any() % 3 * (n > 8);
        int a = any() % 4 ? (int)n - (int)(any() % 3) : (int)(any() % 100) - 10, b = any() % 4 ? (int)(any() % 4) : (int)(any() % 100) - 10;
        int ends[] = {INT32_MAX, INT32_MAX - 1, INT32_MIN, INT32_MIN + 1, 1 << 30, -1};
        // no more than one of them, as it would go round for too long
        if (any() % 50 == 0) { if (any() % 2) a = ends[any() % 6]; else b = ends[any() % 6]; }
        if (any() % 200 == 0) from = (size_t)0 - any() % 9;
        bad = 0;
        int64_t s = c[k](x2, y2, n, from, to, a, b);
        if (!bad) {
            fit[k]++;
            wrong += w[k](x, y, n, from, to, a, b) != s;
            for (size_t i = 0; i < n + 20; i++) wrong += (x[i] != x2[i]) + (y[i] != y2[i]);
        } else if (not[k] < 40) { not[k]++; wrong += !STOPS({ volatile int64_t v = w[k](x, y, n, from, to, a, b); (void)v; }); }
    }
    int enough = 1;
    for (int k = 0; k < 17; k++) enough = enough && fit[k] > 200 && (not[k] >= 20 || k == 15); // one has nothing that could go wrong
    if (!enough) for (int k = 0; k < 17; k++) fprintf(stderr, "%d: %d %d\n", k, fit[k], not[k]);
    printf("%d wrong, %s\n", wrong, enough ? "enough of both" : "too few");
    return wrong != 0;
}
