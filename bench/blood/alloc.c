#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include "rival.h"
int64_t c_small(uint64_t, uint64_t), Alloc_small_length_(uint64_t, uint64_t);
uint64_t c_join(const char*, size_t, const char*, size_t, uint64_t), Alloc_join_with_rounds_(const char*, size_t, const char*, size_t, uint64_t);
uint64_t c_spell(uint64_t), Alloc_spell_(uint64_t);
static double now(void) { return clock_gettime_nsec_np(CLOCK_UPTIME_RAW) * 1e-9; }
static int cmp(const void* a, const void* b) { double x = *(double*)a, y = *(double*)b; return (x > y) - (x < y); }
static char A[4096], B[4096];
static uint64_t run(int task, int who) {
  size_t n = task == 2 ? 12 : 1000, m = task == 2 ? 9 : 1000; uint64_t len = task == 0 ? 8 : 256;
  if (task < 2) { uint64_t r = task ? 100 : 1000; return who == 0 ? c_small(r, len) : who == 1 ? Alloc_small_length_(r, len) : who == 2 ? b_small(r, len) : b_arena(r, len); }
  if (task < 4) return who == 0 ? c_join(A, n, B, m, 10000) : who == 1 ? Alloc_join_with_rounds_(A, n, B, m, 10000) : b_join((uint8_t*)A, n, (uint8_t*)B, m, 10000);
  return who == 0 ? c_spell(20000) : who == 1 ? Alloc_spell_(20000) : b_spell(20000); }
int main(void) { enum { R = 61 }; memset(A, 'a', sizeof A); memset(B, 'b', sizeof B); int bad = 0;
  const char* name[] = {"100000 arrays of 8 ints", "10000 arrays of 256 ints", "join short strings, 20000x", "join 1000-byte strings, 20000x", "20000 numbers to strings"};
  printf("%-32s %9s %9s %9s %12s   (us, median)\n", "", "C", "Wyve", "Blood", "Blood arena");
  for (int t = 0; t < 5; t++) { int K = t < 2 ? 4 : 3; double g[4][R]; uint64_t want = run(t, 0);
    for (int r = 0; r < R; r++) for (int j = 0; j < K; j++) { int k = (j + r) % K; double s = now(); uint64_t v = run(t, k); g[k][r] = (now() - s) * 1e6; bad |= v != want; }
    printf("%-32s", name[t]); for (int k = 0; k < K; k++) { qsort(g[k], R, 8, cmp); printf(" %9.0f", g[k][R/2]); } puts(""); }
  puts(bad ? "WRONG RESULTS" : "all results agree"); return bad; }
