#include <stdint.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#define NI __attribute__((noinline))
typedef int32_t V __attribute__((vector_size(64),aligned(4)));typedef uint32_t U __attribute__((vector_size(64),aligned(4)));
typedef uint64_t W __attribute__((vector_size(64),aligned(8)));
NI int c32(const int*x,size_t n){int s=0;for(size_t i=0;i<n;i++)s+=x[i];return s;}
NI long c64(const long*x,size_t n){long s=0;for(size_t i=0;i<n;i++)s+=x[i];return s;}
// today: the size of each number is noted, in rows of 1024
NI int t32(const int*x,size_t n){int s=0;for(size_t i=0;i<n;){size_t e=i+1024<n?i+1024:n;int q=s;unsigned m=0;for(;i<e;i++){q=(int)((unsigned)q+x[i]);m|=(unsigned)x[i]+(1u<<20);}if(m>>21)__builtin_trap();s=q;}return s;}
NI long t64(const long*x,size_t n){long s=0;for(size_t i=0;i<n;){size_t e=i+1024<n?i+1024:n;unsigned long q=s,m=0;for(;i<e;i++){q+=x[i];m|=(unsigned long)x[i]+(1ul<<51);}if(m>>52)__builtin_trap();s=q;}return s;}
// the sums on the way are looked at instead, which begin with an offset
#define CALM(name,N,E,VT,B,ROW,K) NI E name(const E*x,size_t n){const size_t L=64/sizeof(E);long s=0;size_t i=0;while(n-i>=K*L){size_t e=n-i>ROW?i+ROW:i+(n-i)/(K*L)*(K*L);VT a[K],m=(VT){0};for(int k=0;k<K;k++)a[k]=(VT){0}+(N)B;for(;i<e;i+=K*L){for(int k=0;k<K;k++){a[k]+=*(const VT*)(x+i+k*L);m|=a[k];}}\
 N o=0,t=0;for(int k=1;k<K;k++)a[0]+=a[k];for(size_t j=0;j<L;j++){o|=m[j];t+=a[0][j];}if(o>=2*(N)B)__builtin_trap();s+=(E)(t-(N)B*(N)(K*L));}for(;i<n;i++)s+=x[i];return(E)s;}
CALM(n32x2,uint32_t,int,U,(1u<<25),4096,2)
CALM(n32x4,uint32_t,int,U,(1u<<24),4096,4)
CALM(n64x2,uint64_t,long,W,(1ul<<57),((size_t)1<<40),2)
CALM(n64x4,uint64_t,long,W,(1ul<<56),((size_t)1<<40),4)
static double now(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
int main(void){size_t M=1<<20;int*x=malloc(4*M);long*y=malloc(8*M);for(size_t i=0;i<M;i++){x[i]=rand()%2001-1000;y[i]=rand()%2001-1000;}
 size_t ns[]={64,256,1024,4096,32768,262144,1048576};int(*F[])(const int*,size_t)={c32,t32,n32x2,n32x4};long(*G[])(const long*,size_t)={c64,t64,n64x2,n64x4};volatile long k=0;
 for(int w=0;w<2;w++)for(int a=0;a<7;a++){size_t n=ns[a];double b[4]={1e30,1e30,1e30,1e30};int it=1500000/n+1;for(int q=0;q<15;q++)for(int f=0;f<4;f++){double t=now();for(int i=0;i<it;i++){k+=w?G[f](y,n):F[f](x,n);__asm__ volatile("":::"memory");}t=(now()-t)/it;if(t<b[f])b[f]=t;}
  int same=w?(c64(y,n)==n64x2(y,n)&&c64(y,n)==n64x4(y,n)):(c32(x,n)==n32x2(x,n)&&c32(x,n)==n32x4(x,n));
  printf("%s %7zu by C: today %.2f  two %.2f  four %.2f %s\n",w?"i64":"i32",n,b[1]/b[0],b[2]/b[0],b[3]/b[0],same?"":"WRONG");}}
