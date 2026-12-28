#include <stdint.h>
#include <stddef.h>
#include <stdlib.h>
#include <string.h>
typedef struct { float x, speed; int32_t hits; } Ball;
void c_scale(float a, const float* restrict x, float* restrict y, size_t n) { for (size_t i = 0; i < n; i++) y[i] = a * x[i] + y[i]; }
void c_move(Ball* b, size_t n, float dt) { for (size_t i = 0; i < n; i++) b[i].x += b[i].speed * dt; }
static void quick(int32_t* xs, size_t lo, size_t hi) {
  if (lo >= hi) return;
  size_t mid = lo + (hi - lo) / 2, at = lo; int32_t p = xs[mid]; xs[mid] = xs[hi];
  for (size_t i = lo; i < hi; i++) { int32_t v = xs[i]; if (v < p) { xs[i] = xs[at]; xs[at] = v; at++; } }
  xs[hi] = xs[at]; xs[at] = p;
  if (at > lo) quick(xs, lo, at - 1);
  quick(xs, at + 1, hi);
}
void c_sort(int32_t* xs, size_t n) { if (n > 1) quick(xs, 0, n - 1); }
size_t c_primes(size_t n) { unsigned char* c = calloc(n, 1); size_t k = 0;
  for (size_t i = 2; i < n; i++) if (!c[i]) { k++; for (size_t j = i * i; j < n; j += i) c[j] = 1; } free(c); return k; }
int64_t c_sum(const uint8_t* s, size_t n) { int64_t sum = 0, v = 0; for (size_t i = 0; i < n; i++) if (s[i] == ',') { sum += v; v = 0; } else v = v * 10 + s[i] - 48; return sum + v; }
size_t c_find(const uint8_t* p, size_t m, const uint8_t* t, size_t n) { if (m > n) return n;
  for (size_t at = 0; at <= n - m; at++) { size_t i = 0; while (i < m && t[at + i] == p[i]) i++; if (i == m) return at; } return n; }
int64_t c_fib(int32_t n) { return n < 2 ? n : c_fib(n - 1) + c_fib(n - 2); }
size_t c_collatz(size_t n) { size_t best = 0; for (size_t i = 1; i < n; i++) { size_t k = 0, x = i; while (x != 1) { x = x % 2 == 0 ? x / 2 : 3 * x + 1; k++; } if (k > best) best = k; } return best; }
int64_t c_total(const int32_t* x, size_t n) { int64_t s = 0; for (size_t i = 0; i < n; i++) s += x[i]; return s; }
size_t c_hash(const uint8_t* s, size_t n) { size_t h = 2166136261u; for (size_t i = 0; i < n; i++) h = ((h ^ s[i]) * 16777619) & 0xffffffff; return h; }
void c_multiply(const float* a, const float* b, float* restrict c, size_t n) { for (size_t i = 0; i < n; i++) for (size_t p = 0; p < n; p++) for (size_t j = 0; j < n; j++) c[i * n + j] = a[i * n + p] * b[p * n + j] + c[i * n + j]; }
