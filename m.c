#include <stddef.h>
#include <immintrin.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
typedef uint64_t U; typedef const uint8_t* P; typedef __m256i V;
enum { L = 1 << 17 };
#define NI __attribute__((noinline))
#define L256(p) _mm256_loadu_si256((const V*)(p))
static inline U l8(P p) { U x; memcpy(&x, p, 8); return x; }
static inline U l4(P p) { uint32_t x; memcpy(&x, p, 4); return x; }
#define NO(c) __builtin_expect_with_probability(!!(c), 0, 0.5)
// ---- the order of 4 to 32
static inline int sgn(U a, U b) { return __builtin_bswap64(a) < __builtin_bswap64(b) ? -1 : 1; }
static int four(P a, P b, U n) { U x = l4(a), y = l4(b); if (x == y) { x = l4(a + n - 4); y = l4(b + n - 4); } if (x == y) return 0; return __builtin_bswap32(x) < __builtin_bswap32(y) ? -1 : 1; }
NI int o_now(P a, P b, U n) {
  if (n - 8 > 24) return four(a, b, n);
  U last = n - 8, most = last < 8 ? 8 : last, x = l8(a + last), y = l8(b + last), x2 = l8(a + most - 8), y2 = l8(b + most - 8), x1 = l8(a + n - most), y1 = l8(b + n - most), x0 = l8(a), y0 = l8(b);
  if (x2 == y2 && x == y && x1 == y1 && x0 == y0) return 0;
  if (__builtin_unpredictable(x2 != y2)) { x = x2; y = y2; } if (__builtin_unpredictable(x1 != y1)) { x = x1; y = y1; } if (__builtin_unpredictable(x0 != y0)) { x = x0; y = y0; }
  return sgn(x, y); }
static const uint8_t none[8];
// no question about 8: under it, the eights are read from a place of their own
NI int o_place(P a, P b, U n) {
  if (n - 4 > 28) return 0;
  int s = n < 8; U m = __builtin_unpredictable(s) ? 8 : n; P a8 = __builtin_unpredictable(s) ? none : a, b8 = __builtin_unpredictable(s) ? none : b;
  U last = m - 8, most = last < 8 ? 8 : last;
  U p = l4(a) | l4(a + n - 4) << 32, q = l4(b) | l4(b + n - 4) << 32;
  U x = l8(a8 + last), y = l8(b8 + last), x2 = l8(a8 + most - 8), y2 = l8(b8 + most - 8), x1 = l8(a8 + m - most), y1 = l8(b8 + m - most), x0 = l8(a8), y0 = l8(b8);
  x0 = __builtin_unpredictable(s) ? p : x0; y0 = __builtin_unpredictable(s) ? q : y0;
  if (x2 == y2 && x == y && x1 == y1 && x0 == y0) return 0;
  if (__builtin_unpredictable(x2 != y2)) { x = x2; y = y2; } if (__builtin_unpredictable(x1 != y1)) { x = x1; y = y1; } if (__builtin_unpredictable(x0 != y0)) { x = x0; y = y0; }
  return sgn(x, y); }
// eight fours, each at a place that suits every length: two vectors, one mask
static inline V fours(P a, U n) { U e = n - 4;
#define AT(k) (4 * (k) < e ? 4 * (k) : e)
  __m128i l = _mm_setr_epi32(l4(a), l4(a + AT(1)), l4(a + AT(2)), l4(a + AT(3))), h = _mm_setr_epi32(l4(a + AT(4)), l4(a + AT(5)), l4(a + AT(6)), l4(a + e)); return _mm256_set_m128i(h, l); }
NI int o_fours(P a, P b, U n) { if (n - 4 > 28) return 0;
  V x = fours(a, n), y = fours(b, n); unsigned d = ~_mm256_movemask_epi8(_mm256_cmpeq_epi8(x, y)); if (!d) return 0;
  unsigned i = __builtin_ctz(d); U e = n - 4, k = i / 4, at = AT(k) + i % 4; return a[at] < b[at] ? -1 : 1; }
// by sixteens: 16 to 32 with two, less with an eight or a four twice, the length asked in the order of how many there are
NI int o_two(P a, P b, U n) {
  if (n >= 16) { if (n > 32) return 0; __m128i d0 = _mm_cmpeq_epi8(_mm_loadu_si128((void*)a), _mm_loadu_si128((void*)b)), d1 = _mm_cmpeq_epi8(_mm_loadu_si128((void*)(a + n - 16)), _mm_loadu_si128((void*)(b + n - 16)));
    U m = (U)(_mm_movemask_epi8(d0) ^ 0xffff) | (U)(_mm_movemask_epi8(d1) ^ 0xffff) << 32; if (!m) return 0; U z = __builtin_ctzll(m); U at = __builtin_unpredictable(z < 32) ? z : z + n - 48; return a[at] < b[at] ? -1 : 1; }
  int s = n < 8; U o = __builtin_unpredictable(s) ? 0 : n - 8;
  if (__builtin_expect(s, 0)) return four(a, b, n);
  U x = l8(a), y = l8(b), x1 = l8(a + o), y1 = l8(b + o); if (x == y && x1 == y1) return 0; if (__builtin_unpredictable(x == y)) { x = x1; y = y1; } return sgn(x, y); }
NI int o_c(P a, P b, U n) { return memcmp(a, b, n); }
// ---- 1000 that are the same
#define X(i, k) _mm256_xor_si256(L256(a + (i) + 32 * (k)), L256(b + (i) + 32 * (k)))
#define ANY(i) ({ V v_ = _mm256_or_si256(_mm256_or_si256(X(i, 0), X(i, 1)), _mm256_or_si256(X(i, 2), X(i, 3))); !_mm256_testz_si256(v_, v_); })
#define Q(i, k) _mm256_cmpeq_epi8(L256(a + (i) + 32 * (k)), L256(b + (i) + 32 * (k)))
#define ANYM(i) (_mm256_movemask_epi8(_mm256_and_si256(_mm256_and_si256(Q(i, 0), Q(i, 1)), _mm256_and_si256(Q(i, 2), Q(i, 3)))) != -1)
NI int rest_now(P a, P b, U n) { if (n <= 32) return 2; if (n < 160) return 3; V v = X(0, 0); if (!_mm256_testz_si256(v, v)) return 0; U i = 32 - ((U)a & 31), t = n - 128; for (; i < t; i += 128) if (ANY(i)) return 0; return !ANY(t); }
NI int e_now(P a, P b, U n) { if (n <= 128) return 5; if (ANY(0)) return 0; if (n <= 256) return !ANY(n - 128); return rest_now(a + 96, b + 96, n - 96); }
// all in one function, from the first place in line after the first 128
NI int e_one(P a, P b, U n) { if (n <= 128) return 5; if (ANY(0)) return 0; U i = 128 - ((U)a & 31), t = n - 128; for (; i < t; i += 128) if (ANY(i)) return 0; return !ANY(t); }
NI int e_mask(P a, P b, U n) { if (n <= 128) return 5; if (ANYM(0)) return 0; U i = 128 - ((U)a & 31), t = n - 128; for (; i < t; i += 128) if (ANYM(i)) return 0; return !ANYM(t); }
// as many rounds whatever the place: the first one in line from the end backwards, which ends with what the first look had
NI int e_same(P a, P b, U n) { if (n <= 128) return 5; if (ANY(0)) return 0; U t = n - 128; if (ANY(t)) return 0; U k = (n - 129) / 128, i = 128 - ((U)a & 31); if (k) { P e = a + i + 128 * (k - 1) + 0; ptrdiff_t d = b - a; (void)e; for (U j = 0; j + 1 < k; j++, i += 128) if (ANY(i)) return 0; if (i < t && ANY(i)) return 0; } return 1; }
// two questions for each round of 256
NI int e_wide(P a, P b, U n) { if (n <= 128) return 5; if (ANY(0)) return 0; U i = 128 - ((U)a & 31), t = n - 128; for (; i + 128 < t; i += 256) { V v = _mm256_or_si256(_mm256_or_si256(_mm256_or_si256(X(i, 0), X(i, 1)), _mm256_or_si256(X(i, 2), X(i, 3))), _mm256_or_si256(_mm256_or_si256(X(i, 4), X(i, 5)), _mm256_or_si256(X(i, 6), X(i, 7)))); if (!_mm256_testz_si256(v, v)) return 0; } if (i < t && ANY(i)) return 0; return !ANY(t); }
NI int e_c(P a, P b, U n) { return memcmp(a, b, n) == 0; }
static double now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1e9 + t.tv_nsec; }
static uint8_t left[8192] __attribute__((aligned(64))), right[8192] __attribute__((aligned(64))), copy[8192] __attribute__((aligned(64)));
static U starts[L], lengths[L];
typedef int F(P, P, U);
static int cmpd(const void* a, const void* b) { double x = *(double*)a, y = *(double*)b; return (x > y) - (x < y); }
static volatile long sink;
static void race(const char* name, int lo, int hi, int same, F** f, const char** names, int k) {
  srand(7); for (int i = 0; i < L; i++) { starts[i] = rand() % 7000; lengths[i] = lo + rand() % (hi - lo + 1); }
  P b = same ? copy : right; double t[8][25]; long got[8];
  for (int r = 0; r < 25; r++) for (int j = 0; j < k; j++) { int w = (j + r) % k; long h = 0; double s = now();
#define RUN(q) case q: { F* g = f[q]; for (int i = 0; i < L; i++) { int v = g(left + starts[i], b + starts[i], lengths[i]); h += (v > 0) - (v < 0); } break; }
    switch (w) { RUN(0) RUN(1) RUN(2) RUN(3) RUN(4) RUN(5) }
    t[w][r] = (now() - s) / L; got[w] = h; sink = h; }
  printf("lab %-18s", name); for (int j = 0; j < k; j++) { qsort(t[j], 25, 8, cmpd); printf("  %s %.2f (%.2f)%s", names[j], t[j][12], t[j][12] / (qsort(t[0], 25, 8, cmpd), t[0][12]), got[j] == got[0] ? "" : " WRONG"); } puts(""); }
int main(void) {
  srand(1); for (int i = 0; i < 8192; i++) copy[i] = left[i] = right[i] = 'a' + rand() % 26; for (int i = 40; i < 8192; i += 97) right[i] ^= 1;
  long bad = 0; for (int n = 4; n <= 32; n++) for (int at = -1; at < n; at++) for (int up = 0; up < 2; up++) { uint8_t x[32], y[32]; for (int i = 0; i < n; i++) x[i] = y[i] = i * 37 + 100; if (at >= 0) { x[at] = up ? 200 : 3; y[at] = up ? 3 : 200; if (at + 1 < n) { x[n - 1] = up ? 1 : 2; y[n - 1] = up ? 2 : 1; } }
    int c = memcmp(x, y, n); c = (c > 0) - (c < 0); bad += o_now(x, y, n) != c || o_place(x, y, n) != c || o_fours(x, y, n) != c || o_two(x, y, n) != c; }
  for (int n = 300; n < 1100; n += 7) for (int s = 0; s < 64; s += 5) for (int at = 0; at < n; at += 3) { copy[s + at] ^= 1; bad += e_now(left + s, copy + s, n) | e_one(left + s, copy + s, n) | e_mask(left + s, copy + s, n) | e_same(left + s, copy + s, n) | e_wide(left + s, copy + s, n); copy[s + at] ^= 1; }
  printf("lab %ld WRONG?\n", bad);
  F* o[] = {o_c, o_now, o_place, o_fours, o_two}; const char* on[] = {"c", "now", "place", "fours", "two"};
  race("order 4-7", 4, 7, 0, o, on, 5); race("order 8-16", 8, 16, 0, o, on, 5); race("order 17-32", 17, 32, 0, o, on, 5); race("order 4-32", 4, 32, 0, o, on, 5);
  F* e[] = {e_c, e_now, e_one, e_mask, e_same, e_wide}; const char* en[] = {"c", "now", "one", "mask", "same", "wide"};
  race("equal 1000", 1000, 1000, 1, e, en, 6); race("equal 300-1000", 300, 1000, 1, e, en, 6); race("equal 1100", 1100, 1100, 1, e, en, 6);
}
