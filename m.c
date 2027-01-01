#include <stdio.h>
#include <time.h>
#include <math.h>
typedef struct {double x,y,z,u,v,w,heavy;} S; double Sky_go_(int);
#define INIT {{.heavy=40},{.x=5,.y=-1,.u=.5,.v=2.5,.heavy=.04},{.x=8,.y=4,.z=-.4,.u=-1,.v=1.8,.heavy=.01},{.x=13,.y=-15,.u=1,.v=.9,.heavy=.002},{.x=15,.y=-26,.z=.2,.u=1,.v=.6,.heavy=.002}}
#define PAIR(i,j) {double a=s[i].x-s[j].x,b=s[i].y-s[j].y,c=s[i].z-s[j].z,d=a*a+b*b+c*c,f=dt/(d*sqrt(d)),p=s[j].heavy*f,q=s[i].heavy*f;s[i].u-=a*p;s[i].v-=b*p;s[i].w-=c*p;s[j].u+=a*q;s[j].v+=b*q;s[j].w+=c*q;}
#define MOVE(i) {s[i].x+=dt*s[i].u;s[i].y+=dt*s[i].v;s[i].z+=dt*s[i].w;}
__attribute__((noinline)) static void gen(S*restrict s,int n,double dt){for(int i=0;i<n;i++)for(int j=i+1;j<n;j++)PAIR(i,j) for(int i=0;i<n;i++)MOVE(i)}
__attribute__((noinline,noipa)) double loops(int t){S s[5]=INIT;for(int k=0;k<t;k++)gen(s,5,.01);return s[0].x+s[1].y+s[2].u;}
__attribute__((noinline,noipa)) double flat(int t){S s[5]=INIT;double dt=.01;for(int k=0;k<t;k++){PAIR(0,1)PAIR(0,2)PAIR(0,3)PAIR(0,4)PAIR(1,2)PAIR(1,3)PAIR(1,4)PAIR(2,3)PAIR(2,4)PAIR(3,4)MOVE(0)MOVE(1)MOVE(2)MOVE(3)MOVE(4)}return s[0].x+s[1].y+s[2].u;}
typedef double V __attribute__((vector_size(16)));
/* first the ten distances, then two at a time the roots and the divisions, then what they change in the order of the program */
__attribute__((noinline,noipa)) double split(int t){S s[5]=INIT;const double dt=.01;static const int I[10]={0,0,0,0,1,1,1,2,2,3},J[10]={1,2,3,4,2,3,4,3,4,4};
 for(int k=0;k<t;k++){double a[10],b[10],c[10],f[10];for(int m=0;m<10;m++){int i=I[m],j=J[m];a[m]=s[i].x-s[j].x;b[m]=s[i].y-s[j].y;c[m]=s[i].z-s[j].z;}
 for(int m=0;m<10;m++){double d=a[m]*a[m]+b[m]*b[m]+c[m]*c[m];f[m]=dt/(d*sqrt(d));}
 for(int m=0;m<10;m++){int i=I[m],j=J[m];double p=s[j].heavy*f[m],q=s[i].heavy*f[m];s[i].u-=a[m]*p;s[i].v-=b[m]*p;s[i].w-=c[m]*p;s[j].u+=a[m]*q;s[j].v+=b[m]*q;s[j].w+=c[m]*q;}
 for(int i=0;i<5;i++)MOVE(i)}return s[0].x+s[1].y+s[2].u;}
static double t(void){struct timespec q;clock_gettime(CLOCK_MONOTONIC,&q);return q.tv_sec*1e3+q.tv_nsec/1e6;}
#define T(n,F) {double b=1e9,r=0;for(int k=0;k<5;k++){double s=t();{volatile int many=1000000;__asm__ volatile("":::"memory");r=F(many);}s=t()-s;if(s<b)b=s;}printf("row %-8s %6.1f %.17g\n",n,b,r);}
int main(void){T("wyve",Sky_go_)T("loops",loops)T("flat",flat)T("split",split)}
