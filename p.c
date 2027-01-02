#include <stdint.h>
typedef uint64_t U; typedef int64_t I;
#define N __attribute__((noinline))
#define T(c) if(__builtin_expect(c,0))__builtin_trap()
static inline int mul(int a,int b){int r;T(__builtin_mul_overflow(a,b,&r));return r;}
static inline int add(int a,int b){int r;T(__builtin_add_overflow(a,b,&r));return r;}
static inline int sub(int a,int b){int r;T(__builtin_sub_overflow(a,b,&r));return r;}
#define LOOP(...) int b=0,v=0;for(U i=0;i<n;i++){uint8_t c=s[i];if(c==','){if(v>b)b=v;v=0;}else{__VA_ARGS__}}return v>b?v:b;
N int p0(const uint8_t*s,U n){LOOP(v=v*10+c-48;)}
N int p1(const uint8_t*s,U n){LOOP(v=sub(add(mul(v,10),c),48);)}
// one question: is it below 2^27 either way?
N int p2(const uint8_t*s,U n){LOOP(if(__builtin_expect((uint32_t)v+(1u<<27)<(1u<<28),1))v=v*10+c-48;else v=sub(add(mul(v,10),c),48);)}
// in 64 bits: all three are within if these are
N int p3(const uint8_t*s,U n){LOOP(I m=(I)v*10,a=m+c,r=a-48;T(((m+2147483648)|(2147483647-a)|(r+2147483648))<0);v=(int)r;)}
// the digit first, c - 48 is never far from 0: two questions
N int p4(const uint8_t*s,U n){LOOP(I m=(I)v*10+c;T(m>2147483647);I r=m-48;T(r<-2147483648LL+255);v=(int)r;)}
