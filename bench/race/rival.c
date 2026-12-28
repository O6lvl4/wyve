// The same as race.wyv, in C, without any check. The other rivals are in ../blood/c.c.
#include <stdint.h>
#include <string.h>
uint64_t c_equal(const char* a, const char* b, const uint64_t* starts, const uint64_t* lengths, uint64_t n) {
  uint64_t same = 0;
  for (uint64_t i = 0; i < n; i++) same += memcmp(a + starts[i], b + starts[i], lengths[i]) == 0;
  return same;
}
int64_t c_order(const char* a, const char* b, const uint64_t* starts, const uint64_t* lengths, uint64_t n) {
  int64_t sum = 0;
  for (uint64_t i = 0; i < n; i++) { int d = memcmp(a + starts[i], b + starts[i], lengths[i]); sum += (d > 0) - (d < 0); }
  return sum;
}
