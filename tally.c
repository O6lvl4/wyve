#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
typedef const uint8_t B;
#define NI __attribute__((noinline))
NI void plain(int *c, B *x, size_t n, int s) { for (size_t i = 0; i < n; i++) { int v; if (__builtin_add_overflow(c[x[i] >> s], 1, &v)) __builtin_trap(); c[x[i] >> s] = v; } }
// c itself is the first table: no zeroing for it. K known to the compiler, steps written out
#define ADD(T, k) T[x[i + k] >> S]++;
#define MERGE(W) for (size_t k = 0; k < K; k++) { unsigned a = 0; for (int j = 0; j < W; j++) a += t[j][k]; int v; if (__builtin_add_overflow(c[k], (int)a, &v)) __builtin_trap(); c[k] = v; }
#define BODY2 { enum { K = 256 >> S }; uint32_t t[2][K]; memset(t, 0, sizeof t); size_t i = 0; \
  for (; i + 8 <= n; i += 8) { ADD(t[0],0) ADD(t[1],1) ADD(t[0],2) ADD(t[1],3) ADD(t[0],4) ADD(t[1],5) ADD(t[0],6) ADD(t[1],7) } for (; i < n; i++) t[0][x[i] >> S]++; MERGE(2) }
#define BODY4 { enum { K = 256 >> S }; uint32_t t[4][K]; memset(t, 0, sizeof t); size_t i = 0; \
  for (; i + 8 <= n; i += 8) { ADD(t[0],0) ADD(t[1],1) ADD(t[2],2) ADD(t[3],3) ADD(t[0],4) ADD(t[1],5) ADD(t[2],6) ADD(t[3],7) } for (; i < n; i++) t[0][x[i] >> S]++; MERGE(4) }
#define BODY8 { enum { K = 256 >> S }; uint32_t t[8][K]; memset(t, 0, sizeof t); size_t i = 0; \
  for (; i + 8 <= n; i += 8) { ADD(t[0],0) ADD(t[1],1) ADD(t[2],2) ADD(t[3],3) ADD(t[4],4) ADD(t[5],5) ADD(t[6],6) ADD(t[7],7) } for (; i < n; i++) t[0][x[i] >> S]++; MERGE(8) }
#define TWO(NAME, BODY) NI void NAME##0(int *c, B *x, size_t n) { enum { S = 0 }; BODY } NI void NAME##3(int *c, B *x, size_t n) { enum { S = 3 }; BODY } \
  void NAME(int *c, B *x, size_t n, int s) { if (s) NAME##3(c, x, n); else NAME##0(c, x, n); }
TWO(two, BODY2) TWO(four, BODY4) TWO(eight, BODY8)
typedef void (*F)(int *, B *, size_t, int);
static double now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1e9 + t.tv_nsec; }
int main(void) {
  F f[] = {plain, two, four, eight}; const char *name[] = {"plain", "two", "four", "eight"}; enum { M = 4 };
  const char *kind[] = {"noise", "runs", "flat", "text", "photo"};
  static uint8_t x[1 << 17]; int want[256], c[256];
  for (int s = 0; s <= 3; s += 3) for (int k = 0; k < 5; k++) {
    srand(1); int v = 40; for (size_t i = 0; i < sizeof x; i++) { if (k == 0) v = rand() >> 8; else if (k == 1) { if (rand() % 6 == 0) v = rand() >> 8; } else if (k == 3) v = "  eeeetttaaooinnsshrdlucmfw"[rand() % 27]; else if (k == 4) { v += rand() % 9 - 4; if (v < 0) v = 0; if (v > 255) v = 255; } x[i] = v; }
    printf("shift %d %s\n      n", s, kind[k]); for (int j = 0; j < M; j++) printf("%8s", name[j]); puts("");
    static const size_t ns[2][6] = {{1024, 1536, 2048, 3072, 4096, 6144}, {96, 128, 192, 240, 320, 512}}; for (int z = 0; z < 6; z++) { size_t n = ns[s > 0][z]; printf("%7zu", n);
      for (int j = 0; j < M; j++) { double best = 1e99; int reps = 1 + 40000 / n;
        memset(want, 0, sizeof want); plain(want, x, n, s); memset(c, 0, sizeof c); f[j](c, x, n, s); if (memcmp(c, want, sizeof c)) { puts("WRONG"); return 1; }
        for (int r = 0; r < 200; r++) { size_t off = (r * 64) % (sizeof x - n + 1); memset(c, 0, sizeof c); double t = now(); for (int q = 0; q < reps; q++) f[j](c, x + off, n, s); t = (now() - t) / reps / n; if (t < best) best = t; }
        printf("%8.3f", best); } puts(""); } }
}
