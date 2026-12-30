#include <setjmp.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef uint64_t U; typedef int32_t I;
I S_sum_count_from_(const I *, U, I), S_both_and_count_(const I *, const I *, U), S_apart_from_count_(const I *, const I *, U), S_bytes_count_from_(const uint8_t *, U, I);
void S_add_by_count_(I *, I, U), S_less_by_count_(I *, I, U), S_turn_in_count_(I *, I, U), S_next_count_(I *, U), S_put_and_into_count_(const I *, const I *, I *, U);
void S_grid_into_size_rows_cols_by_(const I *, I *, U, U, U, I), S_rows_into_size_rows_cols_(const I *, I *, U, U, U), S_scale_size_rows_cols_by_(double *, U, U, U, double);
static sigjmp_buf stopped;
static void stop(int s) { siglongjmp(stopped, 1); }
static uint32_t seed = 1; static uint32_t rnd(void) { seed ^= seed << 13; seed ^= seed >> 17; seed ^= seed << 5; return seed; }
enum { M = 6000 };
static I x[M], y[M], z[M], a[M], b[M]; static uint8_t t[M]; static double d[M], e[M];
#define ADD(p, q, r) (__builtin_add_overflow(p, q, r))
#define SUB(p, q, r) (__builtin_sub_overflow(p, q, r))
// numbers of each size, now and then one near a limit
static I number(int how) { I v = how == 0 ? rnd() % 1000 : how == 1 ? (I)(rnd() % 2000) - 1000 : how == 2 ? (I)(rnd() & 0xfffff) : how == 3 ? (I)(rnd() % (1 << 24)) - (1 << 23) : (I)rnd(); return v; }
int main(void) {
  signal(SIGTRAP, stop); signal(SIGILL, stop); signal(SIGABRT, stop);
  long both[2] = {0, 0};
  for (int k = 0; k < 60000; k++) {
    int how = rnd() % 5, which = rnd() % 12; U n = rnd() % 8 == 0 ? rnd() % M : rnd() % 100; I c = number(rnd() % 5), s = number(rnd() % 5), got = 0, want = 0; int bad = 0;
    for (U i = 0; i < n; i++) { x[i] = number(how); y[i] = number(how); z[i] = 0; t[i] = rnd(); d[i] = i; }
    if (n && rnd() % 4 == 0) { I far = rnd() % 2 ? INT32_MAX - (I)(rnd() % 3) : INT32_MIN + (I)(rnd() % 3); x[rnd() % n] = far; if (rnd() % 2) c = (I)(rnd() % 7) - 3; }
    if (which == 0 && rnd() % 3 == 0) s = INT32_MAX - (I)(rnd() % 5000);
    memcpy(a, x, sizeof a); memcpy(e, d, sizeof e); memset(b, 0, sizeof b);
    U cols = 1 + rnd() % 60, rows = n / cols, size = n; if (rnd() % 10 == 0 && which >= 8 && which <= 10) rows++;
    switch (which) {
      case 0: want = s; for (U i = 0; i < n && !bad; i++) bad = ADD(want, x[i], &want); break;
      case 1: { I p = 0, q = 5; for (U i = 0; i < n && !bad; i++) bad = ADD(p, x[i], &p) || ADD(q, y[i], &q); want = p ^ q; break; }
      case 2: for (U i = 0; i < n && !bad; i++) { I w; bad = SUB(x[i], y[i], &w) || ADD(want, w, &want); } break;
      case 3: for (U i = 0; i < n && !bad; i++) bad = ADD(a[i], c, &a[i]); break;
      case 4: for (U i = 0; i < n && !bad; i++) bad = SUB(a[i], c, &a[i]); break;
      case 5: for (U i = 0; i < n && !bad; i++) bad = SUB(c, a[i], &a[i]); break;
      case 6: for (U i = 0; i < n && !bad; i++) bad = ADD(a[i], 1, &a[i]) || SUB(a[i], 3, &a[i]); break;
      case 7: for (U i = 0; i < n && !bad; i++) bad = ADD(x[i], y[i], &b[i]) || SUB(b[i], 7, &b[i]); break;
      case 8: for (U i = 0; i < rows * cols && !bad; i++) bad = i >= size || ADD(x[i], c, &b[i]); break;
      case 9: for (U r = 0; r < rows && !bad; r++) { for (U i = 0; i < cols && !bad; i++) bad = r * cols + i >= size || ADD(b[r], x[r * cols + i], &b[r]); } break;
      case 10: for (U i = 0; i < rows * cols && !bad; i++) { bad = i >= size; if (!bad) e[i] *= 0.5; } break;
      case 11: want = s; for (U i = 0; i < n && !bad; i++) bad = ADD(want, t[i], &want); break;
    }
    int trapped = sigsetjmp(stopped, 1);
    if (!trapped) switch (which) {
      case 0: got = S_sum_count_from_(x, n, s); break;
      case 1: got = S_both_and_count_(x, y, n); break;
      case 2: got = S_apart_from_count_(x, y, n); break;
      case 3: S_add_by_count_(x, c, n); break;
      case 4: S_less_by_count_(x, c, n); break;
      case 5: S_turn_in_count_(x, c, n); break;
      case 6: S_next_count_(x, n); break;
      case 7: S_put_and_into_count_(x, y, z, n); break;
      case 8: S_grid_into_size_rows_cols_by_(x, z, size, rows, cols, c); break;
      case 9: S_rows_into_size_rows_cols_(x, z, size, rows, cols); break;
      case 10: S_scale_size_rows_cols_by_(d, size, rows, cols, 0.5); break;
      case 11: got = S_bytes_count_from_(t, n, s); break;
    }
    both[bad]++;
    if (trapped != bad) { printf("%d of %d numbers of kind %d: %s\n", which, (int)n, how, bad ? "went on" : "stopped"); return 1; }
    if (!bad && (got != want || (which >= 3 && which <= 6 && memcmp(a, x, 4 * n)) || (which >= 7 && which <= 9 && memcmp(b, z, 4 * n)) || memcmp(d, e, 8 * n))) { printf("%d of %d numbers of kind %d: %d, not %d\n", which, (int)n, how, got, want); return 1; }
  }
  printf("same, %s\n", both[0] > 10000 && both[1] > 10000 ? "and stopped" : "but seldom"); return 0;
}
