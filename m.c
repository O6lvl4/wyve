#include <stdio.h>
#include <stdint.h>
#include <time.h>
typedef uint64_t U; void W_all_into_count_(const double*,double*,U); static double v[2000],o[2000];
static double t(void){struct timespec q;clock_gettime(CLOCK_MONOTONIC,&q);return q.tv_sec*1e3+q.tv_nsec/1e6;}
int main(int c,char**a){for(int i=0;i<2000;i++)v[i]=1+i%7*.1;double b=1e9;for(int k=0;k<9;k++){double s=t();for(int r=0;r<4;r++)W_all_into_count_(v,o,2000);s=t()-s;if(s<b)b=s;}printf("row %-16s %6.2f ms %.17g\n",a[1],b,o[77]);}
