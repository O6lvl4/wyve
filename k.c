#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <time.h>
typedef uint64_t U; static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec+t.tv_nsec*1e-9;}
#define NI __attribute__((noinline))
#define D 1000000000ull
// as written
NI U g0(U*v,U n,U by){U c=0;for(U k=0;k<n;k++){c+=v[k]*by;v[k]=c%D;c/=D;}return c;}
NI void m0(const U*a,const U*b,U*restrict o,U n,U m){for(U i=0;i<n;i++){U c=0;for(U j=0;j<m;j++){c+=o[i+j]+a[i]*b[j];o[i+j]=c%D;c/=D;}o[i+m]=c;}}
// the division does not wait for the carry: only an addition and a comparison do. If the carry is large it divides again
#define STEP(t,c,lo) {U T=(t),q=T/D,r=T-q*D,y=r+c;if(__builtin_expect(c>=D,0)){lo=y%D;c=q+y/D;}else{U g=y>=D;lo=y-(D&-g);c=q+g;}}
NI U g1(U*v,U n,U by){U c=0;for(U k=0;k<n;k++){U lo;STEP(v[k]*by,c,lo);v[k]=lo;}return c;}
NI void m1(const U*a,const U*b,U*restrict o,U n,U m){for(U i=0;i<n;i++){U c=0;for(U j=0;j<m;j++){U lo;STEP(o[i+j]+a[i]*b[j],c,lo);o[i+j]=lo;}o[i+m]=c;}}
// the same with the check whether the sum fits, as Wyve has to do
#define STEPC(t,c,lo,bad) {U T=(t),q=T/D,r=T-q*D,y=r+c;bad|=T>~(U)c;if(__builtin_expect(c>=D,0)){lo=y%D;c=q+y/D;}else{U g=y>=D;lo=y-(D&-g);c=q+g;}}
NI U g2(U*v,U n,U by){U c=0;U bad=0;for(U k=0;k<n;k++){U lo,t;bad|=__builtin_mul_overflow(v[k],by,&t);STEPC(t,c,lo,bad);v[k]=lo;if(bad)__builtin_trap();}return c;}
NI void m2(const U*a,const U*b,U*restrict o,U n,U m){for(U i=0;i<n;i++){U c=0;for(U j=0;j<m;j++){U lo,t,u,bad=0;bad|=__builtin_mul_overflow(a[i],b[j],&t);bad|=__builtin_add_overflow(t,o[i+j],&u);STEPC(u,c,lo,bad);o[i+j]=lo;if(bad)__builtin_trap();}o[i+m]=c;}}
// q: what the product alone gives to the next place, which waits for nothing. h: the rest of the carry, below 20. Only where rz + h reaches D does one place wait
// for the one before, and that is about once in a hundred million
#define STEPH(t,q0,h,lo,bad) {U T=(t),Q=T/D,r=T-Q*D;bad|=T>~(U)(q0+h);U z=r+q0,hz=z/D,rz=z-hz*D;lo=rz+h;h=hz;if(__builtin_expect(lo>=D,0)){lo-=D;h+=1;__asm__("":"+r"(h));}q0=Q;}
NI U g3(U*v,U n,U by){U q=0,h=0;for(U k=0;k<n;k++){U lo,t,bad=__builtin_mul_overflow(v[k],by,&t);STEPH(t,q,h,lo,bad);v[k]=lo;if(bad)__builtin_trap();}return q+h;}
NI void m3(const U*a,const U*b,U*restrict o,U n,U m){for(U i=0;i<n;i++){U q=0,h=0;for(U j=0;j<m;j++){U lo,t,u,bad=__builtin_mul_overflow(a[i],b[j],&t);bad|=__builtin_add_overflow(t,o[i+j],&u);STEPH(u,q,h,lo,bad);o[i+j]=lo;if(bad)__builtin_trap();}o[i+m]=q+h;}}
int main(void){int bad=0;enum{n=200};static U a[n],b[n],o[2*n],w[2*n],v[n];U x=12345,s=0;for(int i=0;i<n;i++){x=x*48271%2147483647;a[i]=x%D;x=x*48271%2147483647;b[i]=x%D;}
U(*g[])(U*,U,U)={g0,g1,g2,g3};void(*m[])(const U*,const U*,U*restrict,U,U)={m0,m1,m2,m3};const char*N[]={"now","apart","checked","two"};double tm[4]={1e9,1e9,1e9,1e9},tg[4]={1e9,1e9,1e9,1e9};
for(int r=0;r<400;r++)for(int i=0;i<4;i++){memset(o,0,sizeof o);double t=now();m[i](a,b,o,n,n);t=now()-t;if(t<tm[i])tm[i]=t;if(!i)memcpy(w,o,sizeof o);else if(memcmp(w,o,sizeof o))bad|=1;
memcpy(v,a,sizeof v);t=now();U c=0;for(int k=0;k<100;k++)c^=g[i](v,n,4000000007ull);t=now()-t;if(t<tg[i])tg[i]=t;static U c0,v0[n];if(!i){c0=c;memcpy(v0,v,sizeof v);}else if(c!=c0||memcmp(v0,v,sizeof v))bad|=2;s^=c;}
for(int i=0;i<4;i++)printf("row %s multiply %d\nrow %s grow %d\n",N[i],(int)(tm[i]*1e13/40000),N[i],(int)(tg[i]*1e13/20000));if(bad)printf("WRONG %d\n",bad);return s==7;}
