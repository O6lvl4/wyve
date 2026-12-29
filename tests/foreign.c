// The functions that foreign.wyv calls, and a program that calls foreign.wyv.
#include <signal.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/wait.h>
#include <unistd.h>
double Foreign_mixed(void); int64_t Foreign_small_(int); bool Foreign_isRunning(void);
void Foreign_scale_into_count_(const float*, float*, size_t);
int64_t Foreign_sumOf_count_(const int64_t*, size_t), Foreign_tooMuchOf_count_(const int64_t*, size_t);
static int bad;
#define WANT(c) do { if (!(c)) { bad++; printf("wrong: %s\n", #c); } } while (0)
double own_mix(uint8_t a, bool b, int c, int64_t d, size_t e, float f, double g) {
  WANT(a == 200); WANT(b == true); WANT(c == -3); WANT(d == -4000000000LL); WANT(e == 5000000000ULL); WANT(f == 0.5f); WANT(g == 0.25);
  return a + b + c + f + g;
}
uint8_t own_low_byte(int n) { return (uint8_t)n; }
bool own_is_odd(int n) { return n & 1; }
float own_half(float x) { return x / 2; }
void own_scale(const float* xs, float a, float* ys, size_t n) { for (size_t i = 0; i < n; i++) ys[i] = a * xs[i]; }
int64_t own_sum(const int64_t* cells, size_t rows, size_t columns) { int64_t s = 0; for (size_t i = 0; i < rows * columns; i++) s += cells[i]; return s; }
int main(void) {
  WANT(Foreign_mixed() == 198.75);
  WANT(Foreign_small_(0x1FF) == 402551); WANT(Foreign_small_(-2) == 402540);
  float xs[5] = {1, 2, 3, 4, 5}, ys[5]; Foreign_scale_into_count_(xs, ys, 5);
  for (int i = 0; i < 5; i++) WANT(ys[i] == 3 * xs[i]);
  int64_t ns[4] = {1, 20, 300, 4000}; WANT(Foreign_sumOf_count_(ns, 4) == 4321); WANT(Foreign_isRunning());
  fflush(stdout);
  pid_t child = fork(); int how;
  if (!child) { Foreign_tooMuchOf_count_(ns, 4); _exit(0); }
  waitpid(child, &how, 0); WANT(WIFSIGNALED(how));
  return bad;
}
