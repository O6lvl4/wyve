#include "c.h"
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
static double now(void){struct timespec s;clock_gettime(CLOCK_MONOTONIC,&s);return s.tv_sec*1e9+s.tv_nsec;}
double libh(double a,double b){return hypot(a,b);} double liba(double a){return asin(a);}
#define CH(name,ex) static double name##_c(const double*x,const double*y,int n){double l=0;for(int i=0;i<n;i++){double a=x[i]+l*1e-30;l=ex;}return l;}\
 static void name##_a(const double*restrict x,const double*restrict y,double*restrict o,int n){for(int i=0;i<n;i++){double a=x[i];o[i]=ex;}}
CH(hl,hypot(a,y[i])) CH(h0,hyp0(a,y[i])) CH(h1,hyp1(a,y[i])) CH(h2,hyp2(a,y[i])) CH(al,asin(a)) CH(a0,as0(a)) CH(a1,as1(a)) CH(cl,cosh(a)) CH(c0,co0(a)) CH(c1,co1(a)) CH(sl,sinh(a)) CH(s0,si0(a)) CH(s1,si1(a))
#define T(name,X) {double b=1e18,d=1e18;for(int r=0;r<40;r++){double t=now();sink+=name##_c(X,y,N);t=now()-t;if(t<b)b=t;t=now();name##_a(X,y,o,N);__asm__ volatile(""::"r"(o):"memory");t=now()-t;if(t<d)d=t;}printf("%-4s one after another %6.2f ns   array %6.2f ns\n",#name,b/N,d/N);}
enum{N=4096};
int main(void){static double x[N],y[N],u[N],o[N];double sink=0;srand(3);for(int i=0;i<N;i++){x[i]=rand()/(double)RAND_MAX*20-10;y[i]=rand()/(double)RAND_MAX*20-10;u[i]=rand()/(double)RAND_MAX*2-1;}
T(hl,x)T(h0,x)T(h1,x)T(h2,x)T(al,u)T(a0,u)T(a1,u) for(int i=0;i<N;i++)u[i]*=5; T(cl,u)T(c0,u)T(c1,u)T(sl,u)T(s0,u)T(s1,u) return sink==12345;}
