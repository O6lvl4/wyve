#include <stdint.h>
#include <string.h>
typedef uint64_t U; typedef double D;
static inline D asked(U i){ return (D)i; }
static inline D magic(U i){ U b=i|0x4330000000000000ull; D d; memcpy(&d,&b,8); return d-4503599627370496.0; }
static inline D narrow(U i){ return (D)(int32_t)i; }
#define N __attribute__((noinline))
#define STORE(W,I) N void scale_##W(const D*restrict x,D*restrict y,U n){ for(U i=0;i<n;i++) y[i]=x[i]*I(i); } \
 N void wave_##W(const D*restrict x,D*restrict y,U n){ for(U i=0;i<n;i++) y[i]=x[i]+0.5*I(i)*I(i); } \
 N void over_##W(const D*restrict x,D*restrict y,U n){ for(U i=0;i<n;i++) y[i]=x[i]/(I(i)+1.0); }
STORE(now,asked) STORE(magic,magic) STORE(narrow,narrow)
#define SUM(W,I,E) N D W(const D*restrict x,D*restrict y,U n){ D l[64]={0}; U at=0; while(n-at>=64){ D b=(D)at; (void)b; for(U j=0;j<64;j++){ D d=I; l[j]+=E; } at+=64; } \
 for(U h=32;h>0;h/=2) for(U j=0;j<h;j++) l[j]+=l[j+h]; D s=l[0]; for(;at<n;at++){ D d=(D)at; U j=0; s+=x[at]*0+E*0; } return s; }
#define S3(W,I) SUM(dot_##W,I,x[at+j]*d) SUM(norm_##W,I,x[at+j]/((3.0+d)*(4.0+d)*0.5+4.0)) SUM(harm_##W,I,1.0/(d+1.0))
S3(now,asked(at+j)) S3(magic,magic(at+j)) S3(split,b+(D)(int32_t)j)
