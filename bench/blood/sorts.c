#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include "rival.h"
void c_sort(int*, size_t), Work_sort_count_from_to_(int*, size_t, size_t, size_t), Flat_sort_count_from_to_(int*, size_t, size_t, size_t), Own_sort_count_(int*, size_t);
static double now(void) { return clock_gettime_nsec_np(CLOCK_UPTIME_RAW) * 1e-9; }
static int cmp(const void* a, const void* b) { double x = *(double*)a, y = *(double*)b; return (x > y) - (x < y); }
int main(void) { enum { N = 20000, R = 41, K = 7 }; static int src[N], xs[N], ok[N], copy[N]; srand(1); for (int i = 0; i < N; i++) src[i] = rand() - (1 << 30); memcpy(ok, src, sizeof ok); c_sort(ok, N);
  const char* l[] = {"C, plain", "Wyve, plain", "Blood, plain", "Wyve, flat", "Blood, flat", "Blood, its own sort (with a copy)", "Wyve, its own sort (with a copy)"}; double g[K][R]; int bad = 0;
  for (int r = 0; r < R; r++) for (int j = 0; j < K; j++) { int k = (j + r) % K; double sum = 0;
    for (int q = 0; q < 8; q++) { memcpy(xs, src, sizeof xs); double t = now(); switch (k) { case 0: c_sort(xs, N); break; case 1: Work_sort_count_from_to_(xs, N, 0, N - 1); break; case 2: b_sort(xs, N); break; case 3: Flat_sort_count_from_to_(xs, N, 0, N - 1); break; case 4: b_flat(xs, N); break; case 5: bad |= b_std(xs, N) != ok[77]; break; default: memcpy(copy, xs, sizeof xs); Own_sort_count_(copy, N); } sum += now() - t; if (k != 5) bad |= memcmp(k == 6 ? copy : xs, ok, sizeof xs) != 0; }
    g[k][r] = sum / 8 * 1e6; }
  for (int k = 0; k < K; k++) { qsort(g[k], R, 8, cmp); printf("%-36s %8.1f us  (quartiles %.1f, %.1f)\n", l[k], g[k][R/2], g[k][R/4], g[k][3*R/4]); } puts(bad ? "WRONG RESULTS" : "all sorted"); }
