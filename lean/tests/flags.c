// What flags.wyv does, seen from C: `BOOL` is C's `_Bool`, alone and in a struct.
#include <stdbool.h>
#include <stddef.h>
#include <stdio.h>

typedef struct { bool on; int level; bool broken; } Light;
bool Flags_isLeap_(int), Flags_either_or_butNotBoth_(bool, bool, bool), Flags_same_as_(bool, bool), Flags_all_count_(const bool*, size_t);
int Flags_choose_from_or_(bool, int, int);
size_t Flags_markMultiplesOf_in_count_(size_t, bool*, size_t), Flags_pressAll_count_(Light*, size_t), Flags_distinctBelow_step_(size_t, size_t);
bool Light__isLit(const Light*);
void Light__press(Light*);

static int bad;
#define SAME(got, want) do { long long g = (long long)(got), w = (long long)(want); \
  if (g != w) { bad = 1; printf("line %d: %lld, C has %lld\n", __LINE__, g, w); } } while (0)

int main(void) {
  for (int y = -400; y < 2500; y++) SAME(Flags_isLeap_(y), y % 4 == 0 && (y % 100 != 0 || y % 400 == 0));
  for (int k = 0; k < 8; k++) {
    bool a = k & 1, b = k & 2, c = k & 4;
    SAME(Flags_either_or_butNotBoth_(a, b, c), c ? a != b : a || b);
    SAME(Flags_same_as_(a, b), a == b);
    SAME(Flags_choose_from_or_(a, 5, 7), a ? 5 : 7);
  }
  for (size_t n = 0; n < 40; n++) for (size_t step = 1; step < 9; step++) {
    bool seen[40] = {0}; size_t count = 0;
    SAME(Flags_markMultiplesOf_in_count_(step, seen, n), (n + step - 1) / step);
    for (size_t i = 0; i < 40; i++) { SAME(seen[i], i < n && i % step == 0); count += seen[i]; }
    SAME(Flags_all_count_(seen, n), count == n);
    SAME(Flags_distinctBelow_step_(n, step), count);
  }
  Light lights[3] = {{false, 3, false}, {true, 3, false}, {false, -1, true}};
  SAME(Flags_pressAll_count_(lights, 3), 1);
  SAME(lights[0].on, 1); SAME(lights[1].on, 0); SAME(lights[2].broken, 1); SAME(lights[2].level, -1);
  SAME(Light__isLit(lights), 1); Light__press(lights); SAME(Light__isLit(lights), 0);
  return bad;
}
