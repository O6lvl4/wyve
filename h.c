#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#define D(P) int64_t P##_row_at_step_(int64_t,double,double); void P##_roots_into_count_(const double*,double*,uint64_t); int64_t P##_steps_(int64_t);
D(Points) D(Plain)
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e3+t.tv_nsec/1e6;}
#define T(s) ({double b_=1e9;for(int q=0;q<5;q++){double t=now();s;t=now()-t;if(t<b_)b_=t;}b_;})
#define N 200003
static double xs[N],a[N],b[N];
int main(void){ for(int i=0;i<N;i++)xs[i]=i%7?(double)rand()/7:i; int wrong=0;
 for(int s=0;s<40;s++){ for(int y=0;y<9;y++) wrong+=Points_row_at_step_(s*3,y*0.2-1,0.02)!=Plain_row_at_step_(s*3,y*0.2-1,0.02); wrong+=Points_steps_(s)!=Plain_steps_(s);
  memset(a,0,sizeof a);memset(b,0,sizeof b);Points_roots_into_count_(xs+s,a,s*5);Plain_roots_into_count_(xs+s,b,s*5);wrong+=memcmp(a,b,sizeof a)!=0; }
 int64_t r1=0,r2=0; double t1=T(r1=0;for(int y=0;y<600;y++)r1+=Points_row_at_step_(600,y/300.0-1,1/300.0)),t2=T(r2=0;for(int y=0;y<600;y++)r2+=Plain_row_at_step_(600,y/300.0-1,1/300.0)); wrong+=r1!=r2;
 printf("points %.1f of %.1f = %.2f\n",t1,t2,t1/t2);
 t1=T(Points_roots_into_count_(xs,a,N)),t2=T(Plain_roots_into_count_(xs,b,N)); wrong+=memcmp(a,b,sizeof a)!=0; printf("newton %.1f of %.1f = %.2f\n",t1,t2,t1/t2);
 t1=T(r1=Points_steps_(200000)),t2=T(r2=Plain_steps_(200000)); wrong+=r1!=r2; printf("collatz %.1f of %.1f = %.2f\n%d wrong\n",t1,t2,t1/t2,wrong); }
