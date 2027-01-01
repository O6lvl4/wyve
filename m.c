#include <immintrin.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
typedef uint64_t U; typedef const char*S;
#define P (S a,U la,S b,U lb,const U*st,const U*le,U n)
U Race_equal_and_starts_lengths_count_ P; 
static inline U r8(S p){U v;memcpy(&v,p,8);return v;} static inline uint32_t r4(S p){uint32_t v;memcpy(&v,p,4);return v;}
#define LOOP(NAME,BODY) __attribute__((noinline)) U NAME P { U same=0; for(U i=0;i<n;i++){ U f=st[i],l=le[i]; if(f>la||l>la-f||f>lb||l>lb-f) abort(); S x=a+f,y=b+f; int e; BODY; same+=e; } return same; }
static inline __m128i r16(S p){return _mm_loadu_si128((const __m128i*)p);}
#define SMALL if(l>=8) e=((r8(x)^r8(y))|(r8(x+l-8)^r8(y+l-8)))==0; else if(l>=4) e=((r4(x)^r4(y))|(r4(x+l-4)^r4(y+l-4)))==0; else e=memcmp(x,y,l)==0
LOOP(two16, if(l>32) e=memcmp(x,y,l)==0; else if(l>=16){ __m128i d=_mm_or_si128(_mm_xor_si128(r16(x),r16(y)),_mm_xor_si128(r16(x+l-16),r16(y+l-16))); e=_mm_testz_si128(d,d); } else SMALL)
LOOP(eightfirst, if(l<=16&&l>=8) e=((r8(x)^r8(y))|(r8(x+l-8)^r8(y+l-8)))==0; else if(l>32) e=memcmp(x,y,l)==0; else if(l>=16){ __m128i d=_mm_or_si128(_mm_xor_si128(r16(x),r16(y)),_mm_xor_si128(r16(x+l-16),r16(y+l-16))); e=_mm_testz_si128(d,d); } else SMALL)
LOOP(libc, e=memcmp(x,y,l)==0)
U b_equal P;
U wy P { return Race_equal_and_starts_lengths_count_(a,la,b,lb,st,le,n); }
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
int main(void){ enum{N=4096,L=1<<16}; static char a[L+64],b[L+64]; static U st[N],le[N]; srand(5); for(int i=0;i<L;i++) a[i]=b[i]=97+rand()%4; for(int i=0;i<L;i+=40) b[i+rand()%40]^=(rand()&1);
 U(*f[]) P={wy,two16,eightfirst,libc,b_equal}; const char*w[]={"wyve","two16","eightfirst","libc","blood"}; int lo[]={8,17,4,8},hi[]={16,32,32,16};
 for(int k=0;k<4;k++){ for(int i=0;i<N;i++){ le[i]=lo[k]+rand()%(hi[k]-lo[k]+1); if(k==3) le[i]=12; st[i]=rand()%(L-64);} printf("row %d-%d%s:",lo[k],hi[k],k==3?" all 12":""); U r0=0; for(int g=0;g<5;g++){ double best=1e18; U r=0; for(int z=0;z<200;z++){ double t=now(); r=f[g](a,L,b,L,st,le,N); t=(now()-t)/N; if(t<best)best=t; } if(!g)r0=r; printf(" %s %.2f%s",w[g],best,r==r0?"":" WRONG"); } printf("\n"); } }
