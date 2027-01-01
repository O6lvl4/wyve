#include <stdio.h>
#include <stdlib.h>
#include <time.h>
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec+t.tv_nsec*1e-9;}
#define D(n,s,T) extern T n(const T*,long) __asm__(s);
D(c0,"C_chain_",long) D(c1,"C_chainTold_",long) D(s0,"C_sum_",long) D(s1,"C_sumTold_",long) D(i0,"C_small_",int) D(i1,"C_smallTold_",int)
extern long p0(long) __asm__("C_plain_"); extern long p1(long) __asm__("C_told_");
#define N 200000
static long xs[N]; static int ys[N];
#define B(f,a) ({double b=1e9;for(int k=0;k<15;k++){double t=now();r+=f(a,N);t=now()-t;if(t<b)b=t;}b*1e9/N;})
int main(void){long r=0;int odd[]={0,1,5,10,15,20,25,50};
 for(int q=0;q<8;q++){unsigned long z=88172645463325252ul;for(int i=0;i<N;i++){z^=z<<13;z^=z>>7;z^=z<<17;xs[i]=(long)(z>>50)*2+((z%100)<(unsigned long)odd[q]);ys[i]=(int)xs[i];}
  double a=B(c0,xs),b=B(c1,xs),c=B(s0,xs),d=B(s1,xs),e=B(i0,ys),f=B(i1,ys);printf("%d%%: chain %.2f>%.2f sum %.2f>%.2f int %.2f>%.2f | ",odd[q],a,b,c,d,e,f);}
 double a=1e9,b=1e9;long u=0,v=0;for(int k=0;k<7;k++){double x=now();u=p0(1000000);double y=now();v=p1(1000000);double w=now();if(y-x<a)a=y-x;if(w-y<b)b=w-y;}
 printf("collatz %.1f>%.1f ms %s (%ld)\n",a*1e3,b*1e3,u==v?"same":"DIFFERENT",r);}
