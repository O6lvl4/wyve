#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include <time.h>
typedef uint64_t U; typedef double D; static D x[4096],y[4096],w[4096];
#define V(n) void n##_before(const D*,D*,U); void n##_after(const D*,D*,U); __attribute__((noinline)) static void n##_c(const D*restrict x,D*restrict y,U n)
#define F(n) D n##_before(const D*,U); D n##_after(const D*,U); __attribute__((noinline)) static D n##_c(const D*x,U n)
F(dot){D s=0;for(U i=0;i<n;i++)s+=x[i]*(D)i;return s;}
F(chain){D s=0;for(U i=0;i<n;i++)s+=x[i]*(D)i;return s;}
F(row){D s=0;for(U j=0;j<n;j++)s+=x[j]/((3.0+(D)j)*(3.0+(D)j+1.0)*0.5+4.0);return s;}
V(scale){for(U i=0;i<n;i++)y[i]=x[i]*(D)i;}
V(wave){for(U i=0;i<n;i++){D t=(D)(i+1)*0.5;y[i]=x[i]+t*t;}}
V(root){for(U i=0;i<n;i++)y[i]=__builtin_sqrt((D)i)+x[i];}
V(image){U q=20,h=n/q;for(U a=0;a<h;a++)for(U b=0;b<q;b++)y[a*q+b]=x[a*q+b]+(D)b*0.25+(D)a;}
static double t(void){struct timespec q;clock_gettime(CLOCK_MONOTONIC,&q);return q.tv_sec*1e9+q.tv_nsec;}
#define T(E) ({double best_=1e18;for(int k_=0;k_<11;k_++){double s_=t();for(int r_=0;r_<reps;r_++){E;__asm__ volatile(""::: "memory");}s_=(t()-s_)/reps/n;if(s_<best_)best_=s_;}best_;})
#define SU(k) {volatile D a,b;double c=T(a=k##_c(x,n)),p=T(a=k##_before(x,n)),q=T(b=k##_after(x,n));D a1=a,b1=b;printf("row %-6s %5llu: C %.3f ns before %.2f now %.2f%s\n",#k,(unsigned long long)n,c,p/c,q/c,memcmp(&a1,&b1,8)?" WRONG":"");}
#define ST(k) {double c=T(k##_c(x,y,n));memset(w,0,sizeof w);double p=T(k##_before(x,w,n));double q=T(k##_after(x,y,n));printf("row %-6s %5llu: C %.3f ns before %.2f now %.2f%s\n",#k,(unsigned long long)n,c,p/c,q/c,memcmp(w,y,8*n)?" WRONG":"");}
int main(void){for(int i=0;i<4096;i++)x[i]=1.0+i*0.37;U ns[]={4000,200,20};for(int z=0;z<3;z++){U n=ns[z];int reps=400000/n;SU(dot)SU(row)SU(chain)ST(scale)ST(wave)ST(root)ST(image)}}
