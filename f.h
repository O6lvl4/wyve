#include <math.h>
#include <stdint.h>
#include <string.h>
static inline double B(uint64_t b){double d;memcpy(&d,&b,8);return d;}
static inline uint64_t U(double d){uint64_t b;memcpy(&b,&d,8);return b;}
static inline double hyp0(double x,double y){double p=fabs(x),q=fabs(y),m=p>q?p:q,n=p>q?q:p;if(!(m<0x1p500)||!(n>0x1p-400))return hypot(x,y);
 double v=m*m,h=sqrt(fma(n,n,v)),u=h*h,e=fma(-n,n,u-v)+(fma(h,h,-u)-fma(m,m,-v));return fma(-e,B(0x7FCE6238502484BAull-U(h)),h);}
static inline double hyp1(double x,double y){double p=fabs(x),q=fabs(y),m=p>q?p:q,n=p>q?q:p;if(!(m<0x1p500)||!(n>0x1p-400))return hypot(x,y);
 double t=n+n;int c=t>=m;double f=c?t:m,g=c?m-n:n;return sqrt(fma(f,m,g*g));}
static inline double hyp2(double x,double y){double p=fabs(x),q=fabs(y),m=p>q?p:q,n=p>q?q:p;if(!(m<0x1p500)||!(n>0x1p-400))return hypot(x,y);
 double t=n+n,o=m-n,f=t>m?t:m,g=o<n?o:n;return sqrt(fma(f,m,g*g));}
static inline double arc(double z){double p=z*fma(fma(fma(fma(fma(0x1.23de10dfdf709p-15,z,0x1.9efe07501b288p-11),z,-0x1.48228b5688f3bp-5),z,0x1.9c1550e884455p-3),z,-0x1.4d61203eb6f7dp-2),z,0x1.5555555555555p-3);
 return p/fma(fma(fma(fma(0x1.3b8c5b12e9282p-4,z,-0x1.6066c1b8d0159p-1),z,0x1.02ae59c598ac8p+1),z,-0x1.33a271c8a2d4bp+1),z,1.0);}
static inline double as0(double x){double a=fabs(x);if(a<0.5)return fma(x,arc(x*x),x);if(!(a<=1.0))return NAN;double z=(1.0-a)*0.5,s=sqrt(z),r=arc(z),f=B(U(s)&0xFFFFFFFF00000000ull);
 double c=s>0.0?fma(-f,f,z)/(s+f):0.0,p=2.0*s*r-(0x1.1a62633145c07p-54-2.0*c),q=0x1.921fb54442d18p-1-2.0*f;return copysign(0x1.921fb54442d18p-1-(p-q),x);}
// what the root is off by, by an eighth of itself at most: 2c = (z - s s) / s
static inline double as1(double x){double a=fabs(x);if(a<0.5)return fma(x,arc(x*x),x);if(!(a<=1.0))return NAN;double z=(1.0-a)*0.5,s=sqrt(z),r=arc(z),t=s+s;
 double c=fma(-s,s,z)*B(0x7FDE6238502484BAull-U(s)),d=0x1.921fb54442d18p0-t,l=(0x1.921fb54442d18p0-d)-t;
 return copysign(d+((l+0x1.1a62633145c07p-54)-fma(t,r,c)),x);}
