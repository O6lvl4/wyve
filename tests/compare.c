// Every length up to 700, with every place where two texts can differ, against memcmp. Each text
// ends where its memory ends, so that a byte read too many is found.
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>
bool Compare_same_as_(const char*, uint64_t, const char*, uint64_t);
int32_t Compare_order_to_(const char*, uint64_t, const char*, uint64_t);
static char* fenced(void) {
  long page = sysconf(_SC_PAGESIZE);
  char* p = mmap(0, 2 * page, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANON, -1, 0);
  mprotect(p + page, page, PROT_NONE);
  return p + page;
}
static int sign(int x) { return (x > 0) - (x < 0); }
int main(void) {
  char *x = fenced(), *y = fenced(); long bad = 0, tried = 0;
  for (int n = 0; n <= 130; n++) for (int m = n > 2 ? n - 2 : 0; m <= n + 2; m++) {
    int both = n < m ? n : m;
    for (int at = -1; at < both; at++) for (int up = 0; up < 2; up++) {
      char *a = x - n, *b = y - m;
      for (int i = 0; i < n; i++) a[i] = (char)(i * 37 + 100);
      for (int i = 0; i < m; i++) b[i] = (char)(i * 37 + 100);
      // the first difference decides, and a later one says the opposite
      if (at >= 0) { a[at] = up ? (char)200 : 3; b[at] = up ? 3 : (char)200; if (at + 1 < both) { a[both - 1] = up ? 1 : 2; b[both - 1] = up ? 2 : 1; } }
      int c = sign(memcmp(a, b, both)); if (!c) c = (n > m) - (n < m);
      tried++; bad += Compare_order_to_(a, n, b, m) != c || Compare_same_as_(a, n, b, m) != (c == 0);
    }
  }
  // long ones go in line with the cache from where the first starts, so the second starts in other places too
  for (int n = 131; n <= 700; n++) for (int at = -1; at < n; at++) {
    char *a = x - n, *b = y - n - (at & 1 ? n * 7 % 33 : 0);
    for (int i = 0; i < n; i++) a[i] = b[i] = (char)(i * 37 + 100);
    int up = (n ^ at >> 1) & 1;
    if (at >= 0) { a[at] = up ? (char)200 : 3; b[at] = up ? 3 : (char)200; if (at + 1 < n) { a[n - 1] = up ? 1 : 2; b[n - 1] = up ? 2 : 1; } }
    int c = sign(memcmp(a, b, n));
    tried++; bad += Compare_order_to_(a, n, b, n) != c || Compare_same_as_(a, n, b, n) != (c == 0);
    // with the later difference beside it, one that is passed over would not be missed
    if (at >= 0 && at + 1 < n) { a[n - 1] = b[n - 1]; tried++; bad += Compare_order_to_(a, n, b, n) != c || Compare_same_as_(a, n, b, n); }
  }
  printf("%ld tried, %ld wrong\n", tried, bad);
  return bad != 0;
}
