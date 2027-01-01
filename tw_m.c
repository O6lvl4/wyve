#include <stdio.h>
#include <stdint.h>
#include <time.h>
typedef uint64_t U; typedef uint8_t B; typedef double D;
uint32_t Twenty_hash_count_(const B*,U),Twenty_mix_rounds_(uint32_t,int); int Twenty_sum_count_(const int*,U); void Twenty_curve_into_count_(const D*,D*,U); int64_t Twenty_most_count_(const int*,U); U Twenty_first_count_(const B*,U);
static B b[16000]; static int x[16000]; static D d[2000],e[2000];
static double t(void){struct timespec q;clock_gettime(CLOCK_MONOTONIC,&q);return q.tv_sec*1e6+q.tv_nsec/1e3;}
#define R(n,E) {double z=1e18;volatile int64_t k=0;for(int i=0;i<15;i++){double s=t();for(int r=0;r<20;r++){k+=(int64_t)(E);__asm__ volatile("":::"memory");}s=(t()-s)/20;if(s<z)z=s;}printf("row %s %s %.2f %.2f\n",v[1],n,z,z);}
int main(int c,char**v){for(int i=0;i<16000;i++){b[i]=i*7919>>3;x[i]=i*7919%1000;}for(int i=0;i<2000;i++)d[i]=i*.0005;
R("hash",Twenty_hash_count_(b,16000))R("sum",Twenty_sum_count_(x,16000))R("curve",(Twenty_curve_into_count_(d,e,2000),0))R("most",Twenty_most_count_(x,16000))R("first",Twenty_first_count_(b,16000))R("mix",Twenty_mix_rounds_(5,100))}
