// the shapes of Shape.wyv: C, the compiler before (old_) and after (new_)
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <limits.h>
typedef unsigned char Byte; typedef void (*F)(const Byte *, const Byte *, int, int, Byte *, size_t);
void c_below(const Byte *x, const Byte *y, int a, int b, Byte *__restrict o, size_t n) { for (size_t i = 0; i < n; i++) { o[i] = x[i] <= a ? 255 : 0; } }
void old_Shape_below_and_from_to_into_count_(const Byte *, const Byte *, int, int, Byte *, size_t), new_Shape_below_and_from_to_into_count_(const Byte *, const Byte *, int, int, Byte *, size_t);
void c_above(const Byte *x, const Byte *y, int a, int b, Byte *__restrict o, size_t n) { for (size_t i = 0; i < n; i++) { o[i] = a < x[i] ? 1 : 0; } }
void old_Shape_above_and_from_to_into_count_(const Byte *, const Byte *, int, int, Byte *, size_t), new_Shape_above_and_from_to_into_count_(const Byte *, const Byte *, int, int, Byte *, size_t);
void c_equal(const Byte *x, const Byte *y, int a, int b, Byte *__restrict o, size_t n) { for (size_t i = 0; i < n; i++) { o[i] = x[i] == a ? 255 : 0; } }
void old_Shape_equal_and_from_to_into_count_(const Byte *, const Byte *, int, int, Byte *, size_t), new_Shape_equal_and_from_to_into_count_(const Byte *, const Byte *, int, int, Byte *, size_t);
void c_unequal(const Byte *x, const Byte *y, int a, int b, Byte *__restrict o, size_t n) { for (size_t i = 0; i < n; i++) { o[i] = (int)x[i] + y[i] != a ? 7 : 9; } }
void old_Shape_unequal_and_from_to_into_count_(const Byte *, const Byte *, int, int, Byte *, size_t), new_Shape_unequal_and_from_to_into_count_(const Byte *, const Byte *, int, int, Byte *, size_t);
void c_sum(const Byte *x, const Byte *y, int a, int b, Byte *__restrict o, size_t n) { for (size_t i = 0; i < n; i++) { o[i] = (int)x[i] + y[i] >= a ? 255 : 0; } }
void old_Shape_sum_and_from_to_into_count_(const Byte *, const Byte *, int, int, Byte *, size_t), new_Shape_sum_and_from_to_into_count_(const Byte *, const Byte *, int, int, Byte *, size_t);
void c_named(const Byte *x, const Byte *y, int a, int b, Byte *__restrict o, size_t n) { for (size_t i = 0; i < n; i++) { int v = (int)x[i] * 3 - y[i]; o[i] = v > a ? 200 : 100; } }
void old_Shape_named_and_from_to_into_count_(const Byte *, const Byte *, int, int, Byte *, size_t), new_Shape_named_and_from_to_into_count_(const Byte *, const Byte *, int, int, Byte *, size_t);
void c_either(const Byte *x, const Byte *y, int a, int b, Byte *__restrict o, size_t n) { for (size_t i = 0; i < n; i++) { o[i] = x[i] < a || x[i] > b ? 255 : 0; } }
void old_Shape_either_and_from_to_into_count_(const Byte *, const Byte *, int, int, Byte *, size_t), new_Shape_either_and_from_to_into_count_(const Byte *, const Byte *, int, int, Byte *, size_t);
void c_both(const Byte *x, const Byte *y, int a, int b, Byte *__restrict o, size_t n) { for (size_t i = 0; i < n; i++) { int v = (int)x[i] - y[i]; o[i] = v >= a && v < b ? 255 : 0; } }
void old_Shape_both_and_from_to_into_count_(const Byte *, const Byte *, int, int, Byte *, size_t), new_Shape_both_and_from_to_into_count_(const Byte *, const Byte *, int, int, Byte *, size_t);
void c_keep(const Byte *x, const Byte *y, int a, int b, Byte *__restrict o, size_t n) { for (size_t i = 0; i < n; i++) { o[i] = (int)x[i] - y[i] > a ? x[i] : y[i]; } }
void old_Shape_keep_and_from_to_into_count_(const Byte *, const Byte *, int, int, Byte *, size_t), new_Shape_keep_and_from_to_into_count_(const Byte *, const Byte *, int, int, Byte *, size_t);
void c_when(const Byte *x, const Byte *y, int a, int b, Byte *__restrict o, size_t n) { for (size_t i = 0; i < n; i++) { if ((int)x[i] * 2 - y[i] > a) { o[i] = x[i]; } } }
void old_Shape_when_and_from_to_into_count_(const Byte *, const Byte *, int, int, Byte *, size_t), new_Shape_when_and_from_to_into_count_(const Byte *, const Byte *, int, int, Byte *, size_t);
void c_wide(const Byte *x, const Byte *y, int a, int b, Byte *__restrict o, size_t n) { for (size_t i = 0; i < n; i++) { o[i] = (int)x[i] * y[i] * 2 > a ? 1 : 0; } }
void old_Shape_wide_and_from_to_into_count_(const Byte *, const Byte *, int, int, Byte *, size_t), new_Shape_wide_and_from_to_into_count_(const Byte *, const Byte *, int, int, Byte *, size_t);
void c_far(const Byte *x, const Byte *y, int a, int b, Byte *__restrict o, size_t n) { for (size_t i = 0; i < n; i++) { o[i] = o[x[i]] < a ? 1 : 0; } }
void old_Shape_far_and_from_to_into_count_(const Byte *, const Byte *, int, int, Byte *, size_t), new_Shape_far_and_from_to_into_count_(const Byte *, const Byte *, int, int, Byte *, size_t);
static struct { const char *name; F f[3]; } all[] = {
{"below", {c_below, old_Shape_below_and_from_to_into_count_, new_Shape_below_and_from_to_into_count_}},
{"above", {c_above, old_Shape_above_and_from_to_into_count_, new_Shape_above_and_from_to_into_count_}},
{"equal", {c_equal, old_Shape_equal_and_from_to_into_count_, new_Shape_equal_and_from_to_into_count_}},
{"unequal", {c_unequal, old_Shape_unequal_and_from_to_into_count_, new_Shape_unequal_and_from_to_into_count_}},
{"sum", {c_sum, old_Shape_sum_and_from_to_into_count_, new_Shape_sum_and_from_to_into_count_}},
{"named", {c_named, old_Shape_named_and_from_to_into_count_, new_Shape_named_and_from_to_into_count_}},
{"either", {c_either, old_Shape_either_and_from_to_into_count_, new_Shape_either_and_from_to_into_count_}},
{"both", {c_both, old_Shape_both_and_from_to_into_count_, new_Shape_both_and_from_to_into_count_}},
{"keep", {c_keep, old_Shape_keep_and_from_to_into_count_, new_Shape_keep_and_from_to_into_count_}},
{"when", {c_when, old_Shape_when_and_from_to_into_count_, new_Shape_when_and_from_to_into_count_}},
{"wide", {c_wide, old_Shape_wide_and_from_to_into_count_, new_Shape_wide_and_from_to_into_count_}},
{"far", {c_far, old_Shape_far_and_from_to_into_count_, new_Shape_far_and_from_to_into_count_}},
};
static double now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1e9 + t.tv_nsec; }
static int cmp(const void *a, const void *b) { double x = *(const double *)a, y = *(const double *)b; return x < y ? -1 : x > y; }
int main(void) { static Byte x[9000], y[9000], o[3][9000]; int N = sizeof all / sizeof *all; long tried = 0;
  const int edge[] = {INT_MIN, INT_MIN + 1, -32769, -32768, -32767, -256, -255, -1, 0, 1, 127, 128, 254, 255, 256, 765, 32766, 32767, 32768, 65535, 65536, 130050, INT_MAX - 1, INT_MAX};
  for (int s = 0; s < N; s++) for (int k = 0; k < 24; k++) for (int q = 0; q < 24; q++) { size_t n = rand() % 700; for (size_t i = 0; i < n + 300; i++) { x[i] = rand() >> 8; y[i] = rand() >> 8; } int a = q % 3 ? edge[k] : rand() % 900 - 300, b = edge[q]; size_t m = n + 256;
    for (int j = 0; j < 3; j++) { memset(o[j], 77, sizeof o[j]); all[s].f[j](x, y, a, b, o[j], m); if (memcmp(o[0], o[j], sizeof o[0])) { printf("WRONG %s by %d, a %d b %d n %zu\n", all[s].name, j, a, b, m); return 1; } tried++; } }
  printf("%ld loops give the same\n", tried);
  for (size_t i = 0; i < sizeof x; i++) { x[i] = rand() >> 8; y[i] = rand() >> 8; }
  const size_t ns[] = {4, 16, 40, 300, 2000, 8000};
  for (int s = 0; s < N; s++) { printf("%-8s new/old", all[s].name); double last[3]; for (int z = 0; z < 6; z++) { size_t n = ns[z]; double d[3][61]; int reps = 1 + 60000 / n; volatile int va = 100, vb = 180;
      for (int r = 0; r < 61; r++) for (int j = 0; j < 3; j++) { size_t m = n < 256 && !strcmp(all[s].name, "far") ? 256 : n; double t = now(); for (int q = 0; q < reps; q++) all[s].f[j](x, y, va, vb, o[j], m); d[j][r] = (now() - t) / reps; }
      for (int j = 0; j < 3; j++) { qsort(d[j], 61, sizeof(double), cmp); last[j] = d[j][30]; } printf("  n%zu %.2f", n, last[2] / last[1]); } printf("   at 8000: C %.0f old %.0f new %.0f ns\n", last[0], last[1], last[2]); } }
