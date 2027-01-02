#include <math.h>
#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include <time.h>
#include "tab.h"
static inline uint64_t u(double x){uint64_t b;memcpy(&b,&x,8);return b;} static inline double D(uint64_t b){double x;memcpy(&x,&b,8);return x;}
#define M 0xFFFFFFFFFFFFFull
__attribute__((noinline)) double odd(double x){return x==0?-1.0/0.0:x>0?x:0.0/0.0;}
static double P[512],Q[1024],P2[512],Q2[1024];
#define ASKF (!(x>=0x1p-1022)|!(x<1.0/0.0))
#define ASKI (u(x)-0x0010000000000000ull>=0x7FE0000000000000ull)
#define OLD uint64_t b=u(x)+0x96AAB00000000ull,j=(b>>44)&255;double k=D((b>>52)|0x4330000000000000ull)-4503599627371519.0,z0=D((b&M)+0x3FE6955500000000ull);
#define NEW uint64_t b=u(x),t0=b-0x3FE6955500000000ull,j=(t0>>44)&255;double k=(double)((int64_t)t0>>52),z0=D(b-(t0&0xFFF0000000000000ull));
#define END(I,L,R) double r=fma(z0,I,-1.0),t=fma(k,0x1.62e42fefa38p-1,L),h=t+r,l=((t-h)+r)+fma(k,0x1.ef35793c7673p-45,R),z=r*r,\
 p=fma(z,fma(r,-0x1.55563d0d63c21p-3,0x1.999a69f9ef7ccp-3),fma(r,-0x1.ffffffffcca71p-3,0x1.5555555545289p-2)); return h+(fma(r*z,p,z*-0.5)+l);
#define END2(I,L,R) double r=fma(z0,I,-1.0),t=k+L,a=r*0x1.71547652b82fep+0,h=t+a,l=((t-h)+a)+(fma(r,0x1.71547652b82fep+0,-a)+fma(r,0x1.777d0ffda0d24p-56,R)),z=r*r,\
 p=fma(z,fma(r,-0x1.ec71ec106089p-3,0x1.27775b5ec79c1p-2),fma(r,-0x1.715476529325dp-2,0x1.ec709dc388eap-2)); return h+(fma(r*z,p,z*-0x1.71547652b82fep-1)+l);
#define F(n,ASK,S,E) static inline double n(double x){if(__builtin_expect(ASK,0))return odd(x);S E}
F(old,ASKF,OLD,END(Nr[j],Lh[j],Ll[j])) F(ask,ASKI,OLD,END(Nr[j],Lh[j],Ll[j])) F(split,ASKI,NEW,END(Nr[j],Lh[j],Ll[j])) F(pair,ASKI,NEW,END(Nr[j],P[j*2],P[j*2+1])) F(four,ASKI,NEW,END(Q[j*4],Q[j*4+1],Q[j*4+2]))
F(old2,ASKF,OLD,END2(Nr[j],Mh[j],Ml[j])) F(ask2,ASKI,OLD,END2(Nr[j],Mh[j],Ml[j])) F(split2,ASKI,NEW,END2(Nr[j],Mh[j],Ml[j])) F(pair2,ASKI,NEW,END2(Nr[j],P2[j*2],P2[j*2+1])) F(four2,ASKI,NEW,END2(Q2[j*4],Q2[j*4+1],Q2[j*4+2]))
#define L(n) __attribute__((noinline)) double all_##n(const double*x,size_t c){double s=0;for(size_t i=0;i<c;i++)s+=n(x[i]);return s;} __attribute__((noinline)) double chain_##n(const double*x,size_t c){double s=1;for(size_t i=0;i<c;i++)s=n(s*s+x[i]);return s;}
L(old)L(ask)L(split)L(pair)L(four)L(log)L(old2)L(ask2)L(split2)L(pair2)L(four2)L(log2)
static double now(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
static uint64_t r=88172645463325252ull;static double rnd(){r^=r<<13;r^=r>>7;r^=r<<17;return (r>>11)*0x1p-53;}
#define N 4000
static double x[N];volatile double sink; typedef double(*G)(const double*,size_t);
int main(void){for(int j=0;j<256;j++){P[j*2]=Lh[j];P[j*2+1]=Ll[j];P2[j*2]=Mh[j];P2[j*2+1]=Ml[j];Q[j*4]=Q2[j*4]=Nr[j];Q[j*4+1]=Lh[j];Q[j*4+2]=Ll[j];Q2[j*4+1]=Mh[j];Q2[j*4+2]=Ml[j];}
 const char*n[]={"old","ask","split","pair","four","libc"}; G g[4][6]={{all_old,all_ask,all_split,all_pair,all_four,all_log},{chain_old,chain_ask,chain_split,chain_pair,chain_four,chain_log},{all_old2,all_ask2,all_split2,all_pair2,all_four2,all_log2},{chain_old2,chain_ask2,chain_split2,chain_pair2,chain_four2,chain_log2}};
 const char*w[]={"all-log","chain-log","all-log2","chain-log2"};printf("row what       ");for(int i=0;i<6;i++)printf("%7s",n[i]);puts("");
 for(int q=0;q<4;q++){double b[6];for(int i=0;i<6;i++)b[i]=1e30;for(int e=0;e<60;e++){for(int i=0;i<N;i++)x[i]=ldexp(0.5+rnd(),(int)(rnd()*40)-20);double v[6];
  for(int i=0;i<6;i++){double t=now();for(int k=0;k<20;k++){v[i]=sink=g[q][i](x,N);__asm__ volatile("":::"memory");}t=(now()-t)/N/20;if(t<b[i])b[i]=t;if(i<5&&v[i]!=v[0])printf("OTHER %d %d\n",q,i);}}
  printf("row %-11s",w[q]);for(int i=0;i<6;i++)printf("%7.3f",b[i]/b[5]);printf("  %.3f ns\n",b[5]);}}
