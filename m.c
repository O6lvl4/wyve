#include <stdint.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
int c_highest(const int*,const int*,size_t,int,int);
int a_highest(const int*,const int*,size_t,int,int);
int b_highest(const int*,const int*,size_t,int,int);
int c_chosen(const int*,const int*,size_t,int,int);
int a_chosen(const int*,const int*,size_t,int,int);
int b_chosen(const int*,const int*,size_t,int,int);
int c_sum(const int*,const int*,size_t,int,int);
int a_sum(const int*,const int*,size_t,int,int);
int b_sum(const int*,const int*,size_t,int,int);
int c_both(const int*,const int*,size_t,int,int);
int a_both(const int*,const int*,size_t,int,int);
int b_both(const int*,const int*,size_t,int,int);
int c_product(const int*,const int*,size_t,int,int);
int a_product(const int*,const int*,size_t,int,int);
int b_product(const int*,const int*,size_t,int,int);
int64_t c_wide(const int*,const int*,size_t,int,int);
int64_t a_wide(const int*,const int*,size_t,int,int);
int64_t b_wide(const int*,const int*,size_t,int,int);
int c_within(const int*,const int*,size_t,int,int);
int a_within(const int*,const int*,size_t,int,int);
int b_within(const int*,const int*,size_t,int,int);
static int xs[70000],ys[70000];static double now(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
static void fill(int p){srand(7);for(int i=0;i<70000;i++){xs[i]=rand()%100<p?rand()%500:500+rand()%500;ys[i]=rand()%50;}}
int main(){int pc[]={0,2,20,50,100};size_t sz[]={6,30,400,60000};
for(int p=0;p<5;p++)for(int z=0;z<4;z++){fill(pc[p]);size_t n=sz[z];double b[3]={1e18,1e18,1e18};long long got[3];int R=60000/n+1;for(int q=0;q<25;q++)for(int f=0;f<3;f++){long long s=0;double t=now();for(int i=0;i<R;i++)s+=(f==0?c_highest:f==1?a_highest:b_highest)(xs+i%8,ys+i%8,n,500,0);t=(now()-t)/R;if(t<b[f])b[f]=t;got[f]=s;}printf("row highest %zu %d%% before %.2f now %.2f c %.1f%s\n",n,pc[p],b[1]/b[0],b[2]/b[0],b[0],got[0]==got[1]&&got[1]==got[2]?"":" WRONG");}
for(int p=0;p<5;p++)for(int z=0;z<4;z++){fill(pc[p]);size_t n=sz[z];double b[3]={1e18,1e18,1e18};long long got[3];int R=60000/n+1;for(int q=0;q<25;q++)for(int f=0;f<3;f++){long long s=0;double t=now();for(int i=0;i<R;i++)s+=(f==0?c_chosen:f==1?a_chosen:b_chosen)(xs+i%8,ys+i%8,n,500,0);t=(now()-t)/R;if(t<b[f])b[f]=t;got[f]=s;}printf("row chosen %zu %d%% before %.2f now %.2f c %.1f%s\n",n,pc[p],b[1]/b[0],b[2]/b[0],b[0],got[0]==got[1]&&got[1]==got[2]?"":" WRONG");}
for(int p=0;p<5;p++)for(int z=0;z<4;z++){fill(pc[p]);size_t n=sz[z];double b[3]={1e18,1e18,1e18};long long got[3];int R=60000/n+1;for(int q=0;q<25;q++)for(int f=0;f<3;f++){long long s=0;double t=now();for(int i=0;i<R;i++)s+=(f==0?c_sum:f==1?a_sum:b_sum)(xs+i%8,ys+i%8,n,500,0);t=(now()-t)/R;if(t<b[f])b[f]=t;got[f]=s;}printf("row sum %zu %d%% before %.2f now %.2f c %.1f%s\n",n,pc[p],b[1]/b[0],b[2]/b[0],b[0],got[0]==got[1]&&got[1]==got[2]?"":" WRONG");}
for(int p=0;p<5;p++)for(int z=0;z<4;z++){fill(pc[p]);size_t n=sz[z];double b[3]={1e18,1e18,1e18};long long got[3];int R=60000/n+1;for(int q=0;q<25;q++)for(int f=0;f<3;f++){long long s=0;double t=now();for(int i=0;i<R;i++)s+=(f==0?c_both:f==1?a_both:b_both)(xs+i%8,ys+i%8,n,500,0);t=(now()-t)/R;if(t<b[f])b[f]=t;got[f]=s;}printf("row both %zu %d%% before %.2f now %.2f c %.1f%s\n",n,pc[p],b[1]/b[0],b[2]/b[0],b[0],got[0]==got[1]&&got[1]==got[2]?"":" WRONG");}
for(int p=0;p<5;p++)for(int z=0;z<4;z++){fill(pc[p]);size_t n=sz[z];double b[3]={1e18,1e18,1e18};long long got[3];int R=60000/n+1;for(int q=0;q<25;q++)for(int f=0;f<3;f++){long long s=0;double t=now();for(int i=0;i<R;i++)s+=(f==0?c_product:f==1?a_product:b_product)(xs+i%8,ys+i%8,n,500,0);t=(now()-t)/R;if(t<b[f])b[f]=t;got[f]=s;}printf("row product %zu %d%% before %.2f now %.2f c %.1f%s\n",n,pc[p],b[1]/b[0],b[2]/b[0],b[0],got[0]==got[1]&&got[1]==got[2]?"":" WRONG");}
for(int p=0;p<5;p++)for(int z=0;z<4;z++){fill(pc[p]);size_t n=sz[z];double b[3]={1e18,1e18,1e18};long long got[3];int R=60000/n+1;for(int q=0;q<25;q++)for(int f=0;f<3;f++){long long s=0;double t=now();for(int i=0;i<R;i++)s+=(f==0?c_wide:f==1?a_wide:b_wide)(xs+i%8,ys+i%8,n,500,0);t=(now()-t)/R;if(t<b[f])b[f]=t;got[f]=s;}printf("row wide %zu %d%% before %.2f now %.2f c %.1f%s\n",n,pc[p],b[1]/b[0],b[2]/b[0],b[0],got[0]==got[1]&&got[1]==got[2]?"":" WRONG");}
for(int p=0;p<5;p++)for(int z=0;z<4;z++){fill(pc[p]);size_t n=sz[z];double b[3]={1e18,1e18,1e18};long long got[3];int R=60000/n+1;for(int q=0;q<25;q++)for(int f=0;f<3;f++){long long s=0;double t=now();for(int i=0;i<R;i++)s+=(f==0?c_within:f==1?a_within:b_within)(xs+i%8,ys+i%8,n,500,0);t=(now()-t)/R;if(t<b[f])b[f]=t;got[f]=s;}printf("row within %zu %d%% before %.2f now %.2f c %.1f%s\n",n,pc[p],b[1]/b[0],b[2]/b[0],b[0],got[0]==got[1]&&got[1]==got[2]?"":" WRONG");}
}