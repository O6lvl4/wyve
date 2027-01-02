#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <time.h>
typedef const uint8_t*P; typedef uint64_t U; typedef int F(P,P,U);
F plain128,line128,plain64,line64,two128; _Bool E_same_as_(P,U,P,U);
__attribute__((noinline)) int wyve(P a,P b,U n){return E_same_as_(a,n,b,n);} __attribute__((noinline)) int lib(P a,P b,U n){return !memcmp(a,b,n);}
static double T(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;} static int by(const void*a,const void*b){double x=*(double*)a,y=*(double*)b;return x<y?-1:x>y;}
static uint64_t s=88172645463325252u; static U R(U n){s^=s<<13;s^=s>>7;s^=s<<17;return (s>>20)%n;}
static uint8_t l[16384] __attribute__((aligned(64))),r[16384] __attribute__((aligned(64))),d[16384] __attribute__((aligned(64)));
int main(){for(int i=0;i<16384;i++)l[i]=r[i]=d[i]='a'+R(26);for(int i=40;i<16384;i+=97)d[i]^=1;
F*f[]={lib,wyve,plain128,line128,plain64,line64,two128};const char*nm[]={"lib","wyve","plain128","line128","plain64","line64","two128"};
int Z[][2]={{129,300},{300,1000},{1000,1000},{4000,4000},{1000,1000}};enum{N=20000};static U p[N],q[N];static double m[7][15];
// all functions say the same
for(int k=0;k<300000;k++){U n=129+R(2000),a=R(3000);uint8_t*b=malloc(n+64);int o=R(64);memcpy(b+o,l+a,n);int df=R(2);if(df)b[o+R(n)]^=1<<R(8);for(int j=1;j<7;j++)if(!!f[j](l+a,b+o,n)==df){printf("row WRONG %s %lu\n",nm[j],(unsigned long)n);return 1;}free(b);}
for(int z=0;z<5;z++){printf("row %s %d-%d",z==4?"differ":"same",Z[z][0],Z[z][1]);for(int t=0;t<15;t++){for(int i=0;i<N;i++){p[i]=R(7000);q[i]=Z[z][0]+R(Z[z][1]-Z[z][0]+1);}for(int j=0;j<7;j++){int h=0;uint8_t*w=z==4?d:r;double a=T();for(int i=0;i<N;i++)h+=f[j](l+p[i],w+p[i],q[i]);m[j][t]=(T()-a)/N;volatile int S=h;}}
for(int j=0;j<7;j++){qsort(m[j],15,8,by);printf(" %s %.2f",nm[j],m[j][7]);}puts("");}}
