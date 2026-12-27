// Some of types.wyv as C has it: literals, bytes, 64-bit integers, doubles.
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef unsigned char B;
size_t Text_lengthOf(const B *, size_t); int Text_parse(const B *, size_t), Text_countWordsIn(const B *, size_t); void Text_upper(const B *, B *, size_t);
B Text_echo(B); int64_t Long_milliseconds(int, int64_t), Long_mix(int64_t, int64_t); double Double_meanOf(const double *, size_t), Double_squareRootOf(double), Double_widen(float);
int Buffers_mostCommonIn(const B *, size_t);
static int bad;
#define SAME(got, want) do { if (!((got) == (want)) && bad++ < 5) printf("%s differs from C\n", #got); } while (0)
int main(void) {
  const char *texts[] = {"", "hello world", " two  words ", "-1234x", "987654", "Zebra zz{`", "tab\tand\nnewline"};
  for (int i = 0; i < 7; i++) {
    const B *s = (const B *)texts[i]; size_t n = strlen(texts[i]); B up[32] = {0}; int words = 0, seen[256] = {0}, most = 0;
    SAME(Text_lengthOf(s, n + 1), n);
    SAME(Text_parse(s, n), atoi(texts[i][0] == ' ' ? "" : texts[i]));
    Text_upper(s, up, n);
    for (size_t j = 0; j < n; j++) {
      SAME(up[j], s[j] >= 'a' && s[j] <= 'z' ? s[j] - 32 : s[j]);
      words += s[j] != ' ' && (j == 0 || s[j - 1] == ' '); seen[s[j]]++;
    }
    for (int j = 0; j < 256; j++) if (seen[j] > seen[most]) most = j;
    SAME(Text_countWordsIn(s, n), words);
    SAME(Buffers_mostCommonIn(s, n), most);
  }
  for (int t = 0; t < 5000; t++) {
    int64_t a = ((int64_t)rand() << 20 ^ rand()) - (1ll << 50), b = rand();
    double x[9], sum = 0; int n = 1 + rand() % 9;
    for (int i = 0; i < n; i++) { x[i] = rand() / 7.0 - 1e8; sum += x[i]; }
    SAME(Text_echo((B)(t % 256)), (B)('0' + t % 256 % 10));
    SAME(Long_milliseconds(t, a), (int64_t)t * 3600000 + a);
    SAME(Long_mix(a, b), ((a ^ b) & ~(a >> 3)) | b << 2);
    SAME(Double_meanOf(x, n), sum / n);
    SAME(fabs(Double_squareRootOf(b + 0.5) - sqrt(b + 0.5)) < 1e-9 * sqrt(b + 0.5), 1);
    SAME(Double_widen((float)x[0]), (double)(float)x[0] * 0.3333333333333333);
  }
  return bad != 0;
}
