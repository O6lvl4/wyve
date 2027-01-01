// The same loops in C, with its own way to make a `double` of a number, for lengths about those of vectors and for numbers of which not all have
// a `double`.
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#pragma STDC FP_CONTRACT OFF
typedef uint64_t U;
double AsDoubles_dot_count_(const double *, U), AsDoubles_signed_count_(const double *, U), AsDoubles_below_count_(const double *, U);
double AsDoubles_far_count_from_(const double *, U, U), AsDoubles_masked_count_from_(const double *, U, U), AsDoubles_guarded_count_from_(const double *, U, U);
double AsDoubles_set_count_to_(const double *, U, U);
void AsDoubles_wave_into_count_(const double *, double *, U), AsDoubles_image_width_count_(double *, U, U), AsDoubles_pairs_count_(double *, U);
enum { N = 700 };
static double x[N], y[N], z[N];
static int wrong, went;
static void same(double a, double b) { wrong += memcmp(&a, &b, 8) != 0; went++; }
int main(void) {
  for (int i = 0; i < N; i++) x[i] = i % 5 ? 1.0 / (i + 3) : i * 1e9;
  for (U n = 0; n < N; n += n < 150 ? 1 : 61) {
    double a; U i;
    enum { LANES = 64 };
    double lane[LANES] = {0}; U at = 0;
    for (; n - at >= LANES; at += LANES) for (i = 0; i < LANES; i++) lane[i] += x[at + i] * (double)(at + i);
    for (U h = LANES / 2; h > 0; h /= 2) for (i = 0; i < h; i++) lane[i] += lane[i + h];
    a = lane[0]; for (; at < n; at++) a += x[at] * (double)at;
    same(AsDoubles_dot_count_(x, n), a);
    a = 0; for (i = 0; i < n; i++) a += x[i] * (double)i;
    same(AsDoubles_signed_count_(x, n), a);
    for (i = 0; i < n; i++) { double t = (double)(i + 1) * 0.5; y[i] = x[i] + t * t; }
    memset(z, 0, sizeof z); AsDoubles_wave_into_count_(x, z, n); wrong += memcmp(y, z, 8 * n) != 0; went++;
    U w = n % 23 + 1; for (i = 0; i < n / w * w; i++) y[i] = (double)(i % w) * 0.25 + (double)(i / w);
    memset(z, 0, sizeof z); AsDoubles_image_width_count_(z, w, n); wrong += memcmp(y, z, 8 * (n / w * w)) != 0; went++;
    for (i = 0; i < n / 2; i++) { y[2 * i + 1] = (double)i; y[2 * i] = (double)(i + 7); }
    memset(z, 0, sizeof z); AsDoubles_pairs_count_(z, n); wrong += memcmp(y, z, 8 * (n / 2 * 2)) != 0; went++;
    a = 0; for (i = 0; i < n; i++) { int64_t m = 3 - (int64_t)i; if (m >= 0 && m < (int64_t)n) a += x[m]; a += (double)m; }
    same(AsDoubles_below_count_(x, n), a);
    U far[] = {0, 1, (1ull << 52) - 5, (1ull << 52) + 1, (1ull << 53) + 3, (1ull << 62) + 12345, ~0ull - 2 * N};
    for (int k = 0; k < 7; k++) {
      U s = far[k];
      a = 0; for (i = 0; i < n; i++) a += x[i] + (double)(s + i);
      same(AsDoubles_far_count_from_(x, n, s), a);
      a = 0; if (n >= 8) for (i = 0; i < n; i++) a += x[(s + i) & 7] + (double)(s + i);
      same(AsDoubles_masked_count_from_(x, n, s), a);
      a = 0; for (i = 0; i < n; i++) { U q = s * (i & 1) + i; if (q < n) a += x[q]; a += (double)q; }
      same(AsDoubles_guarded_count_from_(x, n, s), a);
      a = 0; for (i = 0; i < n; i++) a += x[i] + (double)(s + i) + x[i];
      same(AsDoubles_set_count_to_(x, n, s), a);
    }
  }
  printf("%d wrong, %s\n", wrong, went > 4000 ? "enough" : "too few");
  return 0;
}
