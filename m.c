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
// as it is: 64 bytes by eights in one question, then 32 at a time

// 33 to 64 bytes. as it is: 32 at a time, leaving at the first that differs, then the last 32
NI int o_now(P a,P b,U n){U k=0;while(n-k>32){unsigned m=s32(a+k,b+k);if(m)return at(a,b,k+__builtin_ctz(m));k+=32;}unsigned m=s32(a+n-32,b+n-32);return m?at(a,b,n-32+__builtin_ctz(m)):0;}
// both in one mask, the place without a jump
NI int o_both(P a,P b,U n){U m=s32(a,b)|(U)s32(a+n-32,b+n-32)<<32;if(!m)return 0;U r=__builtin_ctzll(m);r=r<32?r:r+n-64;return at(a,b,r);}
NI int o_bothy(P a,P b,U n){U m=d32(a,b)|(U)d32(a+n-32,b+n-32)<<32;if(!m)return 0;U r=__builtin_ctzll(m);r=r<32?r:r+n-64;return at(a,b,r);}
// and not even a jump on whether they differ
NI int o_none(P a,P b,U n){U m=d32(a,b)|(U)d32(a+n-32,b+n-32)<<32;U r=__builtin_ctzll(m|1ull<<63);r=r<32?r:r+n-64;int x=a[r],y=b[r];return(x>y)-(x<y);}
#ifdef __AVX512BW__
NI int o_mask(P a,P b,U n){__mmask64 k=_bzhi_u64(~0ull,n);U m=_mm512_mask_cmpneq_epi8_mask(k,_mm512_maskz_loadu_epi8(k,a),_mm512_maskz_loadu_epi8(k,b));if(!m)return 0;return at(a,b,__builtin_ctzll(m));}
#endif
IN int e_lib(P a,P b,U n){return memcmp(a,b,n)==0;} IN int o_lib(P a,P b,U n){int d=memcmp(a,b,n);return(d>0)-(d<0);}
#define LOOP(f) NI I r_##f(P a,U an,P b,U bn,const U*s,const U*l,U n){I t=0;for(U i=0;i<n;i++){U f0=s[i];if(f0>an||l[i]>an-f0||f0>bn||l[i]>bn-f0)__builtin_trap();if(__builtin_add_overflow(t,(I)f(a+f0,b+f0,l[i]),&t))__builtin_trap();}return t;}
#ifdef __AVX512BW__
#define O(X) X(o_lib) X(o_now) X(o_both) X(o_bothy) X(o_none) X(o_mask)
#else
#define O(X) X(o_lib) X(o_now) X(o_both) X(o_bothy) X(o_none)
#endif
O(LOOP)
#define NM(f) {#f,r_##f},
static uint8_t A[8192],B[8192];static U s[65536],l[65536];
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e6+t.tv_nsec/1e3;}
static int cmp(const void*a,const void*b){double x=*(double*)a,y=*(double*)b;return(x>y)-(x<y);}
typedef struct{const char*n;I(*f)(P,U,P,U,const U*,const U*,U);}F;
static void race(const char*what,F*v,int K){enum{R=81};static double t[8][R];for(int mixed=0;mixed<2;mixed++){U n=mixed?65536:8192;srand(7);for(U i=0;i<n;i++){s[i]=mixed?rand()%7000:i%64;l[i]=33+rand()%32;}
 I want=v[0].f(A,8192,B,8192,s,l,n);for(int r=0;r<R;r++)for(int j=0;j<K;j++){int k=(j+r)%K;double x=now();I g=0;for(int q=0;q<(mixed?1:8);q++)g=v[k].f(A,8192,B,8192,s,l,n);t[k][r]=now()-x;if(g!=want){printf("WRONG %s\n",v[k].n);exit(1);}}
 printf("long %s %-5s",what,mixed?"mixed":"");for(int k=0;k<K;k++){qsort(t[k],R,8,cmp);printf(" %s %.2f",v[k].n,t[k][R/2]/t[0][R/2]);}puts("");}}
int main(void){for(int i=0;i<8192;i++)A[i]=B[i]='a'+rand()%26;for(int i=40;i<8192;i+=97)B[i]^=1;F o[]={O(NM)};race("order 33-64",o,sizeof o/sizeof*o);}
