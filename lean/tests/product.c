// product.wyv: shapes past what the oracle tries, with every kind of edge, against the loops
// of the same file and of C, and nothing written around `c`. By one thread, then by four.
#include <math.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef void F(const float*, const float*, float*, size_t, size_t, size_t); F Textbook_multiply_by_into_rows_inner_columns_, Textbook_multiplySlowly_by_into_rows_inner_columns_, Textbook_multiplyTogether_by_into_rows_inner_columns_;
static _Atomic int bad;
static unsigned next(unsigned* s) { *s = *s * 1103515245u + 12345u; return *s >> 8; }
static void try(size_t m, size_t k, size_t n, unsigned* s) {
  float *a = malloc(m * k * 4 + 4), *b = malloc(k * n * 4 + 4), *c = malloc(m * n * 4 + 64), *d = malloc(m * n * 4 + 64), *e = calloc(m * n + 1, 4);
  for (size_t i = 0; i < m * k; i++) a[i] = (float)(next(s) % 2000001) / 1e6f - 1;
  for (size_t i = 0; i < k * n; i++) b[i] = (float)(next(s) % 2000001) / 1e6f - 1;
  // signed zeros, infinities, tiny numbers
  if (m * k && next(s) % 4 == 0) { a[next(s) % (m * k)] = -0.0f; a[next(s) % (m * k)] = INFINITY; a[next(s) % (m * k)] = 1e-44f; }
  for (size_t i = 0; i < m * n + 16; i++) c[i] = d[i] = 7;
  for (size_t i = 0; i < m; i++) for (size_t p = 0; p < k; p++) for (size_t j = 0; j < n; j++) e[i * n + j] = fmaf(a[i * k + p], b[p * n + j], e[i * n + j]);
  Textbook_multiply_by_into_rows_inner_columns_(a, b, c + 8, m, k, n); Textbook_multiplySlowly_by_into_rows_inner_columns_(a, b, d + 8, m, k, n);
  if (memcmp(c, d, m * n * 4 + 64) && ++bad < 5) printf("%zu %zu %zu: not as the loops\n", m, k, n);
  for (size_t i = 0; i < m * n; i++) c[i + 8] = 5;
  Textbook_multiplyTogether_by_into_rows_inner_columns_(a, b, c + 8, m, k, n);
  if (memcmp(c, d, m * n * 4 + 64) && ++bad < 5) printf("%zu %zu %zu: two threads, not as the loops\n", m, k, n);
  for (size_t i = 0; i < m * n; i++) if (memcmp(&c[i + 8], &e[i], 4) && !(isnan(c[i + 8]) && isnan(e[i])) && ++bad < 5) { printf("%zu %zu %zu: not as in C\n", m, k, n); break; }
  free(a); free(b); free(c); free(d); free(e); }
static void* all(void* seed) { unsigned s = (unsigned)(size_t)seed;
  for (size_t m = 0; m < 3; m++) for (size_t k = 0; k < 3; k++) for (size_t n = 0; n < 3; n++) try(m, k, n, &s);
  size_t at[] = {15, 16, 17, 63, 64, 65, 255, 256, 257};
  for (int i = 0; i < 9; i++) for (int j = 0; j < 9; j++) try(at[i], 1 + next(&s) % 40, at[j], &s);
  for (int i = 0; i < 300; i++) try(next(&s) % (i % 7 ? 40 : 300), next(&s) % (i % 5 ? 40 : 200), next(&s) % (i % 3 ? 70 : 150), &s);
  // too large a `b` to be read where it is
  try(5, 700, 130, &s); try(270, 300, 260, &s); try(17, 65537, 1, &s); try(1, 1, 70001, &s); try(33, 1025, 64, &s);
  // enough for two threads: even, uneven, and with too few rows for the second
  try(230, 200, 190, &s); try(200, 201, 202, &s); try(17, 700, 600, &s); try(16, 700, 600, &s); try(1, 2500, 2500, &s); try(33, 500, 400, &s);
  return 0; }
int main(void) {
  all((void*)1); pthread_t t[4];
  for (size_t i = 0; i < 4; i++) pthread_create(&t[i], 0, all, (void*)(i + 2));
  for (int i = 0; i < 4; i++) pthread_join(t[i], 0);
  return bad != 0; }
