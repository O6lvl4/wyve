// The numbers `Log` prints, against `printf`: every digit, including how halves round.
#include <fcntl.h>
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

void Wyve$Output_number_places_(double, size_t), Wyve$Output_integer_(int64_t), Wyve$Output_size_(size_t);

static char *want; static size_t used;
static uint64_t state = 88172645463325252ull;
static uint64_t any(void) { state ^= state << 13; state ^= state >> 7; state ^= state << 17; return state; }
static void number(double x, int places) {
  if (x != x) return; // C does not say how it spells the sign of one
  used += sprintf(want + used, "%.*f", places, x); Wyve$Output_number_places_(x, places);
}

int main(void) {
  want = malloc(64 << 20);
  int keep = dup(1); FILE* f = tmpfile(); fflush(stdout); dup2(fileno(f), 1);
  const double edges[] = {0.0, 0.5, 1.5, 2.5, 0.125, 0.375, 0.05, 0.25, 0.995, 1.005, 9.5, 99.5, 999999999.5, 999999999.9999999,
    1e9, 1e18, 1e22, 1e23, 4503599627370496.5, 9007199254740991.0, 9007199254740993.0, 1.7976931348623157e308,
    2.2250738585072014e-308, 5e-324, 1e-20, 123456789012345678.0, INFINITY};
  for (size_t i = 0; i < sizeof edges / sizeof *edges; i++)
    for (int places = 0; places <= 20; places++) { number(edges[i], places); number(-edges[i], places); }
  for (int i = 0; i < 20000; i++) {
    double x; uint64_t b = any(); memcpy(&x, &b, 8); number(x, any() % 21);     // of any size
    number((double)(int64_t)any() / (double)(1ull << any() % 64), any() % 21);  // of a usual one
    number((double)(any() % 100000) / 8, any() % 4);                            // often half way
  }
  const int64_t whole[] = {0, 1, -1, 9, 10, -10, INT64_MAX, INT64_MIN};
  for (int i = 0; i < 8; i++) {
    used += sprintf(want + used, "%lld %zu ", (long long)whole[i], (size_t)whole[i]);
    Wyve$Output_integer_(whole[i]); write(1, " ", 1); Wyve$Output_size_((size_t)whole[i]); write(1, " ", 1);
  }
  off_t size = lseek(1, 0, SEEK_END); char* got = malloc(size + 1); pread(1, got, size, 0); dup2(keep, 1);
  size_t k = 0; while (k < used && k < (size_t)size && got[k] == want[k]) k++;
  if (k == used && k == (size_t)size) return 0;
  size_t from = k > 40 ? k - 40 : 0;
  printf("they part at byte %zu of %zu:\nC    %.90s\nWyve %.90s\n", k, used, want + from, got + from);
  return 1;
}
