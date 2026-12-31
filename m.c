#include <stdio.h>
#include <stdint.h>
#include <time.h>
typedef uint64_t U; void N_rounds_count_(int*,U),N_steps_count_(int*,U); static int o[4096];
static double t(void){struct timespec q;clock_gettime(CLOCK_MONOTONIC,&q);return q.tv_sec*1e3+q.tv_nsec/1e6;}
#define T(E) ({double b=1e18;for(int k=0;k<9;k++){double s=t();E;s=t()-s;if(s<b)b=s;}b;})
int main(int c,char**a){ double x=T(for(int r=0;r<40;r++)N_rounds_count_(o,1600)); long s=0; for(int i=0;i<1600;i++)s+=o[i];
 double y=T(for(int r=0;r<40;r++)N_steps_count_(o,4000)); for(int i=0;i<4000;i++)s+=o[i]; printf("row %-10s rounds %6.2f steps %6.2f %ld\n",a[1],x,y,s); }
