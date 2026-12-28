// structs.wyv as C has it, on C's own structs.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef struct { float x, speed; int hits; } Ball;
typedef struct { unsigned char tag; double weight; unsigned char low, high; int count; int64_t total; float share; } Mixed;
void World_move_count_by_(Ball *, size_t, float), World_sortByX_count_(Ball *, size_t), World_shiftDown_count_(Ball *, size_t), World_moveTail_count_skipping_by_(Ball *, size_t, size_t, float);
float World_energyOf_count_(const Ball *, size_t); int World_follow_count_from_(const Ball *, size_t, size_t);
void Mix_tally_count_(Mixed *, size_t), Mix_tag_from_count_(Mixed *, const unsigned char *, size_t), Mix_rotate_count_(Mixed *, size_t);
static void move(Ball *b, size_t n, float dt) {
  for (size_t i = 0; i < n; i++) { b[i].x += b[i].speed * dt; if (b[i].x > 1 || b[i].x < -1) { b[i].speed = -b[i].speed; b[i].hits = (b[i].hits & 0xff) + 1; } }
}
static int byX(const void *a, const void *b) { float x = ((const Ball *)a)->x, y = ((const Ball *)b)->x; return (x > y) - (x < y); }
static int bad;
static void same(const char *what, int ok) { if (!ok && bad++ < 5) printf("%s differs from C\n", what); }
static int equal(const Ball *a, const Ball *b, size_t n) { for (size_t i = 0; i < n; i++) if (a[i].x != b[i].x || a[i].speed != b[i].speed || a[i].hits != b[i].hits) return 0; return 1; }
int main(void) {
  for (int t = 0; t < 3000; t++) {
    size_t n = 2 + rand() % 20, k = rand() % n; Ball a[24], b[24];
    for (size_t i = 0; i < n; i++) a[i] = (Ball){rand() / 1e9f - 1, rand() / 1e9f - 1, rand() % 1000};
    memcpy(b, a, sizeof a); World_move_count_by_(a, n, 0.25f); move(b, n, 0.25f); same("move", equal(a, b, n));
    World_moveTail_count_skipping_by_(a, n, k, 0.5f); move(b + k, n - k, 0.5f); same("moveTail", equal(a, b, n));
    float e = 0; for (size_t i = 0; i < n; i++) e += b[i].speed * b[i].speed * 0.5f;
    same("energyOf", World_energyOf_count_(a, n) == e);
    Ball f = b[k]; int sum = 0; for (int i = 0; i < 4; i++) { f = b[f.hits & 1]; sum += f.hits & 7; }
    same("follow", World_follow_count_from_(a, n, k) == sum);
    World_shiftDown_count_(a, n); Ball first = b[0]; memmove(b, b + 1, (n - 1) * sizeof *b); b[n - 1] = (Ball){0.5f, first.speed, -1}; same("shiftDown", equal(a, b, n));
    World_sortByX_count_(a, n); qsort(b, n, sizeof *b, byX); int sorted = 1; for (size_t i = 0; i < n; i++) sorted &= a[i].x == b[i].x; same("sortByX", sorted);
    Mixed m[20], w[20]; unsigned char tags[20]; memset(m, 0, sizeof m);
    for (size_t i = 0; i < 20; i++) { m[i].tag = rand(); m[i].weight = rand() / 3.0; m[i].high = rand(); m[i].count = rand(); m[i].share = rand() / 7.0f; tags[i] = rand(); }
    memcpy(w, m, sizeof m); n = n > 20 ? 20 : n;
    Mix_tag_from_count_(m, tags, n); Mix_tally_count_(m, n); Mix_rotate_count_(m, n);
    int64_t run = 0;
    for (size_t i = 0; i < n; i++) { w[i].low = tags[i]; w[i].high = 'z'; run += (w[i].count & 0xffff) + w[i].low; w[i].total = run; w[i].weight = w[i].weight * 0.5 + w[i].share; if (w[i].high > w[i].low) w[i].tag = w[i].high; }
    Mixed z = w[0]; memmove(w, w + 1, (n - 1) * sizeof *w); w[n - 1] = z;
    int ok = 1; for (size_t i = 0; i < 20; i++) ok &= m[i].tag == w[i].tag && m[i].weight == w[i].weight && m[i].low == w[i].low && m[i].high == w[i].high && m[i].count == w[i].count && m[i].total == w[i].total && m[i].share == w[i].share;
    same("Mixed", ok);
  }
  return bad != 0;
}
