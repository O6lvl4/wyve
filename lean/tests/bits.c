#include <math.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
uint64_t Raw_ofDouble_(double), Raw_ofFloat_(float), Raw_hash_count_(const double *, size_t);
double Raw_toDouble_(uint64_t), Raw_next_(double), Raw_size_(double);
float Raw_toFloat_(uint64_t);
int Raw_exponentOf_(double);
bool Raw_isSame_as_(double, double);
static int bad;
#define SAME(a, b) do { uint64_t x_ = (a), y_ = (b); if (x_ != y_ && bad++ < 9) printf("line %d: %llx, not %llx\n", __LINE__, (unsigned long long)x_, (unsigned long long)y_); } while (0)
static uint64_t any(void) { uint64_t r = 0; for (int i = 0; i < 5; i++) r = r << 15 ^ (rand() & 0x7FFF); return r; }
static double d(uint64_t b) { double x; memcpy(&x, &b, 8); return x; }
static float f(uint32_t b) { float x; memcpy(&x, &b, 4); return x; }
int main(void) {
  uint64_t edges[] = {0, 1ull << 63, 1, 0x000FFFFFFFFFFFFF, 0x0010000000000000, 0x7FEFFFFFFFFFFFFF, 0x7FF0000000000000, 0xFFF0000000000000,
                      0x7FF0000000000001, 0x7FF8000000000000, 0xFFF8000000000000, 0xFFFFFFFFFFFFFFFF, 0x3FF0000000000000};
  size_t many = sizeof edges / 8; double xs[64];
  for (int t = 0; t < 200000; t++) {
    uint64_t b = t < (int)many ? edges[t] : t % 7 ? any() : 0x7FF0000000000000 | any() >> 40; double x = d(b); bool nan = x != x;
    SAME(Raw_ofDouble_(x), nan ? 0x7FF8000000000000 : b);
    double y = Raw_toDouble_(b); uint64_t back; memcpy(&back, &y, 8); if (!nan) SAME(back, b); else SAME(y != y, 1);
    uint32_t s = t < (int)many ? edges[t] >> 32 : b; float g = f(s);
    SAME(Raw_ofFloat_(g), g != g ? 0x7FC00000 : s);
    float h = Raw_toFloat_(s); uint32_t sb; memcpy(&sb, &h, 4); if (g == g) SAME(sb, s); else SAME(h != h, 1);
    if (!nan && x > 0 && isfinite(x)) { double n = Raw_next_(x), m = nextafter(x, INFINITY); SAME(!memcmp(&n, &m, 8), 1); if (isnormal(x)) SAME(Raw_exponentOf_(x), ilogb(x)); }
    if (!nan) { double n = Raw_size_(x), m = fabs(x); SAME(!memcmp(&n, &m, 8), 1); }
    SAME(Raw_isSame_as_(x, x), 1);
    xs[t % 64] = x;
    if (t % 64 == 63) { uint64_t e = 1; for (int i = 0; i < 64; i++) e = e >> 3 ^ (xs[i] != xs[i] ? 0x7FF8000000000000 : Raw_ofDouble_(xs[i])); SAME(Raw_hash_count_(xs, 64), e); }
  }
  SAME(Raw_isSame_as_(0.0, -0.0), 0); SAME(Raw_isSame_as_(NAN, -NAN), 1);
  return bad != 0;
}
