// The functions of everyday.wyv as C has them. Inputs that would trap are left out.
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
typedef const int *P;
int Bits_countOnesIn_(int), Bits_rotate_leftBy_(int, int); size_t Bits_hash_count_(P, size_t), Bits_flip_mask_(size_t, size_t), Bits_smear_upAndDownBy_(size_t, size_t);
int Cast_round_(float); float Cast_toFloat_(int), Cast_sizeToFloat_(size_t);
int Flow_first_count_is_(P, size_t, int), Flow_sumOfPositive_count_(P, size_t), Flow_pairsIn_count_adding_(P, size_t, int), Flow_check_and_or_(int, int, int);
size_t Flow_skipSpacesIn_count_(P, size_t); int Flow_collatzStepsOf_(int), Flow_divides_into_(int, int);

static size_t hash(P b, size_t n) { uint32_t h = 0x811c9dc5; for (size_t i = 0; i < n; i++) h = (h ^ (b[i] & 0xff)) * 16777619u; return h; }
static int first(P x, size_t n, int k) { return n > 0 && x[0] == k; }
static size_t skip(P x, size_t n) { size_t i = 0; while (i < n && (x[i] == 32 || x[i] == 9 || x[i] < 0)) i++; return i; }
static int sum(P x, size_t n) { int s = 0; for (size_t i = 0; i < n; i++) { if (x[i] < 0) continue; if (s > 100) break; s += x[i] % 50; } return s; }
static int pairs(P x, size_t n, int t) {
  int f = 0;
  for (size_t i = 0; i < n; i++) {
    for (size_t j = 0; j < n; j++) { if (j == i) continue; if (x[i] % 10 + x[j] % 10 == t % 10) { f++; break; } }
    if (f >= 3) break;
  }
  return f;
}
static int check(int a, int b, int c) { return !(a > 0 && b > 0) || !(c != 0); }
static int collatz(int a) { int x = a & 0xff, s = 0; while (x > 1 && s < 100) { if ((x & 1) == 0 && x != 0) x >>= 1; else x = 3 * x + 1; s++; } return s; }
static int divides(int a, int b) { while ((a & 1) == 0 && a != 0) return 2; return a != 0 && b % a == 0; }

static int bad;
#define SAME(got, want) do { long long g = (got), w = (want); if (g != w && bad++ < 5) printf("%s: %lld, C has %lld\n", #got, g, w); } while (0)
int main(void) {
  static const int odd[] = {32, 9, -1, 0, 1, 7, 13, 32, 32, 50, 99, 1000, -5, 2, 3, 10};
  for (int t = 0; t < 20000; t++) {
    int x[24]; size_t n = rand() % 24;
    for (size_t i = 0; i < n; i++) x[i] = rand() % 3 ? odd[rand() % 16] : rand() % 200 - 40;
    int a = rand() * 2 + rand() % 2, b = rand() % 40 - 20, c = rand() % 3 - 1, k = rand() % 31 + 1;
    size_t u = (size_t)rand() * rand() * 3, v = (size_t)rand() << 20 ^ rand();
    SAME(Bits_countOnesIn_(a), __builtin_popcount(a));
    SAME(Bits_rotate_leftBy_(a, k), (int)((uint32_t)a << k | (uint32_t)a >> (32 - k)));
    SAME(Bits_hash_count_(x, n), hash(x, n));
    SAME(Bits_flip_mask_(u, v), ~u & v);
    SAME(Bits_smear_upAndDownBy_(u, k), u << k ^ u >> k);
    SAME(Cast_round_(a / 256.0f), (int)(a / 256.0f));
    SAME(Cast_toFloat_(a) == (float)a * 0.5f, 1);
    SAME(Cast_sizeToFloat_(u) == (float)u, 1);
    SAME(Flow_first_count_is_(x, n, 32), first(x, n, 32));
    SAME(Flow_skipSpacesIn_count_(x, n), skip(x, n));
    SAME(Flow_sumOfPositive_count_(x, n), sum(x, n));
    SAME(Flow_pairsIn_count_adding_(x, n, b), pairs(x, n, b));
    SAME(Flow_check_and_or_(b, c, k % 2), check(b, c, k % 2));
    SAME(Flow_collatzStepsOf_(a), collatz(a));
    SAME(Flow_divides_into_(b, a / 2), divides(b, a / 2));
  }
  return bad != 0;
}
