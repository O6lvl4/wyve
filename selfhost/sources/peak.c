#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>
#include <string.h>
#include <time.h>
#ifdef __APPLE__
#include <libproc.h>
#include <unistd.h>
#include <pthread.h>
static double ticks(void) {
  struct rusage_info_v4 r; proc_pid_rusage(getpid(), RUSAGE_INFO_V4, (rusage_info_t*)&r); return (double)r.ri_cycles; }
static void settle(void) { pthread_set_qos_class_self_np(QOS_CLASS_USER_INTERACTIVE, 0); }
static double scale = 1.0;
static void calibrate(void) {}
#else
static double ticks(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1e9 + t.tv_nsec; }
static void settle(void) {}
static double scale;  /* cycles per nanosecond, from a chain of additions taking one cycle each */
static void chain(uint64_t n) {
#if defined(__x86_64__)
  uint64_t a = 0, b = 1; __asm__ volatile("1:\n.rept 20\nadd %2, %0\n.endr\ndec %1\njnz 1b" : "+r"(a), "+r"(n) : "r"(b) : "cc");
#else
  uint64_t a = 0, b = 1; __asm__ volatile("1:\n.rept 20\nadd %0, %0, %2\n.endr\nsubs %1, %1, #1\nb.ne 1b" : "+r"(a), "+r"(n) : "r"(b) : "cc");
#endif
}
static void calibrate(void) {
  double best = 1e99;
  for (int i = 0; i < 20; i++) { double t = ticks(); chain(100000); t = ticks() - t; if (t < best) best = t; }
  scale = 2e6 / best; }
#endif
static float *pa, *pb;
/* fewest cycles per call of f(rounds) over many short tries */
#define BEST(var, call, rounds) double var = 1e99; do { \
  uint64_t rounds = 1; double t; \
  for (;;) { t = ticks(); call; t = (ticks() - t) * scale; if (t > 300000 || rounds > (1ull << 40)) break; rounds *= 2; } \
  for (int i = 0; i < 60; i++) { t = ticks(); call; t = (ticks() - t) * scale / (double)rounds; if (t < var) var = t; } } while (0)
