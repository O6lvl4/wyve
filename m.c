#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include <time.h>
typedef uint64_t U; void c_times(const U*,U,const U*,U,U*),k_times(const U*,U,const U*,U,U*); U c_scale(U*,U,U);
void Big_times_count_by_count_into_count_(const U*,U,const U*,U,U*,U); U Big_scale_count_by_(U*,U,U),Big_arrays_(int);
static U a[1000],b[1000],o[2001];
static double t(void){struct timespec q;clock_gettime(CLOCK_MONOTONIC,&q);return q.tv_sec*1e9+q.tv_nsec;}
#define R(name,per,E) {double z=1e18;for(int k=0;k<15;k++){memset(o,0,sizeof o);double s=t();E;s=t()-s;if(s<z)z=s;}printf("row %-14s %6.3f ns\n",name,z/(per));}
int main(void){for(int i=0;i<1000;i++){a[i]=i*7919331ull%1000000000;b[i]=i*6700417ull%1000000000;}
 for(int n=20;n<=500;n*=5){printf("row == n %d\n",n);R("C",n*n,c_times(a,n,b,n,o))U want=o[n];R("C, checked",n*n,k_times(a,n,b,n,o))R("Wyve",n*n,Big_times_count_by_count_into_count_(a,n,b,n,o,2000))if(o[n]!=want)puts("WRONG");R("Wyve, arrays",n*n,want=Big_arrays_(n))
 static U sc[1000];R("C scale",n*100,({memcpy(sc,a,8*n);for(int r=0;r<100;r++)c_scale(sc,n,1234567);}))R("Wyve scale",n*100,({memcpy(sc,a,8*n);for(int r=0;r<100;r++)Big_scale_count_by_(sc,n,1234567);}))}}
