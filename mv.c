#include <math.h>
#include <stdio.h>
#include <stdint.h>
#include <time.h>
#include <stddef.h>
double LA_all_1exp_and_count_(const double*restrict x,const double*restrict y,size_t n);
double LA_chain_1exp_and_count_(const double*restrict x,const double*restrict y,size_t n);
double LB_all_1exp_and_count_(const double*restrict x,const double*restrict y,size_t n);
double LB_chain_1exp_and_count_(const double*restrict x,const double*restrict y,size_t n);
__attribute__((noinline)) double LC_all_1exp_and_count_(const double*restrict x,const double*restrict y,size_t n){double s=0;for(size_t i=0;i<n;i++)s+=exp(x[i]);return s;}
__attribute__((noinline)) double LC_chain_1exp_and_count_(const double*restrict x,const double*restrict y,size_t n){double s=1;for(size_t i=0;i<n;i++)s=exp(s*1e-6+x[i]);return s;}
double LA_all_1sinh_and_count_(const double*restrict x,const double*restrict y,size_t n);
double LA_chain_1sinh_and_count_(const double*restrict x,const double*restrict y,size_t n);
double LB_all_1sinh_and_count_(const double*restrict x,const double*restrict y,size_t n);
double LB_chain_1sinh_and_count_(const double*restrict x,const double*restrict y,size_t n);
__attribute__((noinline)) double LC_all_1sinh_and_count_(const double*restrict x,const double*restrict y,size_t n){double s=0;for(size_t i=0;i<n;i++)s+=sinh(x[i]);return s;}
__attribute__((noinline)) double LC_chain_1sinh_and_count_(const double*restrict x,const double*restrict y,size_t n){double s=1;for(size_t i=0;i<n;i++)s=sinh(s*1e-6+x[i]);return s;}
double LA_all_1cosh_and_count_(const double*restrict x,const double*restrict y,size_t n);
double LA_chain_1cosh_and_count_(const double*restrict x,const double*restrict y,size_t n);
double LB_all_1cosh_and_count_(const double*restrict x,const double*restrict y,size_t n);
double LB_chain_1cosh_and_count_(const double*restrict x,const double*restrict y,size_t n);
__attribute__((noinline)) double LC_all_1cosh_and_count_(const double*restrict x,const double*restrict y,size_t n){double s=0;for(size_t i=0;i<n;i++)s+=cosh(x[i]);return s;}
__attribute__((noinline)) double LC_chain_1cosh_and_count_(const double*restrict x,const double*restrict y,size_t n){double s=1;for(size_t i=0;i<n;i++)s=cosh(s*1e-6+x[i]);return s;}
double LA_all_1pow_and_count_(const double*restrict x,const double*restrict y,size_t n);
double LA_chain_1pow_and_count_(const double*restrict x,const double*restrict y,size_t n);
double LB_all_1pow_and_count_(const double*restrict x,const double*restrict y,size_t n);
double LB_chain_1pow_and_count_(const double*restrict x,const double*restrict y,size_t n);
__attribute__((noinline)) double LC_all_1pow_and_count_(const double*restrict x,const double*restrict y,size_t n){double s=0;for(size_t i=0;i<n;i++)s+=pow(x[i],y[i]);return s;}
__attribute__((noinline)) double LC_chain_1pow_and_count_(const double*restrict x,const double*restrict y,size_t n){double s=1;for(size_t i=0;i<n;i++)s=pow(s*1e-6+x[i],y[i]);return s;}
double LD_all_1pow_and_count_(const double*restrict x,const double*restrict y,size_t n);
double LE_all_1pow_and_count_(const double*restrict x,const double*restrict y,size_t n);
static double now(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
static uint64_t r=88172645463325252ull;static double rnd(){r^=r<<13;r^=r>>7;r^=r<<17;return (r>>11)*0x1p-53;}
#define N 4000
static double x[N],y[N];volatile double sink;
int main(void){double b[5]={1e30,1e30,1e30,1e30,1e30};typedef double(*G)(const double*restrict,const double*restrict,size_t);G g[5]={LA_all_1pow_and_count_,LB_all_1pow_and_count_,LC_all_1pow_and_count_,LD_all_1pow_and_count_,LE_all_1pow_and_count_};
for(int q=0;q<60;q++){for(int i=0;i<N;i++){x[i]=rnd()*9+0.1;y[i]=rnd()*12-6;}for(int i=0;i<5;i++){double t=now();for(int k=0;k<20;k++){sink=g[i](x,y,N);__asm__ volatile("":::"memory");}t=(now()-t)/N/20;if(t<b[i])b[i]=t;}}
printf("row pow: after %.3f before %.3f c %.3f nomask %.3f inplace %.3f\n",b[0]/b[2],b[1]/b[2],b[2],b[3]/b[2],b[4]/b[2]);}
