// Every step of signed.wyv next to where it overflows, against what C finds out about it.
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <signal.h>
#include <setjmp.h>
typedef int64_t I; I Signed_digit_after_(uint8_t,I), Signed_twice_less_(I,uint8_t), Signed_square_(I); 
static sigjmp_buf j; static void h(int s){siglongjmp(j,1);}
int main(){signal(SIGTRAP,h);signal(SIGILL,h);long bad=0,n=0,traps=0;I e[]={0,1ll<<48,1ll<<47,922337203685477580ll,INT64_MAX,1ll<<62,3037000499ll};
 for(int q=0;q<7;q++)for(int s=-1;s<=1;s+=2)for(int d=-300;d<=300;d++)for(int c=0;c<256;c+=(q==3||q==1)?1:5)for(int k=0;k<3;k++){I v=(I)((uint64_t)e[q]*s+d),w,x;int t;
  if(k==0)t=__builtin_mul_overflow(v,10,&w)||__builtin_add_overflow(w,(I)c,&w)||__builtin_sub_overflow(w,48,&w);else if(k==1)t=__builtin_mul_overflow(v,2,&w)||__builtin_sub_overflow(w,(I)c*3,&w);else t=__builtin_mul_overflow(v,v,&w)||__builtin_add_overflow(w,1,&w);
  volatile int trapped=0;if(sigsetjmp(j,1)==0)x=k==0?Signed_digit_after_(c,v):k==1?Signed_twice_less_(v,c):Signed_square_(v);else trapped=1;n++;traps+=t;bad+=trapped!=t||(!t&&x!=w);}
 printf("%ld tried, %ld of them overflow, %ld wrong\n",n,traps,bad);return bad!=0;}
