// Products of up to 13 rows and columns: the same bits as the loops, and nothing read or written outside. Each array ends where memory
// ends, and once more begins where it begins.
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>
typedef size_t U;
void Textbook_multiply_by_into_rows_inner_columns_(const float*, const float*, float*, U, U, U);
static size_t page;
static char* room(void) { char* m = mmap(0, 3 * page, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANON, -1, 0); mprotect(m, page, PROT_NONE); mprotect(m + 2 * page, page, PROT_NONE); return m + page; }
int main(void)
{
    page = (size_t)getpagesize(); char *x = room(), *y = room(), *z = room(); static float d[256]; long n = 0;
    for (int end = 0; end < 2; end++) for (U m = 0; m <= 13; m++) for (U k = 0; k <= 13; k++) for (U q = 0; q <= 13; q++) {
        float *a = (float*)(end ? x + page - m * k * 4 : x), *b = (float*)(end ? y + page - k * q * 4 : y), *c = (float*)(end ? z + page - m * q * 4 : z);
        for (U i = 0; i < m * k; i++) a[i] = (float)(rand() % 2001 - 1000) / 7;
        for (U i = 0; i < k * q; i++) b[i] = i % 11 == 5 ? -0.0f : (float)(rand() % 2001 - 1000) / 3;
        if (m * k > 3 && q % 5 == 4) a[2] = INFINITY;
        memset(c, 1, m * q * 4);
        for (U i = 0; i < m; i++) for (U j = 0; j < q; j++) { float s = 0; for (U p = 0; p < k; p++) s = fmaf(a[i * k + p], b[p * q + j], s); d[i * q + j] = s; }
        Textbook_multiply_by_into_rows_inner_columns_(a, b, c, m, k, q);
        for (U i = 0; i < m * q; i++) if (memcmp(c + i, d + i, 4) && !(isnan(c[i]) && isnan(d[i]))) { printf("%zu by %zu by %zu differs\n", m, k, q); return 1; }
        n++;
    }
    printf("%ld products\n", n);
}
