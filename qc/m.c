#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
typedef int F(const int*,const int*,int*,size_t);
#define X(M) M(c_add)M(q_add)M(c_mean)M(q_mean)M(c_scale)M(q_scale)M(s_scale)M(c_dot)M(q_dot)M(o_dot)
#define D(f) F f;
X(D)
double now(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
int x[10016],y[10016],o[10016],p[10016];volatile int sink;
int main(){F*fs[]={
#define E_(f) f,
X(E_)};const char*nm[]={
#define N_(f) #f,
X(N_)};int N[]={16,100,1000,10000};
for(int i=0;i<10016;i++){x[i]=rand()%1000-500;y[i]=rand()%1000-500;}
printf("%-9s      16    100   1000  10000  ns each\n","");
for(int k=0;k<10;k++){printf("%-9s",nm[k]);for(int q=0;q<4;q++){size_t n=N[q],r=400000/n;double b=1e9;for(int t=0;t<60;t++){double s=now();for(size_t j=0;j<r;j++)sink=fs[k](x,y,o,n);s=(now()-s)/r/n;if(s<b)b=s;}printf(" %6.3f",b);}
puts("");}
// the same results, and the mark where it overflows
F*pr[][2]={{c_add,q_add},{c_mean,q_mean},{c_scale,q_scale},{c_scale,s_scale}};for(int k=0;k<4;k++){pr[k][0](x,y,o,1003);int b=pr[k][1](x,y,p,1003);x[501]=2147483000;y[501]=2000;int c=pr[k][1](x,y,o+2000,1003);x[501]=y[501]=3;printf("%s: same %d, marks %d %d\n",nm[k],!memcmp(o,p,4012),b,c);}
int s=c_dot(x,y,o,1003);printf("dot %d %d",s,q_dot(x,y,o,1003));x[7]=5000;printf(" big %d\n",q_dot(x,y,o,1003));}
