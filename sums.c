#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#ifndef NAME
int b_ints(const int*,size_t),a_ints(const int*,size_t),c_ints(const int*,size_t);long b_longs(const long*,size_t),a_longs(const long*,size_t),c_longs(const long*,size_t);
static double now(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
int main(void){size_t M=1<<20;int*x=malloc(4*M);long*y=malloc(8*M);size_t ns[]={16,64,200,300,1000,4096,32768,262144,1048576};volatile long k=0;
 for(int big=0;big<3;big++){for(size_t i=0;i<M;i++){x[i]=big==2?rand()%1000:rand()%(big?2000000:2001)-(big?1000000:1000);y[i]=x[i]*(big==1?100000000l:1);}
 for(int w=0;w<2;w++)for(int a=0;a<9;a++){size_t n=ns[a];if(!w&&big==1&&n>4096)continue;double b[3]={1e30,1e30,1e30};int it=1000000/n+1;for(int q=0;q<15;q++)for(int f=0;f<3;f++){double t=now();for(int i=0;i<it;i++)k+=w?(f==0?c_longs(y,n):f==1?b_longs(y,n):a_longs(y,n)):(f==0?c_ints(x,n):f==1?b_ints(x,n):a_ints(x,n));t=(now()-t)/it;if(t<b[f])b[f]=t;}
  int same=w?(c_longs(y,n)==a_longs(y,n)):(c_ints(x,n)==a_ints(x,n));printf("%s %s %7zu by C: before %.2f now %.2f %s\n",w?"i64":"i32",big==0?"mixed":big==1?"large":"plus",n,b[1]/b[0],b[2]/b[0],same?"":"WRONG");}}}
#else
int c_ints(const int*x,size_t n){int s=0;for(size_t i=0;i<n;i++)s+=x[i];return s;}
long c_longs(const long*x,size_t n){long s=0;for(size_t i=0;i<n;i++)s+=x[i];return s;}
#endif
