// The same loops of Often.wyv, by the compiler before (old_) and after (new_).
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
typedef const unsigned char B;
void old_Often_bytes_count_into_keys_(B *, size_t, int *, size_t), new_Often_bytes_count_into_keys_(B *, size_t, int *, size_t);
void old_Often_eighths_count_into_keys_(B *, size_t, int *, size_t), new_Often_eighths_count_into_keys_(B *, size_t, int *, size_t);
typedef void (*F)(B *, size_t, int *, size_t);
static double now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1e9 + t.tv_nsec; }
static int cmp(const void *a, const void *b) { double x = *(const double *)a, y = *(const double *)b; return x < y ? -1 : x > y; }
int main(void) {
  F f[2][2] = {{old_Often_bytes_count_into_keys_, new_Often_bytes_count_into_keys_}, {old_Often_eighths_count_into_keys_, new_Often_eighths_count_into_keys_}};
  const char *kind[] = {"noise", "runs", "flat", "text", "photo"}; static unsigned char x[1 << 17]; static int c[2][256];
  const size_t ns[2][10] = {{16, 64, 256, 800, 1024, 2100, 3000, 4200, 16384, 65536}, {16, 64, 100, 200, 260, 400, 520, 1100, 4096, 65536}};
  for (int s = 0; s < 2; s++) for (int z = 0; z < 10; z++) { size_t n = ns[s][z]; printf("keys %3d n %6zu  new/old:", s ? 32 : 256, n);
    for (int k = 0; k < 5; k++) { srand(1); int v = 40;
      for (size_t i = 0; i < sizeof x; i++) { if (k == 0) v = rand() >> 8; else if (k == 1) { if (rand() % 6 == 0) v = rand() >> 8; } else if (k == 3) v = "  eeeetttaaooinnsshrdlucmfw"[rand() % 27]; else if (k == 4) { v += rand() % 9 - 4; if (v < 0) v = 0; if (v > 255) v = 255; } x[i] = v; }
      memset(c, 0, sizeof c); for (int j = 0; j < 2; j++) f[s][j](x, n, c[j], 256); if (memcmp(c[0], c[1], sizeof c[0])) { puts("WRONG"); return 1; }
      static double d[2][101]; int reps = 1 + 30000 / n;
      for (int r = 0; r < 101; r++) for (int j = 0; j < 2; j++) { size_t off = (r * 64) % (sizeof x - n + 1); memset(c[j], 0, sizeof c[j]); double t = now(); for (int q = 0; q < reps; q++) f[s][j](x + off, n, c[j], 256); d[j][r] = now() - t; }
      // the middle one: an M4 is now and then quick by luck where all bytes are alike
      for (int j = 0; j < 2; j++) qsort(d[j], 101, sizeof(double), cmp);
      printf("  %s %.2f", kind[k], d[1][50] / d[0][50]); } puts(""); }
}
