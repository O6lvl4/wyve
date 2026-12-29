#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
typedef int64_t I; typedef const uint8_t* P; typedef I(*F)(P,uint64_t);
#define NI __attribute__((noinline))
#define D(n) I n(P,uint64_t);
D(w0)D(w1)D(w2)D(w3)
NI I c_sum(P s,size_t n){int64_t sum=0,v=0;for(size_t i=0;i<n;i++)if(s[i]==','){sum+=v;v=0;}else v=v*10+s[i]-48;return sum+v;}
enum{T=1000000};static uint8_t A[T],B[T];
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e6+t.tv_nsec/1e3;}
static int cmp(const void*a,const void*b){double x=*(double*)a,y=*(double*)b;return(x>y)-(x<y);}
NI I each(F f,P t,size_t z){I h=0;for(size_t i=0;i+z<=T;i+=z)h+=f(t+i,z);return h;}
int main(void){for(int i=0;i<T;i++)A[i]=i%7==6?',':'0'+rand()%10;for(int i=0,k=3;i<T;i++)if(k==0){B[i]=',';k=1+rand()%6;}else{B[i]='0'+rand()%10;k--;}
 F f[]={c_sum,w0,w1,w2,w3};enum{K=5,R=61};static double t[K][R];size_t z[]={12,25,40,60,200,T};
 for(int m=0;m<2;m++)for(int q=0;q<6;q++){P x=m?B:A;I want=each(c_sum,x,z[q]);for(int r=0;r<R;r++)for(int j=0;j<K;j++){int k=(j+r)%K;double s=now();I g=each(f[k],x,z[q]);t[k][r]=now()-s;if(g!=want){printf("WRONG %d\n",k);return 1;}}
  printf("long sum %7zu %-5s",z[q],m?"mixed":"");for(int k=0;k<K;k++){qsort(t[k],R,8,cmp);if(!k)printf(" lib %.0f ns |",t[0][R/2]*1e3/(T/z[q]));else printf(" %.2f",t[k][R/2]/t[0][R/2]);}puts("");}}
