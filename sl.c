#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
typedef uint64_t U; typedef int64_t I;
I Race_sumOf_count_(const uint8_t*,U); int Race_largestOf_count_(const uint8_t*,U);
__attribute__((noinline)) I c_sum(const uint8_t* s, size_t n) { I sum = 0, v = 0; for (size_t i = 0; i < n; i++) if (s[i] == ',') { sum += v; v = 0; } else v = v * 10 + s[i] - 48; return sum + v; }
__attribute__((noinline)) int c_largest(const uint8_t* list, U n) { int most = 0, value = 0; for (U i = 0; i < n; i++) { uint8_t c = list[i]; if (c == ',') { if (value > most) most = value; value = 0; } else value = value * 10 + c - 48; } return value > most ? value : most; }
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec+t.tv_nsec*1e-9;}
enum{T=1<<20};static uint8_t t[T+4096];static volatile I sink;
int main(int argc,char**argv){srand(5);for(int i=0,k=3;i<T+4096;i++)if(k==0){t[i]=',';k=1+rand()%6;}else{t[i]='0'+rand()%10;k--;}
 int S[]={5,12,25,40,60,100,1000,-1};for(int s=0;s<8;s++){double b[4]={1e9,1e9,1e9,1e9};I w[4];
  for(int go=0;go<12;go++)for(int k=0;k<4;k++){I h=0;double q=now();srand(9);U at=0;while(at+(U)(S[s]<0?64:S[s])<=T){U n=S[s]<0?(U)(4+(at*2654435761u>>7)%60):(U)S[s];if(at+n>T)break;h+=k==0?c_sum(t+at,n):k==1?Race_sumOf_count_(t+at,n):k==2?c_largest(t+at,n):Race_largestOf_count_(t+at,n);at+=n;}q=now()-q;if(q<b[k])b[k]=q;w[k]=h;}
  if(w[0]!=w[1]||w[2]!=w[3])puts("WRONG");printf("row %s %d sum %.3f largest %.3f\n",argv[1],S[s],b[1]/b[0],b[3]/b[2]);}}
