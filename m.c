#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>

// The sum of a list of numbers, eight bytes at a time: where the next that is no digit stands is worked out, not asked for each.
static inline uint64_t ld8(const uint8_t* p) { uint64_t x; __builtin_memcpy(&x, p, 8); return x; }
static const int64_t tens[9] = {1, 10, 100, 1000, 10000, 100000, 1000000, 10000000, 100000000};
static inline uint64_t eight(uint64_t t) { t = t * 10 + (t >> 8); return (uint32_t)(((t & 0x000000FF000000FFull) * 0x000F424000000064ull + ((t >> 16) & 0x000000FF000000FFull) * 0x0000271000000001ull) >> 32); }
__attribute__((noinline, cold)) static int slowly(const uint8_t* s, size_t i, size_t e, int64_t* sum, int64_t* v) { for (; i < e; i++) if (s[i] == ',') { if (__builtin_add_overflow(*sum, *v, sum)) return 1; *v = 0; } else if (__builtin_mul_overflow(*v, 10, v) || __builtin_add_overflow(*v, (int64_t)s[i] - 48, v)) return 1; return 0; }
__attribute__((noinline)) int64_t s_sum(const uint8_t* s, size_t n) {
  int64_t sum = 0, v = 0; size_t i = 0;
  if (n < 8) { if (slowly(s, 0, n, &sum, &v)) __builtin_trap(); return sum + v; }
  uint64_t end = ld8(s + n - 8);
  for (;;) {
    size_t left = n - i; uint64_t x;
    if (left >= 8) x = ld8(s + i);
    else x = end >> 8 >> (56 - 8 * left) | 0x2cull << 8 * left;             // what is left, and a comma behind it
    uint64_t t = x ^ 0x3030303030303030ull, other = ((t + 0x7676767676767676ull) | t) & 0x8080808080808080ull;
    if (__builtin_expect(other == 0, 0)) { if ((uint64_t)v >> 36) goto slow; v = v * 100000000 + (int64_t)eight(t); i += 8; continue; }
    // four numbers of one digit
    if ((x & 0xff00ff00ff00ff00ull) == 0x2c002c002c002c00ull && (other & 0x0080008000800080ull) == 0 && (uint64_t)v >> 36 == 0) {
      uint64_t d = t & 0x000f000f000f000full; if (__builtin_add_overflow(sum, v * 10 + (int64_t)(d * 0x0001000100010001ull >> 48), &sum)) __builtin_trap(); v = 0; i += 8; if (i > n) return sum; continue; }
    unsigned b = __builtin_ctzll(other), k = b >> 3;                          // b = 8 k + 7
    if (__builtin_expect((uint8_t)(x >> (b - 7)) != ',' || (uint64_t)v >> 36, 0)) goto slow;
    t = t << 1 << (63 - (b - 7));                                             // k digits at the end, zeros before them
    if (__builtin_add_overflow(sum, v * tens[k] + (int64_t)eight(t), &sum)) __builtin_trap();
    v = 0; i += k + 1; if (i > n) return sum; continue;
  slow: { size_t e = left < 8 ? n : i + 8; if (slowly(s, i, e, &sum, &v)) __builtin_trap(); i = e; if (left < 8) return sum + v; }
  } }
typedef int64_t F(const uint8_t*, size_t); F Work_sumOf_;
__attribute__((noinline)) int64_t c_sum(const uint8_t* s, size_t n) { int64_t sum = 0, v = 0; for (size_t i = 0; i < n; i++) if (s[i] == ',') { sum += v; v = 0; } else v = v * 10 + s[i] - 48; return sum + v; }
static double now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1e9 + t.tv_nsec; }
static int cmp(const void* a, const void* b) { double x = *(double*)a, y = *(double*)b; return (x > y) - (x < y); }
enum { N = 1 << 20, K = 3, R = 15 }; static uint8_t s[N];
int main(void) { volatile int64_t sink; F* f[K] = {c_sum, Work_sumOf_, s_sum};
  srand(9); long bad = 0; for (int q = 0; q < 3000000; q++) { uint8_t b[40]; int n = rand() % 41, kind = q % 4; for (int i = 0; i < n; i++) b[i] = kind == 0 ? '0' + rand() % 10 : kind == 1 ? (rand() % 5 ? '0' + rand() % 10 : ',') : kind == 2 ? (rand() % 9 ? '0' + rand() % 10 : rand()) : (rand() % 3 ? ',' : '0' + rand() % 10); for (int i = 0, z = 0; i < n; i++) { z = b[i] == 44 ? 0 : z + 1; if (z > 16) { b[i] = 44; z = 0; } } bad += s_sum(b, n) != c_sum(b, n); }
  printf("lab %ld wrong of 3000000\n", bad);
  for (int kind = 0; kind < 4; kind++) { srand(5);
    if (kind == 0) for (int i = 0, k = 3; i < N; i++) if (k == 0) { s[i] = ','; k = 1 + rand() % 6; } else { s[i] = '0' + rand() % 10; k--; }
    if (kind == 1) for (int i = 0; i < N; i++) s[i] = i % 7 == 6 ? ',' : '0' + rand() % 10;
    if (kind == 2) for (int i = 0, k = 9; i < N; i++) if (k == 0) { s[i] = ','; k = 7 + rand() % 6; } else { s[i] = '0' + rand() % 10; k--; }
    if (kind == 3) for (int i = 0; i < N; i++) s[i] = i & 1 ? ',' : '0' + rand() % 10;
    printf("lab %s\n", (const char*[]){"1 to 6 digits, mixed", "6 digits each", "7 to 12 digits, mixed", "1 digit each"}[kind]);
    int L[] = {8, 12, 16, 25, 40, 60, 80, 128, 240, 1000, N}; for (int q = 0; q < sizeof L / sizeof *L; q++) { int n = L[q]; double t[K][R]; int64_t got[K]; size_t c = N / n;
      for (int r = 0; r < R; r++) for (int j = 0; j < K; j++) { int w = (j + r) % K; int64_t h = 0; double a = now(); for (size_t i = 0; i < c; i++) h += f[w](s + i * n, n); t[w][r] = (now() - a) / c; got[w] = h; sink = h; }
      for (int j = 0; j < K; j++) qsort(t[j], R, 8, cmp); printf("lab %8d  C %10.1f  now %.2f  eight %.2f%s\n", n, t[0][R / 2], t[1][R / 2] / t[0][R / 2], t[2][R / 2] / t[0][R / 2], got[0] == got[1] && got[0] == got[2] ? "" : " WRONG"); } } }
