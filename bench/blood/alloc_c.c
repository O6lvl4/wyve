#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
int64_t c_small(uint64_t rounds, uint64_t n) { int64_t sum = 0;
  for (uint64_t r = 0; r < rounds; r++) for (int i = 0; i < 100; i++) {
    int* xs = calloc(n, sizeof(int)); __asm__ volatile("" : "+r"(xs));   /* keep the allocation */
    for (uint64_t j = 0; j < n; j++) xs[j] = 3 * (int)j;
    for (uint64_t j = 0; j < n; j++) sum += xs[j];
    free(xs); } return sum; }
static char* joined(const char* a, size_t n, const char* b, size_t m) { char* s = malloc(n + m); memcpy(s, a, n); memcpy(s + n, b, m); return s; }
uint64_t c_join(const char* a, size_t n, const char* b, size_t m, uint64_t rounds) { uint64_t total = 0;
  for (uint64_t r = 0; r < rounds; r++) { char* s = joined(a, n, b, m); __asm__ volatile("" : "+r"(s)); char* t = joined(s, n + m, b, m); __asm__ volatile("" : "+r"(t));
    total += n + 2 * m + (unsigned char)t[n + 2 * m - 1]; free(t); free(s); } return total; }
uint64_t c_spell(uint64_t rounds) { uint64_t total = 0;
  for (uint64_t i = 0; i < rounds; i++) { char* s = malloc(21); __asm__ volatile("" : "+r"(s)); int at = 20; uint64_t rest = i * 7919; s[20] = 0;
    while (at == 20 || rest) { s[--at] = rest % 10 + '0'; rest /= 10; } total += 20 - at; free(s); } return total; }
