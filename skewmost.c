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
int main(int argc,char**argv){int P[]={0,1,2,3,5,10,20,40,100},S[]={12,25,60,100,200,1000,262144};for(int s=0;s<7;s++)for(int p=0;p<9;p++){srand(5);for(int i=0,k=5;i<T+4096;i++)if(k==0){t[i]=',';k=rand()%100<P[p]?1+rand()%8:5;}else{t[i]='0'+rand()%10;k--;}
  double b[2]={1e9,1e9};I w[2];for(int go=0;go<15;go++)for(int k=0;k<2;k++){I h=0;double q=now();for(U at=0;at+S[s]<=T;at+=S[s])h+=k?Race_largestOf_count_(t+at,S[s]):c_largest(t+at,S[s]);q=now()-q;if(q<b[k])b[k]=q;w[k]=h;}
  printf("skew %s %d %d %.3f%s\n",argv[1],S[s],P[p],b[1]/b[0],w[0]!=w[1]?" WRONG":"");}}
