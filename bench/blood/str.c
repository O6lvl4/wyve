#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include "rival.h"
typedef const char* S;
size_t Str_eq_with_(S,size_t,S,size_t), Str_cmp_with_(S,size_t,S,size_t), Str_byte_find_(S,size_t,unsigned char), Str_find_part_(S,size_t,S,size_t); int Str_number_(S,size_t);
static double now(void) { return clock_gettime_nsec_np(CLOCK_UPTIME_RAW) * 1e-9; }
static int cmp(const void* a, const void* b) { double x = *(double*)a, y = *(double*)b; return (x > y) - (x < y); }
static char A[1<<20], C[1<<20]; volatile size_t len, sink;
static long run(int op, int who, S n, size_t m) { size_t l = len; S a = A, b = C; __asm__ volatile("" : "+r"(a), "+r"(b));
#define U (const uint8_t*)
  switch (op) {
  case 0: return who == 0 ? !memcmp(a, b, l) : who == 1 ? Str_eq_with_(a, l, b, l) : b_s_eq(U a, l, U b, l);
  case 1: return who == 0 ? memcmp(a, b, l) < 0 : who == 1 ? Str_cmp_with_(a, l, b, l) : b_s_cmp(U a, l, U b, l);
  case 2: { if (who == 0) { char* p = memchr(a, 'Z', l); return p ? p - a : (long)l; } return who == 1 ? Str_byte_find_(a, l, 'Z') : b_s_byte(U a, l, 'Z'); }
  case 3: { if (who == 0) { char* p = memmem(a, l, n, m); return p ? p - a : (long)l; } return who == 1 ? Str_find_part_(a, l, n, m) : b_s_find(U a, l, U n, m); }
  default: return who == 0 ? strtol(n, 0, 10) : who == 1 ? Str_number_(n, m) : b_s_int(U n, m); } }
int main(void) { int bad = 0; S text = "the quick brown fox jumps over the lazy dog, and then some more; "; size_t tl = strlen(text);
  for (size_t i = 0; i < sizeof A; i++) A[i] = C[i] = text[i % tl];
  struct { S name; int op; size_t l; S n; } t[] = {{"equal, 8 bytes",0,8},{"equal, 32 bytes",0,32},{"equal, 1000 bytes",0,1000},{"compare, 32 bytes",1,32},{"compare, 1000 bytes",1,1000},
    {"find a byte, 32",2,32},{"find a byte, 1000",2,1000},{"find a byte, 1 MB",2,1<<20},{"find a word, 100",3,100,"zebra"},{"find a word, 1 MB",3,1<<20,"zebra"},{"find a common start, 1 MB",3,1<<20,"the lazy cat"},{"number from text",4,0,"1234567"}};
  printf("%-28s %10s %10s %10s   (ns, median)\n", "", "C library", "Wyve", "Blood");
  for (int i = 0; i < sizeof t / sizeof *t; i++) { double g[3][31]; len = t[i].l; size_t m = t[i].n ? strlen(t[i].n) : 0; long want = run(t[i].op, 0, t[i].n, m);
    int reps = 1; for (;;) { double s = now(); for (int q = 0; q < reps; q++) sink = run(t[i].op, 0, t[i].n, m); if (now() - s > 1e-4) break; reps *= 2; }
    for (int r = 0; r < 31; r++) for (int j = 0; j < 3; j++) { int k = (j + r) % 3; double s = now(); for (int q = 0; q < reps; q++) { long v = run(t[i].op, k, t[i].n, m); bad |= v != want; } g[k][r] = (now() - s) / reps * 1e9; }
    printf("%-28s", t[i].name); for (int k = 0; k < 3; k++) { qsort(g[k], 31, 8, cmp); printf(" %10.1f", g[k][15]); } puts(""); }
  puts(bad ? "WRONG RESULTS" : "all results agree"); return bad; }
