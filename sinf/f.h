#include <math.h>
#include <stdint.h>
#include <string.h>
static inline uint64_t B(double x){uint64_t u;memcpy(&u,&x,8);return u;} static inline double D(uint64_t u){double x;memcpy(&x,&u,8);return x;}
static inline float old_(float x,uint64_t more){ double y=x; double m=fma(y,0x1.45f306dc9c883p-1,6755399441055744.0),n=m-6755399441055744.0,r=fma(-n,0x1.921fb54442d18p0,y),rest=r-n*0x1.1a62633145c07p-54; uint64_t q=B(m)+more;
 int odd=q&1,minus=(q>>1)&1; double z=r*r,w=z*z,s=fma(w,fma(z,0x1.6cd83982cc1dp-19,-0x1.a00f9d28ad11p-13),fma(z,0x1.11110895b61c5p-7,-0x1.5555554cb9315p-3)),c=fma(w,fma(z,-0x1.242abda3efc26p-22,0x1.a0111fb3cd921p-16),fma(z,-0x1.6c16b8981f9b3p-10,0x1.5555554f4da6p-5));
 double part=odd?c:s,first=odd?w:z*r,last=odd?fma(z,-0.5,1.0):rest; first=minus?-first:first; last=minus?-last:last; return (float)fma(first,part,last); }
#define POLY(M) int neg=(M); double z=r*r,w=z*z,a=neg?-r:r,l=neg?-rest:rest,t=z*a; double v=fma(t*w,fma(w,-0x1.9a68856b2c3ffp-26,fma(z,0x1.7170800b23819p-19,-0x1.a017d99f88699p-13)),fma(t,fma(z,0x1.11110c49fedbfp-7,-0x1.55555547695eep-3),l));
static inline float new_sin(float x){ double y=x; double m=fma(y,0x1.45f306dc9c883p-2,6755399441055744.0),n=m-6755399441055744.0,r=fma(-n,0x1.921fb54442d18p1,y),rest=r-n*0x1.1a62633145c07p-53; POLY(B(m)&1) return (float)v; }
// a cosine is the sine a quarter turn on: n + 1/2 half turns
static inline float new_cos(float x){ double y=fabs((double)x); double m=fma(y,0x1.45f306dc9c883p-2,-0.5)+6755399441055744.0,n=(m-6755399441055744.0)+0.5,r=fma(-n,0x1.921fb54442d18p1,y),rest=r-n*0x1.1a62633145c07p-53; POLY(!(B(m)&1)) return (float)v; }
