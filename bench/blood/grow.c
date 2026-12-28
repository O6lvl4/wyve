#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include "rival.h"
int64_t G_push_(uint64_t), G_few_of_(uint64_t,uint64_t);
static double now(void) { return clock_gettime_nsec_np(CLOCK_UPTIME_RAW) * 1e-3; }
static int cmp(const void* a, const void* b) { double x = *(double*)a, y = *(double*)b; return (x > y) - (x < y); }
typedef struct { int* p; size_t n, cap; } V;
static inline void push(V* v, int x) { if (v->n == v->cap) { v->cap = v->cap ? v->cap * 2 : 8; v->p = realloc(v->p, v->cap * 4); } v->p[v->n++] = x; }
__attribute__((noinline)) int64_t c_push(uint64_t n) { V v = {0}; for (uint64_t i = 0; i < n; i++) push(&v, (int)i); int64_t s = 0; for (size_t i = 0; i < v.n; i++) s += v.p[i]; free(v.p); return s; }
__attribute__((noinline)) int64_t c_few(uint64_t r, uint64_t n) { int64_t s = 0; while (r--) { V v = {0}; for (uint64_t i = 0; i < n; i++) push(&v, (int)i); s += v.p[n-1] + (int64_t)v.n; free(v.p); } return s; }
int main(void) { struct { const char* w; int few; uint64_t a, b; } t[] = {{"push 1,000,000 and sum",0,1000000,0},{"push 1,000 and sum",0,1000,0},{"10,000 arrays of 10",1,10000,10},{"1,000 arrays of 1,000",1,1000,1000}};
  printf("%-28s %9s %9s %9s  (us)\n","","C","Wyve","Blood"); int bad = 0;
  for (int i = 0; i < 4; i++) { double g[3][41]; for (int r = 0; r < 41; r++) for (int j = 0; j < 3; j++) { int k = (j + r) % 3; int reps = t[i].a == 1000 && !t[i].few ? 200 : 1; double s = now(); int64_t v = 0;
      for (int q = 0; q < reps; q++) v = t[i].few ? (k == 0 ? c_few : k == 1 ? G_few_of_ : b_few)(t[i].a, t[i].b) : (k == 0 ? c_push : k == 1 ? G_push_ : b_push)(t[i].a);
      g[k][r] = (now() - s) / reps; static int64_t want; if (r == 0 && j == 0) want = v; bad |= v != want; }
    printf("%-28s", t[i].w); for (int k = 0; k < 3; k++) { qsort(g[k], 41, 8, cmp); printf(" %9.2f", g[k][20]); } puts(""); } puts(bad ? "WRONG" : "all agree"); }
