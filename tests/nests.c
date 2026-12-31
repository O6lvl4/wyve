// The loops of nests.wyv as they are. `bad` says that something does not fit or is not there, and then Wyve has to stop.
#include <signal.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>
extern void Nests_plain_rows_wide_into_(const int *, size_t, size_t, int *);
extern void Nests_apart_from_count_rows_wide_into_(const int *, const int *, size_t, size_t, size_t, int *);
extern void Nests_product_with_rows_mid_wide_into_(const int *, const int *, size_t, size_t, size_t, int *);
extern void Nests_grey_all_count_into_(const uint8_t *, size_t, size_t, int *);
extern void Nests_threes_all_count_into_means_(const int *, size_t, size_t, int *, double *);
extern void Nests_columns_rows_wide_into_(const int *, size_t, size_t, int *);
extern void Nests_over_count_rows_wide_(int *, size_t, size_t, size_t);
static int bad;
static int A(int a, int b) { int r; if (__builtin_add_overflow(a, b, &r)) bad = 1; return r; }
static int S(int a, int b) { int r; if (__builtin_sub_overflow(a, b, &r)) bad = 1; return r; }
static int M(int a, int b) { int r; if (__builtin_mul_overflow(a, b, &r)) bad = 1; return r; }
static int B(int a) { if (a == INT32_MIN) { bad = 1; return 0; } return a < 0 ? -a : a; }
static uint64_t seed = 88172645463325252u;
static uint32_t any(void) { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return (uint32_t)(seed >> 16); }
static int number(int kind)
{
    switch (kind) {
    case 0: return (int)(any() % 1000) - 500;
    case 1: return any() % 500 ? (int)(any() % 100) - 50 : (int)any();
    case 2: return (1 << 24) - (int)(any() % 3) + (any() % 9 ? -1000 : 0);
    case 3: return -(1 << 24) + (int)(any() % 3) - 1;
    case 4: return (any() % 2 ? 1 : -1) * ((1 << (any() % 31)) - (int)(any() % 2));
    case 5: return (int)(any() % 4099) - 2049;
    case 6: return any() % 300 ? 0 : INT32_MIN;
    default: return (int)(any() % (1u << 26)) - (1 << 25);
    }
}
// so that no system keeps a record of each crash
static void stopped(int how) { (void)how; _exit(3); }
#define STOPS(call) ({ fflush(stdout); pid_t p = fork(); if (p == 0) { signal(SIGTRAP, stopped); signal(SIGILL, stopped); call; _exit(0); } int how; waitpid(p, &how, 0); WIFEXITED(how) && WEXITSTATUS(how) == 3; })
#define N 8000
static int x[N], y[N], out[N], want[N];
static uint8_t bytes[N];
static double means[N], mean[N];
int main(void)
{
    int wrong = 0, fit[7] = {0}, not[7] = {0};
    for (int t = 0; t < 42000; t++) {
        int k = t % 7, kx = any() % 8, ky = any() % 8;
        size_t wide = any() % (any() % 8 ? 20 : t % 7 == 0 || t % 7 == 5 ? 300 : 75), rows = any() % (wide > 90 ? 12 : 40), mid = any() % (any() % 8 ? 10 : 70), n = 0, m = 0;
        for (int i = 0; i < 4000; i++) { x[i] = number(kx); y[i] = number(ky); bytes[i] = (uint8_t)any(); }
        bad = 0;
        switch (k) {
        case 0: for (size_t r = 0; r < (m = rows); r++) { int s = 0; for (size_t c = 0; c < wide; c++) s = A(s, x[r * wide + c]); want[r] = s; } break;
        case 1:
            // sometimes the last place is not there
            n = rows + wide - (any() % 8 ? 0 : any() % 3); if (rows + wide < 3) n = rows + wide;
            for (size_t r = 0; r < (m = rows); r++) { int s = 5; for (size_t c = 0; c < wide; c++) { if (r + c >= n || c >= n) { bad = 1; break; } s = A(s, B(S(x[r + c], y[c]))); } want[r] = s; } break;
        case 2:
            rows %= 12; wide %= 12; m = rows * wide;
            for (size_t r = 0; r < rows; r++) for (size_t c = 0; c < wide; c++) { int s = 0; for (size_t q = 0; q < mid; q++) s = A(s, M(x[r * mid + q], y[q * wide + c])); want[r * wide + c] = s; } break;
        case 3: for (size_t r = 0; r < (m = rows); r++) want[r] = (bytes[4 * r] + bytes[4 * r + 1] + bytes[4 * r + 2] + bytes[4 * r + 3]) / 4; break;
        case 4: for (size_t r = 0; r < (m = rows); r++) { int s = 0, u = -1; for (size_t c = 0; c < 3; c++) { s = A(s, x[r * 3 + c]); u = A(u, M(x[r * 3 + c], 2)); } want[r] = u; mean[r] = (double)s / 3.0; } break;
        case 5: for (size_t c = 0; c < (m = wide); c++) { int s = 0; for (size_t r = 0; r < rows; r++) s = A(s, x[r * wide + c]); want[c] = s; } break;
        default: n = m = rows + wide + 1; memcpy(want, x, sizeof want); for (size_t r = 0; r < rows; r++) { int s = 0; for (size_t c = 0; c < wide; c++) s = A(s, want[r + c]); want[r + 1] = s % 1000; }
        }
        if (k == 6) memcpy(out, x, sizeof out);
#define CALL do { switch (k) { \
        case 0: Nests_plain_rows_wide_into_(x, rows, wide, out); break; \
        case 1: Nests_apart_from_count_rows_wide_into_(x, y, n, rows, wide, out); break; \
        case 2: Nests_product_with_rows_mid_wide_into_(x, y, rows, mid, wide, out); break; \
        case 3: Nests_grey_all_count_into_(bytes, rows * 4, rows, out); break; \
        case 4: Nests_threes_all_count_into_means_(x, rows * 3, rows, out, means); break; \
        case 5: Nests_columns_rows_wide_into_(x, rows, wide, out); break; \
        default: Nests_over_count_rows_wide_(out, n, rows, wide); } } while (0)
        if (bad) { if (not[k] < 60) { not[k]++; if (!STOPS(CALL)) { wrong++; printf("%d did not stop: %zu %zu %zu\n", k, rows, wide, mid); } } continue; }
        fit[k]++;
        CALL;
        int odd = memcmp(out, want, m * sizeof(int)) != 0 || (k == 4 && memcmp(means, mean, m * sizeof(double)) != 0);
        if (odd && wrong < 5) printf("%d is wrong: %zu %zu %zu\n", k, rows, wide, mid);
        wrong += odd;
    }
    int enough = 1;
    for (int k = 0; k < 7; k++) enough = enough && fit[k] > 500 && (k == 3 || not[k] >= 60);
    printf("%d wrong, %s\n", wrong, enough ? "enough of both" : "too few");
    return wrong != 0;
}
