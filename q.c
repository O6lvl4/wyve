#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <time.h>
#include <stddef.h>
void Nests_product_with_rows_mid_wide_into_(const int*,const int*,size_t,size_t,size_t,int*);void Nests_grey_all_count_into_(const uint8_t*,size_t,size_t,int*);void Nests_threes_all_count_into_means_(const int*,size_t,size_t,int*,double*);void Nests_apart_from_count_rows_wide_into_(const int*,const int*,size_t,size_t,size_t,int*);
void c_prod(const int*restrict,const int*restrict,size_t,size_t,size_t,int*restrict);void c_grey(const uint8_t*restrict,size_t,int*restrict);void c_threes(const int*restrict,size_t,int*restrict,double*restrict);void c_apart(const int*restrict,const int*restrict,size_t,size_t,int*restrict);
#ifdef __APPLE__
#define K CLOCK_UPTIME_RAW
#else
#define K CLOCK_MONOTONIC
#endif
double now(){struct timespec t;clock_gettime(K,&t);return t.tv_sec*1e9+t.tv_nsec;}
#define T(name,div,W,C) {double tt[2]={1e9,1e9};for(int t=0;t<400;t++){double s=now();for(int j=0;j<20;j++){W;}s=(now()-s)/20/(div);if(s<tt[0])tt[0]=s;s=now();for(int j=0;j<20;j++){C;}s=(now()-s)/20/(div);if(s<tt[1])tt[1]=s;}printf("row %-22s %7.2f %7.2f %5.2f\n",name,tt[0],tt[1],tt[0]/tt[1]);}
int main(){static int x[9000],y[9000],o[9000];static uint8_t b[9000];static double m[9000];for(int i=0;i<9000;i++){x[i]=rand()%100-50;y[i]=rand()%100-50;b[i]=rand();}
int S[]={4,8,16,32};for(int k=0;k<4;k++){size_t n=S[k];char s[40];sprintf(s,"product %zux%zu",n,n);T(s,(double)n*n,Nests_product_with_rows_mid_wide_into_(x,y,n,n,n,o),c_prod(x,y,n,n,n,o))}
T("grey, 4 bytes",2000.,Nests_grey_all_count_into_(b,8000,2000,o),c_grey(b,2000,o))
T("threes",2000.,Nests_threes_all_count_into_means_(x,6000,2000,o,m),c_threes(x,2000,o,m))
T("apart, 8",1000.,Nests_apart_from_count_rows_wide_into_(x,y,1008,1000,8,o),c_apart(x,y,1000,8,o))}
