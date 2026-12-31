#include <stdio.h>
#include <stdint.h>
#include <time.h>
typedef uint64_t U; void N_rounds_count_(int*,U),N_steps_count_(int*,U),N_pull_by_mass_count_wide_(double*,double*,const double*,U,U);
static int o[4096]; static double p[15],v[15],q[15],w[15],m[5]={40,.03,.01,.002,.002};
static double t(void){struct timespec q;clock_gettime(CLOCK_MONOTONIC,&q);return q.tv_sec*1e3+q.tv_nsec/1e6;}
#define T(E) ({double b=1e18;for(int k=0;k<7;k++){double s=t();E;s=t()-s;if(s<b)b=s;}b;})
int main(int c,char**a){ for(int i=0;i<15;i++){q[i]=(i*7%11)*1.3;w[i]=(i*5%7)*.01;}
 double x=T(for(int r=0;r<40;r++)N_rounds_count_(o,1600)); long s=0; for(int i=0;i<1600;i++)s+=o[i];
 double y=T(for(int r=0;r<40;r++)N_steps_count_(o,4000)); for(int i=0;i<4000;i++)s+=o[i];
 double z=T(({for(int i=0;i<15;i++){p[i]=q[i];v[i]=w[i];}for(int r=0;r<200000;r++)N_pull_by_mass_count_wide_(p,v,m,5,15);}));
 printf("row %-14s rounds %6.2f steps %6.2f pull %6.2f  %ld %.17g\n",a[1],x,y,z,s,p[0]); }
