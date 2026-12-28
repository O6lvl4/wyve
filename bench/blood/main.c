#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include "rival.h"
typedef struct { float x, speed; int32_t hits; } Ball;
#define S size_t
void c_scale(float, const float*, float*, S), c_move(Ball*, S, float), c_sort(int32_t*, S), c_multiply(const float*, const float*, float*, S);
S c_primes(S), c_find(const uint8_t*, S, const uint8_t*, S), c_collatz(S), c_hash(const uint8_t*, S); int64_t c_sum(const uint8_t*, S), c_fib(int32_t), c_total(const int32_t*, S);
void Work_scale_of_onto_count_(float, const float*, float*, S), Work_move_count_by_(Ball*, S, float), Work_sort_count_from_to_(int32_t*, S, S, S), Textbook_multiply_by_into_rows_inner_columns_(const float*, const float*, float*, S, S, S);
S Work_primesBelow_(S), Work_find_in_(const uint8_t*, S, const uint8_t*, S), Work_collatzBelow_(S), Work_hash_count_(const uint8_t*, S); int64_t Work_sumOf_(const uint8_t*, S), Work_fibonacci_(int32_t), Work_total_count_(const int32_t*, S);
static double now(void) { return clock_gettime_nsec_np(CLOCK_UPTIME_RAW) * 1e-9; }
static int cmp(const void* a, const void* b) { double x = *(double*)a, y = *(double*)b; return (x > y) - (x < y); }
enum { N = 4096, T = 1 << 20, M = 512 };
static float x[N], y[N], y0[N], *A, *B, *C[3]; static Ball balls[N], balls0[N]; static int32_t src[20000], xs[20000]; static uint8_t text[T];
static volatile int64_t sink; static int64_t out[3];
#define THREE(c, w, b) switch (who) { case 0: c; break; case 1: w; break; default: b; }
static int64_t run(int t, int who) { int64_t r = 0; switch (t) {
  case 0: THREE(c_scale(1e-9f, x, y, N), Work_scale_of_onto_count_(1e-9f, x, y, N), b_scale(1e-9f, x, N, y, N)) break;
  case 1: THREE(c_move(balls, N, 0.01f), Work_move_count_by_(balls, N, 0.01f), b_move((void*)balls, N, 0.01f)) break;
  case 2: THREE(r = c_total(src, 20000), r = Work_total_count_(src, 20000), r = b_total(src, 20000)) break;
  case 3: memcpy(xs, src, sizeof xs); THREE(c_sort(xs, 20000), Work_sort_count_from_to_(xs, 20000, 0, 19999), b_sort(xs, 20000)) for (int i = 1; i < 20000; i++) if (xs[i - 1] > xs[i]) r++; r = r * 1000003 + xs[77]; break;
  case 4: THREE(r = c_primes(1000000), r = Work_primesBelow_(1000000), r = b_primes(1000000)) break;
  case 5: THREE(r = c_sum(text, T), r = Work_sumOf_(text, T), r = b_sum(text, T)) break;
  case 6: { static const uint8_t p[] = "12345678,9"; THREE(r = c_find(p, 10, text, T), r = Work_find_in_(p, 10, text, T), r = b_find(p, 10, text, T)) break; }
  case 7: THREE(r = c_hash(text, T), r = Work_hash_count_(text, T), r = b_hash(text, T)) break;
  case 8: THREE(r = c_fib(30), r = Work_fibonacci_(30), r = b_fib(30)) break;
  case 9: THREE(r = c_collatz(50000), r = Work_collatzBelow_(50000), r = b_collatz(50000)) break;
  case 10: memset(C[who], 0, M * M * 4); THREE(c_multiply(A, B, C[0], M), Textbook_multiply_by_into_rows_inner_columns_(A, B, C[1], M, M, M), b_multiply(A, M * M, B, M * M, C[2], M * M, M)) break; }
  return r; }
int main(void) {
  const char* name[] = {"a*x+y, 4096 floats", "move 4096 structs", "sum 20000 ints", "quicksort 20000 ints", "primes below 1000000", "sum a 1 MB list", "find text in 1 MB", "hash 1 MB", "fibonacci 30", "collatz below 50000", "512x512 matrices"};
  A = malloc(M * M * 4); B = malloc(M * M * 4); for (int i = 0; i < 3; i++) C[i] = malloc(M * M * 4);
  srand(1); for (int i = 0; i < N; i++) { x[i] = rand() % 1000 / 7.0f; y0[i] = x[i] / 3; balls0[i] = (Ball){x[i], x[i] / 9, i}; }
  for (int i = 0; i < 20000; i++) src[i] = rand() - (1 << 30); for (int i = 0; i < M * M; i++) { A[i] = rand() % 1000 / 7.0f; B[i] = rand() % 1000 / 11.0f; }
  for (int i = 0; i < T; i++) text[i] = i % 7 == 6 ? ',' : '0' + rand() % 10;
  printf("%-24s %10s %10s %10s   Blood/Wyve\n", "microseconds, median", "C", "Wyve", "Blood");
  enum { R = 21 };
  for (int t = 0; t < 11; t++) { double got[3][R]; long reps = 1;
    for (;; reps *= 2) { double s = now(); for (long i = 0; i < reps; i++) sink = run(t, 1); if (now() - s > 4e-3) break; }
    int same = 1; static float ys[3][N]; static Ball bs[3][N];
    // one array for all three, or where it lies in memory decides who is faster
    for (int k = 0; k < 3; k++) { memcpy(y, y0, sizeof y); memcpy(balls, balls0, sizeof balls); for (int r = 0; r < 3; r++) out[k] = run(t, k); memcpy(ys[k], y, sizeof y); memcpy(bs[k], balls, sizeof balls); }
    for (int k = 1; k < 3; k++) if (out[k] != out[0] || memcmp(ys[k], ys[0], sizeof y) || memcmp(bs[k], bs[0], sizeof balls)) same = 0;
    for (int r = 0; r < R; r++) for (int j = 0; j < 3; j++) { int k = (j + r) % 3; double s = now(); for (long i = 0; i < reps; i++) sink = run(t, k); got[k][r] = (now() - s) / reps * 1e6; }
    double m[3]; for (int k = 0; k < 3; k++) { qsort(got[k], R, sizeof(double), cmp); m[k] = got[k][R / 2]; }
    
    printf("%-24s %10.2f %10.2f %10.2f   %.2fx%s\n", name[t], m[0], m[1], m[2], m[2] / m[1], !same ? "   RESULTS DIFFER" : t == 10 ? "   (matrix unit against plain loops; fma rounds once)" : ""); }
  return 0; }
