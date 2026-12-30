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
I S_many_over_count_(const I *, I, U), S_some_over_count_(const I *, I, U), S_dot_with_count_(const I *, const I *, U), S_steps_count_(const I *, U), S_means_count_(const I *, U);
void S_times_by_count_(I *, I, U), S_products_and_into_count_(const I *, const I *, I *, U), S_turned_over_count_(I *, I, U); int64_t S_long_over_count_from_(const I *, I, U, int64_t); double S_mixed_count_(const I *, U); U S_counts_over_count_from_(const I *, I, U, U);
#define MUL(p, q, r) (__builtin_mul_overflow(p, q, r))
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
  for (int k = 0; k < 120000; k++) {
    int how = rnd() % 5, which = rnd() % 23; int64_t far = 0, long_got = 0, long_want = 0; double whole = 0, part = 0; U n = rnd() % 8 == 0 ? rnd() % M : rnd() % 100; I c = number(rnd() % 5), s = number(rnd() % 5), got = 0, want = 0; int bad = 0;
    for (U i = 0; i < n; i++) { x[i] = number(how); y[i] = number(how); z[i] = 0; t[i] = rnd(); d[i] = i; }
    if (n && rnd() % 4 == 0) { I edge = rnd() % 2 ? INT32_MAX - (I)(rnd() % 3) : INT32_MIN + (I)(rnd() % 3); x[rnd() % n] = edge; if (rnd() % 2) c = (I)(rnd() % 7) - 3; }
    if (which == 0 && rnd() % 3 == 0) s = INT32_MAX - (I)(rnd() % 5000);
    if (which >= 14 && which <= 18 && how > 2 && rnd() % 2) for (U i = 0; i < n; i++) { x[i] %= 30000; y[i] %= 30000; }
    if (which == 19 && rnd() % 3 == 0) far = rnd() % 2 ? INT64_MAX - rnd() % 5000 : INT64_MIN + rnd() % 5000;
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
      case 12: for (U i = 0; i < n; i++) want += x[i] > c; break;
      case 13: for (U i = 0; i < n && !bad; i++) bad = ADD(want, x[i] > c ? x[i] : 1, &want); break;
      case 14: for (U i = 0; i < n && !bad; i++) { I w; bad = MUL(x[i], y[i], &w) || ADD(want, w, &want); } break;
      case 15: bad = n == 0; for (U i = 0; i + 1 < n && !bad; i++) { I w; bad = SUB(x[i + 1], x[i], &w) || ADD(want, w, &want); } break;
      case 16: for (U i = 1; i + 1 < n && !bad; i++) { I w; bad = ADD(x[i - 1], x[i], &w) || ADD(w, x[i + 1], &w) || ADD(want, w / 3, &want); } break;
      case 17: for (U i = 0; i < n && !bad; i++) bad = MUL(a[i], c, &a[i]); break;
      case 18: for (U i = 0; i < n && !bad; i++) bad = MUL(x[i], y[i], &b[i]) || ADD(b[i], 1, &b[i]); break;
      case 19: long_want = far; for (U i = 0; i < n && !bad; i++) if (x[i] > c) { I w; bad = SUB(x[i], 1, &w) || ADD(long_want, (int64_t)w, &long_want); } break;
      case 20: for (U i = 0; i < n && !bad; i++) bad = a[i] > c ? ADD(a[i], 5, &a[i]) : SUB(0, a[i], &a[i]); break;
      case 21: { I last = 7, t = 0; for (U i = 0; i < n && !bad; i++) { bad = ADD(t, x[i], &t); whole += last; last = x[i]; } whole += t; break; }
      case 22: { U low = 0; far = rnd() % 3 ? rnd() : -1 - (int64_t)(rnd() % 300); U w = far; for (U i = 0; i < n && !bad; i++) { U more = x[i] > c ? 1 : 2; low += more - 1; bad = __builtin_add_overflow(w, more, &w); } if (!bad) bad = __builtin_add_overflow(w, low * 10, &w); long_want = w; break; }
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
      case 12: got = S_many_over_count_(x, c, n); break;
      case 13: got = S_some_over_count_(x, c, n); break;
      case 14: got = S_dot_with_count_(x, y, n); break;
      case 15: got = S_steps_count_(x, n); break;
      case 16: got = S_means_count_(x, n); break;
      case 17: S_times_by_count_(x, c, n); break;
      case 18: S_products_and_into_count_(x, y, z, n); break;
      case 19: long_got = S_long_over_count_from_(x, c, n, far); break;
      case 20: S_turned_over_count_(x, c, n); break;
      case 21: part = S_mixed_count_(x, n); break;
      case 22: long_got = S_counts_over_count_from_(x, c, n, far); break;
    }
    both[bad]++;
    if (trapped != bad) { printf("%d of %d numbers of kind %d: %s\n", which, (int)n, how, bad ? "went on" : "stopped"); return 1; }
    if (!bad && (got != want || long_got != long_want || part != whole || ((which >= 3 && which <= 6 || which == 17 || which == 20) && memcmp(a, x, 4 * n)) || ((which >= 7 && which <= 9 || which == 18) && memcmp(b, z, 4 * n)) || memcmp(d, e, 8 * n))) { printf("%d of %d numbers of kind %d: %d, not %d\n", which, (int)n, how, got, want); return 1; }
  }
  printf("same, %s\n", both[0] > 10000 && both[1] > 10000 ? "and stopped" : "but seldom"); return 0;
}
