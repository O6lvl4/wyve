#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef size_t U; void Textbook_multiply_by_into_rows_inner_columns_(const float*, const float*, float*, U, U, U);
int main(void) { long n = 0; for (U m = 0; m <= 13; m++) for (U k = 0; k <= 13; k++) for (U q = 0; q <= 13; q++) {
    // each array in memory of its own size, so that a tool can see what lies outside
    float *a = malloc(m * k * 4 + 1), *b = malloc(k * q * 4 + 1), *c = malloc(m * q * 4 + 1), *d = malloc(m * q * 4 + 1);
    for (U i = 0; i < m * k; i++) a[i] = (float)(rand() % 2001 - 1000) / 7; for (U i = 0; i < k * q; i++) b[i] = i % 11 == 5 ? -0.0f : (float)(rand() % 2001 - 1000) / 3;
    if (m * k > 3 && q % 5 == 4) a[2] = INFINITY; memset(c, 1, m * q * 4);
    for (U i = 0; i < m; i++) for (U j = 0; j < q; j++) { float s = 0; for (U p = 0; p < k; p++) s = fmaf(a[i * k + p], b[p * q + j], s); d[i * q + j] = s; }
    Textbook_multiply_by_into_rows_inner_columns_(a, b, c, m, k, q);
    for (U i = 0; i < m * q; i++) if (memcmp(c + i, d + i, 4) && !(isnan(c[i]) && isnan(d[i]))) { printf("%zu %zu %zu differs\n", m, k, q); return 1; } n++; free(a); free(b); free(c); free(d); }
  printf("%ld shapes, the same bits\n", n); }
