// What flags.wyv does, seen from C: `BOOL` is C's `_Bool`, alone and in a struct.
#include <stdbool.h>
#include <stddef.h>
#include <stdio.h>

typedef struct { bool on; int level; bool broken; } Light;
bool Flags_isLeap(int), Flags_either(bool, bool, bool), Flags_same(bool, bool), Flags_all(const bool*, size_t);
int Flags_choose(bool, int, int);
size_t Flags_markMultiplesOf(size_t, bool*, size_t), Flags_pressAll(Light*, size_t), Flags_distinctBelow(size_t, size_t);
bool Light_isLit(const Light*);
void Light_press(Light*);

static int bad;
#define SAME(got, want) do { long long g = (long long)(got), w = (long long)(want); \
  if (g != w) { bad = 1; printf("line %d: %lld, C has %lld\n", __LINE__, g, w); } } while (0)

int main(void) {
  for (int y = -400; y < 2500; y++) SAME(Flags_isLeap(y), y % 4 == 0 && (y % 100 != 0 || y % 400 == 0));
  for (int k = 0; k < 8; k++) {
    bool a = k & 1, b = k & 2, c = k & 4;
    SAME(Flags_either(a, b, c), c ? a != b : a || b);
    SAME(Flags_same(a, b), a == b);
    SAME(Flags_choose(a, 5, 7), a ? 5 : 7);
  }
  for (size_t n = 0; n < 40; n++) for (size_t step = 1; step < 9; step++) {
    bool seen[40] = {0}; size_t count = 0;
    SAME(Flags_markMultiplesOf(step, seen, n), (n + step - 1) / step);
    for (size_t i = 0; i < 40; i++) { SAME(seen[i], i < n && i % step == 0); count += seen[i]; }
    SAME(Flags_all(seen, n), count == n);
    SAME(Flags_distinctBelow(n, step), count);
  }
  Light lights[3] = {{false, 3, false}, {true, 3, false}, {false, -1, true}};
  SAME(Flags_pressAll(lights, 3), 1);
  SAME(lights[0].on, 1); SAME(lights[1].on, 0); SAME(lights[2].broken, 1); SAME(lights[2].level, -1);
  SAME(Light_isLit(lights), 1); Light_press(lights); SAME(Light_isLit(lights), 0);
  return bad;
}
