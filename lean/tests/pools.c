// Pools as they really run, with shared chunks: that the memory is right across chunk
// ends, that it is zero again, that closing gives it back, and that threads keep apart.
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/resource.h>

typedef struct { void* p; size_t n; } Slice;
typedef struct { void *cur, *chunk; } Mark;
Mark wyve_pool_open(void); void wyve_pool_close(Mark); void* wyve_pool_alloc(size_t);
Slice Pools_squaresBelow_(size_t), Pools_spell_(size_t), Pools_repeat_times_(const char*, size_t, size_t), Pools_trim_(const char*, size_t), Pools_path_(size_t);
int Pools_sumOfSquares_rounds_(size_t, size_t); size_t Pools_depth_(size_t);

static int bad;
#define IS(ok) do { if (!(ok)) { bad = 1; printf("line %d: not so: %s\n", __LINE__, #ok); } } while (0)

static void* thread(void* seed) {
  long k = (long)seed;
  for (int r = 0; r < 300; r++) { Mark m = wyve_pool_open();
    int* a[40]; for (int i = 0; i < 40; i++) { a[i] = wyve_pool_alloc(4000); for (int j = 0; j < 1000; j++) { if (a[i][j]) return "dirty"; a[i][j] = (int)(k * 1000 + i); } }
    for (int i = 0; i < 40; i++) for (int j = 0; j < 1000; j++) if (a[i][j] != k * 1000 + i) return "shared";
    wyve_pool_close(m); }
  return 0;
}

int main(void) {
  char want[64];
  for (size_t round = 0; round < 3; round++) { Mark m = wyve_pool_open();
    for (size_t n = 0; n < 3000; n += 7) { Slice s = Pools_squaresBelow_(n); IS(s.n == n); int ok = 1; for (size_t i = 0; i < n; i++) ok &= ((int*)s.p)[i] == (int)(i * i); IS(ok);
      Slice t = Pools_spell_(n * 12345); int k = sprintf(want, "%zu", n * 12345); IS(t.n == (size_t)k && !memcmp(t.p, want, k)); }
    Slice r = Pools_repeat_times_("abc", 3, 100000); IS(r.n == 300000); int ok = 1; for (size_t i = 0; i < r.n; i++) ok &= ((char*)r.p)[i] == "abc"[i % 3]; IS(ok);
    wyve_pool_close(m); }
  const char* text = "  x y "; Slice t = Pools_trim_(text, 6); IS(t.p == text + 2 && t.n == 3);
  // the same addresses round after round, and no growth
  Mark m = wyve_pool_open(); void* first = wyve_pool_alloc(100); wyve_pool_close(m);
  m = wyve_pool_open(); IS(wyve_pool_alloc(100) == first); wyve_pool_close(m);
  struct rusage before, after; getrusage(RUSAGE_SELF, &before);
  Pools_sumOfSquares_rounds_(100, 200000); IS(Pools_depth_(400) == 80200);
  for (int i = 0; i < 2000; i++) { m = wyve_pool_open(); memset(wyve_pool_alloc(1 << 20), 1, 1 << 20); wyve_pool_close(m); }
  getrusage(RUSAGE_SELF, &after);
  long grown = after.ru_maxrss - before.ru_maxrss;
#ifdef __APPLE__
  grown /= 1024;
#endif
  if (grown > 20000) { bad = 1; printf("grew by %ld kB\n", grown); }
  pthread_t ts[4]; for (long i = 0; i < 4; i++) pthread_create(&ts[i], 0, thread, (void*)(i + 1));
  for (int i = 0; i < 4; i++) { void* said; pthread_join(ts[i], &said); if (said) { bad = 1; puts(said); } }
  return bad;
}
