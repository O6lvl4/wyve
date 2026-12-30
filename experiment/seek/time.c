#include <stdio.h>
#include <stdint.h>
#include <stddef.h>
#include <time.h>
int old_rows(const int*,size_t,size_t),new_rows(const int*,size_t,size_t); void old_more(int*,size_t,int),new_more(int*,size_t,int);
#define N __attribute__((noinline)) static
N int c_rows(const int*x,size_t n,size_t w){int m=0;for(size_t r=0;(r+1)*w<=n;r++){int s=0;for(size_t i=0;i<w;i++)s+=x[r*w+i];m^=s;}return m;}
N void c_more(int*x,size_t n,int k){for(int r=0;r<k;r++)for(size_t i=0;i<n;i++)x[i]+=r;}
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
static int x[16384]; static volatile int keep;
#define G(C) for(int q=0;q<40;q++){C;__asm__ volatile("":::"memory");}
#define T(name,O,A,B,C) {double a=1e30,b=1e30,o=1e30;for(int r=0;r<60;r++){x[r]+=r%3;double t=now();G(A)t=now()-t;if(t<a)a=t;t=now();G(B)t=now()-t;if(t<b)b=t;t=now();G(O)t=now()-t;if(t<o)o=t;}printf("row: %-22s C %.3f, before %.3f, now %.3f ns each; by C %.2f to %.2f\n",name,b/40/(C),o/40/(C),a/40/(C),o/b,a/b);}
int main(void){uint64_t s=88172645463325252ull;for(int kind=0;kind<3;kind++){for(int i=0;i<16384;i++){s^=s<<13;s^=s>>7;s^=s<<17;x[i]=(int)(s%20000)-(kind==1?0:10000);if(kind==2&&s%5000==0)x[i]=1<<24;}
 puts(kind==0?"row: some below 0":kind==1?"row: none below 0":"row: a large one now and then");
 size_t w[]={16,64,100,1000,4000};for(int k=0;k<5;k++){char n[32];snprintf(n,32,"rows of %zu",w[k]);T(n,keep=old_rows(x,16000,w[k]),keep=new_rows(x,16000,w[k]),keep=c_rows(x,16000,w[k]),16000.0)}
 T("+= r",old_more(x,4000,10),new_more(x,4000,10),c_more(x,4000,10),40000.0)}}
