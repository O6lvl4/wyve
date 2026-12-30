#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <time.h>
#include <stddef.h>
void R_sums_rows_wide_into_(const int*,size_t,size_t,int*); int R_sum_count_(const int*,size_t);
void c_sums(const int*restrict,size_t,size_t,int*restrict); int c_sum(const int*,size_t);
#ifdef __APPLE__
#define K CLOCK_UPTIME_RAW
#else
#define K CLOCK_MONOTONIC
#endif
double now(){struct timespec t;clock_gettime(K,&t);return t.tv_sec*1e9+t.tv_nsec;}
int main(){static int x[40000],o[4000],p[4000];volatile int k=0;for(int neg=0;neg<2;neg++){for(int i=0;i<40000;i++)x[i]=rand()%1000-neg*500;
printf("%s\nwide      row: Wyve  C     by C     call: Wyve C  by C\n",neg?"some below 0":"none below 0");
int W[]={8,24,48,63,65,80,100,128,200,255};for(int w=0;w<10;w++){size_t n=W[w],m=4000/n>400?400:4000/n;double b[4]={1e9,1e9,1e9,1e9},s;
for(int t=0;t<300;t++){s=now();for(int j=0;j<10;j++)R_sums_rows_wide_into_(x+j,m,n,o);s=(now()-s)/10/m;if(s<b[0])b[0]=s;
s=now();for(int j=0;j<10;j++)c_sums(x+j,m,n,p);s=(now()-s)/10/m;if(s<b[1])b[1]=s;for(int i=0;i<m;i++)if(o[i]!=p[i])puts("WRONG");
s=now();for(int j=0;j<2000;j++)k=R_sum_count_(x+j,n);s=(now()-s)/2000;if(s<b[2])b[2]=s;s=now();for(int j=0;j<2000;j++)k=c_sum(x+j,n);s=(now()-s)/2000;if(s<b[3])b[3]=s;}
printf("row %4zu %8.2f %6.2f %6.2f   %8.2f %6.2f %6.2f\n",n,b[0],b[1],b[0]/b[1],b[2],b[3],b[2]/b[3]);}}}
