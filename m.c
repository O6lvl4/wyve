#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
typedef int64_t F(const uint8_t*, size_t);
F w0, w1, w2, w3, w4, w5, w6;
__attribute__((noinline)) int64_t c_sum(const uint8_t* s, size_t n) { int64_t sum = 0, v = 0; for (size_t i = 0; i < n; i++) if (s[i] == ',') { sum += v; v = 0; } else v = v * 10 + s[i] - 48; return sum + v; }
static double now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1e9 + t.tv_nsec; }
static int cmp(const void* a, const void* b) { double x = *(double*)a, y = *(double*)b; return (x > y) - (x < y); }
int main(void) {
  enum { N = 1 << 20, K = 8, R = 15 }; static uint8_t s[N]; srand(5);
  for (int i = 0, k = 3; i < N; i++) if (k == 0) { s[i] = ','; k = 1 + rand() % 6; } else { s[i] = '0' + rand() % 10; k--; }
  F* f[K] = {c_sum, w0, w1, w2, w3, w4, w5, w6}; int L[] = {25, 40, 48, 52, 56, 60, 64, 72, 80, 96, 112, 128, 160, 240}; volatile int64_t sink;
  printf("lab len        C    many48   many64   many80  many112  under48  under80  small80\n");
  for (int q = 0; q < sizeof L / sizeof *L; q++) { int n = L[q]; double t[K][R]; int64_t got[K]; size_t c = N / n;
    for (int r = 0; r < R; r++) for (int j = 0; j < K; j++) { int w = (j + r) % K; int64_t h = 0; double a = now(); for (size_t i = 0; i < c; i++) h += f[w](s + i * n, n); t[w][r] = (now() - a) / c; got[w] = h; sink = h; }
    printf("lab %3d", n); for (int j = 0; j < K; j++) { qsort(t[j], R, 8, cmp); if (j) printf(" %8.2f%s", t[j][R / 2] / t[0][R / 2], got[j] == got[0] ? "" : "WRONG"); else printf(" %8.1f ", t[0][R / 2]); } puts(""); } }
