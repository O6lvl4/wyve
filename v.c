#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
typedef int64_t L;
#define NI __attribute__((noinline))
#define MAX(a,b) ((a)>(b)?(a):(b))
#define MIN(a,b) ((a)<(b)?(a):(b))
#define H 2147483648LL
int c_kadane(const int*,size_t),c_profit(const int*,size_t),K_kadane_count_(const int*,size_t),K_profit_count_(const int*,size_t),n_kadane(const int*,size_t),n_profit(const int*,size_t),j_kadane(const int*,size_t),j_profit(const int*,size_t);
#define END(x) if((uint64_t)acc>>32)__builtin_trap();return (int)(x);
static int xs[16384];static double now(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
typedef int(*F)(const int*,size_t);
int main(){F f[]={c_kadane,K_kadane_count_,n_kadane,j_kadane,c_profit,K_profit_count_,n_profit,j_profit};const char*nm[]={"kad-c","kad-old","kad-new","kad-cmov","pro-c","pro-old","pro-new","pro-cmov"};
int z[]={6,30,400,16384},top[]={600,800,1000,1400};for(int d=0;d<4;d++)for(int q=0;q<4;q++){int n=z[q],R=60000/n+1;double b[8];long g[8];for(int k=0;k<8;k++)b[k]=1e18;
for(int r=0;r<40;r++){for(int i=0;i<16384;i++)xs[i]=rand()%top[d];for(int k=0;k<8;k++){long s=0;double t=now();for(int i=0;i<R;i++)s+=f[k](xs+i*7%16384*(n<400)%(16384-n+1),n);t=(now()-t)/R/n;if(t<b[k])b[k]=t;g[k]=s;}}
for(int k=0;k<8;k++)printf("row %d/%d %s %.3f ns %.2f%s\n",top[d],n,nm[k],b[k],b[k]/b[k<4?0:4],g[k]==g[k<4?0:4]?"":" WRONG");}}
