#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
typedef uint64_t U; typedef uint8_t B; typedef int64_t I;
int D_steps_count_from_(const B*,U,int),D_low_count_from_(const B*,U,int),D_depth_count_from_(const B*,U,int); I D_balance_count_from_(const B*,U,I);
#define N static __attribute__((noinline)) I
#define MAX(a,b) ((a)>(b)?(a):(b))
N c0(const B*x,U n){int v=1000000,m=0;for(U i=0;i<n;i++){if(x[i]>127)v=v+x[i]-127;else v=v-127+x[i];if(v>m)m=v;}return m;}
N c1(const B*x,U n){I v=1000000,m=0;for(U i=0;i<n;i++){I d=(I)x[i]-127;v+=d;if(v>m)m=v;}return m;}
N c2(const B*x,U n){int v=1000000,m=0;for(U i=0;i<n;i++){v+=x[i]-128;m=m<v?m:v;}return m;}
N c3(const B*x,U n){int v=1000000,m=0;for(U i=0;i<n;i++){if(x[i]=='('){v++;m=MAX(m,v);}else if(x[i]==')')v--;}return m;}
N w0(const B*x,U n){return D_steps_count_from_(x,n,1000000);} N w1(const B*x,U n){return D_balance_count_from_(x,n,1000000);} N w2(const B*x,U n){return D_low_count_from_(x,n,1000000);} N w3(const B*x,U n){return D_depth_count_from_(x,n,1000000);}
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec+t.tv_nsec*1e-9;}
enum{T=1<<18};static B t[T],p[T];static volatile I sink;
int main(int c,char**a){for(int i=0;i<T;i++){t[i]=rand()>>7;p[i]="() abc()"[rand()>>9&7];}
 I(*f[])(const B*,U)={c0,w0,c1,w1,c2,w2,c3,w3};U S[]={5,12,25,60,1000,T};for(int k=0;k<4;k++)for(int s=0;s<6;s++){const B*x=k==3?p:t;double b[2]={1e9,1e9};I r[2];for(int g=0;g<25;g++)for(int w=0;w<2;w++){I h=0;double q=now();for(U i=0;i+S[s]<=T;i+=S[s])h+=f[2*k+w](x+i,S[s]);q=now()-q;if(q<b[w])b[w]=q;r[w]=h;}printf("skew %s %d %d %.3f%s\n",a[1],k,(int)S[s],b[1]/b[0],r[0]!=r[1]?" WRONG":"");}}
