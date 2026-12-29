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
#define S_both { U d = (U)s[i] - 48; __asm__("" : "+r"(d)); if (d == (U)-4) { sum = (I)((U)sum + v); v = 0; } else v = (I)((U)v * 10 + d); i++; }
F both(const B* s, U n) { I sum = 0, v = 0; for (U i = 0; i < n;) { if (SMALL(v, 32) && SMALL(sum, 61) && n - i >= 8) { S_both S_both S_both S_both S_both S_both S_both S_both } else ONEC } ADD(sum, v); return sum; }
#define S_pick { B c = s[i]; int k = c == 44; U a = (U)sum + v, w = (U)v * 10 + c - 48; sum = k ? a : sum; v = k ? 0 : w; i++; }
F pick(const B* s, U n) { I sum = 0, v = 0; for (U i = 0; i < n;) { if (SMALL(v, 32) && SMALL(sum, 61) && n - i >= 8) { S_pick S_pick S_pick S_pick S_pick S_pick S_pick S_pick } else ONEC } ADD(sum, v); return sum; }
#define S_unpr { B c = s[i]; U a = (U)sum + v, w = (U)v * 10 + c - 48; if (__builtin_unpredictable(c == 44)) { sum = a; v = 0; } else { v = w; } i++; }
F unpr(const B* s, U n) { I sum = 0, v = 0; for (U i = 0; i < n;) { if (SMALL(v, 32) && SMALL(sum, 61) && n - i >= 8) { S_unpr S_unpr S_unpr S_unpr S_unpr S_unpr S_unpr S_unpr } else ONEC } ADD(sum, v); return sum; }
#define S_zero { B c = s[i]; int k = c == 44; U w = (U)v * 10 + c - 48; sum = (I)((U)sum + (k ? v : 0)); v = k ? 0 : w; i++; }
F zero(const B* s, U n) { I sum = 0, v = 0; for (U i = 0; i < n;) { if (SMALL(v, 32) && SMALL(sum, 61) && n - i >= 8) { S_zero S_zero S_zero S_zero S_zero S_zero S_zero S_zero } else ONEC } ADD(sum, v); return sum; }
#define S_mask { B c = s[i]; U k = (U)0 - (c == 44); U w = (U)v * 10 + c - 48; sum = (I)((U)sum + (v & k)); v = w & ~k; i++; }
F mask(const B* s, U n) { I sum = 0, v = 0; for (U i = 0; i < n;) { if (SMALL(v, 32) && SMALL(sum, 61) && n - i >= 8) { S_mask S_mask S_mask S_mask S_mask S_mask S_mask S_mask } else ONEC } ADD(sum, v); return sum; }
#define S_split { B c = s[i]; if (c == 44) sum = (I)((U)sum + v); if (c == 44) v = 0; else FAST(v, c); i++; }
F split(const B* s, U n) { I sum = 0, v = 0; for (U i = 0; i < n;) { if (SMALL(v, 32) && SMALL(sum, 61) && n - i >= 8) { S_split S_split S_split S_split S_split S_split S_split S_split } else ONEC } ADD(sum, v); return sum; }
F split_ask(const B* s, U n) { I sum = 0, v = 0; for (U i = 0; i < n;) { if (SMALL(v, 32) && SMALL(sum, 61)) { S_split if (i < n) { S_split if (i < n) { S_split if (i < n) { S_split if (i < n) { S_split if (i < n) { S_split if (i < n) { S_split if (i < n) { S_split }}}}}}} } else ONEC } ADD(sum, v); return sum; }
F split_one(const B* s, U n) { I sum = 0, v = 0; for (U i = 0; i < n;) { if (SMALL(v, 48) && SMALL(sum, 61)) { S_split } else ONEC } ADD(sum, v); return sum; }
#define S_un { B c = s[i]; if (__builtin_unpredictable(c == 44)) sum = (I)((U)sum + v); if (__builtin_unpredictable(c == 44)) v = 0; else FAST(v, c); i++; }
F un_ask(const B* s, U n) { I sum = 0, v = 0; for (U i = 0; i < n;) { if (SMALL(v, 32) && SMALL(sum, 61)) { S_un if (i < n) { S_un if (i < n) { S_un if (i < n) { S_un if (i < n) { S_un if (i < n) { S_un if (i < n) { S_un if (i < n) { S_un }}}}}}} } else ONEC } ADD(sum, v); return sum; }
F or_ask(const B* s, U n) { I sum = 0, v = 0; for (U i = 0; i < n;) { if (((I)(((U)v + (1ull << 36)) | ((U)sum + (1ull << 36))) >> 37) == 0) { S_split if (i < n) { S_split if (i < n) { S_split if (i < n) { S_split if (i < n) { S_split if (i < n) { S_split if (i < n) { S_split if (i < n) { S_split }}}}}}} } else ONEC } ADD(sum, v); return sum; }
F eight_ask(const B* s, U n) { I sum = 0, v = 0; for (U i = 0; i < n;) { if (SMALL(v, 36)) { ONE if (i < n) { ONE if (i < n) { ONE if (i < n) { ONE if (i < n) { ONE if (i < n) { ONE if (i < n) { ONE if (i < n) { ONE }}}}}}} } else ONEC } ADD(sum, v); return sum; }
F four_ask(const B* s, U n) { I sum = 0, v = 0; for (U i = 0; i < n;) { if (SMALL(v, 36)) { ONE if (i < n) { ONE if (i < n) { ONE if (i < n) { ONE }}} } else ONEC } ADD(sum, v); return sum; }
F ask_n8(const B* s, U n) { I sum = 0, v = 0; for (U i = 0; i < n;) { if (n - i >= 8 && SMALL(v, 36)) { ONE ONE ONE ONE ONE ONE ONE ONE  } else ONEC } ADD(sum, v); return sum; }
#define FREE { B c = s[i]; if (c == 44) { sum = (I)((U)sum + v); v = 0; } else FAST(v, c); i++; }
#define NEST(X) X if (i < n) { X if (i < n) { X if (i < n) { X if (i < n) { X if (i < n) { X if (i < n) { X if (i < n) { X } } } } } } }
// as the pass would write it: what is asked about in one number
#define QUESTION ((((I)((U)v + (1ull << 36)) >> 37) | ((I)((U)sum + (1ull << 61)) >> 62)) == 0)
F free8(const B* s, U n) { I sum = 0, v = 0; for (U i = 0; i < n;) { if (n - i >= 8) { if (QUESTION) { NEST(FREE) } else ONEC } else ONEC } ADD(sum, v); return sum; }
F keep8(const B* s, U n) { I sum = 0, v = 0; for (U i = 0; i < n;) { if (n - i >= 8) { if (SMALL(v, 36)) { NEST(ONE) } else ONEC } else ONEC } ADD(sum, v); return sum; }
I before(const B*, U); I after(const B*, U); I r_sum(const B*, U);
#define V(X) X(plain) X(keep8) X(free8) X(before) X(after) X(r_sum)
#define NM(f) {#f, f},
static struct { const char* n; I (*f)(const B*, U); } v[] = {V(NM)};
static double t0(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1e3 + t.tv_nsec / 1e6; }
static int cmpd(const void* a, const void* b) { double x = *(double*)a, y = *(double*)b; return (x > y) - (x < y); }
int main(void) {
  enum { N = 1 << 20, K = sizeof v / sizeof *v, R = 41 }; B* s = malloc(N);
  const char* what[] = {"every 7th", "3 digits", "1 to 6", "1 to 3"};
  for (int w = 0; w < 4; w++) {
    U h = 2463534242u;
    for (U i = 0, d = w == 1 ? 3 : 6; i < N; i++) { h ^= h << 13; h ^= h >> 7; h ^= h << 17; if (!d) { s[i] = ','; d = w == 0 ? 6 : w == 1 ? 3 : w == 2 ? 1 + h % 6 : 1 + h % 3; } else { s[i] = '0' + h % 10; d--; } }
    static double t[K][R]; I want = plain(s, N);
    for (int r = 0; r < R; r++) for (int k = 0; k < K; k++) { double a = t0(); I g = v[k].f(s, N); t[k][r] = t0() - a; if (g != want) { printf("WRONG %s\n", v[k].n); return 1; } }
    printf("sum %-10s", what[w]);
    for (int k = 0; k < K; k++) { qsort(t[k], R, 8, cmpd); printf(" %s %.2f", v[k].n, k ? t[k][R / 2] / t[0][R / 2] : t[k][R / 2]); }
    puts("");
  }
}
