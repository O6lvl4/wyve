#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <time.h>
typedef int64_t I; typedef uint8_t B;
__attribute__((noinline)) I c_sum(const B* s, size_t n) { I sum = 0, v = 0; for (size_t i = 0; i < n; i++) if (s[i] == ',') { sum += v; v = 0; } else v = v * 10 + s[i] - 48; return sum + v; }
__attribute__((noinline)) I c_fib(int32_t n) { return n < 2 ? n : c_fib(n - 1) + c_fib(n - 2); }
#define S(f) I f(const B*, size_t);
#define G(f) I f(int32_t);
SUMS(S) FIBS(G)
static double now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1e6 + t.tv_nsec * 1e-3; }
static int cmp(const void* a, const void* b) { double x = *(double*)a, y = *(double*)b; return (x > y) - (x < y); }
static B text[1 << 20], mixed[1 << 20];
int main(void) { srand(1); size_t n = 1 << 20; for (size_t i = 0; i < n; i++) { text[i] = i % 7 == 6 ? ',' : '0' + rand() % 10; mixed[i] = rand() % 6 == 0 ? ',' : '0' + rand() % 10; if (i > 14) { int k = 0; while (k < 14 && mixed[i - k] != ',') k++; if (k == 14) mixed[i] = ','; } }
#define A(f) {#f, f},
  struct { const char* n; I (*f)(const B*, size_t); } s[] = {{"C", c_sum}, SUMS(A)}; struct { const char* n; I (*f)(int32_t); } g[] = {{"C", c_fib}, FIBS(A)}; int ns = sizeof s / sizeof *s, ng = sizeof g / sizeof *g;
  for (int w = 0; w < 3; w++) { int c = w < 2 ? ns : ng; double t[16][31]; I r[16];
    for (int k = 0; k < 31; k++) for (int j = 0; j < c; j++) { int q = (j + k) % c; double a = now(); r[q] = w == 0 ? s[q].f(text, n) : w == 1 ? s[q].f(mixed, n) : g[q].f(30); t[q][k] = now() - a; }
    puts(w == 0 ? "sum, a comma every 7" : w == 1 ? "sum, commas anywhere" : "fibonacci 30");
    for (int q = 0; q < c; q++) { qsort(t[q], 31, sizeof(double), cmp); if (r[q] != r[0]) return puts("DIFFERENT"), 1; }
    for (int q = 0; q < c; q++) printf("  %-16s %9.1f  %.2f\n", w < 2 ? s[q].n : g[q].n, t[q][15], t[q][15] / t[0][15]); } }
