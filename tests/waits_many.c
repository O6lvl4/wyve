#include <stdint.h>
#include <stdio.h>
#include <sys/resource.h>
int64_t T_onces_(int), T_deeps_(int), T_tree_(int), T_earlies_(int), T_spells_(int);
void Wyve$Async_waitFor_(int64_t), Wyve$Async_drop_(int64_t);
extern int64_t wyve_async_count;
static int64_t done(int64_t task) { Wyve$Async_waitFor_(task); int64_t v = ((int64_t *)task)[4]; Wyve$Async_drop_(task); return v; }
static long kept(void) { struct rusage u; getrusage(RUSAGE_SELF, &u); return u.ru_maxrss / (sizeof(void *) == 8 && u.ru_maxrss > 40000000 ? 1024 : 1); }
int main(void) {
  for (int k = 0; k < 3; k++) {
    done(T_onces_(300));
    if (done(T_deeps_(3000)) != 27000) return puts("deep"), 1;
    if ((int)done(T_tree_(12)) != (3 << 12 & 1023)) return puts("tree"), 1;
    if (done(T_earlies_(3000)) != 8997000) return puts("early"), 1;
    int64_t all = 0; for (int i = 0; i < 3000; i++) if (i % 3) for (int j = i; j < i + 2; j++) all += snprintf(0, 0, "%d", j) * (j % 100 ? 1 : 6561);
    if (done(T_spells_(3000)) != all) return puts("spell"), 1;
  }
  long before = kept();
  for (int k = 0; k < 30; k++) { done(T_deeps_(30000)); done(T_earlies_(3000)); done(T_tree_(12)); done(T_spells_(3000)); }
  if (kept() - before > before / 4) return printf("memory grows: %ld, then %ld\n", before, kept()), 1;
  puts("same"); return 0;
}
