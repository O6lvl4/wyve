#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <time.h>
void c_scale(float a,const float*restrict x,float*restrict y,uint64_t n){for(uint64_t i=0;i<n;i++)y[i]=a*x[i]+y[i];}
void d_scale(float a,const float*restrict x,float*restrict y,uint64_t n) __attribute__((aligned(64)));
void d_scale(float a,const float*restrict x,float*restrict y,uint64_t n){for(uint64_t i=0;i<n;i++)y[i]=a*x[i]+y[i];}
void e_scale(float a,const float*restrict x,float*restrict y,uint64_t n){
#pragma clang loop vectorize_width(4) interleave_count(4)
for(uint64_t i=0;i<n;i++)y[i]=a*x[i]+y[i];}
void f_scale(float a,const float*restrict x,float*restrict y,uint64_t n){
#pragma clang loop interleave_count(4)
for(uint64_t i=0;i<n;i++)y[i]=a*x[i]+y[i];}
void r_scale(float,const float*,float*,uint64_t); void S_scale_of_onto_count_(float,const float*,float*,uint64_t);
static double T(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;} static int by(const void*a,const void*b){double x=*(double*)a,y=*(double*)b;return x<y?-1:x>y;}
static float x[1<<20] __attribute__((aligned(64))),y[1<<20] __attribute__((aligned(64)));
int main(){for(int i=0;i<1<<20;i++)x[i]=i%1000/7.0f; int N[]={16,100,4096,65536};
for(int k=0;k<4;k++){int n=N[k];printf("row n %6d",n);void(*f[])(float,const float*,float*,uint64_t)={c_scale,d_scale,e_scale,f_scale,r_scale,S_scale_of_onto_count_};const char*s[]={"c","aligned","neon4","sve4","rust","wyve"};
for(int j=0;j<6;j++){double m[31];long R=4000000/n+1;for(int r=0;r<31;r++){double q=T();for(long i=0;i<R;i++)f[j](1e-9f,x,y,n);m[r]=(T()-q)/R/n;}qsort(m,31,8,by);printf("  %s %.4f",s[j],m[15]);}puts("");}}
