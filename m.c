// 1000 bytes, the same or not, on the data of the race: why is Intel faster with memcmp?
#include <immintrin.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
typedef uint64_t U; typedef int64_t I; typedef const uint8_t* P;
#define IN static inline __attribute__((always_inline))
#define NI static __attribute__((noinline))
IN U l8(P a){U x;memcpy(&x,a,8);return x;}
IN __m128i v16(P a){return _mm_loadu_si128((void*)a);} IN __m256i v32(P a){return _mm256_loadu_si256((void*)a);}
IN unsigned d32(P a,P b){return ~(unsigned)_mm256_movemask_epi8(_mm256_cmpeq_epi8(v32(a),v32(b)));}
IN unsigned s32(P a,P b){return ~(_mm_movemask_epi8(_mm_cmpeq_epi8(v16(a),v16(b)))|_mm_movemask_epi8(_mm_cmpeq_epi8(v16(a+16),v16(b+16)))<<16);}
IN int at(P a,P b,U i){return a[i]<b[i]?-1:1;}

// as it is in Wyve: the first 128 in one question, then 64 at a time
NI int rest(P a,P b,U n){U k=0;while(n-k>64){if(d32(a+k,b+k)|d32(a+k+32,b+k+32))return 0;k+=64;}k=n-64;return (d32(a+k,b+k)|d32(a+k+32,b+k+32))==0;}
IN int q128(P a,P b,U n){int d=0;for(U i=0;i<128;i++)if(a[i]!=b[i])d=1;if(d)return 0;return rest(a+128,b+128,n-128);}
IN int q64(P a,P b,U n){int d=0;for(U i=0;i<64;i++)if(a[i]!=b[i])d=1;if(d)return 0;return rest(a+64,b+64,n-64);}
IN int q64q(P a,P b,U n){int d=0;for(U i=0;i<64;i++)if(a[i]!=b[i])d=1;if(d)return 0;d=0;for(U i=64;i<128;i++)if(a[i]!=b[i])d=1;if(d)return 0;return rest(a+128,b+128,n-128);}
IN int q32q(P a,P b,U n){for(U k=0;k<128;k+=32){int d=0;for(U i=0;i<32;i++)if(a[k+i]!=b[k+i])d=1;if(d)return 0;}return rest(a+128,b+128,n-128);}
// four vectors a round, a's in line with the cache
NI int four(P a,P b,U n){P e=a+n-128;I d=b-a;P p=(P)(((U)a+32)&~31ull);
 while(p<e){__m256i x=_mm256_or_si256(_mm256_xor_si256(v32(p),v32(p+d)),_mm256_xor_si256(v32(p+32),v32(p+32+d))),y=_mm256_or_si256(_mm256_xor_si256(v32(p+64),v32(p+64+d)),_mm256_xor_si256(v32(p+96),v32(p+96+d)));x=_mm256_or_si256(x,y);if(!_mm256_testz_si256(x,x))return 0;p+=128;}
 return (d32(e,e+d)|d32(e+32,e+32+d)|d32(e+64,e+64+d)|d32(e+96,e+96+d))==0;}
IN int q128f(P a,P b,U n){int d=0;for(U i=0;i<128;i++)if(a[i]!=b[i])d=1;if(d)return 0;return four(a+96,b+96,n-96);}
IN int q64f(P a,P b,U n){int d=0;for(U i=0;i<64;i++)if(a[i]!=b[i])d=1;if(d)return 0;return four(a+32,b+32,n-32);}
IN int q64qf(P a,P b,U n){int d=0;for(U i=0;i<64;i++)if(a[i]!=b[i])d=1;if(d)return 0;d=0;for(U i=64;i<128;i++)if(a[i]!=b[i])d=1;if(d)return 0;return four(a+96,b+96,n-96);}
IN int q32f(P a,P b,U n){for(U k=0;k<128;k+=32)if(d32(a+k,b+k))return 0;return four(a+96,b+96,n-96);}

// the same without lining up
NI int fouru(P a,P b,U n){U k=0,e=n-128;while(k<e){__m256i x=_mm256_or_si256(_mm256_xor_si256(v32(a+k),v32(b+k)),_mm256_xor_si256(v32(a+k+32),v32(b+k+32))),y=_mm256_or_si256(_mm256_xor_si256(v32(a+k+64),v32(b+k+64)),_mm256_xor_si256(v32(a+k+96),v32(b+k+96)));x=_mm256_or_si256(x,y);if(!_mm256_testz_si256(x,x))return 0;k+=128;}
 return (d32(a+e,b+e)|d32(a+e+32,b+e+32)|d32(a+e+64,b+e+64)|d32(a+e+96,b+e+96))==0;}
IN int q32u(P a,P b,U n){for(U k=0;k<128;k+=32)if(d32(a+k,b+k))return 0;return fouru(a+128,b+128,n-128);}
// what can be written in Wyve; n > 256
#define SRC(name,W) NI int src##W(P a,P b,U n){U k=0,e=n-W;while(k<e){int d=0;for(U i=0;i<W;i++)if(a[k+i]!=b[k+i])d=1;if(d)return 0;k+=W;}int d=0;for(U i=0;i<W;i++)if(a[e+i]!=b[e+i])d=1;return !d;}\
IN int name(P a,P b,U n){for(U k=0;k<128;k+=32){int d=0;for(U i=0;i<32;i++)if(a[k+i]!=b[k+i])d=1;if(d)return 0;}return src##W(a+128,b+128,n-128);}
SRC(s128,128) SRC(s64,64) SRC(s256,256)
IN int e_lib(P a,P b,U n){return memcmp(a,b,n)==0;} IN int o_lib(P a,P b,U n){int d=memcmp(a,b,n);return(d>0)-(d<0);}
#define LOOP(f) NI I r_##f(P a,U an,P b,U bn,const U*s,const U*l,U n){I t=0;for(U i=0;i<n;i++){U f0=s[i];if(f0>an||l[i]>an-f0||f0>bn||l[i]>bn-f0)__builtin_trap();if(__builtin_add_overflow(t,(I)f(a+f0,b+f0,l[i]),&t))__builtin_trap();}return t;}
#define E(X) X(e_lib) X(q128) X(q32f) X(q32u) X(s128) X(s64) X(s256)
E(LOOP)
#define NM(f) {#f,r_##f},
static uint8_t A[8192],B[8192];static U s[65536],l[65536];
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e6+t.tv_nsec/1e3;}
static int cmp(const void*a,const void*b){double x=*(double*)a,y=*(double*)b;return(x>y)-(x<y);}
typedef struct{const char*n;I(*f)(P,U,P,U,const U*,const U*,U);}F;
static void race(const char*what,F*v,int K){enum{R=81};static double t[16][R];for(int mixed=0;mixed<2;mixed++){U n=mixed?65536:8192;srand(7);for(U i=0;i<n;i++){s[i]=mixed?rand()%7000:i%64;l[i]=1000;}
 I want=v[0].f(A,8192,B,8192,s,l,n);for(int r=0;r<R;r++)for(int j=0;j<K;j++){int k=(j+r)%K;double x=now();I g=0;for(int q=0;q<(mixed?1:8);q++)g=v[k].f(A,8192,B,8192,s,l,n);t[k][r]=now()-x;if(g!=want){printf("WRONG %s\n",v[k].n);exit(1);}}
 printf("long %s %-5s",what,mixed?"mixed":"");for(int k=0;k<K;k++){qsort(t[k],R,8,cmp);printf(" %s %.2f",v[k].n,t[k][R/2]/t[0][R/2]);}puts("");}}
int main(void){for(int i=0;i<8192;i++)A[i]=B[i]='a'+rand()%26;for(int i=40;i<8192;i+=97)B[i]^=1;F e[]={E(NM)};race("equal",e,sizeof e/sizeof*e);for(int i=0;i<8192;i++)B[i]=A[i];race("same",e,sizeof e/sizeof*e);}
