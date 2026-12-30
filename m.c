#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
typedef uint64_t U; enum{N=4096}; static double a[N],b[N],o[N]; static float fa[N],fb[N],fo[N];
#define ALL(X) X(sin,double,-100,100) X(cos,double,-100,100) X(tan,double,-100,100) X(exp,double,-50,50) X(log,double,0.001,100) X(atan,double,-10,10) X(tanh,double,-5,5) X(pow,double,0.001,100) X(atan2,double,-10,10) X(sinf,float,-100,100) X(expf,float,-50,50) X(powf,float,0.001,100)
#define D(f,t,l,h) void Numbers_##f##_and_into_count_(const t*,const t*,t*,U);
ALL(D)
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
#define A_double a,b,o
#define A_float fa,fb,fo
#define RUN(f,t,l,h) {srand(3);for(int i=0;i<N;i++){a[i]=fa[i]=l+(h-(l))*(rand()/(double)RAND_MAX);b[i]=fb[i]=6.0*(rand()/(double)RAND_MAX)-3;} double m=1e18;for(int p=0;p<60;p++){double s=now();for(int k=0;k<4;k++)Numbers_##f##_and_into_count_(A_##t,N);s=(now()-s)/4/N;if(s<m)m=s;} printf(" %s %.2f",#f,m);}
int main(int c,char**v){printf("lab %-10s",v[1]);ALL(RUN) puts("");}
