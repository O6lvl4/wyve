#include <stdint.h>
#include <stddef.h>
typedef int64_t Int64; typedef uint32_t UInt32; typedef uint8_t Byte; typedef size_t UInteger;
int64_t c_i64sum(const int64_t*restrict xs,const int64_t*restrict ys,int64_t*restrict out,size_t n){Int64 s = 0; for (UInteger i = 0; i < n; i++) { s += xs[i]; } return s;}
int c_i64add(const int64_t*restrict xs,const int64_t*restrict ys,int64_t*restrict out,size_t n){for (UInteger i = 0; i < n; i++) { out[i] = xs[i] + ys[i]; } return 0;}
int64_t c_i64max(const int64_t*restrict xs,const int64_t*restrict ys,int64_t*restrict out,size_t n){Int64 m = xs[0]; for (UInteger i = 0; i < n; i++) { if (xs[i] > m) { m = xs[i]; } } return m;}
size_t c_i64where(const int64_t*restrict xs,const int64_t*restrict ys,int64_t*restrict out,size_t n){UInteger m = 0; for (UInteger i = 0; i < n; i++) { if (xs[i] > xs[m]) { m = i; } } return m;}
int64_t c_i64if(const int64_t*restrict xs,const int64_t*restrict ys,int64_t*restrict out,size_t n){Int64 s = 0; for (UInteger i = 0; i < n; i++) { if (xs[i] > 100) { s += xs[i]; } } return s;}
uint32_t c_u32sum(const uint32_t*restrict xs,const uint32_t*restrict ys,uint32_t*restrict out,size_t n){UInt32 s = 0; for (UInteger i = 0; i < n; i++) { s += xs[i]; } return s;}
int c_u32add(const uint32_t*restrict xs,const uint32_t*restrict ys,uint32_t*restrict out,size_t n){for (UInteger i = 0; i < n; i++) { out[i] = xs[i] + ys[i]; } return 0;}
uint8_t c_bytemax(const uint8_t*restrict xs,const uint8_t*restrict ys,uint8_t*restrict out,size_t n){Byte m = 0; for (UInteger i = 0; i < n; i++) { if (xs[i] > m) { m = xs[i]; } } return m;}
int c_bytexor(const uint8_t*restrict xs,const uint8_t*restrict ys,uint8_t*restrict out,size_t n){for (UInteger i = 0; i < n; i++) { out[i] = (Byte)(xs[i] ^ ys[i]); } return 0;}
int c_bytecount(const uint8_t*restrict xs,const uint8_t*restrict ys,uint8_t*restrict out,size_t n){int s = 0; for (UInteger i = 0; i < n; i++) { if (xs[i] == 7) { s += 1; } } return s;}
double c_dsum(const double*restrict xs,const double*restrict ys,double*restrict out,size_t n){double s = 0; for (UInteger i = 0; i < n; i++) { s += xs[i]; } return s;}
int c_dadd(const double*restrict xs,const double*restrict ys,double*restrict out,size_t n){for (UInteger i = 0; i < n; i++) { out[i] = xs[i] + ys[i]; } return 0;}
int c_daxpy(const double*restrict xs,const double*restrict ys,double*restrict out,size_t n){for (UInteger i = 0; i < n; i++) { out[i] = xs[i] * 3.0 + ys[i]; } return 0;}
double c_dmax(const double*restrict xs,const double*restrict ys,double*restrict out,size_t n){double m = xs[0]; for (UInteger i = 0; i < n; i++) { if (xs[i] > m) { m = xs[i]; } } return m;}
size_t c_dwhere(const double*restrict xs,const double*restrict ys,double*restrict out,size_t n){UInteger m = 0; for (UInteger i = 0; i < n; i++) { if (xs[i] > xs[m]) { m = i; } } return m;}
size_t c_fwhere(const float*restrict xs,const float*restrict ys,float*restrict out,size_t n){UInteger m = 0; for (UInteger i = 0; i < n; i++) { if (xs[i] > xs[m]) { m = i; } } return m;}
int c_ineg(const int*restrict xs,const int*restrict ys,int*restrict out,size_t n){for (UInteger i = 0; i < n; i++) { out[i] = -xs[i]; } return 0;}
int c_icond(const int*restrict xs,const int*restrict ys,int*restrict out,size_t n){for (UInteger i = 0; i < n; i++) { out[i] = xs[i] > ys[i] ? xs[i] : ys[i]; } return 0;}
int c_istep(const int*restrict xs,const int*restrict ys,int*restrict out,size_t n){int s = 0; for (UInteger i = 0; i < n; i += 2) { s += xs[i]; } return s;}
int c_idown(const int*restrict xs,const int*restrict ys,int*restrict out,size_t n){int s = 0; for (UInteger i = n; i > 0; i--) { s += xs[i - 1]; } return s;}
int c_intidx(const int*restrict xs,const int*restrict ys,int*restrict out,size_t n){int s = 0; for (int i = 0; i < (int)n; i++) { s += xs[i]; } return s;}
int c_fill(const int*restrict xs,const int*restrict ys,int*restrict out,size_t n){for (UInteger i = 0; i < n; i++) { out[i] = 7; } return 0;}
int c_iota(const int*restrict xs,const int*restrict ys,int*restrict out,size_t n){for (UInteger i = 0; i < n; i++) { out[i] = (int)i; } return 0;}
int c_diffs(const int*restrict xs,const int*restrict ys,int*restrict out,size_t n){for (UInteger i = 1; i < n; i++) { out[i] = xs[i] - xs[i - 1]; } return 0;}
