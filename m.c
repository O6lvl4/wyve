// One question for several bytes, instead of one for each: does the sum of a list get as fast as in C?
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
typedef int64_t I; typedef uint64_t U; typedef uint8_t B;
#define F __attribute__((noinline)) static I
#define ADD(s, v) if (__builtin_expect(__builtin_add_overflow(s, v, &s), 0)) __builtin_trap()
#define SLOW(v, c) { if (__builtin_mul_overflow(v, 10, &v) || __builtin_add_overflow(v, (I)c, &v) || __builtin_sub_overflow(v, 48, &v)) __builtin_trap(); }
#define FAST(v, c) v = (I)((U)v * 10 + c - 48)
F plain(const B* s, U n) { I sum = 0, v = 0; for (U i = 0; i < n; i++) if (s[i] == 44) { sum += v; v = 0; } else v = v * 10 + s[i] - 48; return sum + v; }
F now(const B* s, U n) { I sum = 0, v = 0; for (U i = 0; i < n; i++) { B c = s[i]; if (c == 44) { ADD(sum, v); v = 0; } else if (__builtin_expect((v >> 48) == 0, 1)) FAST(v, c); else SLOW(v, c) } ADD(sum, v); return sum; }
#define ONE { B c = s[i]; if (c == 44) { ADD(sum, v); v = 0; } else FAST(v, c); i++; }
#define ONEC { B c = s[i]; if (c == 44) { ADD(sum, v); v = 0; } else if ((v >> 48) == 0) FAST(v, c); else SLOW(v, c) i++; }
// v below 2^32 in size stays below 2^48 for four rounds
#define SMALL(v, k) __builtin_expect((U)(v) + (1ull << (k)) < (2ull << (k)), 1)
F eight(const B* s, U n) { I sum = 0, v = 0; for (U i = 0; i < n;) { if (SMALL(v, 32) && n - i >= 8) { ONE ONE ONE ONE ONE ONE ONE ONE } else ONEC } ADD(sum, v); return sum; }
// the digit first, kept apart from the rest by a barrier: two steps from one value to the next, not three
#define TWO { U d = (U)s[i] - 48; __asm__("" : "+r"(d)); if (d == (U)-4) { ADD(sum, v); v = 0; } else v = (I)((U)v * 10 + d); i++; }
F eight_two(const B* s, U n) { I sum = 0, v = 0; for (U i = 0; i < n;) { if (SMALL(v, 32) && n - i >= 8) { TWO TWO TWO TWO TWO TWO TWO TWO } else ONEC } ADD(sum, v); return sum; }
// 10 v + c - 48 as 2 (5 v - 24) + c: does LLVM keep it?
#define LEA { B c = s[i]; if (c == 44) { ADD(sum, v); v = 0; } else v = (I)(((U)v * 5 - 24) * 2 + c); i++; }
F eight_lea(const B* s, U n) { I sum = 0, v = 0; for (U i = 0; i < n;) { if (SMALL(v, 32) && n - i >= 8) { LEA LEA LEA LEA LEA LEA LEA LEA } else ONEC } ADD(sum, v); return sum; }
// the total asked about in the same question
#define FREE { B c = s[i]; if (c == 44) { sum = (I)((U)sum + v); v = 0; } else FAST(v, c); i++; }
F eight_free(const B* s, U n) { I sum = 0, v = 0; for (U i = 0; i < n;) { if (SMALL(v, 32) && SMALL(sum, 61) && n - i >= 8) { FREE FREE FREE FREE FREE FREE FREE FREE } else ONEC } ADD(sum, v); return sum; }
#define TWOF { U d = (U)s[i] - 48; __asm__("" : "+r"(d)); if (d == (U)-4) { sum = (I)((U)sum + v); v = 0; } else v = (I)((U)v * 10 + d); i++; }
F eight_both(const B* s, U n) { I sum = 0, v = 0; for (U i = 0; i < n;) { if (SMALL(v, 32) && SMALL(sum, 61) && n - i >= 8) { TWOF TWOF TWOF TWOF TWOF TWOF TWOF TWOF } else ONEC } ADD(sum, v); return sum; }
#define V(X) X(plain) X(now) X(eight) X(eight_two) X(eight_lea) X(eight_free) X(eight_both)
#define NM(f) {#f, f},
static struct { const char* n; I (*f)(const B*, U); } v[] = {V(NM)};
static double t0(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1e3 + t.tv_nsec / 1e6; }
static int cmpd(const void* a, const void* b) { double x = *(double*)a, y = *(double*)b; return (x > y) - (x < y); }
int main(void) {
  enum { N = 1 << 20, K = sizeof v / sizeof *v, R = 61 }; B* s = malloc(N); U h = 2463534242u;
  for (U i = 0, d = 3; i < N; i++) { h ^= h << 13; h ^= h >> 7; h ^= h << 17; if (!d) { s[i] = ','; d = 1 + h % 6; } else { s[i] = '0' + h % 10; d--; } }
  static double t[K][R]; I want = plain(s, N);
  for (int r = 0; r < R; r++) for (int k = 0; k < K; k++) { double a = t0(); I g = v[k].f(s, N); t[k][r] = t0() - a; if (g != want) { printf("WRONG %s\n", v[k].n); return 1; } }
  for (int k = 0; k < K; k++) { qsort(t[k], R, 8, cmpd); printf("sum: %-10s %.3f ms  %.2f\n", v[k].n, t[k][R / 2], t[k][R / 2] / t[0][R / 2]); }
}
