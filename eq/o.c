#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <time.h>
typedef const uint8_t*P; typedef uint64_t U; long O_order_to_(P,U,P,U);
__attribute__((noinline)) int wyve(P a,U n,P b,U m){return O_order_to_(a,n,b,m);} __attribute__((noinline)) int lib(P a,U n,P b,U m){int c=memcmp(a,b,n<m?n:m);return c?c:n<m?-1:n>m;}
static double T(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;} static int by(const void*a,const void*b){double x=*(double*)a,y=*(double*)b;return x<y?-1:x>y;}
static uint64_t s=88172645463325252u; static U R(U n){s^=s<<13;s^=s>>7;s^=s<<17;return (s>>20)%n;} static int g(int x){return (x>0)-(x<0);}
static uint8_t l[16384] __attribute__((aligned(64))),r[16384] __attribute__((aligned(64))),d[16384] __attribute__((aligned(64)));
int main(){for(int i=0;i<16384;i++)l[i]=r[i]=d[i]=R(256);for(int i=40;i<16384;i+=97)d[i]^=1+R(255);
for(int k=0;k<2000000;k++){U n=R(k&1?1500:260),m=k&2?n:R(1500),a=R(64);U M=n<m?n:m;uint8_t*x=malloc(n+64),*b=malloc(m+64);int o=R(64);memcpy(x+o,l+a,n);memcpy(b+a%64,l+a,m);if(M&&(k&4)){b[a%64+R(M)]^=1+R(255);if(k&8)b[a%64+R(M)]^=1+R(255);}if(g(wyve(x+o,n,b+a%64,m))!=g(lib(x+o,n,b+a%64,m))){printf("row WRONG %lu %lu\n",n,m);return 1;}free(x);free(b);}
int Z[][2]={{65,128},{129,300},{300,1000},{1000,1000},{4000,4000},{1000,1000}};enum{N=20000};static U p[N],q[N];double m[2][15];
for(int z=0;z<6;z++){printf("row %s %d-%d",z==5?"differ":"same",Z[z][0],Z[z][1]);for(int t=0;t<15;t++){for(int i=0;i<N;i++){p[i]=R(7000);q[i]=Z[z][0]+R(Z[z][1]-Z[z][0]+1);}for(int j=0;j<2;j++){int h=0;uint8_t*w=z==5?d:r;double a=T();for(int i=0;i<N;i++)h+=(j?wyve:lib)(l+p[i],q[i],w+p[i],q[i])>0;m[j][t]=(T()-a)/N;volatile int S=h;}}
qsort(m[0],15,8,by);qsort(m[1],15,8,by);printf(" lib %.2f wyve %.2f\n",m[0][7],m[1][7]);}}
