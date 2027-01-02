#include <math.h>
#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include <time.h>
#include "t.h"
static inline uint64_t u(double x){uint64_t b;memcpy(&b,&x,8);return b;} static inline double D(uint64_t b){double x;memcpy(&x,&b,8);return x;}
__attribute__((noinline)) double odd(double x){return x>0?1.0/0.0:x<0?0:x;}
static uint64_t X[128],P[256];
#define HE double q=fma(x,0x1.71547652b82fep7,6755399441186688.0),n=q-6755399441186688.0;uint64_t b=u(q),i=b&127;double d=fma(-n,0x1.62e42fefa39efp-8,x)-n*0x1.abc9e3b39803fp-63,w=d*d;
#define HF double q=fma(x,0x1.71547652b82fep7,6755399441186688.0),n=q-6755399441186688.0;uint64_t b=u(q),i=b&127;double d=fma(-n,0x1.abc9e3b39803fp-63,fma(-n,0x1.62e42fefa39efp-8,x)),w=d*d;
#define PE(R) double p=fma(w,fma(fma(0x1.111115c2f8786p-7,d,0x1.55555acf8df9ap-5),w,fma(0x1.5555555555494p-3,d,0x1.fffffffffff57p-2)),(R)+d);
#define H2 double q=x+52776558134271.0,r=x-(q-52776558134271.0);uint64_t b=u(q),i=b&127;double w=r*r;
#define P2(R) double p=fma(w,fma(fma(0x1.5d88047b1cf77p-10,r,0x1.3b2abc0a5f26cp-7),w,fma(0x1.c6b08d7049fbep-5,r,0x1.ebfbdff82c4ecp-3)),fma(r,0x1.62e42fefa39efp-1,(R)));
#define V0 double v=D((b>>7)<<52|Dg[i]);return fma(v,p,v);
#define V1 double v=D((b<<45)^X[i]);return fma(v,p,v);
#define V2 double v=D((b<<45)^P[i*2+1]);return fma(v,p,v);
#define F(n,M,H,Q,V) static inline double n(double x){if(__builtin_expect(!(fabs(x)<M),0))return odd(x);H Q V}
F(now,700.0,HE,PE(Rs[i]),V0) F(one,700.0,HE,PE(Rs[i]),V1) F(pair,700.0,HE,PE(D(P[i*2])),V2) F(fuse,700.0,HF,PE(D(P[i*2])),V2)
F(now2,1000.0,H2,P2(Rs[i]),V0) F(one2,1000.0,H2,P2(Rs[i]),V1) F(pair2,1000.0,H2,P2(D(P[i*2])),V2)
#define L(n,K) __attribute__((noinline)) double all_##n(const double*x,size_t c){double s=0;for(size_t i=0;i<c;i++)s+=n(x[i]);return s;} __attribute__((noinline)) double chain_##n(const double*x,size_t c){double s=1;for(size_t i=0;i<c;i++)s=n(s*0.001+x[i]);return s;} \
__attribute__((noinline)) void each_##n(const double*restrict x,double*restrict y,size_t c){for(size_t i=0;i<c;i++)y[i]=n(x[i]);}
L(now,0)L(one,0)L(pair,0)L(fuse,0)L(exp,0)L(now2,0)L(one2,0)L(pair2,0)L(exp2,0)
static double clk(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
static uint64_t r=88172645463325252ull;static double rnd(){r^=r<<13;r^=r>>7;r^=r<<17;return (r>>11)*0x1p-53;}
#define N 4000
static double x[N];volatile double sink; typedef double(*G)(const double*,size_t);
int main(void){for(int j=0;j<128;j++){X[j]=Dg[j]^((uint64_t)j<<45);P[2*j]=u(Rs[j]);P[2*j+1]=X[j];}
 const char*n[]={"now","one","pair","fuse","libc"}; G g[4][5]={{all_now,all_one,all_pair,all_fuse,all_exp},{chain_now,chain_one,chain_pair,chain_fuse,chain_exp},{all_now2,all_one2,all_pair2,all_pair2,all_exp2},{chain_now2,chain_one2,chain_pair2,chain_pair2,chain_exp2}};
 const char*w[]={"all-exp","chain-exp","all-exp2","chain-exp2"};printf("row what       ");for(int i=0;i<5;i++)printf("%7s",n[i]);puts("");
 for(int q=0;q<4;q++){double b[5];for(int i=0;i<5;i++)b[i]=1e30;for(int e=0;e<60;e++){for(int i=0;i<N;i++)x[i]=rnd()*20-10;double v[5];
  for(int i=0;i<5;i++){double t=clk();for(int k=0;k<20;k++){v[i]=sink=g[q][i](x,N);__asm__ volatile("":::"memory");}t=(clk()-t)/N/20;if(t<b[i])b[i]=t;if(i<3&&v[i]!=v[0])printf("OTHER %d %d\n",q,i);}}
  printf("row %-11s",w[q]);for(int i=0;i<5;i++)printf("%7.3f",b[i]/b[4]);printf("  %.3f ns\n",b[4]);}}
