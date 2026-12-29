#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
typedef uint64_t U; typedef int64_t I; typedef const uint8_t* P;
#define NI __attribute__((noinline))
typedef I(*F)(P,U,P,U,const U*,const U*,U);
#define D(n) I n(P,U,P,U,const U*,const U*,U);
D(e0)D(e1)D(e2)D(e3)D(o3)D(o0)D(o1)D(o2)
NI I elib(P a,U an,P b,U bn,const U*s,const U*l,U n){I t=0;for(U i=0;i<n;i++)t+=memcmp(a+s[i],b+s[i],l[i])==0;return t;}
NI I olib(P a,U an,P b,U bn,const U*s,const U*l,U n){I t=0;for(U i=0;i<n;i++){int d=memcmp(a+s[i],b+s[i],l[i]);t+=(d>0)-(d<0);}return t;}
static uint8_t A[8192],B[8192];static U s[65536],l[65536];
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e6+t.tv_nsec/1e3;}
static int cmp(const void*a,const void*b){double x=*(double*)a,y=*(double*)b;return(x>y)-(x<y);}
static void race(const char*what,F*v,int K,P b,int lo,int hi){enum{R=81};static double t[8][R];for(int mixed=0;mixed<2;mixed++){U n=mixed?65536:8192;srand(7);for(U i=0;i<n;i++){s[i]=mixed?rand()%7000:i%64;l[i]=lo+rand()%(hi-lo+1);}
 I want=v[0](A,8192,b,8192,s,l,n);for(int r=0;r<R;r++)for(int j=0;j<K;j++){int k=(j+r)%K;double x=now();I g=0;for(int q=0;q<(mixed?1:16);q++)g=v[k](A,8192,b,8192,s,l,n);t[k][r]=(now()-x)/(mixed?1:16);if(g!=want){printf("WRONG %s %d\n",what,k);exit(1);}}
 printf("long %-12s %4d-%-4d %-5s",what,lo,hi,mixed?"mixed":"");for(int k=0;k<K;k++){qsort(t[k],R,8,cmp);if(!k)printf(" lib %.2f ns |",t[0][R/2]*1e3/n);else printf(" %.2f",t[k][R/2]/t[0][R/2]);}puts("");}}
int main(void){for(int i=0;i<8192;i++)A[i]=B[i]='a'+rand()%26;for(int i=40;i<8192;i+=97)B[i]^=1;F e[]={elib,e0,e1,e2,e3},o[]={olib,o0,o1,o2,o3};
 int L[][2]={{4,32},{33,64},{65,128},{129,300},{1000,1000}};for(int i=0;i<5;i++){race("equal",e,5,B,L[i][0],L[i][1]);race("equal, same",e,5,A,L[i][0],L[i][1]);race("order",o,5,B,L[i][0],L[i][1]);race("order, same",o,5,A,L[i][0],L[i][1]);}}
