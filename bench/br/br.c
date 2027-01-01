// One side of an `if` has a check that is never true. With a jump on the data, or with both sides worked out and one taken; the check is there in both.
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec+t.tv_nsec*1e-9;}
#define LIM (1l<<48)
#define N 200000
static unsigned char xs[N];
// the value goes from step to step, as in collatz
__attribute__((noinline)) long jump_chain(const unsigned char*x,long n){long s=12345;for(long i=0;i<n;i++){if(__builtin_expect_with_probability(x[i]&1,1,0.5)){if(s>=LIM)__builtin_trap();s=s*3+1;__asm__ volatile("");}else{s=(s>>2)+7;__asm__ volatile("");}}return s;}
__attribute__((noinline)) long both_chain(const unsigned char*x,long n){long s=12345;for(long i=0;i<n;i++){long o=x[i]&1;if(__builtin_expect((s&-o)>=LIM,0))__builtin_trap();long a=s*3+1,b=(s>>2)+7;s=__builtin_unpredictable(o)?a:b;}return s;}
// the value does not: each is added to a sum
__attribute__((noinline)) long jump_sum(const unsigned char*x,long n){long s=0;for(long i=0;i<n;i++){long v=x[i]*1000l+i;if(__builtin_expect_with_probability(x[i]&1,1,0.5)){if(v>=LIM)__builtin_trap();s+=v*3+1;__asm__ volatile("");}else{s+=v>>1;__asm__ volatile("");}}return s;}
__attribute__((noinline)) long both_sum(const unsigned char*x,long n){long s=0;for(long i=0;i<n;i++){long v=x[i]*1000l+i,o=x[i]&1;if(__builtin_expect((v&-o)>=LIM,0))__builtin_trap();long a=v*3+1,b=v>>1;s+=__builtin_unpredictable(o)?a:b;__asm__ volatile("");}return s;}
__attribute__((noinline)) long cz_jump(long n){long t=0;while(n!=1){if(n&1){if(n>=LIM)__builtin_trap();n=n*3+1;__asm__ volatile("");}else{n>>=1;__asm__ volatile("");}t++;}return t;}
__attribute__((noinline)) long cz_both(long n){long t=0;while(n!=1){long o=n&1;if(__builtin_expect((n&-o)>=LIM,0))__builtin_trap();long a=n*3+1,b=n>>1;n=__builtin_unpredictable(o)?a:b;t++;}return t;}
static double best(long(*f)(const unsigned char*,long),long*r){double b=1e9;for(int k=0;k<15;k++){double a=now();*r+=f(xs,N);double d=now()-a;if(d<b)b=d;}return b*1e9/N;}
int main(void){long r=0;int odd[]={0,1,10,25,50};
 for(int k=0;k<5;k++){unsigned s=7;for(long i=0;i<N;i++){s=s*1103515245u+12345u;unsigned q=(s>>16)%100;xs[i]=(unsigned char)(((s>>8)&126)|(q<(unsigned)odd[k]));}
  double a=best(jump_chain,&r),b=best(both_chain,&r),c=best(jump_sum,&r),d=best(both_sum,&r);printf("%d%%: chain %.2f>%.2f sum %.2f>%.2f | ",odd[k],a,b,c,d);}
 double a=1e9,b=1e9,c=1e9,d=1e9;long steps=0;for(int k=0;k<9;k++){double x=now();long t=0;for(int q=0;q<20000;q++)t+=cz_jump(1l<<60);double y=now();for(int q=0;q<20000;q++)r+=cz_both(1l<<60);double z=now();steps=t;if((y-x)*1e9/t<a)a=(y-x)*1e9/t;if((z-y)*1e9/t<b)b=(z-y)*1e9/t;
  x=now();t=0;for(long q=2;q<20000;q++)t+=cz_jump(q);y=now();for(long q=2;q<20000;q++)r+=cz_both(q);z=now();if((y-x)*1e9/t<c)c=(y-x)*1e9/t;if((z-y)*1e9/t<d)d=(z-y)*1e9/t;}
 printf("collatz: of 2^60 %.2f>%.2f, of 2 to 20000 %.2f>%.2f (%ld)\n",a,b,c,d,r+steps);}
