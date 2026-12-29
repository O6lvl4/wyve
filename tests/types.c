// Some of types.wyv as C has it: literals, bytes, 64-bit integers, doubles.
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef unsigned char B;
size_t Text_lengthOf_limit_(const B *, size_t); int Text_parse_length_(const B *, size_t), Text_countWordsIn_length_(const B *, size_t); void Text_upper_into_length_(const B *, B *, size_t);
B Text_echo_(B); int64_t Long_milliseconds_plus_(int, int64_t), Long_mix_with_(int64_t, int64_t); double Double_meanOf_count_(const double *, size_t), Double_squareRootOf_(double), Double_widen_(float);
int Buffers_mostCommonIn_length_(const B *, size_t);
static int bad;
#define SAME(got, want) do { if (!((got) == (want)) && bad++ < 5) printf("%s differs from C\n", #got); } while (0)
int main(void) {
  const char *texts[] = {"", "hello world", " two  words ", "-1234x", "987654", "Zebra zz{`", "tab\tand\nnewline"};
  for (int i = 0; i < 7; i++) {
    const B *s = (const B *)texts[i]; size_t n = strlen(texts[i]); B up[32] = {0}; int words = 0, seen[256] = {0}, most = 0;
    SAME(Text_lengthOf_limit_(s, n + 1), n);
    SAME(Text_parse_length_(s, n), atoi(texts[i][0] == ' ' ? "" : texts[i]));
    Text_upper_into_length_(s, up, n);
    for (size_t j = 0; j < n; j++) {
      SAME(up[j], s[j] >= 'a' && s[j] <= 'z' ? s[j] - 32 : s[j]);
      words += s[j] != ' ' && (j == 0 || s[j - 1] == ' '); seen[s[j]]++;
    }
    for (int j = 0; j < 256; j++) if (seen[j] > seen[most]) most = j;
    SAME(Text_countWordsIn_length_(s, n), words);
    SAME(Buffers_mostCommonIn_length_(s, n), most);
  }
  for (int t = 0; t < 5000; t++) {
    int64_t a = ((int64_t)rand() << 20 ^ rand()) - (1ll << 50), b = rand();
    double x[9], sum = 0; int n = 1 + rand() % 9;
    for (int i = 0; i < n; i++) { x[i] = rand() / 7.0 - 1e8; sum += x[i]; }
    SAME(Text_echo_((B)(t % 256)), (B)('0' + t % 256 % 10));
    SAME(Long_milliseconds_plus_(t, a), (int64_t)t * 3600000 + a);
    SAME(Long_mix_with_(a, b), ((a ^ b) & ~(a >> 3)) | b << 2);
    SAME(Double_meanOf_count_(x, n), sum / n);
    SAME(fabs(Double_squareRootOf_(b + 0.5) - sqrt(b + 0.5)) < 1e-9 * sqrt(b + 0.5), 1);
    SAME(Double_widen_((float)x[0]), (double)(float)x[0] * 0.3333333333333333);
  }
  return bad != 0;
}
