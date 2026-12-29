// methods.wyv as C has it.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef struct { float x, speed; int hits; } Ball;
void World_step_count_by_(Ball *, size_t, float), Ball__moveBy_(Ball *, float); float World_energyOf_count_(const Ball *, size_t), World_firstAfter_of_count_(float, const Ball *, size_t);
int World_countFasterThan_in_count_(size_t, const Ball *, size_t), World_recursionUses_(int); int64_t World_sumTo_(int);
static void move(Ball *b, float dt) { b->x += b->speed * dt; if (b->x > 1 || b->x < -1) { b->speed = -b->speed; b->hits = (b->hits & 0xff) + 1; } }
static float energy(const Ball *b) { return 0.5f * b->speed * b->speed; }
static int bad;
static void same(const char *what, int ok) { if (!ok && bad++ < 5) printf("%s differs from C\n", what); }
int main(void) {
  for (int t = 0; t < 5000; t++) {
    size_t n = 1 + rand() % 20, k = rand() % n; Ball a[20], b[20];
    for (size_t i = 0; i < n; i++) a[i] = (Ball){rand() / 1.1e9f - 1, rand() / 1e9f - 1, rand() % 1000};
    memcpy(b, a, n * sizeof *a);
    Ball c = a[0]; move(&c, 0.5f); move(&c, 0.5f);
    same("firstAfter", World_firstAfter_of_count_(0.5f, a, n) == c.x + c.hits); same("firstAfter's array", !memcmp(a, b, n * sizeof *a));
    World_step_count_by_(a, n, 0.25f); for (size_t i = 0; i < n; i++) move(b + i, 0.25f); same("step", !memcmp(a, b, n * sizeof *a));
    Ball__moveBy_(a + k, 0.5f); move(b + k, 0.5f); same("moveBy", !memcmp(a, b, n * sizeof *a));
    float e = 0; int f = 0; for (size_t i = 0; i < n; i++) { e += energy(b + i); f += i != k && energy(b + i) > energy(b + k); }
    same("energyOf", World_energyOf_count_(a, n) == e); same("countFasterThan", World_countFasterThan_in_count_(k, a, n) == f);
    int m = t % 256; same("sumTo", World_sumTo_(m) == (int64_t)m * (m + 1) / 2 * 1000 + m);
  }
  // Worked out by hand: from 1 up each call sees 0 steps below, plus 1.
  same("recursionUses 0", World_recursionUses_(0) == 7 * 100 + 7);
  same("recursionUses 1", World_recursionUses_(1) == 1 * 100 + 1);
  return bad != 0;
}
