#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <time.h>
#include <immintrin.h>
typedef uint8_t B; typedef uint64_t U; typedef int64_t I;
#define IN static inline __attribute__((always_inline))
IN U r8(const B* p) { U x; memcpy(&x, p, 8); return x; } IN U r4(const B* p) { uint32_t x; memcpy(&x, p, 4); return x; }
IN U b8(const B* p) { return __builtin_bswap64(r8(p)); } IN U b4(const B* p) { return __builtin_bswap32((uint32_t)r4(p)); }
#define LD(p) _mm_loadu_si128((const __m128i*)(p))
#define EQ(p, q) (uint32_t)_mm_movemask_epi8(_mm_cmpeq_epi8(p, q))
#define SG(x, y) ((x) < (y) ? -1 : 1)
IN int small(const B* a, const B* b, U n) { if (n >= 4) { U x = b4(a), y = b4(b), u = b4(a + n - 4), v = b4(b + n - 4); if (x != y) { u = x; v = y; } return u == v ? 0 : SG(u, v); }
  for (U i = 0; i < n; i++) if (a[i] != b[i]) return SG(a[i], b[i]); return 0; }
IN int large(const B* a, const B* b, U n) { U k = 0; for (; n - k > 32; k += 32) { uint32_t m = ~(uint32_t)_mm256_movemask_epi8(_mm256_cmpeq_epi8(_mm256_loadu_si256((const __m256i*)(a + k)), _mm256_loadu_si256((const __m256i*)(b + k)))); if (m) { k += __builtin_ctz(m); return SG(a[k], b[k]); } }
  k = n - 32; uint32_t m = ~(uint32_t)_mm256_movemask_epi8(_mm256_cmpeq_epi8(_mm256_loadu_si256((const __m256i*)(a + k)), _mm256_loadu_si256((const __m256i*)(b + k)))); if (m) { k += __builtin_ctz(m); return SG(a[k], b[k]); } return 0; }
// as it is
#define F __attribute__((noinline)) static int
F now_(const B* a, const B* b, U n) { if (n > 16) { if (n <= 32) { uint32_t m = EQ(LD(a), LD(b)) ^ 0xffff; if (m) { U k = __builtin_ctz(m); return SG(a[k], b[k]); } m = EQ(LD(a + n - 16), LD(b + n - 16)) ^ 0xffff; if (m) { U k = n - 16 + __builtin_ctz(m); return SG(a[k], b[k]); } return 0; } return large(a, b, n); }
  if (n >= 8) { U x = b8(a), y = b8(b), u = b8(a + n - 8), v = b8(b + n - 8); if (x != y) { u = x; v = y; } return u == v ? 0 : SG(u, v); } return small(a, b, n); }
IN __m128i two(const B* p, U i, U j) { return _mm_castps_si128(_mm_loadh_pi(_mm_castsi128_ps(_mm_loadl_epi64((const __m128i*)(p + i))), (const __m64*)(p + j))); }
// four times eight in two vectors, whatever the length from 8 to 32
IN int fours(const B* a, const B* b, U n) { U last = n - 8, s = last < 8 ? last : 8, t = last < 8 ? 0 : last - 8;
  uint32_t m = ~(EQ(two(a, 0, s), two(b, 0, s)) | EQ(two(a, t, last), two(b, t, last)) << 16); if (!m) return 0;
  U k = __builtin_ctz(m); U at[4] = {0, s, t, last}; k = at[k >> 3] + (k & 7); return SG(a[k], b[k]); }
IN int fours2(const B* a, const B* b, U n) { U last = n - 8, s = last < 8 ? last : 8, t = last < 8 ? 0 : last - 8;
  uint32_t m = ~(EQ(two(a, 0, s), two(b, 0, s)) | EQ(two(a, t, last), two(b, t, last)) << 16); if (__builtin_expect(!m, 1)) return 0;
  U k = __builtin_ctz(m) & 24; U o = k == 0 ? 0 : k == 8 ? s : k == 16 ? t : last; return SG(b8(a + o), b8(b + o)); }
F four_1(const B* a, const B* b, U n) { if (n - 8 <= 24) return fours(a, b, n); if (n > 32) return large(a, b, n); return small(a, b, n); }
F four_2(const B* a, const B* b, U n) { if (n > 32) return large(a, b, n); if (n >= 8) return fours2(a, b, n); return small(a, b, n); }
F four_3(const B* a, const B* b, U n) { if (n - 8 <= 24) return fours2(a, b, n); if (n > 32) return large(a, b, n); return small(a, b, n); }
// 4 to 16 in one way, and 17 to 32 in another
F half_(const B* a, const B* b, U n) { if (n > 16) { if (n > 32) return large(a, b, n); uint32_t m = ~(EQ(LD(a), LD(b)) | EQ(LD(a + n - 16), LD(b + n - 16)) << 16); if (!m) return 0; U k = __builtin_ctz(m); k = k < 16 ? k : n - 32 + k; return SG(a[k], b[k]); }
  if (n >= 4) { U s = n < 8 ? 0 : 4; U x = b4(a) << 32 | b4(a + s), y = b4(b) << 32 | b4(b + s), u = b4(a + n - 4 - s) << 32 | b4(a + n - 4), v = b4(b + n - 4 - s) << 32 | b4(b + n - 4); if (x != y) { u = x; v = y; } return u == v ? 0 : SG(u, v); } return small(a, b, n); }
#if defined(__AVX512BW__) && defined(__AVX512VL__) && defined(__BMI2__)
IN uint32_t df(const B* a, const B* b, U n) { __mmask32 k = _bzhi_u32(~0u, (unsigned)n); return _mm256_mask_cmpneq_epi8_mask(k, _mm256_maskz_loadu_epi8(k, a), _mm256_maskz_loadu_epi8(k, b)); }
IN U df64(const B* a, const B* b, U n) { __mmask64 k = _bzhi_u64(~0ull, n); return _mm512_mask_cmpneq_epi8_mask(k, _mm512_maskz_loadu_epi8(k, a), _mm512_maskz_loadu_epi8(k, b)); }
#else
#define NOMASK 1
IN uint32_t df(const B* a, const B* b, U n) { uint32_t m = 0; for (U i = 0; i < n; i++) m |= (uint32_t)(a[i] != b[i]) << i; return m; }
IN U df64(const B* a, const B* b, U n) { U m = 0; for (U i = 0; i < n; i++) m |= (U)(a[i] != b[i]) << i; return m; }
#endif
F mask32(const B* a, const B* b, U n) { if (n > 32) return large(a, b, n); uint32_t m = df(a, b, n); if (!m) return 0; U k = __builtin_ctz(m); return SG(a[k], b[k]); }
F mask64(const B* a, const B* b, U n) { if (n > 64) return large(a, b, n); U m = df64(a, b, n); if (!m) return 0; U k = __builtin_ctzll(m); return SG(a[k], b[k]); }
F mask8(const B* a, const B* b, U n) { if (n > 32) return large(a, b, n); if (n < 8) return small(a, b, n); uint32_t m = df(a, b, n); if (!m) return 0; U k = __builtin_ctz(m); return SG(a[k], b[k]); }
F libc(const B* a, const B* b, U n) { return memcmp(a, b, n) == 0; }
IN U x8(const B* a, const B* b, U i) { return r8(a + i) ^ r8(b + i); } IN U x4(const B* a, const B* b, U i) { return r4(a + i) ^ r4(b + i); }
IN int few(const B* a, const B* b, U n) { for (U i = 0; i < n; i++) if (a[i] != b[i]) return 0; return 1; }
IN int far_(const B* a, const B* b, U n) { return large(a, b, n) == 0; }
IN int four8(const B* a, const B* b, U n) { U l = n - 8, p = l < 8 ? l : 8, q = l < 8 ? 0 : l - 8; return (x8(a, b, 0) | x8(a, b, p) | x8(a, b, q) | x8(a, b, l)) == 0; }
IN int short_(const B* a, const B* b, U n) { return n >= 4 ? (x4(a, b, 0) | x4(a, b, n - 4)) == 0 : few(a, b, n); }
// as it is
F e_now(const B* a, const B* b, U n) { if (n > 16) { if (n > 32) return far_(a, b, n); return (x8(a, b, 0) | x8(a, b, 8) | x8(a, b, n - 16) | x8(a, b, n - 8)) == 0; } if (n >= 8) return (x8(a, b, 0) | x8(a, b, n - 8)) == 0; return short_(a, b, n); }
// 8 to 32 in one way, by numbers
F e_four(const B* a, const B* b, U n) { if (n - 8 <= 24) return four8(a, b, n); if (n > 32) return far_(a, b, n); return short_(a, b, n); }
// the first eight decide nearly always when they differ
F e_first(const B* a, const B* b, U n) { if (n >= 8) { if (x8(a, b, 0)) return 0; if (n > 32) return far_(a, b, n); return four8(a, b, n); } return short_(a, b, n); }
// all up to 32 at once by masked loads, or only from 8 on
F e_mask(const B* a, const B* b, U n) { if (n > 32) return far_(a, b, n); return df(a, b, n) == 0; }
F e_mask8(const B* a, const B* b, U n) { if (n - 8 <= 24) return df(a, b, n) == 0; if (n > 32) return far_(a, b, n); return short_(a, b, n); }
F e_mask64(const B* a, const B* b, U n) { if (n > 64) return far_(a, b, n); return df64(a, b, n) == 0; }
static B l[8192], r[8192]; static U st[1 << 17], ln[1 << 17];
static double now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1e9 + t.tv_nsec; }
static int cmpd(const void* a, const void* b) { double x = *(double*)a, y = *(double*)b; return (x > y) - (x < y); }
#define V(X) X(libc) X(e_now) X(e_four) X(e_first) X(e_mask) X(e_mask8) X(e_mask64)
#define LOOP(f) __attribute__((noinline)) static I run_##f(U n) { I s = 0; for (U i = 0; i < n; i++) s += f(l + st[i], r + st[i], ln[i]); return s; }
V(LOOP)
#define NM(f) {#f, run_##f, f},
struct { const char* n; I (*f)(U); int (*g)(const B*, const B*, U); } v[] = {V(NM)};
int main(void) {
#ifdef NOMASK
  puts("equal: no masked loads here");
#endif
  srand(3); for (int i = 0; i < 8192; i++) l[i] = r[i] = 'a' + rand() % 26; for (int i = 40; i < 8192; i += 97) r[i] ^= 1; int c = sizeof v / sizeof *v;
  for (int t = 0; t < 3000000; t++) { U n = rand() % 70, i = rand() % 7000, j = rand() % 2 ? i : (U)rand() % 7000; int w = libc(l + i, r + j, n); for (int q = 1; q < c; q++) if (v[q].g(l + i, r + j, n) != w) return printf("%s WRONG at %d\n", v[q].n, (int)n), 1; }
  static const int sp[][2] = {{4, 7}, {8, 16}, {17, 32}, {4, 32}, {33, 64}, {1, 64}}; printf("%-22s", ""); for (int q = 0; q < c; q++) printf("%8s", v[q].n); puts("");
  for (int mix = 0; mix < 2; mix++) for (int z = 0; z < 6; z++) { U n = mix ? 1 << 17 : 8192; srand(7); for (U i = 0; i < n; i++) { st[i] = mix ? rand() % 7000 : i % 64; ln[i] = sp[z][0] + rand() % (sp[z][1] - sp[z][0] + 1); }
    double t[8][31]; I g[8]; for (int k = 0; k < 31; k++) for (int j = 0; j < c; j++) { int q = (j + k) % c; double a = now(); for (int e = 0; e < (mix ? 1 : 12); e++) g[q] = v[q].f(n); t[q][k] = now() - a; }
    printf("equal %2d-%2d%-10s", sp[z][0], sp[z][1], mix ? ", mixed" : ""); for (int q = 0; q < c; q++) { qsort(t[q], 31, sizeof(double), cmpd); if (g[q] != g[0]) return puts("DIFFERENT"), 1; printf("%8.2f", t[q][15] / t[0][15]); } puts(""); } }
