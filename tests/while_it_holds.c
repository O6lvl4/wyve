// The same with each question written out, which say where Wyve has to stop, and nowhere else
#include <setjmp.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
typedef size_t U;
#define A const int *xs, const int *ys, int *out, U n, U m, U p, U q
typedef int F(A);
F Holds_merge_and_into_count_room_from_to_, Holds_insert_and_into_count_room_from_to_, Holds_down_and_into_count_room_from_to_, Holds_leave_and_into_count_room_from_to_, Holds_apart_and_into_count_room_from_to_, Holds_twos_and_into_count_room_from_to_, Holds_meet_and_into_count_room_from_to_;
static F *const all[] = {Holds_merge_and_into_count_room_from_to_, Holds_insert_and_into_count_room_from_to_, Holds_down_and_into_count_room_from_to_, Holds_leave_and_into_count_room_from_to_, Holds_apart_and_into_count_room_from_to_, Holds_twos_and_into_count_room_from_to_, Holds_meet_and_into_count_room_from_to_};
static sigjmp_buf back, over;
static void stopped(int s) { siglongjmp(back, 1); }
static unsigned seed = 9;
static unsigned any(void) { seed = seed * 1664525 + 1013904223; return seed >> 5; }
static U at(U i, U n) { if (i >= n) siglongjmp(over, 1); return i; }
static U less(U a, U b) { if (a < b) siglongjmp(over, 1); return a - b; }
#define X(i) xs[at(i, n)]
#define Y(i) ys[at(i, n)]
#define O(i) out[at(i, m)]
static int f0(A) { U a = p, b = 0, k = 0; while (a < n && b < q) { if (X(a) <= Y(b)) { O(k) = X(a); a++; } else { O(k) = Y(b); b++; } k++; } return (int)k; }
static int f1(A) { for (U i = 0; i < n; i++) { int v = X(i); U j = i; while (j > 0 && O(j - 1) > v) { int w = O(j - 1); O(j) = w; j--; } O(j) = v; } return 1; }
static int f2(A) { int s = 0; for (U i = 0; i < q; i++) { U j = p + i; while (j > 0 && Y(j - 1) > 3) { s ^= Y(j - 1); O(j - 1) = s; j--; } O(j) = s; } return s; }
static int f3(A) { U a = p, b = 0; int s = 0; while (a < n && b < n) { if (X(a) == 7) break; if (Y(b) == 5) { b += 2; a = b; continue; } a++; b++; s ^= X(a - 1) + Y(b - 1); if (a < m) O(a) = s; } return s ^ (int)(a + b); }
static int f4(A) { U k = p; for (U i = 0; i < n; i++) { if (X(i) > 4) { if (k > 0) k--; O(k) = X(i); } else { k /= 2; O(k) = Y(i); k += 3; } if (Y(i) > 4) O(k) = 1; else O(k) = X(i) / 2; } return (int)k; }
static int f5(A) { int s = 0; for (U i = 0; i < n; i++) { U j = i; while (j > 0 && X(j) > 2) { s ^= X(j); j = less(j, 2); } s ^= Y(j); } return s; }
static int f6(A) { U a = 0, b = n; int s = 0; while (a < b && a != q) { b = less(b, 1); s ^= X(a) - Y(b); if (X(a) > Y(b)) a++; else b = less(b, (U)(X(b) & 1)); } return s ^ (int)b; }
static F *const same[] = {f0, f1, f2, f3, f4, f5, f6};
int main(void)
{
    static int xs[80], ys[80], o[120], r[120]; static int stops[7], wrong[7]; int goes = 0;
    signal(SIGILL, stopped); signal(SIGTRAP, stopped);
    for (int turn = 0; turn < 210000; turn++) {
        int f = turn % 7, most = any() % 3 ? 10 : 3; U n = any() % 80, m = any() % 2 ? n + any() % 40 : any() % 100, p = any() % 3 ? any() % 8 : any() % 100, q = any() % 2 ? n : any() % 90;
        for (int i = 0; i < 80; i++) { xs[i] = (int)(any() % (unsigned)most); ys[i] = (int)(any() % (unsigned)most) + (any() % 2 ? 2 : 0); }
        for (int i = 0; i < 120; i++) o[i] = r[i] = -7;
        volatile int bad = 0; volatile int want = 0;
        if (sigsetjmp(over, 0)) bad = 1; else want = same[f](xs, ys, r, n, m, p, q);
        if (sigsetjmp(back, 1)) { if (bad) stops[f]++; else wrong[f]++; continue; }
        int got = all[f](xs, ys, o, n, m, p, q);
        if (bad) goes++; else if (got != want || memcmp(o, r, sizeof o)) wrong[f]++;
    }
    int w = 0, least = 1 << 30, most = 0; for (int f = 0; f < 7; f++) { w += wrong[f]; if (stops[f] < least) least = stops[f]; if (stops[f] > most) most = stops[f]; if (wrong[f]) printf("%d: %d\n", f, wrong[f]); }
    printf("%d wrong; %s have to stop, %d go on\n", w, most > 5000 && most < 29000 ? "many" : "few", goes);
}
