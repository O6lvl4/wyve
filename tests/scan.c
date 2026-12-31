// Every length up to 200 and every place in it, against loops in C, with memory that
// may not be touched right before the text or right after it.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>

typedef const unsigned char* P; typedef unsigned char B;
typedef struct { void* p; size_t n; } Slice; typedef struct { void *cur, *chunk; } Mark;
Mark wyve_pool_open(void); void wyve_pool_close(Mark);
size_t Scan_differenceOf_and_count_(P, P, size_t), Scan_nearDifferenceOf_and_count_(P, P, size_t), Scan_find_in_count_(B, P, size_t), Scan_findBoth_in_and_in_count_(B, P, B, P, size_t), Scan_controlIn_count_(P, size_t), Scan_stopIn_count_(P, size_t), Scan_nearStopIn_count_(P, size_t), Scan_either_in_orLessIn_count_(B, P, P, size_t),
  Scan_from_to_in_count_(B, B, P, size_t), Scan_lessIn_than_count_(P, P, size_t), Scan_place_in_(P, size_t, P, size_t);
int Scan_order_and_(P, size_t, P, size_t), Scan_ends_of_(P, size_t, P, size_t); Slice Scan_join_and_(P, size_t, P, size_t);

static int bad;
static void is(const char* what, size_t n, size_t at, size_t got, size_t want) {
  if (got != want && ++bad < 10) printf("%s, length %zu, at %zu: %zu, not %zu\n", what, n, at, got, want); }
static size_t page;
static B* fenced(void) { page = (size_t)getpagesize(); B* m = mmap(0, 3 * page, PROT_NONE, MAP_PRIVATE | MAP_ANON, -1, 0);
  if (m == MAP_FAILED || mprotect(m + page, page, PROT_READ | PROT_WRITE)) { perror("mmap"); exit(2); } return m + page; }
#define FIRST(cond) ({ size_t i = 0; while (i < n && !(cond)) i++; i; })
static int sign(int x) { return (x > 0) - (x < 0); }

int main(void) {
  B *pa = fenced(), *pb = fenced();
  for (size_t n = 0; n <= 200; n++) for (int side = 0; side < 2; side++) {
    B *a = side ? pa + page - n : pa, *b = side ? pb + page - n : pb;
    for (size_t at = 0; at <= n; at++) {
      // above 127 too: bytes have no sign
      for (size_t i = 0; i < n; i++) a[i] = b[i] = (B)(128 + rand() % 100);
      if (at < n) { a[at] = 'x'; b[at] = 'y'; size_t later = at + (size_t)rand() % (n - at); if (later > at) { a[later] = 'x'; b[later] = 'y'; } }
      is("difference", n, at, Scan_differenceOf_and_count_(a, b, n), at);
      is("near difference", n, at, Scan_nearDifferenceOf_and_count_(a, b, n), at);
      is("byte", n, at, Scan_find_in_count_('x', a, n), at);
      is("less", n, at, Scan_lessIn_than_count_(a, b, n), at);
      is("range", n, at, Scan_from_to_in_count_('a', 0x7f, a, n), at);
      // each of the two alone is not enough
      if (at > 0) { a[at - 1] = 'x'; b[(at - 1) / 2] = 'y'; }
      is("both", n, at, Scan_findBoth_in_and_in_count_('x', a, 'y', b, n), FIRST(a[i] == 'x' && b[i] == 'y'));
      if (at < n) a[at] = (B)(rand() % 32);
      is("control", n, at, Scan_controlIn_count_(a, n), at);
      for (int k = 0; k < 3; k++) {
        // one of them at the place, and another somewhere after it
        if (at < n) { a[at] = (B)("\"\\\0"[k]); a[at + (size_t)rand() % (n - at)] = (B)("\"\\\x1f"[rand() % 3]); }
        is("any", n, at, Scan_stopIn_count_(a, n), at);
        is("near any", n, at, Scan_nearStopIn_count_(a, n), at);
      }
      memcpy(b, a, n); if (n) b[(size_t)rand() % n]--;
      is("either", n, at, Scan_either_in_orLessIn_count_('"', a, b, n), FIRST(a[i] == '"' || b[i] < a[i]));
    }
  }
  for (int r = 0; r < 60000; r++) {
    size_t n = (size_t)rand() % (r % 8 ? 40 : 300), m = (size_t)rand() % (r % 3 ? 5 : 40); int letters = 1 + rand() % 3;
    B *a = pa + page - n, *b = pb + page - m;
    for (size_t i = 0; i < n; i++) a[i] = (B)("a\xffz"[rand() % letters]);
    for (size_t i = 0; i < m; i++) b[i] = (B)("a\xffz"[rand() % letters]);
    if (m <= n && rand() % 2) memcpy(b, a + (size_t)rand() % (n - m + 1), m);
    size_t want = n; for (size_t i = 0; i + m <= n; i++) if (!memcmp(a + i, b, m)) { want = i; break; }
    is("place", n, m, Scan_place_in_(b, m, a, n), want);
    size_t k = n < m ? n : m; int o = memcmp(a, b, k); o = o ? sign(o) : (n > m) - (n < m);
    is("order", n, m, (size_t)(Scan_order_and_(a, n, b, m) + 1), (size_t)(o + 1));
    is("ends", n, m, (size_t)Scan_ends_of_(b, m, a, n), (size_t)(m <= n ? !memcmp(a, b, m) + 2 * !memcmp(a + n - m, b, m) : 0));
    Mark mark = wyve_pool_open(); Slice s = Scan_join_and_(a, n, b, m), t = Scan_join_and_(b, m, a, n);
    is("join", n, m, s.n == n + m && !memcmp(s.p, a, n) && !memcmp((B*)s.p + n, b, m) && t.n == n + m && !memcmp(t.p, b, m) && !memcmp((B*)t.p + m, a, n), 1); wyve_pool_close(mark);
  }
  return bad != 0;
}
