#include <stdio.h>
#include <stdint.h>
#include <stddef.h>
#include <time.h>
int64_t old_until(const int*,size_t,int),new_until(const int*,size_t,int),old_ret(const int*,size_t,int),new_ret(const int*,size_t,int); int old_small(const int*,size_t,int),new_small(const int*,size_t,int); size_t old_each(const int*,size_t,int),new_each(const int*,size_t,int);
#define N __attribute__((noinline)) static
N int64_t c_until(const int*x,size_t n,int w){int64_t s=0;for(size_t i=0;i<n;i++){if(x[i]==w)break;s+=x[i];}return s;}
N int c_small(const int*x,size_t n,int w){int s=0;for(size_t i=0;i<n;i++){if(x[i]==w)break;s+=x[i];}return s;}
N int64_t c_ret(const int*x,size_t n,int w){int64_t s=0;for(size_t i=0;i<n;i++){if(x[i]==w)return s;s+=x[i];}return -1;}
N size_t c_each(const int*x,size_t n,int w){for(size_t i=0;i<n;i++)if(x[i]==w)return i;return n;}
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
static int xs[1<<20]; static size_t at[4096]; static volatile int64_t keep;
int main(void){ uint64_t s=88172645463325252ull;
#define R (s^=s<<13,s^=s>>7,s^=s<<17,s)
 int*volatile p=xs; int*x=p;
 for(int t=0;t<60000;t++){ size_t n=R%(t%10==0?5000:120),k=R%(n+1); int big=t%7==0; for(size_t j=0;j<n+1;j++){x[j]=(int)(R%2001)-1000; if(x[j]==0)x[j]=1; if(big&&j%97==0)x[j]=(j%2?1:-1)*(int)(1<<21);} x[k]=0; if(R%3==0)x[R%(n+1)]=0;
  if(new_until(x,n,0)!=c_until(x,n,0)||new_small(x,n,0)!=c_small(x,n,0)||new_ret(x,n,0)!=c_ret(x,n,0)||new_each(x,n,0)!=c_each(x,n,0)){printf("differs at %zu of %zu\n",k,n);return 1;} }
 size_t d[]={2,8,20,32,100,400,4000}; for(int k=0;k<7;k++){ size_t D=d[k];
  for(int i=0;i<1<<20;i++)x[i]=(int)(R%20000)+1; size_t m=(1<<20)/(2*D); if(m>4096)m=4096; for(size_t j=0;j<m;j++)x[j*2*D+R%(2*D)]=0;
  for(size_t j=0;j<m;j++)at[j]=j*2*D; for(size_t j=m-1;j>0;j--){size_t o=R%(j+1),t=at[j];at[j]=at[o];at[o]=t;} for(size_t j=0;j<m;j++)if(at[j]+8000>1<<20)at[j]=0;
  #define T(f,L) {double b=1e30;for(int r=0;r<40;r++){double t=now();int64_t g=0;for(size_t j=0;j<m;j++)g+=(int64_t)f(x+at[j],L,0);keep+=g;t=now()-t;if(t<b)b=t;}printf(" %.1f",b/m);}
  #define ALL(L) printf(" in %5zu: until",(size_t)(L)); T(c_until,L)T(old_until,L)T(new_until,L)printf(" | small");T(c_small,L)T(old_small,L)T(new_small,L)printf(" | return");T(c_ret,L)T(old_ret,L)T(new_ret,L)printf(" | each");T(c_each,L)T(old_each,L)T(new_each,L)
  printf("%5zu",D); ALL(2*D) printf("\n     "); ALL(8000) puts(""); } }
