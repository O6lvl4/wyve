#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <time.h>
typedef uint64_t U; static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec+t.tv_nsec*1e-9;}
#define NI __attribute__((noinline))
NI U grow(U*v,U n,U by){U c=0;for(U k=0;k<n;k++){c+=v[k]*by;v[k]=c%1000000000;c/=1000000000;}return c;}
NI void mul(const U*a,const U*b,U*restrict o,U n,U m){for(U i=0;i<n;i++){U c=0;for(U j=0;j<m;j++){c+=o[i+j]+a[i]*b[j];o[i+j]=c%1000000000;c/=1000000000;}o[i+m]=c;}}
int main(void){enum{n=200};static U a[n],b[n],o[2*n];U x=12345,s=0;for(int i=0;i<n;i++){x=x*48271%2147483647;a[i]=x%1000000000;x=x*48271%2147483647;b[i]=x%1000000000;}
double t1=1e9,t3=1e9;for(int r=0;r<300;r++){memset(o,0,sizeof o);double t=now();mul(a,b,o,n,n);t=now()-t;if(t<t1)t1=t;s^=o[n];s^=o[n+1];t=now();for(int k=0;k<100;k++)s^=grow(o,n,4000000007ull);t=now()-t;if(t<t3)t3=t;}
printf("row c multiply %.0f\nrow c grow %.0f\n",t1*1e13/40000,t3*1e13/20000);}
