#include <limits.h>
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
double Exact_root_(double), Exact_down_(double), Exact_up_(double), Exact_cut_(double), Exact_near_(double), Exact_size_(double);
float Exact_rootOf_(float), Exact_downOf_(float), Exact_upOf_(float), Exact_cutOf_(float), Exact_nearOf_(float), Exact_sizeOf_(float);
double Exact_less_or_(double, double), Exact_more_or_(double, double), Exact_wide_(float), Exact_ofInt_(int), Exact_turn_(double);
float Exact_lessOf_or_(float, float), Exact_moreOf_or_(float, float);
int Exact_lessInt_or_(int, int), Exact_moreInt_or_(int, int), Exact_sizeInt_(int), Exact_most(void), Exact_top(void), Exact_bottom(void), Exact_twice_(int);
int64_t Exact_lessLong_or_(int64_t, int64_t), Exact_moreLong_or_(int64_t, int64_t), Exact_sizeLong_(int64_t);
uint64_t Exact_lessSize_or_(uint64_t, uint64_t), Exact_moreSize_or_(uint64_t, uint64_t);
uint8_t Exact_lessByte_or_(uint8_t, uint8_t), Exact_moreByte_or_(uint8_t, uint8_t);
int Exact_largest_count_(const int *, size_t);
void Exact_roots_into_count_(const float *, float *, size_t);
#define MIN(a, b) ({ __typeof__(a) x_ = (a); __typeof__(b) y_ = (b); x_ < y_ ? x_ : y_; })
#define MAX(a, b) ({ __typeof__(a) x_ = (a); __typeof__(b) y_ = (b); x_ < y_ ? y_ : x_; })
static int bad;
#define IS(ok) do { if (!(ok) && bad++ < 9) printf("line %d, round %d\n", __LINE__, t); } while (0)
// the same bits, but for a NaN
static int same(double a, double b) { return a != a ? b != b : !memcmp(&a, &b, 8); }
static int samef(float a, float b) { return a != a ? b != b : !memcmp(&a, &b, 4); }
static uint64_t any(void) { uint64_t r = 0; for (int i = 0; i < 5; i++) r = r << 15 ^ (rand() & 0x7FFF); return r; }
static double number(int t) {
  static const double edges[] = {0.0, -0.0, 0.5, -0.5, 1.5, 2.5, -2.5, 0.49999999999999994, 4503599627370495.5, 4503599627370497.0, 1e300, INFINITY, -INFINITY, NAN, 5e-324, 2, -1};
  uint64_t b = any(); double x;
  if (t % 3 == 0) return edges[b % (sizeof edges / 8)];
  if (t % 3 == 1) return (int)(b % 4000) / 4.0 - 500;
  memcpy(&x, &b, 8); return x;
}
int main(void) {
  for (int t = 0; t < 300000; t++) {
    double x = number(t), y = number((int)any() & 0xFFFF); float f = x, g = y;
    IS(same(Exact_root_(x), sqrt(x))); IS(same(Exact_down_(x), floor(x))); IS(same(Exact_up_(x), ceil(x)));
    IS(same(Exact_cut_(x), trunc(x))); IS(same(Exact_near_(x), round(x))); IS(same(Exact_size_(x), fabs(x)));
    IS(samef(Exact_rootOf_(f), sqrtf(f))); IS(samef(Exact_downOf_(f), floorf(f))); IS(samef(Exact_upOf_(f), ceilf(f)));
    IS(samef(Exact_cutOf_(f), truncf(f))); IS(samef(Exact_nearOf_(f), roundf(f))); IS(samef(Exact_sizeOf_(f), fabsf(f)));
    IS(same(Exact_less_or_(x, y), MIN(x, y))); IS(same(Exact_more_or_(x, y), MAX(x, y)));
    IS(samef(Exact_lessOf_or_(f, g), MIN(f, g))); IS(samef(Exact_moreOf_or_(f, g), MAX(f, g)));
    IS(same(Exact_wide_(f), sqrtf(f)));
    int64_t a = any(), b = t % 4 ? (int64_t)any() : a + t % 3 - 1; int i = a, j = b;
    IS(Exact_lessInt_or_(i, j) == MIN(i, j)); IS(Exact_moreInt_or_(i, j) == MAX(i, j));
    IS(Exact_lessLong_or_(a, b) == MIN(a, b)); IS(Exact_moreLong_or_(a, b) == MAX(a, b));
    IS(Exact_lessSize_or_(a, b) == MIN((uint64_t)a, (uint64_t)b)); IS(Exact_moreSize_or_(a, b) == MAX((uint64_t)a, (uint64_t)b));
    IS(Exact_lessByte_or_(a, b) == MIN((uint8_t)a, (uint8_t)b)); IS(Exact_moreByte_or_(a, b) == MAX((uint8_t)a, (uint8_t)b));
    if (i != INT_MIN) IS(Exact_sizeInt_(i) == abs(i));
    if (a != INT64_MIN) IS(Exact_sizeLong_(a) == llabs(a));
    IS(same(Exact_ofInt_(i), sqrt(i)));
    int s = i % 1000; IS(Exact_twice_(s) == MAX(abs(s), MIN(MIN(s, 3), 10)) + abs(MAX(s, -7)));
    IS(same(Exact_turn_(x), x * (2 * M_PI)));
  }
  for (int t = 0; t < 200; t++) {
    int xs[200], m = INT_MIN; float fs[200], ys[200];
    for (int i = 0; i < t; i++) { xs[i] = any(); m = MAX(m, xs[i]); fs[i] = (int)(any() % 4000) / 8.0f - 250; }
    IS(Exact_largest_count_(xs, t) == m);
    Exact_roots_into_count_(fs, ys, t);
    for (int i = 0; i < t; i++) IS(ys[i] == sqrtf(fabsf(fs[i])) + floorf(fs[i]));
  }
  int t = 0; IS(Exact_most() == 10); IS(Exact_top() == INT_MAX); IS(Exact_bottom() == INT_MIN);
  puts(bad ? "wrong" : "as in C"); return bad != 0;
}
