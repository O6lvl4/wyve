#include <math.h>
#include <stdio.h>
#include <string.h>
#include <time.h>
#include <stddef.h>
#include "t.h"
static inline uint64_t u(double x){uint64_t b;memcpy(&b,&x,8);return b;} static inline double D(uint64_t b){double x;memcpy(&x,&b,8);return x;}
#define M 0xFFFFFFFFFFFFFull
#define U(c) __builtin_expect(c,0)
__attribute__((noinline)) double odd(double x,double y){return pow(x,y);}
static double P[256],Q[512];
static inline int beyond(double x,double y){double k=D((((u(x)&0x7FFFFFFFFFFFFFFFull)+0x96AAB00000000ull)>>52)|0x4330000000000000ull)-4503599627371519.0,m=fabs(y)*fma(fabs(k),0.7,0.36);return !(m<690.0)|(x<0x1p-1022)|!(x<1.0/0.0);}
#define ASKI (u(x)-0x0010000000000000ull>=0x7FE0000000000000ull)
#define OLD uint64_t b=(u(x)&0x7FFFFFFFFFFFFFFFull)+0x96AAB00000000ull,j=(b>>45)&127;double k=D((b>>52)|0x4330000000000000ull)-4503599627371519.0,m=D((b&M)+0x3FE6955500000000ull);
#define NEW int64_t b=(int64_t)u(x)-0x3FE6955500000000ll;uint64_t j=(b>>45)&127;double k=(double)(b>>52),m=D((b&M)+0x3FE6955500000000ull);
#define LOG(I,A,B) double r=fma(m,I,-1.0),t=fma(k,0x1.62e42fefa38p-1,A),h=t+r,l=fma(k,0x1.ef35793c7673p-45,B)+((t-h)+r),o=-0.5*r,s=r*o,g=h+s,z=r*r,\
 p=fma(fma(fma(0x1.c72386c23298ap-4,r,-0x1.000306aea1af2p-3),z,fma(0x1.2492491f07bc3p-3,r,-0x1.555555521020ap-3)),z*r,fma(fma(0x1.99999999999c8p-3,r,-0x1.0000000000007p-2),r,0x1.5555555555555p-2));\
 l=l+fma(z*r,p,fma(o,r,-s)+((h-g)+s));h=g+l;l=(g-h)+l;double e=y*h,el=fma(y,h,-e)+y*l;
#define LEAN(I,A,B) double r=fma(m,I,-1.0),t=fma(k,0x1.62e42fefa38p-1,A),h=t+r,l=fma(k,0x1.ef35793c7673p-45,B)+((t-h)+r),o=-0.5*r,s=r*o,g=h+s,\
 p=fma(s,fma(s,fma(r,0x1.ffdde81fdbda9p-1,-0x1.2495e24c57e55p+0),fma(r,-0x1.55555589f5e1cp-1,0x1.9999999537365p-1)),fma(r,0x1.ffffffffffdd1p-2,-0x1.5555555555561p-1));\
 l=l+fma(s*r,p,fma(o,r,-s)+((h-g)+s));h=g+l;l=(g-h)+l;double e=y*h,el=fma(y,l,fma(y,h,-e));
#define LATE if(U(!(fabs(e)<690.0)))return odd(x,y);
#define E1 double q=fma(y*0x1.71547652b82fep7,h,6755399441186688.0);
#define E2 double q=fma(e,0x1.71547652b82fep7,6755399441186688.0);
#define EXP double n=q-6755399441186688.0;uint64_t c=u(q),i=c&127;double d=fma(-n,0x1.abc9e3b39803fp-63,fma(-n,0x1.62e42fefa39efp-8,e))+el,w=d*d,v=D((c>>7)<<52|Dg[i]);\
 p=fma(w,fma(fma(0x1.111115c2f8786p-7,d,0x1.55555acf8df9ap-5),w,fma(0x1.5555555555494p-3,d,0x1.fffffffffff57p-2)),Rs[i]+d);return fma(v,p,v);
static inline double now(double x,double y){if(U(beyond(x,y)))return odd(x,y);OLD LOG(Nr[j],Lh[j],Ll[j]) E1 EXP}
static inline double split(double x,double y){if(U(beyond(x,y)))return odd(x,y);NEW LOG(Nr[j],P[j*2],P[j*2+1]) E1 EXP}
static inline double late(double x,double y){if(U(ASKI))return odd(x,y);NEW LOG(Nr[j],P[j*2],P[j*2+1]) LATE E1 EXP}
static inline double late2(double x,double y){if(U(ASKI))return odd(x,y);NEW LEAN(Nr[j],P[j*2],P[j*2+1]) LATE E1 EXP}
static inline double four(double x,double y){if(U(ASKI))return odd(x,y);NEW LEAN(Nr[j],P[j*2],P[j*2+1]) LATE E2 EXP}
#define L(n) __attribute__((noinline)) double all_##n(const double*restrict x,const double*restrict y,size_t c){double s=0;for(size_t i=0;i<c;i++)s+=n(x[i],y[i]);return s;} __attribute__((noinline)) double chain_##n(const double*restrict x,const double*restrict y,size_t c){double s=1;for(size_t i=0;i<c;i++)s=n(s*1e-6+x[i],y[i]);return s;}
L(now)L(split)L(late)L(late2)L(four)L(pow)
static double clk(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
static uint64_t r=88172645463325252ull;static double rnd(){r^=r<<13;r^=r>>7;r^=r<<17;return (r>>11)*0x1p-53;}
#define N 4000
static double x[N],y[N];volatile double sink; typedef double(*G)(const double*restrict,const double*restrict,size_t);
int main(void){for(int j=0;j<128;j++){P[2*j]=Q[4*j+2]=Lh[j];P[2*j+1]=Q[4*j+3]=Ll[j];Q[4*j]=Nr[j];}
 const char*n[]={"now","split","late","lean","lean2","libc"}; G g[2][6]={{all_now,all_split,all_late,all_late2,all_four,all_pow},{chain_now,chain_split,chain_late,chain_late2,chain_four,chain_pow}};
 const char*w[]={"all-pow","chain-pow"};printf("row what       ");for(int i=0;i<6;i++)printf("%7s",n[i]);puts("");
 for(int q=0;q<2;q++){double b[6];for(int i=0;i<6;i++)b[i]=1e30;for(int e=0;e<80;e++){for(int i=0;i<N;i++){x[i]=rnd()*9+0.1;y[i]=rnd()*12-6;}double v[6];
  for(int i=0;i<6;i++){double t=clk();for(int k=0;k<15;k++){v[i]=sink=g[q][i](x,y,N);__asm__ volatile("":::"memory");}t=(clk()-t)/N/15;if(t<b[i])b[i]=t;if(i<3&&v[i]!=v[0])printf("OTHER %d %d\n",q,i);}}
  printf("row %-11s",w[q]);for(int i=0;i<6;i++)printf("%7.3f",b[i]/b[5]);printf("  %.3f ns\n",b[5]);}}
