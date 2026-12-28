// Sorts with sorting.wyv, and checks: it is in order, equals kept theirs, and nothing is lost.
#include <math.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define MOST 3000
typedef struct { float key; int id; } Small;
typedef struct { double key; int64_t id; float a; int b; } Middle;
typedef struct { int64_t a; double key; int64_t id; float b, c, d; int e; uint8_t few; } Large;
static int bad;
static void fail(const char *what, size_t n, int shape) { if (bad++ < 8) printf("%s: n = %zu, shape %d\n", what, n, shape); }
static double r(void) { return rand() / (RAND_MAX + 1.0); }
// random, few values, in order, turned round, nearly in order, nearly with equals, runs, up and down, one stray, blocks swapped
#define SHAPES 10
static double key(int shape, size_t i, size_t n) {
  switch (shape) {
    case 0: return rand() % 100000 - 50000; case 1: return rand() % 4; case 2: return (double)i; case 3: return -(double)i;
    case 4: return rand() % 50 ? (double)i : rand() % (int)n; case 5: return rand() % 30 ? (double)(i / 7) : rand() % ((int)n / 7 + 1);
    case 6: return (double)(i % 37); case 7: return i < n / 2 ? (double)i : (double)(n - i); case 8: return i == n - 1 ? 0 : (double)i;
    default: return i < n / 2 ? (double)(i + n / 2) : (double)(i - n / 2);
  }
}
static size_t length(int t) { return t % 50 == 0 ? rand() % MOST : t % 3 ? rand() % 70 : rand() % 400; }
static char seen[MOST];
#define STRUCTS(T) \
  void Sort_up##T##_count_(T *, size_t), Sort_down##T##_count_(T *, size_t), Sort_muddle##T##_count_seed_(T *, size_t, int); \
  static void whole##T(const T *xs, size_t n, int shape, const T *was, const char *what) { \
    memset(seen, 0, n); \
    for (size_t i = 0; i < n; i++) { \
      size_t id = (size_t)xs[i].id; \
      if (id >= n || seen[id]) { fail(what, n, shape); return; } \
      seen[id] = 1; if (memcmp(&xs[i], &was[id], sizeof(T))) { fail("changed " #T, n, shape); return; } \
    } \
  } \
  static void check##T(int t) { \
    static T xs[MOST], was[MOST]; size_t n = length(t); int shape = t % SHAPES; \
    for (int way = 0; way < 4; way++) { \
      memset(was, 0, sizeof was); \
      for (size_t i = 0; i < n; i++) { was[i].key = way == 3 && rand() % 4 == 0 ? NAN : key(shape, i, n); was[i].id = (int)i; } \
      memcpy(xs, was, n * sizeof(T)); \
      if (way == 1) Sort_down##T##_count_(xs, n); else if (way == 2) Sort_muddle##T##_count_seed_(xs, n, t); else Sort_up##T##_count_(xs, n); \
      whole##T(xs, n, shape, was, "lost " #T); \
      if (way < 2) for (size_t i = 1; i < n; i++) { \
        double a = xs[i - 1].key, b = xs[i].key; if (way) { double c = a; a = b; b = c; } \
        if (a > b || (a == b && xs[i - 1].id > xs[i].id)) { fail("order " #T, n, shape); break; } \
      } \
    } \
  }
STRUCTS(Small) STRUCTS(Middle) STRUCTS(Large)
// numbers: against qsort. Which of 0.0 and -0.0 comes first is open, and so is where NaN goes
#define NUMBERS(T, U, name, sort, wide, down) \
  void sort(T *, size_t); \
  static int by_##name(const void *a, const void *b) { T x = *(const T *)a, y = *(const T *)b; return down ? (x < y) - (x > y) : (x > y) - (x < y); } \
  static int bits_##name(const void *a, const void *b) { U x = *(const U *)a, y = *(const U *)b; return (x > y) - (x < y); } \
  static void check_##name(int t) { \
    static T xs[MOST], ys[MOST]; size_t n = length(t); int shape = t % (SHAPES + 1); \
    for (size_t i = 0; i < n; i++) xs[i] = ys[i] = shape == SHAPES ? (T)(wide) : (T)(int64_t)key(shape, i, n); \
    sort(xs, n); qsort(ys, n, sizeof(T), by_##name); \
    for (size_t i = 0; i < n; i++) if (xs[i] != ys[i]) { fail(#sort, n, shape); break; } \
    qsort(xs, n, sizeof(T), bits_##name); qsort(ys, n, sizeof(T), bits_##name); if (memcmp(xs, ys, n * sizeof(T))) fail("lost " #sort, n, shape); \
  }
static uint64_t any(void) { return (uint64_t)rand() << 40 ^ (uint64_t)rand() << 20 ^ (uint64_t)rand(); }
NUMBERS(int, uint32_t, int, Sort_int_count_, any(), 0) NUMBERS(int, uint32_t, downwards, Sort_integersDown_count_, any(), 1)
NUMBERS(int64_t, uint64_t, long, Sort_long_count_, any(), 0) NUMBERS(uint64_t, uint64_t, whole, Sort_whole_count_, any(), 0)
NUMBERS(float, uint32_t, single, Sort_single_count_, (r() - 0.5) * 1e30, 0) NUMBERS(double, uint64_t, twice, Sort_twice_count_, rand() % 5 ? (r() - 0.5) * 1e300 : -0.0, 0)
NUMBERS(uint8_t, uint8_t, byte, Sort_byte_count_, any(), 0)
void Sort_integersByLastDigit_count_(int *, size_t);
static void digits(int t) {
  static int xs[MOST], ys[MOST]; size_t n = length(t), k = 0;
  for (size_t i = 0; i < n; i++) xs[i] = rand() % 100000;
  for (int d = 0; d < 10; d++) for (size_t i = 0; i < n; i++) if (xs[i] % 10 == d) ys[k++] = xs[i];
  Sort_integersByLastDigit_count_(xs, n); if (memcmp(xs, ys, n * sizeof *xs)) fail("last digit", n, 0);
}
static void nans(int t) {
  static double xs[MOST], ys[MOST]; size_t n = length(t);
  for (size_t i = 0; i < n; i++) xs[i] = ys[i] = rand() % 4 ? r() : NAN;
  Sort_twice_count_(xs, n); qsort(xs, n, sizeof *xs, bits_twice); qsort(ys, n, sizeof *ys, bits_twice); if (memcmp(xs, ys, n * sizeof *xs)) fail("lost with NaN", n, 0);
}
// by a whole number: `id` is where it was, so equals have to go up in it
#define KEYED(T, SET, KEY) \
  void Sort_keyed##T##_count_(T *, size_t), Sort_keyedDown##T##_count_(T *, size_t); \
  static void keyed##T(int t) { \
    static T xs[MOST], was[MOST]; size_t n = length(t); int shape = t % (SHAPES + 1); \
    for (int down = 0; down < 2; down++) { \
      memset(was, 0, sizeof was); \
      for (size_t i = 0; i < n; i++) { int k = shape == SHAPES ? (int)any() : (int)key(shape, i, n); (void)k; was[i].id = (int)i; SET; } \
      memcpy(xs, was, n * sizeof(T)); if (down) Sort_keyedDown##T##_count_(xs, n); else Sort_keyed##T##_count_(xs, n); \
      whole##T(xs, n, shape, was, "lost keyed " #T); \
      for (size_t i = 1; i < n; i++) { \
        int64_t a, b; { T x = xs[i - 1]; a = KEY; } { T x = xs[i]; b = KEY; } if (down) { int64_t c = a; a = b; b = c; } \
        if (a > b || (a == b && xs[i - 1].id > xs[i].id)) { fail("order keyed " #T, n, shape); break; } \
      } \
    } \
  }
KEYED(Small, , x.id % 100 - 50) KEYED(Middle, was[i].b = k, x.b) KEYED(Large, was[i].few = (uint8_t)k, x.few)
void Sort_buffer_count_(int *, size_t);
static void buffer(int t) {
  static int xs[MOST], ys[MOST]; size_t n = length(t); for (size_t i = 0; i < n; i++) xs[i] = ys[i] = (int)any();
  Sort_buffer_count_(xs, n); Sort_int_count_(ys, n); if (memcmp(xs, ys, n * sizeof *xs)) fail("buffer", n, 0);
}
int main(void) {
  for (int t = 0; t < 12000; t++) {
    checkSmall(t); checkMiddle(t); checkLarge(t); digits(t); nans(t); keyedSmall(t); keyedMiddle(t); keyedLarge(t); buffer(t);
    check_int(t); check_downwards(t); check_long(t); check_whole(t); check_single(t); check_twice(t); check_byte(t);
  }
  return bad != 0;
}
