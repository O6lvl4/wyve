// Products of n by n matrices. `main one`: Accelerate, kept to one thread, and Wyve take turns.
// `main all accelerate` and `main all wyve`: each as it comes and with two threads, in a
// process of its own, as threads that wait for work would get in each other's way.
#define ACCELERATE_NEW_LAPACK
#include <Accelerate/Accelerate.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
typedef void F(const float*, const float*, float*, size_t, size_t, size_t); F Textbook_multiply_by_into_rows_inner_columns_, Textbook_multiplyTogether_by_into_rows_inner_columns_;
static double now(void) { return clock_gettime_nsec_np(CLOCK_UPTIME_RAW) * 1e-9; }
static int cmp(const void* a, const void* b) { double x = *(double*)a, y = *(double*)b; return (x > y) - (x < y); }
int main(int argc, char** argv) {
  int one = argc < 2 || !strcmp(argv[1], "one"), theirs = !one && argc > 2 && !strcmp(argv[2], "accelerate");
  BLASSetThreading(one ? BLAS_THREADING_SINGLE_THREADED : BLAS_THREADING_MULTI_THREADED); enum { R = 41 };
  size_t N[] = {16, 32, 64, 100, 128, 200, 256, 500, 512, 1000, 1024, 1500, 2048, 3000};
  if (one) printf("%6s %11s %8s %7s   (one thread, GFLOPS, medians)\n", "n", "Accelerate", "Wyve", "ratio");
  // threads that are new share one matrix unit until the system moves one, about 10 ms later
  static float w[3][512 * 512]; for (double t = now(); now() - t < .05;) if (theirs) cblas_sgemm(CblasRowMajor, CblasNoTrans, CblasNoTrans, 512, 512, 512, 1, w[0], 512, w[1], 512, 0, w[2], 512); else (one ? Textbook_multiply_by_into_rows_inner_columns_ : Textbook_multiplyTogether_by_into_rows_inner_columns_)(w[0], w[1], w[2], 512, 512, 512);
  for (int q = 0; q < 14; q++) { size_t n = N[q]; float *a = malloc(n * n * 4), *b = malloc(n * n * 4), *c = malloc(n * n * 4), *e = malloc(n * n * 4);
    for (size_t i = 0; i < n * n; i++) { a[i] = rand() / (float)RAND_MAX - .5f; b[i] = rand() / (float)RAND_MAX - .5f; }
    int r = n > 1024 ? 21 : R, reps = n <= 64 ? 2000 : n <= 128 ? 200 : n <= 256 ? 20 : 1; double A[R], B[R];
    for (int i = -2; i < r; i++) for (int w = 0; w < 2; w++) { int k = (i + w) & 1; if (!one && k != theirs) continue; double t = now();
      for (int z = 0; z < reps; z++) if (k) cblas_sgemm(CblasRowMajor, CblasNoTrans, CblasNoTrans, n, n, n, 1, a, n, b, n, 0, e, n); else (one ? Textbook_multiply_by_into_rows_inner_columns_ : Textbook_multiplyTogether_by_into_rows_inner_columns_)(a, b, c, n, n, n);
      t = (now() - t) / reps; if (i >= 0) (k ? A : B)[i] = t; }
    qsort(A, r, 8, cmp); qsort(B, r, 8, cmp); double f = 2. * n * n * n / 1e9;
    if (one) printf("%6zu %11.0f %8.0f %7.2f\n", n, f / A[r / 2], f / B[r / 2], A[r / 2] / B[r / 2]); else printf("%zu %.0f\n", n, f / (theirs ? A : B)[r / 2]);
    free(a); free(b); free(c); free(e); } }
