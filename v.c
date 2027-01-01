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
int c_kadane(const int*,size_t),c_profit(const int*,size_t),K_kadane_count_(const int*,size_t),K_profit_count_(const int*,size_t);
#define END(x) if((uint64_t)acc>>32)__builtin_trap();return (int)(x);
NI int k_wide(const int*xs,size_t n){L best=0,now=0,acc=0;for(size_t i=0;i<n;i++){L s=now+xs[i];acc|=s+H;L w=s-500;acc|=w+H;now=MAX(0,w);best=MAX(best,now);}END(best)}
NI int k_apart(const int*xs,size_t n){L best=0,now=0,acc=0;for(size_t i=0;i<n;i++){L d=(L)xs[i]-500;__asm__(""/*keep d apart*/:"+r"(d));L w=now+d;acc|=w+500+H;acc|=w+H;now=MAX(0,w);best=MAX(best,now);}END(best)}
NI int k_best(const int*xs,size_t n){L best=0,now=0,hi=0,lo=0;for(size_t i=0;i<n;i++){L d=(L)xs[i]-500;__asm__("":"+r"(d));L w=now+d;hi=MAX(hi,w);lo=MIN(lo,w);now=MAX(0,w);best=MAX(best,now);}if(hi+500>=H||lo< -H)__builtin_trap();return(int)best;}
NI int p_wide(const int*xs,size_t n){L low=xs[0],best=0,acc=0;for(size_t i=0;i<n;i++){L x=xs[i];low=MIN(low,x);L d=x-low;acc|=d+H;best=MAX(best,d);}END(best)}
NI int p_sign(const int*xs,size_t n){int low=xs[0],best=0;unsigned acc=0;for(size_t i=0;i<n;i++){int x=xs[i];low=MIN(low,x);unsigned d=(unsigned)x-(unsigned)low;acc|=d;best=MAX(best,(int)d);}if(acc>>31)__builtin_trap();return best;}
static int xs[16384];static double now(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
typedef int(*F)(const int*,size_t);
int main(){F f[]={c_kadane,K_kadane_count_,k_wide,k_apart,k_best,c_profit,K_profit_count_,p_wide,p_sign};const char*nm[]={"kad-c","kad-now","kad-wide","kad-apart","kad-best","pro-c","pro-now","pro-wide","pro-sign"};
int z[]={30,400,16384};for(int q=0;q<3;q++){int n=z[q],R=100000/n+1;double b[9];int g[9];for(int k=0;k<9;k++)b[k]=1e18;
for(int r=0;r<60;r++){for(int i=0;i<16384;i++)xs[i]=rand()%1000;for(int k=0;k<9;k++){long s=0;double t=now();for(int i=0;i<R;i++)s+=f[k](xs+i%8*(n<16000),n);t=(now()-t)/R/n;if(t<b[k])b[k]=t;g[k]=s;}}
for(int k=0;k<9;k++)printf("row %d %s %.3f ns %.2f%s\n",n,nm[k],b[k],b[k]/b[k<5?0:5],g[k]==g[k<5?0:5]?"":" WRONG");}}
