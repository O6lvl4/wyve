#include "f.h"
#include "tab.h"
#define SH 6755399441186688.0
static inline double half0(double a,double s){double q=fma(a,0x1.71547652b82fep7,SH),n=q-SH;uint64_t b=U(q);double d=fma(-n,0x1.62e42fefa39efp-8,a)-n*0x1.abc9e3b39803fp-63,w=d*d;
 double p=fma(w,fma(fma(0x1.111115c2f8786p-7,d,0x1.55555acf8df9ap-5),w,fma(0x1.5555555555494p-3,d,0x1.fffffffffff57p-2)),TR[b&127]+d);
 double v=B((((b>>7)<<52)-0x10000000000000ull)+TP[b&127]),t=v*p,g=v+t,l=(v-g)+t,i=s*0.25/g,sum=g+i;return sum+(((g-sum)+i)+l);}
static inline double half1(double a,double s){double q=fma(a,0x1.71547652b82fep7,SH),n=q-SH;uint64_t b=U(q),c=0x867000000003ff00ull-b;double d=fma(-n,0x1.62e42fefa39efp-8,a)-n*0x1.abc9e3b39803fp-63,w=d*d;
 double v=B((((b>>7)<<52)-0x10000000000000ull)+TP[b&127]),u=s*B((((c>>7)<<52)-0x10000000000000ull)+TP[c&127]);
 double g=v+u,l=(v-g)+u,o=v-u;
 double e=w*fma(0x1.55555acf8df9ap-5,w,0x1.fffffffffff57p-2),r=fma(d*w,fma(0x1.111115c2f8786p-7,w,0x1.5555555555494p-3),d);
 l=fma(v,TR[b&127],l)+u*TR[c&127];
 return g+(fma(g,e,l)+o*r);}
static inline double co0(double x){double a=fabs(x);return a<=700.0?half0(a,1.0):cosh(x);}
static inline double co1(double x){double a=fabs(x);return a<=700.0?half1(a,1.0):cosh(x);}
#define SM(z) fma(fma(fma(fma(fma(fma(fma(fma(0x1.2f49b46814157p-57,z,0x1.952c77030ad4ap-49),z,0x1.ae7f3e733b81fp-41),z,0x1.6124613a86d09p-33),z,0x1.ae64567f544e4p-26),z,0x1.71de3a556c734p-19),z,0x1.a01a01a01a01ap-13),z,0x1.1111111111111p-7),z,0x1.5555555555555p-3)
static inline double si0(double x){double a=fabs(x);if(a<1.0){double z=x*x;return fma(x*z,SM(z),x);}return a<=700.0?copysign(half0(a,-1.0),x):sinh(x);}
static inline double si1(double x){double a=fabs(x);if(a<1.0){double z=x*x;return fma(x*z,SM(z),x);}return a<=700.0?copysign(half1(a,-1.0),x):sinh(x);}
