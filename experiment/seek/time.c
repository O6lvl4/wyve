#include <stdio.h>
#include <stdint.h>
#include <stddef.h>
#include <time.h>
size_t old_find(const int*,size_t,int),old_ret(const int*,size_t,int),new_find(const int*,size_t,int),new_ret(const int*,size_t,int);
__attribute__((noinline)) static size_t c(const int*x,size_t n,int w){for(size_t i=0;i<n;i++)if(x[i]==w)return i;return n;}
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
static int xs[1<<20]; static size_t at[4096]; static volatile int64_t keep;
int main(void){ uint64_t s=88172645463325252ull;
#define R (s^=s<<13,s^=s>>7,s^=s<<17,s)
 int*volatile p=xs; int*x=p;
 for(size_t n=0;n<100;n++)for(size_t k=0;k<=n;k++)for(int o=0;o<3;o++){ for(size_t j=0;j<120;j++)x[j]=1+(int)(j%5); if(k<n)x[o+k]=0; if(k+3<n)x[o+k+2]=0; x[o+n]=0; size_t e=c(x+o,n,0); if(new_find(x+o,n,0)!=e||new_ret(x+o,n,0)!=e){printf("differs at %zu of %zu\n",k,n);return 1;} }
 size_t d[]={2,4,8,12,20,32,100,400,4000}; for(int k=0;k<9;k++){ size_t D=d[k];
  for(int i=0;i<1<<20;i++)x[i]=(int)(R%20000)+1; size_t m=(1<<20)/(2*D); if(m>4096)m=4096; for(size_t j=0;j<m;j++)x[j*2*D+R%(2*D)]=0;
  for(size_t j=0;j<m;j++)at[j]=j*2*D; for(size_t j=m-1;j>0;j--){size_t o=R%(j+1),t=at[j];at[j]=at[o];at[o]=t;}
  double v[10]; int q=0;
  #define T(f,L) {double b=1e30;for(int r=0;r<60;r++){double t=now();int64_t g=0;for(size_t j=0;j<m;j++)g+=(int64_t)f(x+at[j],L,0);keep+=g;t=now()-t;if(t<b)b=t;}v[q++]=b/m;}
  size_t big=(1<<20)-(1<<13)>at[0]?0:0; (void)big;
  T(c,2*D)T(old_find,2*D)T(new_find,2*D)T(old_ret,2*D)T(new_ret,2*D) for(size_t j=0;j<m;j++)if(at[j]+8000>1<<20)at[j]=0; T(c,8000)T(old_find,8000)T(new_find,8000)T(old_ret,8000)T(new_ret,8000)
  printf("%5zu along, in %5zu: C %7.1f break %7.1f to %7.1f return %7.1f to %7.1f ns | in 8000: C %7.1f break %7.1f to %7.1f return %7.1f to %7.1f\n",D,2*D,v[0],v[1],v[2],v[3],v[4],v[5],v[6],v[7],v[8],v[9]);} }
