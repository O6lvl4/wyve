#include <stdio.h>
#include <stdint.h>
#include <time.h>
#include <string.h>
void wide(int64_t*,int64_t,int64_t,int64_t),narrow(int64_t*,int64_t,int64_t,int64_t),plain(int64_t*,int64_t,int64_t,int64_t);
static int64_t a[1000000],b[1000000];
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e3+t.tv_nsec/1e6;}
int main(void){ void(*f[])(int64_t*,int64_t,int64_t,int64_t)={wide,narrow,plain}; const char*n[]={"wide","narrow","plain"};
 for(int s=0;s<2;s++) for(int k=0;k<3;k++){ int64_t z=s?1000000:4096; double best=1e9; int turns=s?20:2000; for(int q=0;q<9;q++){ double t=now(); for(int r=0;r<turns;r++) f[k](b,0,z,r%500); t=now()-t; if(t<best)best=t; } wide(a,0,z,(turns-1)%500); printf("row %s %s %.3f ns %s\n",s?"1M":"4096",n[k],best*1e6/turns/z,memcmp(a,b,z*8)?"WRONG":""); } }
