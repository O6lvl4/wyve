// The same sums in C, where the overflow is asked for, of texts that change from one kind to another on the way, for many lengths about the
// ones where the way changes, and with numbers too large for the quick way, or for any.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/wait.h>
#include <unistd.h>
int64_t Clock_sum_count_(const uint8_t *, uint64_t), Clock_apart_count_(const uint8_t *, uint64_t);
static int bad;
#define DO(op, a, b) ({ int64_t r_; if (__builtin_##op##_overflow(a, b, &r_)) bad = 1; r_; })
static int64_t model(const uint8_t *p, uint64_t n, int apart) {
  int64_t s = 0, v = 0; bad = 0;
  for (uint64_t i = 0; i < n && !bad; i++) {
    if (p[i] >= '0' && p[i] <= '9') v = DO(add, DO(mul, v, (int64_t)10), (int64_t)(p[i] - '0'));
    else { s = apart && p[i] == '-' ? DO(sub, s, v) : DO(add, s, v); v = 0; }
  }
  if (!bad) s = DO(add, s, v);
  return s;
}
enum { N = 100000 };
static uint8_t t[N + 64];
static void fill(int kind, int longest) {
  int g = 0;
  for (int i = 0, k = kind; i < N + 64; i++) {
    if (kind == 3 && i % 20000 == 0) k = rand() % 3;
    if (g == 0) { t[i] = rand() % 4 ? ',' : '-'; g = k == 0 ? 6 : k == 1 ? 1 + rand() % longest : rand() % 10 ? 3 : 1 + rand() % longest; }
    else { t[i] = '0' + rand() % 10; g--; }
  }
}
static int wrong, went, stopped;
static void look(const uint8_t *p, uint64_t n) {
  for (int apart = 0; apart < 2; apart++) {
    int64_t want = model(p, n, apart);
    int64_t (*f)(const uint8_t *, uint64_t) = apart ? Clock_apart_count_ : Clock_sum_count_;
    if (!bad) { wrong += f(p, n) != want; went++; continue; }
    int how; pid_t child = fork();
    if (child == 0) { f(p, n); _exit(0); }
    waitpid(child, &how, 0); wrong += !WIFSIGNALED(how); stopped++;
  }
}
int main(void) {
  static const int about[] = {0, 1, 119, 120, 121, 8192, 16383, 16384, 16385, 16896, 17152, 17153, 32768, 33280, 33536, 33537, 99999, N};
  srand(5);
  for (int kind = 0; kind < 4; kind++) for (int longest = 6; longest < 18; longest += 11) {
    fill(kind, longest);
    for (unsigned k = 0; k < sizeof about / sizeof *about; k++) for (int from = 0; from < 40; from += 13) look(t + from, about[k]);
  }
  // one number that is too large for the quick way, and one for any, at places in each part
  static const int places[] = {5, 300, 600, 700, 5000, 17000, 40000, 90000};
  for (unsigned k = 0; k < sizeof places / sizeof *places; k++) for (int digits = 18; digits < 21; digits++) {
    fill(1, 6);
    for (int j = 0; j < digits; j++) t[places[k] + j] = '9';
    t[places[k] - 1] = t[places[k] + digits] = ','; look(t, N);
  }
  printf("%d wrong, %s\n", wrong, went > 200 && stopped > 10 ? "enough of both" : "too few");
  return wrong != 0;
}
