// The functions of blocks.wyv that C can call, written without blocks.
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef struct { int kind; float speed; } Ball;
int Table_above_count_low_scale_(const int *, size_t, int, int), Table_calls_count_low_(const int *, size_t, int);
void Table_downwards_count_(int *, size_t), Table_order_count_(Ball *, size_t), Table_muddle_count_by_(int *, size_t, int), Table_floats_count_(float *, size_t);
float Table_fastest_count_(const Ball *, size_t);

static int above(const int *xs, size_t n, int low, int scale) {
  int sum = 0;
  for (size_t i = 0; i < n; i++) if (xs[i] > low) sum = (sum + (xs[i] & 0xff) * (scale & 15)) & 0xffffff;
  return sum;
}
static int depth(int n, int low) { return n <= 0 ? 0 : (((depth(n - 1, low) & 0xfff) * 3 + (low & 7)) ^ n) & 0xffff; }
static int calls(const int *xs, size_t n, int low) {
  int many = 0, same = 0;
  for (size_t i = 0; i < n; i++) { many += xs[i] > low; same += xs[i] == xs[0]; }
  return (many * 100 + same) ^ depth(n < 6 ? (int)n : 6, low);
}
static int down(const void *a, const void *b) { int x = *(const int *)a, y = *(const int *)b; return (x < y) - (x > y); }
static float two(Ball a, Ball b) { return a.speed * a.speed + b.speed + 0.0f; }
static float fastest(const Ball *b, size_t n) {
  float best = 0; for (size_t i = 0; i < n; i++) { float e = two(b[i], b[i]); if (e > best) best = e; }
  return n > 1 ? best + two(b[0], b[n - 1]) : best;
}
static int up(const void *a, const void *b) { int x = *(const int *)a, y = *(const int *)b; return (x > y) - (x < y); }
static int bad;
#define SAME(got, want) do { double g = (got), w = (want); if (g != w && bad++ < 5) printf("%s: %f, C has %f\n", #got, g, w); } while (0)
int main(void) {
  static int x[3000], y[3000]; static Ball b[3000];
  for (int t = 0; t < 4000; t++) {
    size_t n = t % 40 ? rand() % (t % 3 ? 40 : 200) : rand() % 3000; int low = rand() % 100 - 50, scale = rand(), wide = t % 3 ? 100 : 1 << 30;
    for (size_t i = 0; i < n; i++) { x[i] = y[i] = rand() % wide - wide / 2; b[i] = (Ball){rand() % (t % 7 + 1), (float)i}; }
    SAME(Table_above_count_low_scale_(x, n, low, scale), above(x, n, low, scale)); SAME(Table_calls_count_low_(x, n, low), calls(x, n, low)); SAME(Table_fastest_count_(b, n), fastest(b, n));
    Table_downwards_count_(x, n); qsort(y, n, sizeof *y, down); SAME(memcmp(x, y, n * sizeof *x), 0);
    // turned round, in order, nearly so, and with few values
    for (int kind = 0; kind < 4; kind++) {
      for (size_t i = 0; i < n; i++) y[i] = x[i] = kind == 0 ? (int)i : kind == 1 ? -(int)i : kind == 2 ? (rand() % 50 ? -(int)i : rand() % 3000) : rand() % 3;
      Table_downwards_count_(x, n); qsort(y, n, sizeof *y, down); SAME(memcmp(x, y, n * sizeof *x), 0);
    }
    // whatever the order says, everything is still there
    for (size_t i = 0; i < n; i++) x[i] = y[i] = rand();
    Table_muddle_count_by_(x, n, t); qsort(x, n, sizeof *x, up); qsort(y, n, sizeof *y, up); SAME(memcmp(x, y, n * sizeof *x), 0);
    static float f[3000]; for (size_t i = 0; i < n; i++) { f[i] = rand() % 4 ? (float)rand() : __builtin_nanf(""); memcpy(&y[i], &f[i], 4); }
    Table_floats_count_(f, n); memcpy(x, f, n * 4); qsort(x, n, sizeof *x, up); qsort(y, n, sizeof *y, up); SAME(memcmp(x, y, n * sizeof *x), 0);
    // what is equal stays in its order
    Table_order_count_(b, n);
    for (size_t i = 1; i < n; i++) SAME(b[i - 1].kind < b[i].kind || (b[i - 1].kind == b[i].kind && b[i - 1].speed < b[i].speed), 1);
  }
  return bad != 0;
}
