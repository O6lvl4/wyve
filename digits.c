// how regular has a list to be for jumps to win? Numbers of five digits, of which so many in a hundred have another length
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
typedef uint64_t U; typedef int64_t I;
int Race_largestOf_count_(const uint8_t*,U);
__attribute__((noinline)) int c_largest(const uint8_t* list, U n) { int most = 0, value = 0; for (U i = 0; i < n; i++) { uint8_t c = list[i]; if (c == ',') { if (value > most) most = value; value = 0; } else value = value * 10 + c - 48; } return value > most ? value : most; }
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec+t.tv_nsec*1e-9;}
enum{T=1<<20};static uint8_t t[T+4096];static volatile I sink;
int main(int argc,char**argv){int K[]={1,2,3,4,5,6,7,8,9};for(int p=0;p<9;p++){srand(5);for(int i=0,k=K[p];i<T+4096;i++)if(k==0){t[i]=',';k=argc>2?1+rand()%K[p]:K[p];}else{t[i]='0'+rand()%10;k--;}
  double b[2]={1e9,1e9};I w[2];enum{S=1000};for(int go=0;go<15;go++)for(int k=0;k<2;k++){I h=0;double q=now();for(U at=0;at+S<=T;at+=S)h+=k?Race_largestOf_count_(t+at,S):c_largest(t+at,S);q=now()-q;if(q<b[k])b[k]=q;w[k]=h;}
  printf("skew %s %d %d %.3f%s\n",argv[1],argc>2?2:1,K[p],b[1]/b[0],w[0]!=w[1]?" WRONG":"");}}
