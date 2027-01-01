#include <stdint.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
int c_three(const uint8_t*,const uint8_t*,size_t,int);
int a_three(const uint8_t*,const uint8_t*,size_t,int);
int b_three(const uint8_t*,const uint8_t*,size_t,int);
int c_two(const uint8_t*,const uint8_t*,size_t,int);
int a_two(const uint8_t*,const uint8_t*,size_t,int);
int b_two(const uint8_t*,const uint8_t*,size_t,int);
int c_other(const uint8_t*,const uint8_t*,size_t,int);
int a_other(const uint8_t*,const uint8_t*,size_t,int);
int b_other(const uint8_t*,const uint8_t*,size_t,int);
int c_either(const uint8_t*,const uint8_t*,size_t,int);
int a_either(const uint8_t*,const uint8_t*,size_t,int);
int b_either(const uint8_t*,const uint8_t*,size_t,int);
int c_added(const uint8_t*,const uint8_t*,size_t,int);
int a_added(const uint8_t*,const uint8_t*,size_t,int);
int b_added(const uint8_t*,const uint8_t*,size_t,int);
int c_least(const uint8_t*,const uint8_t*,size_t,int);
int a_least(const uint8_t*,const uint8_t*,size_t,int);
int b_least(const uint8_t*,const uint8_t*,size_t,int);
int c_near(const uint8_t*,const uint8_t*,size_t,int);
int a_near(const uint8_t*,const uint8_t*,size_t,int);
int b_near(const uint8_t*,const uint8_t*,size_t,int);
int c_words(const uint8_t*,const uint8_t*,size_t,int);
int a_words(const uint8_t*,const uint8_t*,size_t,int);
int b_words(const uint8_t*,const uint8_t*,size_t,int);
static uint8_t xs[70000],ys[70000];static double now(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
static void fill(int p){srand(7);for(int i=0;i<70000;i++){xs[i]=p==0?rand()%256:p==1?97+rand()%3:32;ys[i]=p==0?rand()%256:97+rand()%3;}}
int main(){int pc[]={2,50,100};size_t sz[]={6,30,400,60000};
for(int p=0;p<3;p++)for(int z=0;z<4;z++){fill(p);size_t n=sz[z];double b[3]={1e18,1e18,1e18};long long got[3];int R=60000/n+1;for(int q=0;q<25;q++)for(int f=0;f<3;f++){long long s=0;double t=now();for(int i=0;i<R;i++)s+=(f==0?c_three:f==1?a_three:b_three)(xs+i%8,ys+i%8,n,0);t=(now()-t)/R;if(t<b[f])b[f]=t;got[f]=s;}printf("row three %zu %d%% before %.2f now %.2f c %.1f%s\n",n,pc[p],b[1]/b[0],b[2]/b[0],b[0],got[0]==got[1]&&got[1]==got[2]?"":" WRONG");}
for(int p=0;p<3;p++)for(int z=0;z<4;z++){fill(p);size_t n=sz[z];double b[3]={1e18,1e18,1e18};long long got[3];int R=60000/n+1;for(int q=0;q<25;q++)for(int f=0;f<3;f++){long long s=0;double t=now();for(int i=0;i<R;i++)s+=(f==0?c_two:f==1?a_two:b_two)(xs+i%8,ys+i%8,n,0);t=(now()-t)/R;if(t<b[f])b[f]=t;got[f]=s;}printf("row two %zu %d%% before %.2f now %.2f c %.1f%s\n",n,pc[p],b[1]/b[0],b[2]/b[0],b[0],got[0]==got[1]&&got[1]==got[2]?"":" WRONG");}
for(int p=0;p<3;p++)for(int z=0;z<4;z++){fill(p);size_t n=sz[z];double b[3]={1e18,1e18,1e18};long long got[3];int R=60000/n+1;for(int q=0;q<25;q++)for(int f=0;f<3;f++){long long s=0;double t=now();for(int i=0;i<R;i++)s+=(f==0?c_other:f==1?a_other:b_other)(xs+i%8,ys+i%8,n,0);t=(now()-t)/R;if(t<b[f])b[f]=t;got[f]=s;}printf("row other %zu %d%% before %.2f now %.2f c %.1f%s\n",n,pc[p],b[1]/b[0],b[2]/b[0],b[0],got[0]==got[1]&&got[1]==got[2]?"":" WRONG");}
for(int p=0;p<3;p++)for(int z=0;z<4;z++){fill(p);size_t n=sz[z];double b[3]={1e18,1e18,1e18};long long got[3];int R=60000/n+1;for(int q=0;q<25;q++)for(int f=0;f<3;f++){long long s=0;double t=now();for(int i=0;i<R;i++)s+=(f==0?c_either:f==1?a_either:b_either)(xs+i%8,ys+i%8,n,0);t=(now()-t)/R;if(t<b[f])b[f]=t;got[f]=s;}printf("row either %zu %d%% before %.2f now %.2f c %.1f%s\n",n,pc[p],b[1]/b[0],b[2]/b[0],b[0],got[0]==got[1]&&got[1]==got[2]?"":" WRONG");}
for(int p=0;p<3;p++)for(int z=0;z<4;z++){fill(p);size_t n=sz[z];double b[3]={1e18,1e18,1e18};long long got[3];int R=60000/n+1;for(int q=0;q<25;q++)for(int f=0;f<3;f++){long long s=0;double t=now();for(int i=0;i<R;i++)s+=(f==0?c_added:f==1?a_added:b_added)(xs+i%8,ys+i%8,n,0);t=(now()-t)/R;if(t<b[f])b[f]=t;got[f]=s;}printf("row added %zu %d%% before %.2f now %.2f c %.1f%s\n",n,pc[p],b[1]/b[0],b[2]/b[0],b[0],got[0]==got[1]&&got[1]==got[2]?"":" WRONG");}
for(int p=0;p<3;p++)for(int z=0;z<4;z++){fill(p);size_t n=sz[z];double b[3]={1e18,1e18,1e18};long long got[3];int R=60000/n+1;for(int q=0;q<25;q++)for(int f=0;f<3;f++){long long s=0;double t=now();for(int i=0;i<R;i++)s+=(f==0?c_least:f==1?a_least:b_least)(xs+i%8,ys+i%8,n,0);t=(now()-t)/R;if(t<b[f])b[f]=t;got[f]=s;}printf("row least %zu %d%% before %.2f now %.2f c %.1f%s\n",n,pc[p],b[1]/b[0],b[2]/b[0],b[0],got[0]==got[1]&&got[1]==got[2]?"":" WRONG");}
for(int p=0;p<3;p++)for(int z=0;z<4;z++){fill(p);size_t n=sz[z];double b[3]={1e18,1e18,1e18};long long got[3];int R=60000/n+1;for(int q=0;q<25;q++)for(int f=0;f<3;f++){long long s=0;double t=now();for(int i=0;i<R;i++)s+=(f==0?c_near:f==1?a_near:b_near)(xs+i%8,ys+i%8,n,0);t=(now()-t)/R;if(t<b[f])b[f]=t;got[f]=s;}printf("row near %zu %d%% before %.2f now %.2f c %.1f%s\n",n,pc[p],b[1]/b[0],b[2]/b[0],b[0],got[0]==got[1]&&got[1]==got[2]?"":" WRONG");}
for(int p=0;p<3;p++)for(int z=0;z<4;z++){fill(p);size_t n=sz[z];double b[3]={1e18,1e18,1e18};long long got[3];int R=60000/n+1;for(int q=0;q<25;q++)for(int f=0;f<3;f++){long long s=0;double t=now();for(int i=0;i<R;i++)s+=(f==0?c_words:f==1?a_words:b_words)(xs+i%8,ys+i%8,n,0);t=(now()-t)/R;if(t<b[f])b[f]=t;got[f]=s;}printf("row words %zu %d%% before %.2f now %.2f c %.1f%s\n",n,pc[p],b[1]/b[0],b[2]/b[0],b[0],got[0]==got[1]&&got[1]==got[2]?"":" WRONG");}
}