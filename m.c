#include <stddef.h>
#include <immintrin.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
typedef uint64_t U; typedef const uint8_t* P; typedef __m256i V; enum { L = 1 << 17 };
#define NI __attribute__((noinline))
#define TZ(x) ((int)_tzcnt_u32(x))
#define LOAD __mmask32 k = _bzhi_u32(-1, n); V x = _mm256_maskz_loadu_epi8(k, a), y = _mm256_maskz_loadu_epi8(k, b);
NI int o_c(P a, P b, U n) { return memcmp(a, b, n); }
// a question, and the two bytes once more: today's
NI int o_now(P a, P b, U n) { if (n > 32) return 9; LOAD unsigned d = _mm256_mask_cmpneq_epu8_mask(k, x, y); if (__builtin_expect(!d, 1)) return 0; unsigned i = TZ(d); return a[i] < b[i] ? -1 : 1; }
// which comes first, one that is less or one that is more: no question
NI int o_tz(P a, P b, U n) { if (n > 32) return 9; LOAD int l = TZ(_mm256_cmplt_epu8_mask(x, y)), g = TZ(_mm256_cmpgt_epu8_mask(x, y)); return (l > g) - (l < g); }
// the lowest bit alone is less than another one that is higher; none is 0, so take 1 off first
NI int o_low(P a, P b, U n) { if (n > 32) return 9; LOAD unsigned l = _mm256_cmplt_epu8_mask(x, y), g = _mm256_cmpgt_epu8_mask(x, y); l = _blsi_u32(l) - 1; g = _blsi_u32(g) - 1; return (l > g) - (l < g); }
// the first that differs, and whether it is one that is less
NI int o_and(P a, P b, U n) { if (n > 32) return 9; LOAD unsigned d = _mm256_cmpneq_epu8_mask(x, y), l = _mm256_cmplt_epu8_mask(x, y); unsigned f = _blsi_u32(d); return (f != 0) - 2 * ((f & l) != 0); }
NI int o_two(P a, P b, U n) { if (n > 32) return 9; LOAD unsigned d = _mm256_cmpneq_epu8_mask(x, y), l = _mm256_cmplt_epu8_mask(x, y); return (int)((d != 0) - 2 * (int)(((d & -d) & l) != 0)); }
static double now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1e9 + t.tv_nsec; }
static uint8_t left[8192] __attribute__((aligned(64))), right[8192] __attribute__((aligned(64))); static U starts[L], lengths[L];
typedef int F(P, P, U); static int cmpd(const void* a, const void* b) { double x = *(double*)a, y = *(double*)b; return (x > y) - (x < y); }
static volatile long sink;
int main(void) {
  F* f[] = {o_c, o_now, o_tz, o_low, o_and, o_two}; const char* names[] = {"c", "now", "tz", "low", "and", "two"}; enum { K = 6 };
  srand(1); long bad = 0; for (int q = 0; q < 2000000; q++) { uint8_t x[32], y[32]; int n = rand() % 33; for (int i = 0; i < n; i++) x[i] = y[i] = rand(); for (int z = rand() % 4; z && n; z--) y[rand() % n] = rand(); int c = memcmp(x, y, n); c = (c > 0) - (c < 0); for (int w = 1; w < K; w++) bad += f[w](x, y, n) != c; }
  printf("lab %ld wrong\n", bad);
  for (int i = 0; i < 8192; i++) left[i] = right[i] = 'a' + rand() % 26; for (int i = 40; i < 8192; i += 97) right[i] ^= 1;
  int spans[][2] = {{4, 7}, {8, 16}, {17, 32}, {4, 32}, {1, 32}};
  for (int s = 0; s < 10; s++) { int lo = spans[s % 5][0], hi = spans[s % 5][1], fixed = s >= 5; srand(7); int n = fixed ? 8192 / 8 : L; for (int i = 0; i < n; i++) { starts[i] = fixed ? i % 64 : rand() % 7000; lengths[i] = lo + rand() % (hi - lo + 1); }
    double t[K][25]; long got[K]; int reps = L / n;
    for (int r = 0; r < 25; r++) for (int j = 0; j < K; j++) { int w = (j + r) % K; long h = 0; double a = now(); F* g = f[w]; for (int z = 0; z < reps; z++) for (int i = 0; i < n; i++) { int v = g(left + starts[i], right + starts[i], lengths[i]); h += (v > 0) - (v < 0); } t[w][r] = (now() - a) / L; got[w] = h; sink = h; }
    printf("lab %2d-%d%s", lo, hi, fixed ? " repeated" : "         "); for (int j = 0; j < K; j++) { qsort(t[j], 25, 8, cmpd); if (j) printf("  %s %.2f%s", names[j], t[j][12] / t[0][12], got[j] == got[0] ? "" : "WRONG"); else printf("  c %.2f ns", t[0][12]); } puts(""); } }
