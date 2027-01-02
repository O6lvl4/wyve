#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <stdint.h>
double LA_all_1log_count_(const double*,size_t);double LA_chain_1log_count_(const double*,size_t);
double LA_all_1log2_count_(const double*,size_t);double LA_chain_1log2_count_(const double*,size_t);
double LA_all_1log10_count_(const double*,size_t);double LA_chain_1log10_count_(const double*,size_t);
double LB_all_1log_count_(const double*,size_t);double LB_chain_1log_count_(const double*,size_t);
double LB_all_1log2_count_(const double*,size_t);double LB_chain_1log2_count_(const double*,size_t);
double LB_all_1log10_count_(const double*,size_t);double LB_chain_1log10_count_(const double*,size_t);
__attribute__((noinline)) double LC_all_1log_count_(const double*x,size_t n){double s=0;for(size_t i=0;i<n;i++)s+=log(x[i]);return s;}
__attribute__((noinline)) double LC_chain_1log_count_(const double*x,size_t n){double s=1;for(size_t i=0;i<n;i++)s=log(s*s+x[i]);return s;}
__attribute__((noinline)) double LC_all_1log2_count_(const double*x,size_t n){double s=0;for(size_t i=0;i<n;i++)s+=log2(x[i]);return s;}
__attribute__((noinline)) double LC_chain_1log2_count_(const double*x,size_t n){double s=1;for(size_t i=0;i<n;i++)s=log2(s*s+x[i]);return s;}
__attribute__((noinline)) double LC_all_1log10_count_(const double*x,size_t n){double s=0;for(size_t i=0;i<n;i++)s+=log10(x[i]);return s;}
__attribute__((noinline)) double LC_chain_1log10_count_(const double*x,size_t n){double s=1;for(size_t i=0;i<n;i++)s=log10(s*s+x[i]);return s;}
static double now(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
static uint64_t r=88172645463325252ull;static double rnd(){r^=r<<13;r^=r>>7;r^=r<<17;return (r>>11)*0x1p-53;}
#define N 4000
static double x[N];volatile double sink;
int main(void){printf("%-12s %7s %7s %7s  after/before after/c\n","row ns","after","before","c");double t,b[3];
b[0]=b[1]=b[2]=1e30;for(int q=0;q<60;q++){for(int i=0;i<N;i++)x[i]=ldexp(0.5+rnd(),(int)(rnd()*40)-20);
t=now();for(int k=0;k<25;k++){sink=LA_all_1log_count_(x,N);__asm__ volatile("":::"memory");}t=(now()-t)/N/25;if(t<b[0])b[0]=t;t=now();for(int k=0;k<25;k++){sink=LB_all_1log_count_(x,N);__asm__ volatile("":::"memory");}t=(now()-t)/N/25;if(t<b[1])b[1]=t;t=now();for(int k=0;k<25;k++){sink=LC_all_1log_count_(x,N);__asm__ volatile("":::"memory");}t=(now()-t)/N/25;if(t<b[2])b[2]=t;}printf("row %-12s%7.3f %7.3f %7.3f  %.3f %.3f\n","all log",b[0],b[1],b[2],b[0]/b[1],b[0]/b[2]);
b[0]=b[1]=b[2]=1e30;for(int q=0;q<60;q++){for(int i=0;i<N;i++)x[i]=ldexp(0.5+rnd(),(int)(rnd()*40)-20);
t=now();for(int k=0;k<25;k++){sink=LA_all_1log2_count_(x,N);__asm__ volatile("":::"memory");}t=(now()-t)/N/25;if(t<b[0])b[0]=t;t=now();for(int k=0;k<25;k++){sink=LB_all_1log2_count_(x,N);__asm__ volatile("":::"memory");}t=(now()-t)/N/25;if(t<b[1])b[1]=t;t=now();for(int k=0;k<25;k++){sink=LC_all_1log2_count_(x,N);__asm__ volatile("":::"memory");}t=(now()-t)/N/25;if(t<b[2])b[2]=t;}printf("row %-12s%7.3f %7.3f %7.3f  %.3f %.3f\n","all log2",b[0],b[1],b[2],b[0]/b[1],b[0]/b[2]);
b[0]=b[1]=b[2]=1e30;for(int q=0;q<60;q++){for(int i=0;i<N;i++)x[i]=ldexp(0.5+rnd(),(int)(rnd()*40)-20);
t=now();for(int k=0;k<25;k++){sink=LA_all_1log10_count_(x,N);__asm__ volatile("":::"memory");}t=(now()-t)/N/25;if(t<b[0])b[0]=t;t=now();for(int k=0;k<25;k++){sink=LB_all_1log10_count_(x,N);__asm__ volatile("":::"memory");}t=(now()-t)/N/25;if(t<b[1])b[1]=t;t=now();for(int k=0;k<25;k++){sink=LC_all_1log10_count_(x,N);__asm__ volatile("":::"memory");}t=(now()-t)/N/25;if(t<b[2])b[2]=t;}printf("row %-12s%7.3f %7.3f %7.3f  %.3f %.3f\n","all log10",b[0],b[1],b[2],b[0]/b[1],b[0]/b[2]);
b[0]=b[1]=b[2]=1e30;for(int q=0;q<60;q++){for(int i=0;i<N;i++)x[i]=ldexp(0.5+rnd(),(int)(rnd()*40)-20);
t=now();for(int k=0;k<25;k++){sink=LA_chain_1log_count_(x,N);__asm__ volatile("":::"memory");}t=(now()-t)/N/25;if(t<b[0])b[0]=t;t=now();for(int k=0;k<25;k++){sink=LB_chain_1log_count_(x,N);__asm__ volatile("":::"memory");}t=(now()-t)/N/25;if(t<b[1])b[1]=t;t=now();for(int k=0;k<25;k++){sink=LC_chain_1log_count_(x,N);__asm__ volatile("":::"memory");}t=(now()-t)/N/25;if(t<b[2])b[2]=t;}printf("row %-12s%7.3f %7.3f %7.3f  %.3f %.3f\n","chain log",b[0],b[1],b[2],b[0]/b[1],b[0]/b[2]);
b[0]=b[1]=b[2]=1e30;for(int q=0;q<60;q++){for(int i=0;i<N;i++)x[i]=ldexp(0.5+rnd(),(int)(rnd()*40)-20);
t=now();for(int k=0;k<25;k++){sink=LA_chain_1log2_count_(x,N);__asm__ volatile("":::"memory");}t=(now()-t)/N/25;if(t<b[0])b[0]=t;t=now();for(int k=0;k<25;k++){sink=LB_chain_1log2_count_(x,N);__asm__ volatile("":::"memory");}t=(now()-t)/N/25;if(t<b[1])b[1]=t;t=now();for(int k=0;k<25;k++){sink=LC_chain_1log2_count_(x,N);__asm__ volatile("":::"memory");}t=(now()-t)/N/25;if(t<b[2])b[2]=t;}printf("row %-12s%7.3f %7.3f %7.3f  %.3f %.3f\n","chain log2",b[0],b[1],b[2],b[0]/b[1],b[0]/b[2]);
b[0]=b[1]=b[2]=1e30;for(int q=0;q<60;q++){for(int i=0;i<N;i++)x[i]=ldexp(0.5+rnd(),(int)(rnd()*40)-20);
t=now();for(int k=0;k<25;k++){sink=LA_chain_1log10_count_(x,N);__asm__ volatile("":::"memory");}t=(now()-t)/N/25;if(t<b[0])b[0]=t;t=now();for(int k=0;k<25;k++){sink=LB_chain_1log10_count_(x,N);__asm__ volatile("":::"memory");}t=(now()-t)/N/25;if(t<b[1])b[1]=t;t=now();for(int k=0;k<25;k++){sink=LC_chain_1log10_count_(x,N);__asm__ volatile("":::"memory");}t=(now()-t)/N/25;if(t<b[2])b[2]=t;}printf("row %-12s%7.3f %7.3f %7.3f  %.3f %.3f\n","chain log10",b[0],b[1],b[2],b[0]/b[1],b[0]/b[2]);
}
