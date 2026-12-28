// What `stringWithFormat:` makes, against `printf`.
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct { const char *p; size_t n; } S;
typedef struct { void *a, *b; } Pool;
Pool wyve_pool_open(void); void wyve_pool_close(Pool);
S Make_size_(size_t), Make_integer_(int64_t), Make_small_(int), Make_real_(double), Make_fine_(double), Make_whole_(double), Make_plain(void);
S Make_all_with_and_and_and_and_(const char *, size_t, int, size_t, float, unsigned char, _Bool), Make_twice_(const char *, size_t), Make_countTo_(size_t);
size_t Make_widthOf_(size_t);

static uint64_t state = 88172645463325252ull;
static uint64_t any(void) { state ^= state << 13; state ^= state >> 7; state ^= state << 17; return state; }
static int bad;
static void same(S s, const char *want) {
  if (s.n == strlen(want) && !memcmp(s.p, want, s.n)) return;
  if (bad++ < 5) printf("%.*s, not %s\n", (int)s.n, s.p, want);
}

int main(void) {
  char w[800];
  const uint64_t edges[] = {0, 1, 9, 10, 11, 99, 100, 101, 999, 1000, 9999, 10000, 1ull << 31, 1ull << 32, INT64_MAX, 1ull << 63, UINT64_MAX, 10000000000000000000ull, 9999999999999999999ull};
  const double reals[] = {0.0, -0.0, 0.5, 1.5, 2.5, 1e22, 1e23, 1.7976931348623157e308, -1.7976931348623157e308, 5e-324, INFINITY, -INFINITY, 0.1, 999999.9999999};
  for (int i = 0; i < 40000; i++) {
    Pool pool = wyve_pool_open();
    uint64_t n = i < 19 ? edges[i] : any() >> any() % 64;
    double x; uint64_t b = any(); memcpy(&x, &b, 8);
    if (i < 14) x = reals[i]; else if (i % 2 || x != x) x = (double)(int64_t)any() / (double)(1ull << any() % 64);
    sprintf(w, "%llu", (unsigned long long)n); same(Make_size_(n), w);
    if (Make_widthOf_(n) != strlen(w)) bad++;
    sprintf(w, "%lld", (long long)n); same(Make_integer_((int64_t)n), w);
    sprintf(w, "%d", (int)n); same(Make_small_((int)n), w);
    sprintf(w, "%f", x); same(Make_real_(x), w);
    sprintf(w, "%.20f", x); same(Make_fine_(x), w);
    sprintf(w, "<%.0f>", x); same(Make_whole_(x), w);
    int a = (int)(any() % 2000) - 1000; float y = (float)a / 7; size_t m = any() % 99999; const char *name = "a longer name than most" + any() % 24;
    sprintf(w, "%s: %d, %zu, %.2f [%c] %d%% こ\n!", name, a - 1, m * 2, y, 'a' + i % 26, i % 2);
    same(Make_all_with_and_and_and_and_(name, strlen(name), a, m, y, 'a' + i % 26, i % 2), w);
    sprintf(w, "(%s)%s%zu", name, name, 2 * strlen(name) + 2); same(Make_twice_(name, strlen(name)), w);
    wyve_pool_close(pool);
  }
  Pool pool = wyve_pool_open();
  same(Make_real_(NAN), "nan"); same(Make_plain(), "100% text"); fflush(stdout); same(Make_countTo_(5), "5");
  wyve_pool_close(pool);
  if (bad) { printf("%d wrong\n", bad); return 1; }
  return 0;
}
