#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
typedef uint64_t U; typedef uint8_t B;
int Big_hash_count_(const B*,U),Big_smooth_count_(const B*,U),Big_steps_count_(const B*,U);
#define N __attribute__((noinline))
N int c1(const B*x,U n){int h=7;for(U i=0;i<n;i++)h=(h*31+x[i])%1000003;return h;}
N int c2(const B*x,U n){int v=100000;for(U i=0;i<n;i++)v=v-v/8+x[i]*200;return v;}
N int c3(const B*x,U n){int v=1000000,m=0;for(U i=0;i<n;i++){if(x[i]>127)v=v+x[i]-127;else v=v-127+x[i];if(v>m)m=v;}return m;}
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec+t.tv_nsec*1e-9;}
enum{T=1<<18};static B t[T];static volatile int sink;
int main(int c,char**a){for(int i=0;i<T;i++)t[i]=rand();int(*f[])(const B*,U)={c1,Big_hash_count_,c2,Big_smooth_count_,c3,Big_steps_count_};for(int k=0;k<3;k++){double b[2]={1e9,1e9};int r[2];for(int g=0;g<30;g++)for(int w=0;w<2;w++){double q=now();r[w]=f[2*k+w](t,T);q=now()-q;if(q<b[w])b[w]=q;}printf("skew %s %d 0 %.3f%s\n",a[1],k+1,b[1]/b[0],r[0]!=r[1]?" WRONG":"");}}
