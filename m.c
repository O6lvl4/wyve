#include <stdio.h>
#include <stdint.h>
#include <time.h>
#include <string.h>
typedef int64_t I; typedef uint64_t U;
#define D(v) I points_##v(I,double),steps_##v(I,I),top_##v(I),inner_##v(int);int sums_##v(int,int),grows_##v(int,int);U last_##v(U);void roots_##v(const double*,double*,U),floats_##v(const float*,float*,U);
D(before) D(after)
static double x[2048],y[2048]; static float f[2048],g[2048];
static double t(void){struct timespec q;clock_gettime(CLOCK_MONOTONIC,&q);return q.tv_sec*1e6+q.tv_nsec/1e3;}
#define T(n,E) ({double b=1e18;for(int k=0;k<9;k++){double s=t();for(int r=0;r<n;r++){__asm__ volatile("":::"memory");s_+=(I)(E);}s=(t()-s)/n;if(s<b)b=s;}b;})
#define R(name,n,B,A) {volatile I s_=0;double p=T(n,B);I a=s_;s_=0;double q=T(n,A);printf("row %-7s before %9.2f us now %.2f%s\n",name,p,q/p,a==s_?"":" WRONG");}
int main(void){for(int i=0;i<2048;i++){x[i]=i*37%1001+.25;f[i]=(i*91%977)*.5f;}
 for(int z=0;z<2;z++){
 R("points",20,points_before(1500,.23),points_after(1500,.23)) R("steps",20,steps_before(3000,1),steps_after(3000,1)) R("sums",20,sums_before(3000,9),sums_after(3000,9))
 R("grows",20,grows_before(3000,5),grows_after(3000,5)) R("last",20,last_before(3000),last_after(3000)) R("inner",5,inner_before(1500),inner_after(1500))
 R("roots",20,(roots_before(x,y,2048),0),(roots_after(x,y,2048),0)) R("floats",20,(floats_before(f,g,2048),0),(floats_after(f,g,2048),0)) }}
