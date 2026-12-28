// The functions of syntax.wyv as C has them. Inputs that would trap are left out.
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdbool.h>
enum { ColorRed, ColorGreen = 5, ColorBlue, ColorNone = -1 };
int Forms_weight_(int), Forms_days_leap_(int, bool), Forms_loops_(int), Forms_collatz_(int), Forms_choose_or_(int, int), Forms_sum_count_(const int *, size_t), Forms_vowels_(const unsigned char *, size_t);
size_t Forms_digits_(size_t); int64_t Forms_changes_count_(int *, size_t);

static int weight(int c) { switch (c) { case ColorRed: return 1; case ColorGreen: case ColorBlue: return 2; default: return 0; } }
static int days(int month, bool leap) {
  int days = 31;
  switch (month) {
    case 2: days = leap ? 29 : 28; break;
    case 4: case 6: case 9: case 11: days = 30; break;
    default: if (month < 1 || month > 12) { days = 0; }
  }
  return days;
}
static int loops(int n) {
  int sum = 0;
  for (int i = n; i > 0; i--) { if (i % 3 == 0) { continue; } sum += i; }
  for (int i = 0; i <= n; i += 2) { if (i > 7) { break; } sum += 100; }
  for (size_t i = 3; i < 6; ++i) { sum += (int)i * 1000; }
  for (int i = 1; i < n; i *= 3) { for (int j = 0; j < 2; j++) { if (j == 1) { continue; } sum -= i; } }
  return sum;
}
static size_t digits(size_t n) { size_t rest = n, count = 0; do { rest /= 10; count++; } while (rest > 0); return count; }
static int collatz(int n) {
  int x = n, steps = 0;
  do {
    if (x < 2) { break; }
    steps++;
    if (steps > 200) { return -1; }
    if (x % 2 == 0) { x >>= 1; continue; }
    x = x > 300000000 ? 1 : 3 * x + 1;
  } while (x != 1);
  return steps;
}
static int choose(int a, int b) {
  int big = a > b ? a : b;
  int sign = a < 0 ? -1 : a == 0 ? 0 : 1;
  size_t k = b > 0 ? 3 : 4;
  int part = b != 0 ? a / (b == -1 ? 1 : b) : 0;
  return (big & 0xffff) * 2 + sign + (int)k + (part & 15);
}
static int sum(const int *xs, size_t n) { int s = 0; for (size_t i = 0; i < n; i++) s += xs[i] & 0xffff; return s; }
static int64_t changes(int *xs, size_t n) {
  int64_t h = 1;
  for (size_t i = 0; i < n; i++) {
    xs[i] &= 0xff; xs[i] *= 3; xs[i] -= 5; xs[i] |= 1; xs[i] ^= 8; xs[i] <<= 2; xs[i] %= 1000; xs[i]++;
    h *= 31; h += (int64_t)xs[i]; h %= 1000003;
  }
  return h;
}
static int vowels(const unsigned char *t, size_t n) { int k = 0; for (size_t i = 0; i < n; i++) k += t[i] && strchr("aeiou", t[i]) != 0; return k; }

static int bad;
#define SAME(got, want) do { long long g = (got), w = (want); if (g != w && bad++ < 5) printf("%s: %lld, C has %lld\n", #got, g, w); } while (0)
int main(void) {
  for (int t = 0; t < 20000; t++) {
    int x[24], y[24]; unsigned char s[24]; size_t n = rand() % 24;
    for (size_t i = 0; i < n; i++) { x[i] = y[i] = rand() * 2 + rand() % 2; s[i] = rand() % 4 ? 'a' + rand() % 26 : rand(); }
    int a = rand() * 2 + rand() % 2, b = rand() % 40 - 20, small = rand() % 300 - 20;
    size_t u = (size_t)rand() * rand() >> rand() % 60;
    SAME(Forms_weight_(b), weight(b)); SAME(Forms_days_leap_(b, a & 1), days(b, a & 1)); SAME(Forms_loops_(small), loops(small));
    SAME(Forms_digits_(u), digits(u)); SAME(Forms_collatz_(small), collatz(small)); SAME(Forms_collatz_(a), collatz(a));
    SAME(Forms_choose_or_(a, b), choose(a, b)); SAME(Forms_choose_or_(b, a), choose(b, a)); SAME(Forms_choose_or_(b, b), choose(b, b));
    SAME(Forms_sum_count_(x, n), sum(x, n)); SAME(Forms_vowels_(s, n), vowels(s, n));
    SAME(Forms_changes_count_(x, n), changes(y, n)); SAME(memcmp(x, y, n * sizeof *x), 0);
  }
  return bad != 0;
}
