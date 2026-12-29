#include <immintrin.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
typedef uint64_t U; typedef uint8_t B;
#define NI __attribute__((noinline))
#define IN static inline __attribute__((always_inline))
IN __m256i L(const B*p){return _mm256_loadu_si256((const __m256i*)p);}
IN __m256i X(const B*a,const B*b){return _mm256_xor_si256(L(a),L(b));}
IN int four(const B*a,const B*b){__m256i d=_mm256_or_si256(_mm256_or_si256(X(a,b),X(a+32,b+32)),_mm256_or_si256(X(a+64,b+64),X(a+96,b+96)));return _mm256_testz_si256(d,d);}
#ifdef __AVX512BW__
IN int two(const B*a,const B*b){__m512i d=_mm512_ternarylogic_epi64(_mm512_xor_si512(_mm512_loadu_si512(a),_mm512_loadu_si512(b)),_mm512_loadu_si512(a+64),_mm512_loadu_si512(b+64),0xF6);return _mm512_test_epi64_mask(d,d)==0;}
#else
#define two four
#endif
IN int memcmp_64(const B*a,const B*b){ __m256i d=_mm256_or_si256(X(a,b),X(a+32,b+32)); return !_mm256_testz_si256(d,d);}
// as today: a function of its own, asks the size again, 32 bytes once more
NI int rest_now(const B*a,const B*b,U n){
  if(n<160) return memcmp(a,b,n)==0;
  __m256i d=X(a,b); if(!_mm256_testz_si256(d,d)) return 0;
  U i=32-((U)a&31); for(;i<n-128;i+=128) if(!four(a+i,b+i)) return 0;
  return four(a+n-128,b+n-128);}
IN int now_(const B*a,const B*b,U n){ if(!two(a,b)) return 0; if(n<=256) return two(a+n-128,b+n-128); return rest_now(a+96,b+96,n-96);}
// straight on from the last place in line with the cache that has been compared
#define REST(name,Q,line,attr) attr int name(const B*a,const B*b,U n){ U i=128-((U)a&(line-1)); do { if(!Q(a+i,b+i)) return 0; i+=128; } while(i<n-128); return Q(a+n-128,b+n-128);}
REST(on32,four,32,NI) REST(on64,two,64,NI) REST(in32,four,32,IN) REST(in64,two,64,IN) REST(l64,four,64,NI)
// as today with vectors of 64
NI int rest_wide(const B*a,const B*b,U n){
  if(n<160) return memcmp(a,b,n)==0;
  if(memcmp_64(a,b)) return 0;
  U i=64-((U)a&63); for(;i<n-128;i+=128) if(!two(a+i,b+i)) return 0;
  return two(a+n-128,b+n-128);}
IN int nowwide_(const B*a,const B*b,U n){ if(!two(a,b)) return 0; if(n<=256) return two(a+n-128,b+n-128); return rest_wide(a+96,b+96,n-96);}
// one look at 64 more first, in place: the loop starts later
IN int more64_(const B*a,const B*b,U n){ if(!two(a,b)) return 0; if(n<=256) return two(a+n-128,b+n-128);
  if(memcmp_64(a+128,b+128)) return 0;
  for(U i=192-((U)a&63);i<n-128;i+=128) if(!two(a+i,b+i)) return 0; return two(a+n-128,b+n-128);}
// the first loop round not in line
IN int unlined_(const B*a,const B*b,U n){ if(!two(a,b)) return 0; if(n<=256) return two(a+n-128,b+n-128);
  U i=128; do { if(!two(a+i,b+i)) return 0; i+=128; } while(i<n-128); return two(a+n-128,b+n-128);}
// how often it goes round depends on the length alone; the last look takes one vector more
IN int even32_(const B*a,const B*b,U n){ if(!two(a,b)) return 0; if(n<=256) return two(a+n-128,b+n-128);
  U i=128-((U)a&31),k=(n-257+127)/128; for(;k;k--){ if(!four(a+i,b+i)) return 0; i+=128; }
  a+=n-160;b+=n-160; __m256i d=_mm256_or_si256(_mm256_or_si256(_mm256_or_si256(X(a,b),X(a+32,b+32)),_mm256_or_si256(X(a+64,b+64),X(a+96,b+96))),X(a+128,b+128)); return _mm256_testz_si256(d,d);}
#ifdef __AVX512BW__
IN int even64_(const B*a,const B*b,U n){ if(!two(a,b)) return 0; if(n<=256) return two(a+n-128,b+n-128);
  U i=128-((U)a&63),k=(n-257+127)/128; for(;k;k--){ if(!two(a+i,b+i)) return 0; i+=128; }
  a+=n-192;b+=n-192; __m512i d=_mm512_ternarylogic_epi64(_mm512_xor_si512(_mm512_loadu_si512(a),_mm512_loadu_si512(b)),_mm512_loadu_si512(a+64),_mm512_loadu_si512(b+64),0xF6);
  d=_mm512_ternarylogic_epi64(d,_mm512_loadu_si512(a+128),_mm512_loadu_si512(b+128),0xF6); return _mm512_test_epi64_mask(d,d)==0;}
#else
#define even64_ even32_
#endif
#define WAY(w,r) IN int w##_(const B*a,const B*b,U n){ if(!two(a,b)) return 0; if(n<=256) return two(a+n-128,b+n-128); return r(a,b,n);}
WAY(out32,on32) WAY(out64,on64) WAY(put32,in32) WAY(put64,in64) WAY(line64,l64)
IN int c_(const B*a,const B*b,U n){return memcmp(a,b,n)==0;}
#define RUN(w) NI U r_##w(const B*a,const B*b,const U*s,const U*l,U n){U r=0;for(U i=0;i<n;i++) r+=w##_(a+s[i],b+s[i],l[i]);return r;}
#define ALL(F) F(c) F(now) F(put32) F(put64) F(nowwide) F(even32) F(even64)
ALL(RUN)
typedef U(*W)(const B*,const B*,const U*,const U*,U);
#define P(w) r_##w,
#define N(w) #w,
static W ws[]={ALL(P)}; static const char*ns[]={ALL(N)};
enum{K=7,CNT=100};
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
static B a_[8192+64],b_[8192+64];
int main(void){
  B*a=(B*)(((U)a_+63)&~63ull),*b=(B*)(((U)b_+63)&~63ull); srand(1);
  for(int i=0;i<8192;i++) a[i]=b[i]='a'+rand()%26;
  // every way finds every difference
  for(U n=129;n<700;n+=7) for(U at=0;at<n;at++) for(int k=0;k<K;k++){ U s=(n*5+at)%64,l=n; b[s+at]^=1; if(ws[k](a,b,&s,&l,1)!=0){printf("WRONG %s n=%lu at=%lu\n",ns[k],n,at);return 1;} b[s+at]^=1; if(ws[k](a,b,&s,&l,1)!=1){printf("WRONG same %s\n",ns[k]);return 1;} }
  struct{const char*n;U lo,hi;int self;}cs[]={{"1000 itself",1000,1000,1},{"1000 a copy",1000,1000,0},{"300-1000 itself",300,1000,1},{"300-1000 copy",300,1000,0},{"257-400 itself",257,400,1},{"900 itself",900,900,1},{"1050 itself",1050,1050,1},{"2000 itself",2000,2000,1}};
  printf("equal: %-15s","ns");for(int k=0;k<K;k++)printf("%9s",ns[k]);puts("");
  for(int c=0;c<8;c++){ U s[CNT],l[CNT]; srand(7); for(int i=0;i<CNT;i++){s[i]=rand()%6000;l[i]=cs[c].lo+rand()%(cs[c].hi-cs[c].lo+1);}
    double best[K]; for(int k=0;k<K;k++)best[k]=1e18; volatile U sink=0;
    for(int r=0;r<400;r++)for(int k=0;k<K;k++){double t=now();for(int j=0;j<20;j++)sink+=ws[k](a,cs[c].self?a:b,s,l,CNT);t=(now()-t)/20/CNT;if(t<best[k])best[k]=t;}
    printf("equal: %-16s",cs[c].n);for(int k=0;k<K;k++)printf("%8.2f ",best[k]);printf(" |");for(int k=1;k<K;k++)printf(" %.2f",best[k]/best[0]);puts("");}
}
