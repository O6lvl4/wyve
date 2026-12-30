// The memory of programs without a system, which test.py hands over by other names: many random steps, with every block looked at.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#ifdef __APPLE__
#define NAME(x) "_" x
#else
#define NAME(x) x
#endif
#define ROOM "1000003"
// neither end is even
__asm__(".data\n.balign 4096\n.byte 1\n.globl " NAME("wyve_heap_start") "\n" NAME("wyve_heap_start") ":\n.zero " ROOM "\n.globl " NAME("wyve_heap_end") "\n" NAME("wyve_heap_end") ":\n.zero 64\n");
extern char wyve_heap_start[], wyve_heap_end[];
extern char *wyve_bare_free;
void *own_malloc(uint64_t), *own_calloc(uint64_t, uint64_t), *own_realloc(void *, uint64_t), own_free(void *);
int own_posix_memalign(void **, uint64_t, uint64_t);
#define MUST(x) do { if (!(x)) { printf("line %d, step %d: %s\n", __LINE__, step, #x); exit(1); } } while (0)
static int step;
static uint64_t at(char *p) { uint64_t x; memcpy(&x, p, 8); return x; }
// side by side without a gap, no two free ones together, each knows the one before, and the list has all that are free
static uint64_t look(void) {
  char *b = (char *)(((uintptr_t)wyve_heap_start + 15) & ~15ull), *end = (char *)((uintptr_t)wyve_heap_end & ~15ull) - 16;
  uint64_t before = 0, free = 0, all = 0; int last = 0;
  while (b < end) {
    uint64_t h = at(b), n = h & ~15ull; MUST(n >= 32 && at(b + 8) == before && !(last && !(h & 1)));
    last = !(h & 1); free += last; all += last ? n : 0; before = n; b += n;
  }
  MUST(b == end && at(b) == 1 && at(b + 8) == before);
  uint64_t listed = 0; char *was = 0;
  for (char *f = wyve_bare_free; f; f = (char *)at(f + 16)) { MUST(!(at(f) & 1) && (char *)at(f + 24) == was); was = f; listed++; }
  MUST(listed == free); return all;
}
static uint32_t seed = 1;
static uint32_t any(void) { seed ^= seed << 13; seed ^= seed >> 17; seed ^= seed << 5; return seed; }
enum { MANY = 300 };
static struct { unsigned char *p; uint64_t n; unsigned char c; } have[MANY];
static uint64_t size(void) { uint32_t k = any() % 10; return k < 6 ? any() % 200 : k < 9 ? any() % 5000 : any() % 60000; }
static void full(int i) { for (uint64_t k = 0; k < have[i].n; k++) MUST(have[i].p[k] == have[i].c); }
int main(void) {
  own_free(own_malloc(1)); uint64_t start = look(), none = 0;
  MUST(!own_malloc(1u << 30) && !own_malloc(~0ull) && !own_malloc(~0ull - 40) && !own_calloc(1ull << 40, 1ull << 40) && !own_calloc(3, 1ull << 30));
  void *out = 0; MUST(own_posix_memalign(&out, 4096, 1u << 30) && !out); MUST(look() == start);
  for (step = 0; step < 200000; step++) {
    int i = any() % MANY; uint32_t how = any() % 8; uint64_t n = size(); unsigned char c = (unsigned char)any(); unsigned char *p;
    if (have[i].p) full(i);
    if (have[i].p && how < 2 && (p = own_realloc(have[i].p, n))) {
      for (uint64_t k = 0; k < n && k < have[i].n; k++) MUST(p[k] == have[i].c);
      have[i].p = 0;
    } else {
      own_free(have[i].p); have[i].p = 0;
      if (how < 4) p = own_malloc(n);
      else if (how == 4) { uint64_t each = 1 + any() % 9; n = n / each * each; p = own_calloc(n / each, each); for (uint64_t k = 0; p && k < n; k++) MUST(!p[k]); }
      else if (how == 5) { uint64_t align = 16u << any() % 9; out = 0; int bad = own_posix_memalign(&out, align, n); p = out; MUST(!bad == !!p && !((uintptr_t)p & (align - 1))); }
      else p = 0;
      if (!p && how < 6) none++;
    }
    MUST(!((uintptr_t)p & 15) && (!p || ((char *)p > wyve_heap_start && (char *)p + n <= wyve_heap_end)));
    if (p) { memset(p, c, n); have[i].p = p; have[i].n = n; have[i].c = c; }
    if (step % 16 == 0) look();
  }
  MUST(none > 100);
  for (int i = 0; i < MANY; i++) { if (have[i].p) full(i); own_free(have[i].p); }
  MUST(look() == start);
  puts("whole again"); fflush(stdout);
  own_free(out = own_malloc(100)); own_free(out);  // stops
  puts("twice"); return 0;
}
