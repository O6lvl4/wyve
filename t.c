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
I R_sum_count_(const uint8_t*,U); int R_most_count_(const uint8_t*,U);
#define N __attribute__((noinline))
N I c_sum(const uint8_t*s,U n){I sum=0,v=0;for(U i=0;i<n;i++){uint8_t c=s[i];if(c==','){sum+=v;v=0;}else v=v*10+c-48;}return sum+v;}
N int c_most(const uint8_t*s,U n){int b=0,v=0;for(U i=0;i<n;i++){uint8_t c=s[i];if(c==','){if(v>b)b=v;v=0;}else v=v*10+c-48;}return v>b?v:b;}
static double now(void){struct timespec t;clock_gettime(CLK,&t);return t.tv_sec+t.tv_nsec*1e-9;}
static int cd(const void*a,const void*b){double d=*(double*)a-*(double*)b;return d<0?-1:d>0;}
enum{T=1<<19,R=15};static uint8_t t[T+65536];static volatile I sink;
// new numbers for each of the two in each turn: `which` in a hundred have a length of their own
static void fresh(int p){static int seed=1;srand(seed++);for(int i=0,k=5;i<T;i++)if(k==0){t[i]=',';k=(rand()>>8)%100<p?1+(rand()>>8)%8:5;}else{t[i]='0'+(rand()>>8)%10;k--;}}
int main(void){int P[]={0,10,40,100},S[]={12,25,60,1000,40000};static double q[4][R];
for(int s=0;s<5;s++)for(int p=0;p<4;p++){U n=S[s];int bad=0;fresh(P[p]);for(U a=0;a+n<=T;a+=n)bad|=c_sum(t+a,n)!=R_sum_count_(t+a,n)||c_most(t+a,n)!=R_most_count_(t+a,n);
for(int g=0;g<R;g++)for(int w=0;w<4;w++){int f=(w+g)%4;fresh(P[p]);I h=0;double x=now();
if(f==0)for(U a=0;a+n<=T;a+=n)h+=c_sum(t+a,n);if(f==1)for(U a=0;a+n<=T;a+=n)h+=R_sum_count_(t+a,n);if(f==2)for(U a=0;a+n<=T;a+=n)h+=c_most(t+a,n);if(f==3)for(U a=0;a+n<=T;a+=n)h+=R_most_count_(t+a,n);q[f][g]=now()-x;sink=h;}
for(int f=0;f<4;f++)qsort(q[f],R,8,cd);printf("row sum/%d/%d%% %.3f%s\nrow most/%d/%d%% %.3f\n",(int)n,P[p],q[1][R/2]/q[0][R/2],bad?" WRONG":"",(int)n,P[p],q[3][R/2]/q[2][R/2]);}}
