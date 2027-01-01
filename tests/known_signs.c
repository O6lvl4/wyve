// The same in 64 bits, which say where Wyve has to stop, and nowhere else
#include <setjmp.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
typedef void F(const int *, const int *, const uint8_t *, int *, size_t);
F Signs_byteMore_and_bytes_into_count_, Signs_byteLess_and_bytes_into_count_, Signs_fromByte_and_bytes_into_count_, Signs_oneMore_and_bytes_into_count_, Signs_large_and_bytes_into_count_, Signs_largeLess_and_bytes_into_count_;
static F *const all[] = {Signs_byteMore_and_bytes_into_count_, Signs_byteLess_and_bytes_into_count_, Signs_fromByte_and_bytes_into_count_, Signs_oneMore_and_bytes_into_count_, Signs_large_and_bytes_into_count_, Signs_largeLess_and_bytes_into_count_};
static sigjmp_buf back;
static void stopped(int s) { siglongjmp(back, 1); }
static unsigned seed = 9;
static unsigned any(void) { seed = seed * 1664525 + 1013904223; return seed >> 5; }
// most numbers fit; where one may not, it lies close to an edge
static int number(int sharp) { int near = (int)(any() % 600) - 300; return sharp && any() % 30 == 0 ? (int)((any() & 1 ? 2147483648u : 2147483647u - 300) + (unsigned)(any() % 300)) : any() % 3 ? near : (int)(any() * 32) / 4; }
int main(void)
{
    static int xs[200], ys[200], o[200], p[200]; static uint8_t bs[200]; int wrong = 0, stops = 0, goes = 0;
    signal(SIGILL, stopped); signal(SIGTRAP, stopped);
    for (int turn = 0; turn < 120000; turn++) {
        int f = turn % 6, sharp = any() % 2, bad = 0; size_t n = any() % 200;
        for (size_t i = 0; i < n; i++) {
            xs[i] = number(sharp); ys[i] = any() % 2 ? xs[i] : number(sharp); bs[i] = (uint8_t)any();
            if (!sharp && f > 3) { xs[i] /= 8; ys[i] = ys[i] < 0 ? -ys[i] / 2 : ys[i] / 2; }
            int64_t x = xs[i], b = bs[i], y = ys[i] & 2147483647, r = f == 0 ? x + b : f == 1 ? x - b : f == 2 ? b - x : f == 3 ? x + (xs[i] != ys[i]) : f == 4 ? y + x : y - x;
            if (r != (int)r) bad = 1;
            p[i] = (int)r;
        }
        if (sigsetjmp(back, 1)) { if (bad) stops++; else wrong++; continue; }
        all[f](xs, ys, bs, o, n);
        if (bad) goes++; else if (memcmp(o, p, n * sizeof *o)) wrong++;
    }
    printf("%d wrong; %s have to stop, %s have not, %d go on\n", wrong, stops > 10000 ? "many" : "few", stops < 90000 ? "many" : "few", goes);
}
