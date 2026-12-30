#include <stdint.h>
#include <stddef.h>
#include <stdlib.h>
typedef size_t UInteger;typedef int64_t Int64;typedef uint8_t Byte;
#define MIN(a,b) ((a)<(b)?(a):(b))
#define MAX(a,b) ((a)>(b)?(a):(b))
int c_sum(const int*restrict xs,const int*restrict ys,const Byte*restrict bs,const float*restrict fs,const float*restrict gs,int*restrict out,UInteger n){int s = 0; for (UInteger i = 0; i < n; i++) { s += xs[i]; } return s;}
int c_dot(const int*restrict xs,const int*restrict ys,const Byte*restrict bs,const float*restrict fs,const float*restrict gs,int*restrict out,UInteger n){int s = 0; for (UInteger i = 0; i < n; i++) { s += xs[i] * ys[i]; } return s;}
Int64 c_sumsq64(const int*restrict xs,const int*restrict ys,const Byte*restrict bs,const float*restrict fs,const float*restrict gs,int*restrict out,UInteger n){Int64 s = 0; for (UInteger i = 0; i < n; i++) { s += (Int64)xs[i] * xs[i]; } return s;}
Int64 c_sum64(const int*restrict xs,const int*restrict ys,const Byte*restrict bs,const float*restrict fs,const float*restrict gs,int*restrict out,UInteger n){Int64 s = 0; for (UInteger i = 0; i < n; i++) { s += xs[i]; } return s;}
int c_sumabs(const int*restrict xs,const int*restrict ys,const Byte*restrict bs,const float*restrict fs,const float*restrict gs,int*restrict out,UInteger n){int s = 0; for (UInteger i = 0; i < n; i++) { s += abs(xs[i]); } return s;}
int c_sumdiff(const int*restrict xs,const int*restrict ys,const Byte*restrict bs,const float*restrict fs,const float*restrict gs,int*restrict out,UInteger n){int s = 0; for (UInteger i = 0; i < n; i++) { s += abs(xs[i] - ys[i]); } return s;}
int c_sumbytes(const int*restrict xs,const int*restrict ys,const Byte*restrict bs,const float*restrict fs,const float*restrict gs,int*restrict out,UInteger n){int s = 0; for (UInteger i = 0; i < n; i++) { s += bs[i]; } return s;}
int c_countif(const int*restrict xs,const int*restrict ys,const Byte*restrict bs,const float*restrict fs,const float*restrict gs,int*restrict out,UInteger n){int s = 0; for (UInteger i = 0; i < n; i++) { if (xs[i] > 100) { s += 1; } } return s;}
int c_sumif(const int*restrict xs,const int*restrict ys,const Byte*restrict bs,const float*restrict fs,const float*restrict gs,int*restrict out,UInteger n){int s = 0; for (UInteger i = 0; i < n; i++) { if (xs[i] > 100) { s += xs[i]; } } return s;}
int c_max(const int*restrict xs,const int*restrict ys,const Byte*restrict bs,const float*restrict fs,const float*restrict gs,int*restrict out,UInteger n){int m = xs[0]; for (UInteger i = 1; i < n; i++) { if (xs[i] > m) { m = xs[i]; } } return m;}
int c_argmax(const int*restrict xs,const int*restrict ys,const Byte*restrict bs,const float*restrict fs,const float*restrict gs,int*restrict out,UInteger n){int m = 0; for (UInteger i = 1; i < n; i++) { if (xs[i] > xs[(UInteger)m]) { m = (int)i; } } return m;}
int c_add(const int*restrict xs,const int*restrict ys,const Byte*restrict bs,const float*restrict fs,const float*restrict gs,int*restrict out,UInteger n){for (UInteger i = 0; i < n; i++) { out[i] = xs[i] + ys[i]; } return 0;}
int c_scale(const int*restrict xs,const int*restrict ys,const Byte*restrict bs,const float*restrict fs,const float*restrict gs,int*restrict out,UInteger n){for (UInteger i = 0; i < n; i++) { out[i] = xs[i] * 3 + 1; } return 0;}
int c_mean2(const int*restrict xs,const int*restrict ys,const Byte*restrict bs,const float*restrict fs,const float*restrict gs,int*restrict out,UInteger n){for (UInteger i = 0; i < n; i++) { out[i] = (xs[i] + ys[i]) / 2; } return 0;}
int c_prefix(const int*restrict xs,const int*restrict ys,const Byte*restrict bs,const float*restrict fs,const float*restrict gs,int*restrict out,UInteger n){int s = 0; for (UInteger i = 0; i < n; i++) { s += xs[i]; out[i] = s; } return s;}
float c_fdot(const int*restrict xs,const int*restrict ys,const Byte*restrict bs,const float*restrict fs,const float*restrict gs,int*restrict out,UInteger n){float s = 0; for (UInteger i = 0; i < n; i++) { s += fs[i] * gs[i]; } return s;}
int c_clamp(const int*restrict xs,const int*restrict ys,const Byte*restrict bs,const float*restrict fs,const float*restrict gs,int*restrict out,UInteger n){for (UInteger i = 0; i < n; i++) { out[i] = MIN(MAX(xs[i], -100), 100); } return 0;}
int c_reverse(const int*restrict xs,const int*restrict ys,const Byte*restrict bs,const float*restrict fs,const float*restrict gs,int*restrict out,UInteger n){for (UInteger i = 0; i < n; i++) { out[i] = xs[n - 1 - i]; } return 0;}
int c_same(const int*restrict xs,const int*restrict ys,const Byte*restrict bs,const float*restrict fs,const float*restrict gs,int*restrict out,UInteger n){for (UInteger i = 0; i < n; i++) { if (xs[i] != xs[i + 0]) { return 0; } } return 1;}
int c_bubble(const int*restrict xs,const int*restrict ys,const Byte*restrict bs,const float*restrict fs,const float*restrict gs,int*restrict out,UInteger n){int s = 0; for (UInteger i = 1; i < n; i++) { if (xs[i] < xs[i - 1]) { s += 1; } } return s;}
