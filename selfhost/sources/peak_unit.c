
static double clock_ns(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1e9 + t.tv_nsec; }
static uint64_t unit_lanes(void) { uint64_t n; __asm__ volatile(".arch_extension sme2\nrdsvl %0, #4" : "=r"(n)); return n / 16; }
static void unit(uint64_t rounds) {
  __asm__ volatile(".arch_extension sme2\nsmstart\nptrue p0.s\n1:\n.rept 16\nfmopa za0.s, p0/m, p0/m, z0.s, z1.s\nfmopa za1.s, p0/m, p0/m, z2.s, z3.s\n"
    "fmopa za2.s, p0/m, p0/m, z4.s, z5.s\nfmopa za3.s, p0/m, p0/m, z6.s, z7.s\n.endr\nsubs %0, %0, #1\nb.ne 1b\nsmstop"
    : "+r"(rounds) :: "cc", "memory", "v0", "v1", "v2", "v3", "v4", "v5", "v6", "v7", "v8", "v9", "v10", "v11", "v12", "v13", "v14", "v15",
      "v16", "v17", "v18", "v19", "v20", "v21", "v22", "v23", "v24", "v25", "v26", "v27", "v28", "v29", "v30", "v31"); }
/* least nanoseconds per call, after a while of the same: new threads need that to spread out */
#define BESTNS(var, call, rounds) double var = 1e99; do { \
  uint64_t rounds = 1; double t; \
  for (;;) { t = clock_ns(); call; t = clock_ns() - t; if (t > 1000000) break; rounds *= 2; } \
  for (t = clock_ns(); clock_ns() - t < 30000000;) { call; } \
  for (int i = 0; i < 40; i++) { t = clock_ns(); call; t = (clock_ns() - t) / (double)rounds; if (t < var) var = t; } } while (0)
