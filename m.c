#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
typedef uint64_t U; typedef uint8_t B; typedef int64_t(*F)(const B*,U);
__attribute__((noinline)) int64_t c_sum(const B*s,U n){int64_t sum=0,v=0;for(U i=0;i<n;i++)if(s[i]==','){sum+=v;v=0;}else v=v*10+s[i]-48;return sum+v;}
int64_t L_plain_count_(const B*,U),L_said_count_(const B*,U),L_picked_count_(const B*,U);
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
enum{T=1<<17}; static B mixed[T],fixed[T];
int main(void){srand(1);for(int i=0,k=3;i<T;i++)if(!k){mixed[i]=',';k=1+rand()%6;}else{mixed[i]='0'+rand()%10;k--;}
 for(int i=0;i<T;i++)fixed[i]=i%7==6?',':'0'+rand()%10;
 F fs[]={c_sum,L_plain_count_,L_said_count_,L_picked_count_};const char*ns[]={"c","plain","said","picked"};U sizes[]={12,25,60,120,240,T};
 printf("lists: %-12s","ns/byte");for(int k=0;k<4;k++)printf("%8s",ns[k]);puts("");
 for(int m=0;m<2;m++)for(int z=0;z<6;z++){const B*t=m?fixed:mixed;U n=sizes[z];double b[4]={1e18,1e18,1e18,1e18};int64_t r[4];
  for(int q=0;q<60;q++)for(int k=0;k<4;k++){int64_t h=0;double a=now();for(U i=0;i+n<=T;i+=n)h+=fs[k](t+i,n);a=(now()-a)/T;if(a<b[k])b[k]=a;r[k]=h;}
  printf("lists: %-5s%7lu",m?"fixed":"mixed",(unsigned long)n);for(int k=0;k<4;k++){if(r[k]!=r[0])printf(" WRONG");printf("%8.3f",b[k]);}printf("  |");for(int k=1;k<4;k++)printf(" %.2f",b[k]/b[0]);puts("");}}
