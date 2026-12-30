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
enum { N = 1 << 20 };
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
  if (argc > 1) { int32_t *x = calloc(N, 4); x[N - 5] = INT32_MAX; Rounds_check_count_(x, N); puts("went on"); return 0; }
  U sizes[] = {0, 1, 2, 15, 16, 17, 1000, 4096, 20000, 65537, 300000, N};
  for (int r = 0; r < 4; r++) for (int k = 0; k < 12; k++) if (once(sizes[k], k)) return 1;
  int32_t *x = malloc(4 * N); U odd = 0; for (U i = 0; i < N; i++) { x[i] = rand(); odd += x[i] & 1; }
  if (Rounds_odd_count_(x, N) != odd) { puts("odd differs"); return 1; }
  // short ones, one after another, where threads come late to a loop that is over
  float s[3] = {1, 2, 3}, t[3]; for (int k = 0; k < 60; k++) { if (once(70000, k)) return 1; for (int j = 0; j < 100; j++) Rounds_add_to_into_count_(s, s, t, 3); }
  // and from several threads at once
  pthread_t p[4]; for (int i = 0; i < 4; i++) pthread_create(&p[i], 0, many, 0); for (int i = 0; i < 4; i++) pthread_join(p[i], 0);
  puts("same"); return 0;
}
