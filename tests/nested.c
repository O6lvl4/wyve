// The functions of nested.wyv written in C, on the structs as C lays them out.
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef struct { float x, y; } Point;
typedef struct { double d; int k; uint8_t b; } Tail;
typedef struct { uint8_t tag; Point at, speed; int hits; } Ball;
typedef struct { uint8_t n; Tail first; Ball a, b; Tail last; uint8_t end; } Team;
void N_step_count_by_(Ball *, size_t, float), N_scale_count_by_(Ball *, size_t, float), N_turn_count_(Team *, size_t);
float N_length_count_(const Ball *, size_t); int N_hits_count_(const Team *, size_t);
static float norm(Point p) { return p.x * p.x + p.y * p.y; }
static void by(Point *p, float k) { p->x *= k; p->y *= k; }
static void step(Ball *b, float t) { b->at.x += b->speed.x * t; b->at.y += b->speed.y * t; b->hits++; }
static float length(const Ball *b, size_t n) {
  float sum = 0;
  for (size_t i = 0; i < n; i++) {
    Point s = b[i].speed; by(&s, 2.0f); Point a = {b[i].at.x + b[i].speed.x * 2.0f, b[i].at.y + b[i].speed.y * 2.0f};
    float far = s.x + b[i].at.y, near = norm(a); sum += b[i].at.x * 0.5f + far + near;
  }
  return sum;
}
static void turn(Team *t, size_t n) {
  for (; n--; t++) {
    Ball c = t->a; t->a = t->b; t->b = c; t->first.k++; t->last.d += t->first.d;
    step(&t->a, 0.5f); by(&t->b.at, 2.0f); t->end = t->last.b; t->b.speed = (Point){t->a.at.y, 1.0f};
  }
}
static float r(void) { return (float)(rand() % 2000 - 1000) / 8; }
static Ball ball(void) { return (Ball){(uint8_t)rand(), {r(), r()}, {r(), r()}, rand() % 1000}; }
static int bad;
#define SAME(T, a, b, what) do { if (a.at.x != b.at.x || a.at.y != b.at.y || a.speed.x != b.speed.x || a.speed.y != b.speed.y || a.hits != b.hits || a.tag != b.tag) { if (bad++ < 5) puts(what); } } while (0)
int main(void) {
  static Ball b[64], w[64]; static Team t[64], u[64];
  for (int k = 0; k < 20000; k++) {
    size_t n = rand() % 64; memset(t, 0, sizeof t);
    for (size_t i = 0; i < n; i++) {
      w[i] = b[i] = ball();
      t[i].n = (uint8_t)rand(); t[i].first = (Tail){r(), rand() % 1000, (uint8_t)rand()}; t[i].a = ball(); t[i].b = ball(); t[i].last = (Tail){r(), rand() % 1000, (uint8_t)rand()}; t[i].end = (uint8_t)rand(); u[i] = t[i];
    }
    float s = r();
    N_step_count_by_(b, n, s); for (size_t i = 0; i < n; i++) { step(&w[i], s); SAME(Ball, b[i], w[i], "step"); }
    N_scale_count_by_(b, n, s); for (size_t i = 0; i < n; i++) { by(&w[i].speed, s); if (norm(w[i].at) > 100.0f) w[i].at = w[i].speed; SAME(Ball, b[i], w[i], "scale"); }
    float x = N_length_count_(b, n), y = length(w, n); if (memcmp(&x, &y, 4)) { if (bad++ < 5) printf("length %a %a\n", x, y); }
    int sum = 0; for (size_t i = 0; i < n; i++) sum = (sum + (t[i].a.hits & 255) + (t[i].b.hits & 255) * 3 + (t[i].first.k & 255) + t[i].last.b) & 0xffffff;
    if (N_hits_count_(t, n) != sum && bad++ < 5) puts("hits");
    N_turn_count_(t, n); turn(u, n);
    for (size_t i = 0; i < n; i++) {
      SAME(Ball, t[i].a, u[i].a, "turn a"); SAME(Ball, t[i].b, u[i].b, "turn b");
      if (t[i].n != u[i].n || t[i].end != u[i].end || t[i].first.d != u[i].first.d || t[i].first.k != u[i].first.k || t[i].first.b != u[i].first.b || t[i].last.d != u[i].last.d || t[i].last.k != u[i].last.k || t[i].last.b != u[i].last.b) { if (bad++ < 5) puts("turn"); }
    }
  }
  return bad != 0;
}
