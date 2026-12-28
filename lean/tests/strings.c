// strings.wyv as C has it.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef const char *S; typedef size_t Z; typedef unsigned char B;
int Say_isYes_(S, Z), Say_kindOf_(S, Z), Say_sumOf_(S, Z), Say_depthOf_(S, Z), Say_isPalindrome_(S, Z), Say_order_before_(S, Z, S, Z), Say_unicode(void);
_Bool Say_startsWithMagic_length_(S, Z);
Z Say_lengthOfFirstWordIn_(S, Z), Say_countOf_in_(S, Z, S, Z), Say_shout_into_length_(S, Z, B *, Z); B Say_byte_of_from_length_(Z, S, Z, Z, Z);
static int bad;
#define SAME(got, want) do { long g = (long)(got), w = (long)(want); if (g != w && bad++ < 9) printf("%s: %ld, C has %ld\n", #got, g, w); } while (0)
#define L(s) s, strlen(s)
int main(void) {
  S t[] = {"yes", "y", "no", "", "yess", "test_a", "tes", "a.wyv", ".wyv", "wyv", "hello world", "a/b/c", "abcba", "abba", "aXbXaX", "aaaa", "b", "ab", "aa"};
  int n = sizeof t / sizeof *t;
  for (int i = 0; i < n; i++) {
    S s = t[i]; Z k = strlen(s); S sp = strchr(s, ' '); int slashes = 0, pal = 1; B up[32] = {0};
    for (Z j = 0; j < k; j++) { slashes += s[j] == '/'; pal &= s[j] == s[k - 1 - j]; }
    SAME(Say_isYes_(L(s)), !strcmp(s, "yes") || !strcmp(s, "y"));
    SAME(Say_kindOf_(L(s)), !strncmp(s, "test_", 5) ? 1 : k >= 4 && !strcmp(s + k - 4, ".wyv") ? 2 : k ? 0 : 3);
    SAME(Say_lengthOfFirstWordIn_(L(s)), sp ? sp - s : (long)k);
    SAME(Say_depthOf_(L(s)), slashes); SAME(Say_isPalindrome_(L(s)), pal);
    SAME(Say_shout_into_length_(L(s), up, 32), k); for (Z j = 0; j < k; j++) SAME(up[j], s[j] >= 'a' && s[j] <= 'z' ? s[j] - 32 : s[j]);
    for (int j = 0; j < n; j++) {
      int c = strcmp(s, t[j]); SAME(Say_order_before_(L(s), L(t[j])), (c > 0) - (c < 0));
      int count = 0; if (k) for (S p = t[j]; (p = strstr(p, s)); p += k) count++;
      SAME(Say_countOf_in_(L(s), L(t[j])), count);
    }
  }
  SAME(Say_sumOf_(L("12, -5, 7")), 14); SAME(Say_sumOf_(L("")), 0); SAME(Say_sumOf_(L("-2147483648")), -2147483647 - 1); SAME(Say_sumOf_(L("3,,x, +4y")), 7);
  SAME(Say_byte_of_from_length_(1, L("hello"), 2, 3), 'l');
  const B u[] = "\xe6\xb3\xa2\t\"x\"\\"; long sum = 1000 * (long)(sizeof u - 1); for (Z i = 0; i < sizeof u - 1; i++) sum += u[i];
  SAME(Say_unicode(), sum);
  SAME(Say_startsWithMagic_length_("\0asm\1", 5), 1); SAME(Say_startsWithMagic_length_("\0as", 3), 0);
  return bad != 0;
}
