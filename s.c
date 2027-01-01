#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#define A const int*restrict xs,const int*restrict ys,const uint8_t*restrict bs,int*restrict out,size_t n
typedef void F(A);
static double now(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
__attribute__((noinline)) void c_byteMore(A){for(size_t i=0;i<n;i++)out[i]=xs[i]+bs[i];}
F a_byteMore_and_bytes_into_count_,b_byteMore_and_bytes_into_count_;
__attribute__((noinline)) void c_byteLess(A){for(size_t i=0;i<n;i++)out[i]=xs[i]-bs[i];}
F a_byteLess_and_bytes_into_count_,b_byteLess_and_bytes_into_count_;
__attribute__((noinline)) void c_fromByte(A){for(size_t i=0;i<n;i++)out[i]=bs[i]-xs[i];}
F a_fromByte_and_bytes_into_count_,b_fromByte_and_bytes_into_count_;
__attribute__((noinline)) void c_oneMore(A){for(size_t i=0;i<n;i++)out[i]=xs[i]+(xs[i]!=ys[i]);}
F a_oneMore_and_bytes_into_count_,b_oneMore_and_bytes_into_count_;
__attribute__((noinline)) void c_large(A){for(size_t i=0;i<n;i++)out[i]=(ys[i]&2147483647)+xs[i];}
F a_large_and_bytes_into_count_,b_large_and_bytes_into_count_;
__attribute__((noinline)) void c_largeLess(A){for(size_t i=0;i<n;i++)out[i]=(ys[i]&2147483647)-xs[i];}
F a_largeLess_and_bytes_into_count_,b_largeLess_and_bytes_into_count_;
static F*const f[][3]={{c_byteMore,a_byteMore_and_bytes_into_count_,b_byteMore_and_bytes_into_count_},{c_byteLess,a_byteLess_and_bytes_into_count_,b_byteLess_and_bytes_into_count_},{c_fromByte,a_fromByte_and_bytes_into_count_,b_fromByte_and_bytes_into_count_},{c_oneMore,a_oneMore_and_bytes_into_count_,b_oneMore_and_bytes_into_count_},{c_large,a_large_and_bytes_into_count_,b_large_and_bytes_into_count_},{c_largeLess,a_largeLess_and_bytes_into_count_,b_largeLess_and_bytes_into_count_}};static const char*nm[]={"byteMore","byteLess","fromByte","oneMore","large","largeLess"};
enum{S=1<<15};static int xs[S],ys[S],o[S];static uint8_t bs[S];
int main(){int z[]={30,400,8000};for(int k=0;k<6;k++)for(int q=0;q<3;q++){int n=z[q],R=30000/n+1;double b[3]={1e18,1e18,1e18};for(int r=0;r<60;r++){for(int i=0;i<S;i++){xs[i]=rand()%2000-1000;ys[i]=rand()%2?xs[i]:rand()%1000;if(k>3)ys[i]=abs(ys[i]);bs[i]=rand();}for(int g=0;g<3;g++){double t=now();for(int i=0;i<R;i++)f[k][g](xs+i%64,ys+i%64,bs+i%64,o,n);t=(now()-t)/R;if(t<b[g])b[g]=t;}}
printf("row %s/%d %.1f %.2f %.2f\n",nm[k],n,b[0],b[1]/b[0],b[2]/b[0]);}}
