// `list` and `fresh` of signed.wyv for lengths up to 110, starting next to what a loop asks about its
// numbers (2^23, 2^31, 2^36, 2^48, 2^61) and next to where they overflow, against C that checks every step.
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <signal.h>
#include <setjmp.h>
typedef int64_t I; typedef uint64_t U;
I Signed_list_count_from_onto_(const uint8_t*,U,I,I), Signed_fresh_count_(const uint8_t*,U);
static sigjmp_buf j; static void h(int s){siglongjmp(j,1);}
// 1 if it overflows
static int slow(const uint8_t*s,U n,I v,I sum,I*r){
  for(U i=0;i<n;i++){
    if(s[i]<128){if(__builtin_add_overflow(sum,v,&sum))return 1;v=0;}
    else if(__builtin_mul_overflow(v,10,&v)||__builtin_add_overflow(v,(I)s[i],&v)||__builtin_sub_overflow(v,48,&v))return 1;}
  return __builtin_sub_overflow(sum,v,r);}
int main(){
  signal(SIGTRAP,h);signal(SIGILL,h);
  I e[]={0,1ll<<23,1ll<<31,1ll<<36,1ll<<48,1ll<<61,INT64_MAX},v0[700];int m=0;
  for(int q=0;q<7;q++)for(int s=-1;s<=1;s+=2)for(int d=-2;d<=2;d++)v0[m++]=(I)((U)e[q]*s+d);
  long bad=0,n=0,traps=0;srand(7);
  for(int a=0;a<m;a++)for(int b=0;b<m;b++)for(int len=0;len<=110;len+=len<18||(len>44&&len<62)||(len>76&&len<86)||len>92?1:5)for(int kind=0;kind<4;kind++){
    uint8_t*s=malloc(len?len:1);
    for(int i=0;i<len;i++)s[i]=kind==0?128:kind==1?(rand()%3?128+rand()%10:9):kind==2?(i%8==7?0:255):rand()&255;
    I w=0;volatile I x=0;volatile int trapped=0;int t=slow(s,len,v0[a],v0[b],&w);
    if(sigsetjmp(j,1)==0)x=Signed_list_count_from_onto_(s,len,v0[a],v0[b]);else trapped=1;
    n++;traps+=t;bad+=trapped!=t||(!t&&x!=w);free(s);}
  // from zero: in long runs of the largest byte it overflows after 18, and now and then something ends a run
  for(int len=0;len<=70;len++)for(int k=0;k<3000;k++){
    uint8_t*s=malloc(len?len:1);int every=1+k%40;
    for(int i=0;i<len;i++)s[i]=k%5==0?(i%every==every-1?0:255):k%5==1?(rand()%every?255:7):k%5==2?(rand()%every?128+rand()%128:9):k%5==3?255-(rand()%every==0):rand()&255;
    I w=0;volatile I x=0;volatile int trapped=0;int t=slow(s,len,0,0,&w);
    if(sigsetjmp(j,1)==0)x=Signed_fresh_count_(s,len);else trapped=1;
    n++;traps+=t;bad+=trapped!=t||(!t&&x!=w);free(s);}
  printf("%ld tried, %ld of them overflow, %ld wrong\n",n,traps,bad);return bad!=0;}
