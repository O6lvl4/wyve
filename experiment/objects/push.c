#include <stdio.h>
#include <stdlib.h>
#include <time.h>
typedef struct { long head; int *p; size_t n, room; } V; typedef struct { long head; V *xs; } N;
static __attribute__((noinline)) void grow(V *v) { v->room = v->room ? v->room * 2 : 4; v->p = realloc(v->p, v->room * 4); if (!v->p) abort(); }
static inline void add(V *v, int e) { if (v->n == v->room) grow(v); v->p[v->n++] = e; }
__attribute__((noinline)) int fill(N *n) { free(n->xs ? n->xs->p : 0); free(n->xs); n->xs = calloc(1, sizeof(V)); for (int i = 0; i < 1000; i++) add(n->xs, i); return n->xs->p[999]; }
__attribute__((noinline)) int plain(void) { V v = {0}; for (int i = 0; i < 1000; i++) add(&v, i); int r = v.p[999]; free(v.p); return r; }
static double now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec + t.tv_nsec * 1e-9; }
int main(void) { N *n = calloc(1, sizeof *n); int s = 0; double a = now(); for (int t = 0; t < 40000; t++) s ^= fill(n); double b = now(); for (int t = 0; t < 40000; t++) s ^= plain(); double c = now(); printf("%d: C in an object %.3f, C in a variable %.3f ns\n", s, (b - a) / .04, (c - b) / .04); }
