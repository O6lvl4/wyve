// ns for each multiplication and addition of small products, Wyve's by those of C, in three shapes of loop
#include <math.h>
#include <stdio.h>
#include <string.h>
#include <time.h>
typedef size_t U;
void Textbook_multiply_by_into_rows_inner_columns_(const float*, const float*, float*, U, U, U); void Textbook_multiplySlowly_by_into_rows_inner_columns_(const float*, const float*, float*, U, U, U);
#define N __attribute__((noinline)) static void
N c_dot(const float* a, const float* b, float* restrict c, U m, U k, U n) { for (U i = 0; i < m; i++) for (U j = 0; j < n; j++) { float s = 0; for (U p = 0; p < k; p++) s = fmaf(a[i * k + p], b[p * n + j], s); c[i * n + j] = s; } }
N c_rows(const float* a, const float* b, float* restrict c, U m, U k, U n) { memset(c, 0, m * n * 4); for (U i = 0; i < m; i++) for (U p = 0; p < k; p++) for (U j = 0; j < n; j++) c[i * n + j] = fmaf(a[i * k + p], b[p * n + j], c[i * n + j]); }
static double now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1e9 + t.tv_nsec; }
typedef void F(const float*, const float*, float*, U, U, U);
static double took(F* f, const float* a, const float* b, float* c, U m, U k, U n) { double best = 1e30; U many = 200000 / (m * k * n) + 1; for (int r = 0; r < 60; r++) { double t = now(); for (U i = 0; i < many; i++) { f(a, b, c, m, k, n); __asm__ volatile("" ::: "memory"); } t = now() - t; if (t < best) best = t; } return best / many; }
int main(void) {
    static float a[4096], b[4096], c[4096], d[4096]; for (int i = 0; i < 4096; i++) { a[i] = (float)(i * 37 % 101) / 7; b[i] = (float)(i * 53 % 97) / 5; }
    U s[][3] = {{1,4,1},{2,2,2},{3,3,1},{3,3,3},{4,4,1},{4,4,4},{5,5,5},{6,6,6},{7,7,7},{8,8,8},{9,9,9},{12,12,12},{16,16,16},{32,32,32},{4,4,16},{16,4,4}};
    for (U q = 0; q < sizeof s / sizeof *s; q++) { U m = s[q][0], k = s[q][1], n = s[q][2]; F* f[] = {Textbook_multiply_by_into_rows_inner_columns_, Textbook_multiplySlowly_by_into_rows_inner_columns_, c_dot, c_rows}; double t[4];
        for (int i = 0; i < 4; i++) t[i] = took(f[i], a, b, c, m, k, n);
        f[0](a, b, c, m, k, n); c_dot(a, b, d, m, k, n); double least = t[2] < t[3] ? t[2] : t[3];
        printf("small: %2zux%2zux%2zu @product %7.1f, as it stands %7.1f, C %7.1f and %7.1f ns; by the quicker C %.2f, %.2f%s\n", m, k, n, t[0], t[1], t[2], t[3], t[0] / least, t[1] / least, memcmp(c, d, m * n * 4) ? " DIFFERS" : ""); }
}
