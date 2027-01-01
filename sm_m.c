#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include <time.h>
typedef uint64_t U; typedef double D; typedef float F; typedef struct{D x,y,z,u,v,w,heavy;}S;
#define ALL(p,a,b,c,d,e) void p##a(const D*,const D*,D*,U),p##b(const F*,const F*,F*,U),p##c(const D*,D*,U),p##d(const F*,F*,U,U),p##e(S*,U);
ALL(c_,threes,fours,turned,blur,pulls) ALL(Small_,threes_by_into_count_,fours_by_into_count_,turned_into_count_,blur_into_wide_count_,pulls_count_)
static D a[3600],b[3600],c[3600],e[3600]; static F f[6400],g[6400],h[6400],k[6400];
static const S s0[5]={{.heavy=40},{.x=5,.y=-1,.u=.5,.v=2.5,.heavy=.04},{.x=8,.y=4,.z=-.4,.u=-1,.v=1.8,.heavy=.01},{.x=13,.y=-15,.u=1,.v=.9,.heavy=.002},{.x=15,.y=-26,.z=.2,.u=1,.v=.6,.heavy=.002}}; static S s[5],q[5];
static double t(void){struct timespec q;clock_gettime(CLOCK_MONOTONIC,&q);return q.tv_sec*1e6+q.tv_nsec/1e3;}
#define T(E) ({double z=1e18;for(int i=0;i<9;i++){double x=t();for(int r=0;r<60;r++){E;__asm__ volatile("":::"memory");}x=(t()-x)/60;if(x<z)z=x;}z;})
#define R(n,A,B,p,q_,z) {double x=T(A),y=T(B);printf("row %s %s %.2f %.2f%s\n",w,n,x,y/x,memcmp(p,q_,z)?" WRONG":"");}
int main(int z,char**v){const char*w=v[1];for(int i=0;i<3600;i++){a[i]=i%17*.5;b[i]=i%13*.25;}for(int i=0;i<6400;i++){f[i]=i%17*.5f;g[i]=i%13*.25f;}
R("threes",c_threes(a,b,c,3600),Small_threes_by_into_count_(a,b,e,3600),c,e,sizeof c)R("fours",c_fours(f,g,h,6400),Small_fours_by_into_count_(f,g,k,6400),h,k,sizeof h)
R("turned",c_turned(a,c,3600),Small_turned_into_count_(a,e,3600),c,e,sizeof c)R("blur",c_blur(f,h,80,6400),Small_blur_into_wide_count_(f,k,80,6400),h,k,0)
memcpy(s,s0,sizeof s);memcpy(q,s0,sizeof s);R("pulls",({for(int i=0;i<100;i++)c_pulls(s,5);}),({for(int i=0;i<100;i++)Small_pulls_count_(q,5);}),s,q,sizeof s)}
