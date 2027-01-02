// The same with each question written out, which say where Wyve has to stop, and nowhere else
#include <setjmp.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
typedef size_t U;
#define A const int *xs, const uint8_t *bs, int *out, U n, U r, U m
typedef int F(A);
F UpTo_distance_and_into_count_room_to_, UpTo_table_and_into_count_room_to_, UpTo_chain_and_into_count_room_to_, UpTo_sums_and_into_count_room_to_, UpTo_apart_and_into_count_room_to_;
static F *const all[] = {UpTo_distance_and_into_count_room_to_, UpTo_table_and_into_count_room_to_, UpTo_chain_and_into_count_room_to_, UpTo_sums_and_into_count_room_to_, UpTo_apart_and_into_count_room_to_};
static sigjmp_buf back, over;
static void stopped(int s) { siglongjmp(back, 1); }
static unsigned seed = 9;
static unsigned any(void) { seed = seed * 1664525 + 1013904223; return seed >> 5; }
static U at(U i, U n) { if (i >= n) siglongjmp(over, 1); return i; }
static int fit(int64_t x) { if (x != (int)x) siglongjmp(over, 1); return (int)x; }
static int64_t lo(int64_t a, int64_t b) { return a < b ? a : b; }
static int64_t hi(int64_t a, int64_t b) { return a > b ? a : b; }
#define X(i) xs[at(i, n)]
#define B(i) bs[at(i, n)]
#define O(i) out[at(i, r)]
static int f0(A)
{
    for (U j = 0; j <= m; j++) O(j) = (int)j;
    for (U i = 1; i <= m; i++) { int diag = O(0); O(0) = (int)i; for (U j = 1; j <= m; j++) { int up = O(j), c = B(i) == B(m - j) ? 0 : 1; O(j) = (int)lo(lo(fit(up + 1LL), fit(O(j - 1) + 1LL)), fit((int64_t)diag + c)); diag = up; } }
    return O(m);
}
static int f1(A) { int s = 0; for (U i = 0; i <= m; i++) for (U j = 0; j + 2 <= m; j++) { s ^= X(i * 8 + j); O(j * 8 + i) = X(j + 2); } return s; }
static int f2(A)
{
    for (U i = 0; i < m; i++) O(i + 3) = (int)hi(fit((int64_t)O(i) + X(i)), fit(O(i + 2) - 5LL));
    for (U i = 0; i < 3; i++) for (U j = 2; j < m; j++) O(j) = (int)lo(fit((int64_t)O(j - 1) + X(j)), fit((int64_t)O(j - 2) + X(i)));
    return O(m);
}
static int f3(A) { O(0) = 1; for (int k = 0; k < 2; k++) for (U i = 1; i <= m; i++) O(i) = fit((int64_t)O(i - 1) + X(i)); return O(m); }
static int f4(A) { int s = 0; for (U i = 3; i <= m; i++) for (U j = i; j <= m; j++) { if (B(j) == 9) return s; s ^= fit((int64_t)X(j - i) + X(j)); } return s; }
static F *const same[] = {f0, f1, f2, f3, f4};
int main(void)
{
    static int xs[300], o[300], w[300]; static uint8_t bs[300]; static int stops[5]; int wrong = 0, goes = 0, few = 0;
    signal(SIGILL, stopped); signal(SIGTRAP, stopped);
    for (int turn = 0; turn < 150000; turn++) {
        int f = turn % 5, sharp = any() % 4 == 0; U m = f == 1 ? any() % 8 : any() % 4 ? any() % 20 : any() % 60, n = any() % 2 ? 300 : any() % 90, r = any() % 2 ? 300 : any() % 90;
        if (any() % 50 == 0) m = (U)0 - 1 - any() % 2;
        for (int i = 0; i < 300; i++) { xs[i] = (int)(any() % 2000) - 1000; if (sharp && any() % 40 == 0) xs[i] = any() % 2 ? 2147483000 : -2147483000; bs[i] = (uint8_t)(any() % 5 + (any() % 200 == 0 ? 9 : 0)); o[i] = w[i] = (int)(any() % 3000) - (sharp && any() % 30 == 0 ? 2147480000 : 1500); }
        volatile int bad = 0, want = 0;
        if (sigsetjmp(over, 0)) bad = 1; else want = same[f](xs, bs, w, n, r, m);
        if (sigsetjmp(back, 1)) { if (bad) stops[f]++; else wrong++; continue; }
        int got = all[f](xs, bs, o, n, r, m);
        if (bad) goes++; else if (got != want || memcmp(o, w, sizeof o)) wrong++;
    }
    for (int f = 0; f < 5; f++) if (stops[f] < 1000 || stops[f] > 27000) few++;
    printf("%d wrong; %s have to stop, %d go on\n", wrong, few ? "few or most" : "many", goes);
}
