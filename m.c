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
NI int now_(P a,P b,U n){U t=0;for(int i=0;i<64;i+=8)t|=l8(a+i)^l8(b+i);if(t)return 0;a+=64;b+=64;n-=64;U k=0;while(n-k>32){if(s32(a+k,b+k))return 0;k+=32;}return s32(a+n-32,b+n-32)==0;}
// 32 at a time with one vector of 32
NI int y32(P a,P b,U n){U k=0;while(n-k>32){if(d32(a+k,b+k))return 0;k+=32;}return d32(a+n-32,b+n-32)==0;}
// a question for each of the first two
NI int y32x(P a,P b,U n){if(d32(a,b))return 0;if(d32(a+32,b+32))return 0;U k=64;while(n-k>64){__m256i x=_mm256_xor_si256(v32(a+k),v32(b+k)),y=_mm256_xor_si256(v32(a+k+32),v32(b+k+32));x=_mm256_or_si256(x,y);if(!_mm256_testz_si256(x,x))return 0;k+=64;}k=n-64;return (d32(a+k,b+k)|d32(a+k+32,b+k+32))==0;}
NI int o_now(P a,P b,U n){U k=0;while(n-k>32){unsigned m=s32(a+k,b+k);if(m)return at(a,b,k+__builtin_ctz(m));k+=32;}unsigned m=s32(a+n-32,b+n-32);return m?at(a,b,n-32+__builtin_ctz(m)):0;}
NI int o_y32(P a,P b,U n){U k=0;while(n-k>32){unsigned m=d32(a+k,b+k);if(m)return at(a,b,k+__builtin_ctz(m));k+=32;}unsigned m=d32(a+n-32,b+n-32);return m?at(a,b,n-32+__builtin_ctz(m)):0;}
IN __m256i x32(P a,P b){return _mm256_xor_si256(v32(a),v32(b));} IN __m256i o2(__m256i x,__m256i y){return _mm256_or_si256(x,y);} IN int nz(__m256i x){return !_mm256_testz_si256(x,x);}
IN __m256i x64(P a,P b){return o2(x32(a,b),x32(a+32,b+32));}
// 64 in one question, then 64 at a time
NI int p64(P a,P b,U n){U k=0;while(n-k>64){if(nz(x64(a+k,b+k)))return 0;k+=64;}return !nz(x64(a+n-64,b+n-64));}
// 128 in one question, then 128 at a time
NI int p128(P a,P b,U n){if(n<=128)return !nz(o2(x64(a,b),x64(a+n-64,b+n-64)));U k=0;while(n-k>128){if(nz(o2(x64(a+k,b+k),x64(a+k+64,b+k+64))))return 0;k+=128;}k=n-128;return !nz(o2(x64(a+k,b+k),x64(a+k+64,b+k+64)));}
// 64, then 128 at a time
NI int p64x(P a,P b,U n){if(nz(x64(a,b)))return 0;if(n<=128)return !nz(x64(a+n-64,b+n-64));U k=64;while(n-k>128){if(nz(o2(x64(a+k,b+k),x64(a+k+64,b+k+64))))return 0;k+=128;}k=n-128;return !nz(o2(x64(a+k,b+k),x64(a+k+64,b+k+64)));}
#ifdef __AVX512BW__
NI int z64(P a,P b,U n){U k=0;while(n-k>64){if(_mm512_cmpneq_epi8_mask(_mm512_loadu_si512(a+k),_mm512_loadu_si512(b+k)))return 0;k+=64;}return _mm512_cmpneq_epi8_mask(_mm512_loadu_si512(a+n-64),_mm512_loadu_si512(b+n-64))==0;}
NI int o_z64(P a,P b,U n){U k=0;while(n-k>64){U m=_mm512_cmpneq_epi8_mask(_mm512_loadu_si512(a+k),_mm512_loadu_si512(b+k));if(m)return at(a,b,k+__builtin_ctzll(m));k+=64;}U m=_mm512_cmpneq_epi8_mask(_mm512_loadu_si512(a+n-64),_mm512_loadu_si512(b+n-64));return m?at(a,b,n-64+__builtin_ctzll(m)):0;}
IN __m512i w64(P a,P b){return _mm512_xor_si512(_mm512_loadu_si512(a),_mm512_loadu_si512(b));}
NI int z128(P a,P b,U n){if(n<=128)return _mm512_test_epi8_mask(_mm512_or_si512(w64(a,b),w64(a+n-64,b+n-64)),_mm512_set1_epi8(-1))==0;U k=0;while(n-k>128){__m512i x=_mm512_or_si512(w64(a+k,b+k),w64(a+k+64,b+k+64));if(_mm512_test_epi8_mask(x,x))return 0;k+=128;}k=n-128;__m512i x=_mm512_or_si512(w64(a+k,b+k),w64(a+k+64,b+k+64));return _mm512_test_epi8_mask(x,x)==0;}
NI int k32(P a,P b,U n){U k=0;while(n-k>32){if(_mm256_cmpneq_epi8_mask(v32(a+k),v32(b+k)))return 0;k+=32;}return _mm256_cmpneq_epi8_mask(v32(a+n-32),v32(b+n-32))==0;}
NI int o_k32(P a,P b,U n){U k=0;while(n-k>32){unsigned m=_mm256_cmpneq_epi8_mask(v32(a+k),v32(b+k));if(m)return at(a,b,k+__builtin_ctz(m));k+=32;}unsigned m=_mm256_cmpneq_epi8_mask(v32(a+n-32),v32(b+n-32));return m?at(a,b,n-32+__builtin_ctz(m)):0;}
#else
#define z64 y32
#define k32 y32
#define o_z64 o_y32
#define o_k32 o_y32
#endif
#define PM static __attribute__((noinline,preserve_most))
NI int rest(P a,P b,U n){return memcmp(a,b,n)==0;}
#define FIRST(x) if(n>128){if(nz(o2(x64(a,b),x64(a+64,b+64))))return 0;return rest(a+128,b+128,n-128);}return !nz(o2(x64(a,b),x64(a+n-64,b+n-64)));
NI int f128(P a,P b,U n){FIRST()}
PM int m128(P a,P b,U n){FIRST()}
IN int i128(P a,P b,U n){FIRST()}
// 64 in one question, twice
#define TWICE if(nz(x64(a,b)))return 0;if(n<=128)return !nz(x64(a+n-64,b+n-64));if(nz(x64(a+64,b+64)))return 0;return rest(a+128,b+128,n-128);
PM int m64(P a,P b,U n){TWICE}
IN int i64_(P a,P b,U n){TWICE}
// 32 at a time, as memcmp does
PM int m32(P a,P b,U n){if(nz(x32(a,b)))return 0;if(nz(x32(a+32,b+32)))return 0;if(n<=128)return !nz(x64(a+n-64,b+n-64));if(nz(x64(a+64,b+64)))return 0;return rest(a+128,b+128,n-128);}
IN int e_lib(P a,P b,U n){return memcmp(a,b,n)==0;} IN int o_lib(P a,P b,U n){int d=memcmp(a,b,n);return(d>0)-(d<0);}
#define LOOP(f) NI I r_##f(P a,U an,P b,U bn,const U*s,const U*l,U n){I t=0;for(U i=0;i<n;i++){U f0=s[i];if(f0>an||l[i]>an-f0||f0>bn||l[i]>bn-f0)__builtin_trap();if(__builtin_add_overflow(t,(I)f(a+f0,b+f0,l[i]),&t))__builtin_trap();}return t;}
#define RUST(f) NI I r_rs_##f(P a,U an,P b,U bn,const U*s,const U*l,U n){I t=0;for(U i=0;i<n;i++){U f0=s[i];if(f0>8192||l[i]>8192-f0)__builtin_trap();t+=f(a+f0,b+f0,l[i]);}return t;}
RUST(e_lib)

#define E(X) X(e_lib) X(now_) X(f128) X(m128) X(i128) X(m64) X(i64_) X(m32)
#define O(X) X(o_lib) X(o_now) X(o_y32) X(o_k32) X(o_z64)
#ifndef __AVX512BW__
#undef E
#undef O
#define E(X) X(e_lib) X(now_) X(f128) X(m128) X(i128) X(m64) X(i64_) X(m32)
#define O(X) X(o_lib) X(o_now) X(o_y32)
#endif
E(LOOP)
#define NM(f) {#f,r_##f},
static uint8_t A[8192],B[8192];static U s[65536],l[65536];
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e6+t.tv_nsec/1e3;}
static int cmp(const void*a,const void*b){double x=*(double*)a,y=*(double*)b;return(x>y)-(x<y);}
typedef struct{const char*n;I(*f)(P,U,P,U,const U*,const U*,U);}F;
static void race(const char*what,F*v,int K){enum{R=81};static double t[12][R];for(int mixed=0;mixed<2;mixed++){U n=mixed?65536:8192;srand(7);for(U i=0;i<n;i++){s[i]=mixed?rand()%7000:i%64;l[i]=1000;}
 I want=v[0].f(A,8192,B,8192,s,l,n);for(int r=0;r<R;r++)for(int j=0;j<K;j++){int k=(j+r)%K;double x=now();I g=0;for(int q=0;q<(mixed?1:8);q++)g=v[k].f(A,8192,B,8192,s,l,n);t[k][r]=now()-x;if(g!=want){printf("WRONG %s\n",v[k].n);exit(1);}}
 printf("long %s %-5s",what,mixed?"mixed":"");for(int k=0;k<K;k++){qsort(t[k],R,8,cmp);printf(" %s %.2f",v[k].n,t[k][R/2]/t[0][R/2]);}puts("");}}
int main(void){for(int i=0;i<8192;i++)A[i]=B[i]='a'+rand()%26;for(int i=40;i<8192;i+=97)B[i]^=1;F e[]={{"rust",r_rs_e_lib},E(NM)};race("equal",e,sizeof e/sizeof*e);}
