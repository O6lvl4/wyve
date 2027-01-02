#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <time.h>
#define N 4096
#define A(X) X(sin_old) X(sin_new) X(sin_lib) X(cos_old) X(cos_new) X(cos_lib)
#define P(n) void n(const float*,float*,int); float n##_one(const float*,int);
A(P) static double T(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;} static int by(const void*a,const void*b){double x=*(double*)a,y=*(double*)b;return x<y?-1:x>y;}
static uint64_t s=88172645463325252u; static float rnd(){s^=s<<13;s^=s>>7;s^=s<<17;return 200*((s>>11)*0x1p-53)-100;}
int main(){static float x[N],o[N];volatile float S;
#define R(n){double m[2][41];for(int r=0;r<41;r++){for(int i=0;i<N;i++)x[i]=rnd();double q=T();n(x,o,N);m[0][r]=T()-q;S=o[7];q=T();S=n##_one(x,N);m[1][r]=T()-q;}qsort(m[0],41,8,by);qsort(m[1],41,8,by);printf("row %-8s array %.3f ns  one %.2f ns\n",#n,m[0][20]/N,m[1][20]/N);}
A(R)}
