// The order of two strings of one length: one way for 8 to 32 bytes, on the data of the race.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <immintrin.h>
typedef uint64_t U; typedef int64_t I; typedef const uint8_t* P;
#define IN static inline __attribute__((always_inline))
IN U l8(P a){U x;memcpy(&x,a,8);return x;} IN U l4(P a){uint32_t x;memcpy(&x,a,4);return __builtin_bswap32(x);}
#define SW __builtin_bswap64
IN int say(U a,U b){if(a!=b)return a<b?-1:1;return 0;}
IN int low(P a,P b,U n){if(n>=4){U x=l4(a+n-4),y=l4(b+n-4),x0=l4(a),y0=l4(b);if(x0!=y0){x=x0;y=y0;}return say(x,y);}for(U i=0;i<n;i++)if(a[i]!=b[i])return a[i]<b[i]?-1:1;return 0;}
IN unsigned m16(P a,P b){return _mm_movemask_epi8(_mm_cmpeq_epi8(_mm_loadu_si128((void*)a),_mm_loadu_si128((void*)b)))^0xffff;}
IN int at(P a,P b,U i){return a[i]<b[i]?-1:1;}
static __attribute__((noinline)) int far_(P a,P b,U n){U k=0;while(n-k>32){unsigned m=m16(a+k,b+k)|m16(a+k+16,b+k+16)<<16;if(m)return at(a,b,k+__builtin_ctz(m));k+=32;}k=n-32;unsigned m=m16(a+k,b+k)|m16(a+k+16,b+k+16)<<16;if(m)return at(a,b,k+__builtin_ctz(m));return 0;}
IN int two(P a,P b,U n){U x=l8(a+n-8),y=l8(b+n-8),x0=l8(a),y0=l8(b);if(x0!=y0){x=x0;y=y0;}return say(SW(x),SW(y));}
IN int now_(P a,P b,U n){if(n>16){if(n>32)return far_(a,b,n);unsigned m=m16(a,b);if(m)return at(a,b,__builtin_ctz(m));m=m16(a+n-16,b+n-16);if(m)return at(a,b,n-16+__builtin_ctz(m));return 0;}if(n>=8)return two(a,b,n);return low(a,b,n);}
// four numbers, the first pair that differs
IN int four(P a,P b,U n){if(n>32)return far_(a,b,n);if(n<8)return low(a,b,n);U l=n-8,k=l<8?8:l;U x=l8(a+l),y=l8(b+l),x2=l8(a+k-8),y2=l8(b+k-8),x1=l8(a+n-k),y1=l8(b+n-k),x0=l8(a),y0=l8(b);
 // where k - 8 is, all before it lies in the first two
 if(x2!=y2){x=x2;y=y2;}if(x1!=y1){x=x1;y=y1;}if(x0!=y0){x=x0;y=y0;}return say(SW(x),SW(y));}
// the same, and only whether they differ decides by a jump
IN int four_j(P a,P b,U n){if(n>32)return far_(a,b,n);if(n<8)return low(a,b,n);U l=n-8,k=l<8?8:l;U x=l8(a+l),y=l8(b+l),x2=l8(a+k-8),y2=l8(b+k-8),x1=l8(a+n-k),y1=l8(b+n-k),x0=l8(a),y0=l8(b);
 if(((x^y)|(x1^y1)|(x2^y2)|(x0^y0))==0)return 0;if(x2!=y2){x=x2;y=y2;}if(x1!=y1){x=x1;y=y1;}if(x0!=y0){x=x0;y=y0;}return SW(x)<SW(y)?-1:1;}
// 16 to 32 by two vectors into one mask
IN int mask32(P a,P b,U n){if(n>32)return far_(a,b,n);if(n<16){if(n>=8)return two(a,b,n);return low(a,b,n);}U m=m16(a,b)|(U)m16(a+n-16,b+n-16)<<16;if(!m)return 0;U r=__builtin_ctzll(m);r=r<16?r:r+n-32;return at(a,b,r);}
// eight at four places in two vectors
IN int vec(P a,P b,U n){if(n>32)return far_(a,b,n);if(n<8)return low(a,b,n);U l=n-8,k=l<8?8:l;__m128i x=_mm_castpd_si128(_mm_loadh_pd(_mm_load_sd((void*)a),(void*)(a+n-k))),y=_mm_castpd_si128(_mm_loadh_pd(_mm_load_sd((void*)b),(void*)(b+n-k)));
 __m128i u=_mm_castpd_si128(_mm_loadh_pd(_mm_load_sd((void*)(a+k-8)),(void*)(a+l))),v=_mm_castpd_si128(_mm_loadh_pd(_mm_load_sd((void*)(b+k-8)),(void*)(b+l)));
 unsigned m=(_mm_movemask_epi8(_mm_cmpeq_epi8(x,y))|_mm_movemask_epi8(_mm_cmpeq_epi8(u,v))<<16)^0xffffffffu;if(!m)return 0;unsigned r=__builtin_ctz(m);U o[4]={0,n-k,k-8,l};return at(a,b,o[r>>3]+(r&7));}
IN int lib(P a,P b,U n){int d=memcmp(a,b,n);return(d>0)-(d<0);}
#define LOOP(f) static __attribute__((noinline)) I r_##f(P a,U an,P b,U bn,const U*s,const U*l,U n){I t=0;for(U i=0;i<n;i++){U f0=s[i];if(f0>an||l[i]>an-f0||f0>bn||l[i]>bn-f0)__builtin_trap();if(__builtin_add_overflow(t,(I)f(a+f0,b+f0,l[i]),&t))__builtin_trap();}return t;}
#define V(X) X(lib) X(now_) X(four) X(four_j) X(mask32) X(vec)
V(LOOP)
static uint8_t A[8192],B[8192];static U s[65536],l[65536];
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e6+t.tv_nsec/1e3;}
static int cmp(const void*a,const void*b){double x=*(double*)a,y=*(double*)b;return(x>y)-(x<y);}
#define NM(f) {#f,r_##f},
int main(void){struct{const char*n;I(*f)(P,U,P,U,const U*,const U*,U);}v[]={V(NM)};enum{K=sizeof v/sizeof*v,R=81};static const int sp[][2]={{4,7},{8,16},{17,32},{4,32}};
 for(int i=0;i<8192;i++)A[i]=B[i]='a'+rand()%26;for(int i=40;i<8192;i+=97)B[i]^=1;
 for(int c=0;c<8;c++){int mixed=c>3,lo=sp[c%4][0],hi=sp[c%4][1];U n=mixed?65536:8192;srand(7);for(U i=0;i<n;i++){s[i]=mixed?rand()%7000:i%64;l[i]=lo+rand()%(hi-lo+1);}
 static double t[K][R];I want=r_lib(A,8192,B,8192,s,l,n);for(int r=0;r<R;r++)for(int j=0;j<K;j++){int k=(j+r)%K;double x=now();I g=0;for(int q=0;q<(mixed?1:8);q++)g=v[k].f(A,8192,B,8192,s,l,n);t[k][r]=now()-x;if(g!=want){printf("WRONG %s\n",v[k].n);return 1;}}
 printf("order %2d-%-2d %-6s",lo,hi,mixed?"mixed":"");for(int k=0;k<K;k++){qsort(t[k],R,8,cmp);printf(" %s %.2f",v[k].n,t[k][R/2]/t[0][R/2]);}puts("");}
 // every length and place
 long pairs=0;for(U n=0;n<=70;n++)for(U i=0;i<=n;i++)for(int up=0;up<2;up++){uint8_t x[80],y[80];for(U j=0;j<n;j++)x[j]=y[j]=rand();if(i<n){x[i]=up?200:3;y[i]=up?3:200;for(U j=i+1;j<n;j++)y[j]=rand();}int w=lib(x,y,n);if(now_(x,y,n)!=w||four(x,y,n)!=w||four_j(x,y,n)!=w||mask32(x,y,n)!=w||vec(x,y,n)!=w){printf("WRONG %lu %lu\n",n,i);return 1;}pairs++;}printf("order: %ld pairs right\n",pairs);}
