#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
typedef uint64_t U; typedef int64_t I;
#ifdef __APPLE__
#define CLK CLOCK_UPTIME_RAW
#else
#define CLK CLOCK_MONOTONIC
#endif
typedef int F(const uint8_t*,U);F p0,p1,p2,p3,p4;
static double now(void){struct timespec t;clock_gettime(CLK,&t);return t.tv_sec+t.tv_nsec*1e-9;}
static int cd(const void*a,const void*b){double d=*(double*)a-*(double*)b;return d<0?-1:d>0;}
enum{T=1<<19,R=15};static uint8_t t[T+65536];static volatile I sink;
// new numbers for each of the two in each turn: `which` in a hundred have a length of their own
static void fresh(int p){static int seed=1;srand(seed++);for(int i=0,k=5;i<T;i++)if(k==0){t[i]=',';k=(rand()>>8)%100<p?1+(rand()>>8)%8:5;}else{t[i]='0'+(rand()>>8)%10;k--;}}
static F*f[]={p0,p1,p2,p3,p4};
int main(void){int P[]={0,10,40,100},S[]={12,25,60,1000};static double q[5][R];
for(int s=0;s<4;s++)for(int p=0;p<4;p++){U n=S[s];int bad=0;fresh(P[p]);for(U a=0;a+n<=T;a+=n)for(int k=1;k<5;k++)bad|=f[0](t+a,n)!=f[k](t+a,n);
for(int g=0;g<R;g++)for(int w=0;w<5;w++){int k=(w+g)%5;fresh(P[p]);I h=0;double x=now();for(U a=0;a+n<=T;a+=n)h+=f[k](t+a,n);q[k][g]=now()-x;sink=h;}
for(int k=0;k<5;k++)qsort(q[k],R,8,cd);printf("row %d/%d%% ",(int)n,P[p]);for(int k=1;k<5;k++)printf(" %.2f",q[k][R/2]/q[0][R/2]);printf("%s\n",bad?" WRONG":"");}}
