#include <dlfcn.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
typedef uint64_t U; typedef uint8_t B;
typedef int64_t(*W)(const B*,U,const B*,U,const U*,const U*,U);
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
__attribute__((noinline)) static int64_t c_order(const B*a,U an,const B*b,U bn,const U*s,const U*l,U n){int64_t r=0;for(U i=0;i<n;i++){int c=memcmp(a+s[i],b+s[i],l[i]);r+=(c>0)-(c<0);}return r;}
static B left[8192],right[8192];
int main(int argc,char**argv){
  srand(1);for(int i=0;i<8192;i++)left[i]=right[i]='a'+rand()%26;for(int i=40;i<8192;i+=97)right[i]^=1;
  W ws[12]={c_order};const char*ns[12]={"c"};int K=1;
  for(int i=1;i<argc;i++){void*h=dlopen(argv[i],RTLD_NOW|RTLD_LOCAL);if(!h){puts(dlerror());return 1;}ws[K]=(W)dlsym(h,"Race_order_and_starts_lengths_count_");ns[K++]=argv[i]+2;}
  struct{const char*n;U lo,hi;int same;}cs[]={{"1000 same",1000,1000,1},{"300-1000 same",300,1000,1},{"129-300 same",129,300,1},{"65-128 same",65,128,1},{"1000 mixed",1000,1000,0},{"4-32 mixed",4,32,0},{"33-64 mixed",33,64,0}};
  printf("order: %-14s","ns");for(int k=0;k<K;k++)printf("%10s",ns[k]);puts("");enum{CNT=100};
  for(int c=0;c<7;c++){U s[CNT*20],l[CNT*20];U cnt=cs[c].same?CNT:CNT*20;srand(7);for(U i=0;i<cnt;i++){s[i]=rand()%7000;l[i]=cs[c].lo+rand()%(cs[c].hi-cs[c].lo+1);}
    double b[12];int64_t r[12];for(int k=0;k<K;k++)b[k]=1e18;
    for(int q=0;q<300;q++)for(int k=0;k<K;k++){double t=now();for(int j=0;j<(cs[c].same?20:2);j++)r[k]=ws[k](left,8192,cs[c].same?left:right,8192,s,l,cnt);t=(now()-t)/(cs[c].same?20:2)/cnt;if(t<b[k])b[k]=t;}
    printf("order: %-14s",cs[c].n);for(int k=0;k<K;k++){if(r[k]!=r[0])printf(" WRONG");printf("%10.2f",b[k]);}printf("  |");for(int k=1;k<K;k++)printf(" %.2f",b[k]/b[0]);puts("");}
}
