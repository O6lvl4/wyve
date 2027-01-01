#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
typedef size_t U;
#define NI __attribute__((noinline))
NI U c_over(const int*restrict xs,int*restrict out,U n,int t){U k=0;for(U i=0;i<n;i++)if(xs[i]<t)out[k++]=xs[i];return k;}
NI U c_fresh(const int*restrict xs,int*restrict out,U n,int t){U k=0;for(U i=1;i<n;i++)if(xs[i]!=xs[i-1])out[k++]=xs[i];return k;}
U p_over(const int*,int*,U,int),p_fresh(const int*,int*,U,int),r_over(const int*,int*,U,int),r_fresh(const int*,int*,U,int),F_over_into_count_than_(const int*,int*,U,int),F_fresh_into_count_than_(const int*,int*,U,int);
U b_over(const int*,U,int*,U,int),b_fresh(const int*,U,int*,U,int);
NI U bo(const int*xs,int*out,U n,int t){return b_over(xs,n,out,n,t);} NI U bf(const int*xs,int*out,U n,int t){return b_fresh(xs,n,out,n,t);}
typedef const char*S; typedef const uint64_t*Q;
uint64_t Race_equal_and_starts_lengths_count_(S,uint64_t,S,uint64_t,Q,Q,uint64_t);
#ifdef EQ
uint64_t b_equal(S,uint64_t,S,uint64_t,Q,uint64_t,Q,uint64_t);
#endif
static double now(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
enum{L=1<<17};static int src[L],o[6][L];
typedef U(*F)(const int*,int*,U,int);
int main(){int z[]={12,40,300,8000},pc[]={0,2,10,50,90,98,100};F f[2][5]={{c_over,p_over,r_over,bo,F_over_into_count_than_},{c_fresh,p_fresh,r_fresh,bf,F_fresh_into_count_than_}};
for(int w=0;w<2;w++)for(int a=0;a<7;a++)for(int y=0;y<4;y++){int n=z[y],R=L/n;double t[5];int bad=0;for(int k=0;k<5;k++)t[k]=1e18;
for(int r=0;r<25;r++){for(int i=0;i<L;i++){int p=rand()%100<pc[a];src[i]=w?(p||!i?rand():src[i-1]):rand()%1000+(p?0:1000);for(int k=0;k<5;k++)o[k][i]=i;}
for(int k=0;k<5;k++){double e=now();for(int q=0;q<R;q++)f[w][k](src+q*n,o[k]+q*n,n,1000);e=(now()-e)/R/n;if(e<t[k])t[k]=e;if(memcmp(o[0],o[k],sizeof src))bad=1;}}
printf("row %s/%d/%d%% c %.3f c++ %.3f rust %.3f blood %.3f wyve %.3f%s\n",w?"fresh":"over",n,pc[a],t[0],t[1],t[2],t[3],t[4],bad?" WRONG":"");}
#ifdef EQ
enum{N=4096,M=1<<16};static char A[M+64],B[M+64];static uint64_t st[N],le[N];int lo[]={8,17,4},hi[]={16,32,32};
for(int k=0;k<3;k++){double b[2]={1e18,1e18};int bad=0;for(int r=0;r<400;r++){for(int i=0;i<M;i++)A[i]=B[i]=97+rand()%4;for(int i=0;i<M;i+=40)B[i+rand()%40]^=(rand()&1);for(int i=0;i<N;i++){le[i]=lo[k]+rand()%(hi[k]-lo[k]+1);st[i]=rand()%(M-64);}
uint64_t g[2];for(int q=0;q<2;q++){double t=now();g[q]=q?Race_equal_and_starts_lengths_count_(A,M,B,M,st,le,N):b_equal(A,M,B,M,st,N,le,N);t=(now()-t)/N;if(t<b[q])b[q]=t;}bad|=g[0]!=g[1];}
printf("row equal/%d-%d blood %.3f wyve %.3f%s\n",lo[k],hi[k],b[0],b[1],bad?" WRONG":"");}
#endif
}
