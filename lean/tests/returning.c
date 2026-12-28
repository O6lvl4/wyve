// The functions of returning.wyv that C can call, written in C.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef struct { float x, speed; int hits; } Ball;
float R_best_count_(const Ball *, size_t), R_chain_count_(const Ball *, size_t); void R_replace_count_(Ball *, size_t), R_mixed_count_seed_times_(double *, size_t, int, int);
static float energy(Ball b) { return b.speed * b.speed * 0.5f; }
static Ball fastest(const Ball *b, size_t n) {
  if (!n) return (Ball){0, 0, -1};
  Ball best = b[0]; for (size_t i = 1; i < n; i++) if (b[i].speed > best.speed) best = b[i];
  return best;
}
int main(void) {
  static Ball b[400], w[400]; int bad = 0;
  for (int t = 0; t < 4000; t++) {
    size_t n = rand() % (t % 8 ? 20 : 400);
    for (size_t i = 0; i < n; i++) w[i] = b[i] = (Ball){(float)(rand() % 1000), (float)(rand() % (t % 5 ? 1000 : 5)), rand() % 300};
    // the halves keep the first of equals, as going through them does
    Ball f = fastest(b, n);
    if (R_best_count_(b, n) != f.speed + (float)(f.hits & 0xff)) { bad++; printf("best %zu\n", n); }
    float sum = energy(f) + 12.5f + 8.0f; Ball s = {1.0f, sum, 1};
    float a = R_chain_count_(b, n), c1 = s.x + s.speed * 2.0f + 2.0f;
    if (a != c1) { bad++; printf("chain %f %f\n", a, c1); }
    R_replace_count_(b, n);
    // `swap` turns the two round three times
    for (size_t i = 0; i < n; i++) w[i] = (Ball){w[i].speed, w[i].x, w[i].hits + 1};
    if (n > 1) w[0] = (Ball){w[n - 1].x, w[n - 1].speed + 2.0f, w[n - 1].hits + 1};
    if (memcmp(b, w, n * sizeof *b)) { bad++; printf("replace %zu\n", n); }
    int seed = rand(), times = rand() & 15; double g[14], m[14]; int v = seed & 0xff;
    int r[8] = {v - 50, v + 1, v + 2, v + 3, v + 4, v + 5, v + 6, v + 7};
    R_mixed_count_seed_times_(g, 14, seed, times);
    m[0] = v; m[1] = (v > 100) ^ (times & 1); m[3] = (double)(v * INT64_C(-5000000000) + times); m[4] = (double)(UINT64_MAX - (uint64_t)v - times); m[5] = v * 0.5f + times; m[6] = v * 0.1 * (1 << times);
    int q[8]; for (int i = 0; i < 8; i++) q[(i + times) % 8] = r[i];
    m[2] = q[0]; for (int i = 1; i < 8; i++) m[6 + i] = q[i];
    if (memcmp(g, m, sizeof g)) { bad++; for (int i = 0; i < 14; i++) if (g[i] != m[i]) printf("mixed %d: %f %f\n", i, g[i], m[i]); }
    if (bad > 5) break;
  }
  return bad != 0;
}
