#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include "each.h"
#define L 4096
static double T(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
#define D(f,t,lo,hi) void c_##f(const t*,const t*,t*,uint64_t); t c_##f##_chain(const t*,const t*,uint64_t); void Numbers_##f##_and_into_count_(const t*,const t*,t*,uint64_t); t Numbers_##f##Chain_and_count_(const t*,const t*,uint64_t);
EACH_NUMBER(D)
volatile double S; static uint64_t s=88172645463325252u; static double rnd(){s^=s<<13;s^=s>>7;s^=s<<17;return (s>>11)*0x1p-53;}
static int by(const void*a,const void*b){double x=*(double*)a,y=*(double*)b;return x<y?-1:x>y;}
#define G(f,t,lo,hi) {static t a[L],b[L],o[L];double m[4][25];for(int r=0;r<25;r++){for(int i=0;i<L;i++){a[i]=lo+((hi)-(lo))*rnd();b[i]=6*rnd()-3;}double q=T();\
 q=T();S=c_##f##_chain(a,b,L);m[0][r]=T()-q;q=T();S=Numbers_##f##Chain_and_count_(a,b,L);m[1][r]=T()-q;q=T();c_##f(a,b,o,L);S=o[9];m[2][r]=T()-q;q=T();Numbers_##f##_and_into_count_(a,b,o,L);S=o[9];m[3][r]=T()-q;}\
 for(int k=0;k<4;k++)qsort(m[k],25,8,by);printf("num " #f " %.3f %.3f %.2f %.2f\n",m[1][12]/m[0][12],m[3][12]/m[2][12],m[1][12]/L,m[3][12]/L);}
int main(){ EACH_NUMBER(G) }
