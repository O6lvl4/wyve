#include <math.h>
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef uint64_t U; typedef struct { float x, y; int32_t hits; } Dot;
void Rounds_add_to_into_count_(const float *, const float *, float *, U), Rounds_fill_size_width_height_(uint8_t *, U, U, U), Rounds_gray_size_count_(uint8_t *, U, U);
void Rounds_waves_count_(double *, U), Rounds_move_count_by_(Dot *, U, float), Rounds_within_count_(int32_t *, U), Rounds_check_count_(int32_t *, U);
double Rounds_wave_(double); U Rounds_odd_count_(const int32_t *, U);
double Rounds_dot_with_count_(const double *, const double *, U), Rounds_waves_(U);
int64_t Rounds_total_count_(const int32_t *, U), Rounds_large_count_(const int64_t *, U), Rounds_outside_size_count_(const int32_t *, U, U);
enum { N = 1 << 20, M = 5000000 };
// the order of a sum, as docs/language.md has it
static const double *l, *r;
static double term(U i) { return r ? l[i] * r[i] : Rounds_wave_(i); }
static double leaf(U a, U b) {
  double s[8] = {0}, rest = 0; for (; b - a >= 8; a += 8) for (int k = 0; k < 8; k++) s[k] += term(a + k);
  for (; a < b; a++) rest += term(a);
  return (((s[0] + s[4]) + (s[2] + s[6])) + ((s[1] + s[5]) + (s[3] + s[7]))) + rest;
}
static double halves(U a, U b, U least) { if (b - a <= least) return leaf(a, b); U h = least; while (2 * h < b - a) h *= 2; return halves(a, a + h, least) + halves(a + h, b, least); }
static int sums(void) {
  U sizes[] = {0, 1, 7, 8, 9, 1023, 1024, 1025, 2049, 4095, 4096, 4097, 8192, 12289, 100003, 1 << 20, 4096 * 512 - 1, 4096 * 512, 4096 * 512 + 1, M};
  double *x = malloc(8 * M), *y = malloc(8 * M); int32_t *n = malloc(4 * M); int64_t *w = malloc(8 * M);
  for (U i = 0; i < M; i++) { x[i] = (double)rand() / 1e6 - 900; y[i] = 1.0 / (1 + rand() % 1000); n[i] = (int32_t)((U)rand() * 2654435761u); w[i] = n[i]; }
  for (int k = 0; k < 20; k++) {
    U c = sizes[k]; l = x; r = y; double want = halves(0, c, 1024), got = Rounds_dot_with_count_(x, y, c);
    if (memcmp(&want, &got, 8)) { printf("dot of %d: %.17g, not %.17g\n", (int)c, got, want); return 1; }
    int64_t t = 0; for (U i = 0; i < c; i++) t += n[i];
    if (Rounds_total_count_(n, c) != t || Rounds_large_count_(w, c) != t || Rounds_outside_size_count_(n, c, c) != t) { printf("total of %d\n", (int)c); return 1; }
  }
  r = 0; double want = halves(0, 300001, 1024), got = Rounds_waves_(300001); if (memcmp(&want, &got, 8)) { puts("sum of waves"); return 1; }
  free(x); free(y); free(n); free(w); return 0;
}
#define SAME(what, a, b, n) if (memcmp(a, b, n)) { printf("%s differs at %d\n", what, k); return 1; }
static int once(U n, int k) {
  float *x = malloc(4 * N + 4), *y = malloc(4 * N + 4), *a = calloc(N + 1, 4), *b = calloc(N + 1, 4);
  for (U i = 0; i < n; i++) { x[i] = (i * 7 + k) % 1000; y[i] = i % 77; }
  Rounds_add_to_into_count_(x, y, a, n); for (U i = 0; i < n; i++) b[i] = x[i] + y[i];
  SAME("add", a, b, 4 * N + 4)
  // into itself, moved by one: here the order of the rounds shows
  if (n) { memcpy(a, x, 4 * n); memcpy(b, x, 4 * n); Rounds_add_to_into_count_(a, y, a + 1, n - 1); for (volatile U i = 0; i + 1 < n; i++) b[i + 1] = b[i] + y[i]; SAME("overlapping", a, b, 4 * n) }
  uint8_t *p = calloc(4 * N, 1), *q = calloc(4 * N, 1); U w = 100, h = n / 100;
  Rounds_fill_size_width_height_(p, w * h, w, h); for (U v = 0; v < h; v++) for (U u = 0; u < w; u++) q[v * w + u] = (u * 7 + v * 13) % 251;
  SAME("fill", p, q, 4 * N)
  for (U i = 0; i < 4 * n; i++) p[i] = q[i] = i * 31; Rounds_gray_size_count_(p, 4 * n, n);
  for (U i = 0; i < n; i++) { int m = (q[4 * i] + q[4 * i + 1] + q[4 * i + 2]) / 3; q[4 * i] = q[4 * i + 1] = q[4 * i + 2] = m; q[4 * i + 3] = 255; }
  SAME("gray", p, q, 4 * N)
  double *c = calloc(N, 8), *d = calloc(N, 8); Rounds_waves_count_(c, n); for (U i = 0; i < n; i++) d[i] = Rounds_wave_(i);
  SAME("waves", c, d, 8 * N)
  Dot *e = calloc(N, sizeof *e), *f = calloc(N, sizeof *f); for (U i = 0; i < n; i++) e[i] = f[i] = (Dot){i, (i % 10) / 10.0f, i};
  Rounds_move_count_by_(e, n, 0.25f); for (U i = 0; i < n; i++) if (f[i].y > 0.5f) { f[i].x += f[i].y * 0.25f; f[i].hits++; }
  SAME("move", e, f, N * sizeof *e)
  int32_t *g = calloc(N, 4), *l = calloc(N, 4); Rounds_within_count_(g, n);
  for (U i = 0; i < n; i++) for (U j = 1; j <= 8; j++) { int v = i * j % 1000; if (v > l[i]) l[i] = v; }
  SAME("within", g, l, 4 * N)
  free(x); free(y); free(a); free(b); free(p); free(q); free(c); free(d); free(e); free(f); free(g); free(l);
  return 0;
}
static void *many(void *which) { for (int k = 0; k < 6; k++) if (once(200000 + 1000 * k, k)) exit(1); return 0; }
int main(int argc, char **argv) {
  if (argc > 1 && !strcmp(argv[1], "large")) { U c = atoi(argv[2]); int64_t *x = calloc(c, 8); x[c - 1] = x[c - 9] = INT64_MAX; Rounds_large_count_(x, c); puts("went on"); return 0; }
  if (argc > 1 && !strcmp(argv[1], "outside")) { U c = atoi(argv[2]); int32_t *x = calloc(c + 1, 4); Rounds_outside_size_count_(x, c, c + 1); puts("went on"); return 0; }
  if (argc > 1) { int32_t *x = calloc(N, 4); x[N - 5] = INT32_MAX; Rounds_check_count_(x, N); puts("went on"); return 0; }
  U sizes[] = {0, 1, 2, 15, 16, 17, 1000, 4096, 20000, 65537, 300000, N};
  for (int r = 0; r < 4; r++) for (int k = 0; k < 12; k++) if (once(sizes[k], k)) return 1;
  int32_t *x = malloc(4 * N); U odd = 0; for (U i = 0; i < N; i++) { x[i] = rand(); odd += x[i] & 1; }
  if (Rounds_odd_count_(x, N) != odd) { puts("odd differs"); return 1; }
  // short ones, one after another, where threads come late to a loop that is over
  float s[3] = {1, 2, 3}, t[3]; for (int k = 0; k < 60; k++) { if (once(70000, k)) return 1; for (int j = 0; j < 100; j++) Rounds_add_to_into_count_(s, s, t, 3); }
  // and from several threads at once
  pthread_t p[4]; for (int i = 0; i < 4; i++) pthread_create(&p[i], 0, many, 0); for (int i = 0; i < 4; i++) pthread_join(p[i], 0);
  if (sums()) return 1;
  puts("same"); return 0;
}
