#include "w.h"
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
static double T(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
#define L 2048
static uint8_t b[L*1024+64]; static unsigned s=7; static unsigned any(){s=s*1664525u+1013904223u;return s>>7;}
static void fill(size_t n,int kind,int l){ // random lengths, or all alike, or random bytes
  for(int j=0;j<L;j++){P q=b+j*n;uint8_t*p=(uint8_t*)q;size_t i=0;while(i<n){int d=kind==0?1+any()%6:kind==1?l:kind==2?1+any()%12:7+any()%3;for(int k=0;k<d&&i<n;k++)p[i++]=48+any()%10;if(i<n)p[i++]=44;}}}
int64_t Race_sumOf_count_(P,size_t); volatile int64_t S;
int main(){ for(int j=0;j<2000000;j++){size_t n=any()%90;uint8_t x[96];int q=any()%3;for(size_t i=0;i<n;i++)x[i]=any()%(q==0?4:12)==0?44:q==2?any():48+any()%10; if(c_sum(x,n)!=whole(x,n)){printf("WRONG %zu\n",n);return 1;}}
 size_t ns[]={12,25,60,200,1000}; const char*kn[]={"1-6","alike4","1-12","7-9","alike2"};
 for(int z=0;z<5;z++)for(int k=0;k<5;k++){size_t n=ns[z];double m[4],tot[4][41];int64_t(*f[4])(P,size_t)={c_sum,jump,whole,Race_sumOf_count_};
  for(int r=0;r<41;r++){fill(n,k==4?1:k,k==4?2:4);for(int a=0;a<4;a++){int g=(a+r)%4;double t=T();for(int j=0;j<L;j++)S+=f[g](b+j*n,n);tot[g][r]=T()-t;}}
  for(int g=0;g<4;g++){for(int i=1;i<41;i++)for(int j=i;j>0&&tot[g][j]<tot[g][j-1];j--){double x=tot[g][j];tot[g][j]=tot[g][j-1];tot[g][j-1]=x;}m[g]=tot[g][20]/L;}
  printf("row %zu/%s c %.1f jump %.2f whole %.2f wyve %.2f\n",n,kn[k],m[0],m[1]/m[0],m[2]/m[0],m[3]/m[0]);}}
