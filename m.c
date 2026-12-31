#include <stdio.h>
#include <stdint.h>
#include <time.h>
#include <string.h>
typedef uint64_t U; typedef double D; static D x[4096],y[4096],w[4096];
#define V(n) void n(const D*restrict,D*restrict,U);
#define F(n) D n(const D*restrict,D*restrict,U);
V(scale_now)V(scale_magic)V(scale_narrow)V(wave_now)V(wave_magic)V(wave_narrow)V(over_now)V(over_magic)V(over_narrow)
F(dot_now)F(dot_magic)F(dot_split)F(norm_now)F(norm_magic)F(norm_split)F(harm_now)F(harm_magic)F(harm_split)
static double t(void){struct timespec q;clock_gettime(CLOCK_MONOTONIC,&q);return q.tv_sec*1e9+q.tv_nsec;}
#define T(E) ({double b=1e18;for(int k=0;k<9;k++){double s=t();for(int r=0;r<r_;r++){E;__asm__ volatile(""::: "memory");}s=(t()-s)/r_/n;if(s<b)b=s;}b;})
#define ST(k,c) {double p=T(k##_now(x,y,n));memcpy(w,y,8*n);double q=T(k##_magic(x,y,n));int bad=memcmp(w,y,8*n)!=0;double r=T(k##_##c(x,y,n));bad|=memcmp(w,y,8*n)!=0;printf("row %-6s %5llu: now %.3f ns  magic %.2f  %s %.2f%s\n",#k,(unsigned long long)n,p,q/p,#c,r/p,bad?" WRONG":"");}
#define SU(k) {volatile D a,b,c;double p=T(a=k##_now(x,y,n)),q=T(b=k##_magic(x,y,n)),r=T(c=k##_split(x,y,n));printf("row %-6s %5llu: now %.3f ns  magic %.2f  split %.2f%s\n",#k,(unsigned long long)n,p,q/p,r/p,a==b&&b==c?"":" WRONG");}
int main(void){for(int i=0;i<4096;i++)x[i]=1.0+i*0.37;U ns[]={4096,200,20};for(int z=0;z<3;z++){U n=ns[z];int r_=400000/n;ST(scale,narrow)ST(wave,narrow)ST(over,narrow)if(n>=64){SU(dot)SU(norm)SU(harm)}}}
