// growing.wyv against C, with sizes past several doublings, by one thread and then by four
// that take the chunks each other gives back.
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef struct { void* p; size_t n; } Slice; typedef struct { void *cur, *chunk; } Mark;
Mark wyve_pool_open(void); void wyve_pool_close(Mark);
Slice Grow_positiveOf_count_(const int*, size_t), Grow_joined_times_(const char*, size_t, size_t); int Grow_stack_(size_t), Grow_past_at_(size_t, size_t), Grow_rounds_(size_t);
int64_t Grow_squares_skip_(size_t, size_t), Grow_items_(size_t);
typedef struct { unsigned char tag; int64_t weight; float x; } Item;
static _Atomic int bad; static void is(const char* w, size_t n, int64_t a, int64_t b) { if (a != b && ++bad < 10) printf("%s %zu: %lld, not %lld\n", w, n, (long long)a, (long long)b); }
static int sum(const int* xs, size_t n) { int s = 0; for (size_t i = 0; i < n; i++) s = (s + xs[i] % 1000) % 100000; return s; }
static void* all_of_it(void* none) {
  static _Thread_local int xs[5000], ys[5000]; static _Thread_local Item it[9000];
  for (size_t n = 0; n < 5000; n = n < 40 ? n + 1 : n * 3 / 2) { Mark m = wyve_pool_open();
    size_t k = 0; for (size_t i = 0; i < n; i++) { xs[i] = rand() - (1 << 30); if (xs[i] > 0) ys[k++] = xs[i]; }
    Slice s = Grow_positiveOf_count_(xs, n); is("positive", n, s.n == k && !memcmp(s.p, ys, k * 4), 1);
    for (size_t i = 0; i < n; i++) xs[i] = (int)(i * i);
    int all = sum(xs, n), part = sum(xs, n / 3); is("squares", n, Grow_squares_skip_(n, n / 3), (int64_t)all * 1000 + part);
    size_t c = 0; Item one = {'a', 5, .5f}; for (size_t i = 0; i < n; i++) { one.weight++; it[c++] = one; if (i % 3 == 0) { it[c] = it[i / 2]; c++; } it[i].x += 1; }
    int64_t w = 0; for (size_t i = 0; i < c; i++) if (it[i].x > 1) w += it[i].weight * 2; if (c > 1) { it[1] = one; for (size_t i = 1; i < c; i++) w += it[i].weight; } is("items", n, Grow_items_(n), w);
    Slice j = Grow_joined_times_("ab", 2, n); int ok = j.n == (n ? 3 * n - 1 : 0); for (size_t i = 0; ok && i < j.n; i++) ok = ((char*)j.p)[i] == "ab,"[i % 3]; is("joined", n, ok, 1);
    if (n < 300) { int t = 0; size_t q = 0; for (size_t r = 0; r < n; r++) { int s = 0; for (size_t i = 0; i < r; i++) s += (int)(i + r); ys[q++] = s; } t = sum(ys, q); is("rounds", n, Grow_rounds_(n), t); }
    wyve_pool_close(m); }
  is("past", 5, Grow_past_at_(5, 4), 7);
  return none;
}
int main(void) {
  all_of_it(0);
  pthread_t ts[4]; for (int i = 0; i < 4; i++) pthread_create(&ts[i], 0, all_of_it, 0);
  for (int i = 0; i < 4; i++) pthread_join(ts[i], 0);
  return bad != 0;
}
