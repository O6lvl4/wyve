#include <stdint.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
int c_moving(const int*,int*,size_t,size_t);
int a_moving(const int*,int*,size_t,size_t);
int b_moving(const int*,int*,size_t,size_t);
int c_fewer(const int*,int*,size_t,size_t);
int a_fewer(const int*,int*,size_t,size_t);
int b_fewer(const int*,int*,size_t,size_t);
int c_middle(const int*,int*,size_t,size_t);
int a_middle(const int*,int*,size_t,size_t);
int b_middle(const int*,int*,size_t,size_t);
int c_least(const int*,int*,size_t,size_t);
int a_least(const int*,int*,size_t,size_t);
int b_least(const int*,int*,size_t,size_t);
int c_steps(const int*,int*,size_t,size_t);
int a_steps(const int*,int*,size_t,size_t);
int b_steps(const int*,int*,size_t,size_t);
int c_both(const int*,int*,size_t,size_t);
int a_both(const int*,int*,size_t,size_t);
int b_both(const int*,int*,size_t,size_t);
int c_late(const int*,int*,size_t,size_t);
int a_late(const int*,int*,size_t,size_t);
int b_late(const int*,int*,size_t,size_t);
int c_words(const uint8_t*,const uint8_t*,size_t,int);
int a_words(const uint8_t*,const uint8_t*,size_t,int);
int b_words(const uint8_t*,const uint8_t*,size_t,int);
static uint8_t xs[70000],ys[70000];static int is[70000],os[70000];static double now(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
static void fill(int p){srand(7);for(int i=0;i<70000;i++){xs[i]=p==0?rand()%256:p==1?(rand()%6?97:32):32+i%2;is[i]=rand()%4;}}
int main(){int pc[]={2,50,100};size_t sz[]={1,6,30,400,60000};
for(int p=0;p<3;p++){fill(p);for(int z=0;z<5;z++){size_t n=sz[z];double b[3]={1e18,1e18,1e18};long long got[3];int R=60000/n+1;for(int q=0;q<25;q++)for(int f=0;f<3;f++){long long s=0;double t=now();for(int i=0;i<R;i++)s+=(f==0?c_words:f==1?a_words:b_words)(xs+i%8,ys+i%8,n,0);t=(now()-t)/R;if(t<b[f])b[f]=t;got[f]=s;}printf("row words %zu %d%% before %.2f now %.2f c %.1f%s\n",n,pc[p],b[1]/b[0],b[2]/b[0],b[0],got[0]==got[1]&&got[1]==got[2]?"":" WRONG");}}
for(int p=1;p<2;p++){fill(p);for(int z=0;z<5;z++){size_t n=sz[z];double b[3]={1e18,1e18,1e18};long long got[3];int R=60000/n+1;for(int q=0;q<25;q++)for(int f=0;f<3;f++){long long s=0;double t=now();for(int i=0;i<R;i++)s+=(f==0?c_moving:f==1?a_moving:b_moving)(is+i%8,os,n,0);t=(now()-t)/R;if(t<b[f])b[f]=t;got[f]=s;}printf("row moving %zu %d%% before %.2f now %.2f c %.1f%s\n",n,pc[p],b[1]/b[0],b[2]/b[0],b[0],got[0]==got[1]&&got[1]==got[2]?"":" WRONG");}
}for(int p=1;p<2;p++){fill(p);for(int z=0;z<5;z++){size_t n=sz[z];double b[3]={1e18,1e18,1e18};long long got[3];int R=60000/n+1;for(int q=0;q<25;q++)for(int f=0;f<3;f++){long long s=0;double t=now();for(int i=0;i<R;i++)s+=(f==0?c_fewer:f==1?a_fewer:b_fewer)(is+i%8,os,n,0);t=(now()-t)/R;if(t<b[f])b[f]=t;got[f]=s;}printf("row fewer %zu %d%% before %.2f now %.2f c %.1f%s\n",n,pc[p],b[1]/b[0],b[2]/b[0],b[0],got[0]==got[1]&&got[1]==got[2]?"":" WRONG");}
}for(int p=1;p<2;p++){fill(p);for(int z=0;z<5;z++){size_t n=sz[z];double b[3]={1e18,1e18,1e18};long long got[3];int R=60000/n+1;for(int q=0;q<25;q++)for(int f=0;f<3;f++){long long s=0;double t=now();for(int i=0;i<R;i++)s+=(f==0?c_middle:f==1?a_middle:b_middle)(is+i%8,os,n,0);t=(now()-t)/R;if(t<b[f])b[f]=t;got[f]=s;}printf("row middle %zu %d%% before %.2f now %.2f c %.1f%s\n",n,pc[p],b[1]/b[0],b[2]/b[0],b[0],got[0]==got[1]&&got[1]==got[2]?"":" WRONG");}
}for(int p=1;p<2;p++){fill(p);for(int z=0;z<5;z++){size_t n=sz[z];double b[3]={1e18,1e18,1e18};long long got[3];int R=60000/n+1;for(int q=0;q<25;q++)for(int f=0;f<3;f++){long long s=0;double t=now();for(int i=0;i<R;i++)s+=(f==0?c_least:f==1?a_least:b_least)(is+i%8,os,n,0);t=(now()-t)/R;if(t<b[f])b[f]=t;got[f]=s;}printf("row least %zu %d%% before %.2f now %.2f c %.1f%s\n",n,pc[p],b[1]/b[0],b[2]/b[0],b[0],got[0]==got[1]&&got[1]==got[2]?"":" WRONG");}
}for(int p=1;p<2;p++){fill(p);for(int z=0;z<5;z++){size_t n=sz[z];double b[3]={1e18,1e18,1e18};long long got[3];int R=60000/n+1;for(int q=0;q<25;q++)for(int f=0;f<3;f++){long long s=0;double t=now();for(int i=0;i<R;i++)s+=(f==0?c_steps:f==1?a_steps:b_steps)(is+i%8,os,n,0);t=(now()-t)/R;if(t<b[f])b[f]=t;got[f]=s;}printf("row steps %zu %d%% before %.2f now %.2f c %.1f%s\n",n,pc[p],b[1]/b[0],b[2]/b[0],b[0],got[0]==got[1]&&got[1]==got[2]?"":" WRONG");}
}for(int p=1;p<2;p++){fill(p);for(int z=0;z<5;z++){size_t n=sz[z];double b[3]={1e18,1e18,1e18};long long got[3];int R=60000/n+1;for(int q=0;q<25;q++)for(int f=0;f<3;f++){long long s=0;double t=now();for(int i=0;i<R;i++)s+=(f==0?c_both:f==1?a_both:b_both)(is+i%8,os,n,0);t=(now()-t)/R;if(t<b[f])b[f]=t;got[f]=s;}printf("row both %zu %d%% before %.2f now %.2f c %.1f%s\n",n,pc[p],b[1]/b[0],b[2]/b[0],b[0],got[0]==got[1]&&got[1]==got[2]?"":" WRONG");}
}for(int p=1;p<2;p++){fill(p);for(int z=0;z<5;z++){size_t n=sz[z];double b[3]={1e18,1e18,1e18};long long got[3];int R=60000/n+1;for(int q=0;q<25;q++)for(int f=0;f<3;f++){long long s=0;double t=now();for(int i=0;i<R;i++)s+=(f==0?c_late:f==1?a_late:b_late)(is+i%8,os,n,0);t=(now()-t)/R;if(t<b[f])b[f]=t;got[f]=s;}printf("row late %zu %d%% before %.2f now %.2f c %.1f%s\n",n,pc[p],b[1]/b[0],b[2]/b[0],b[0],got[0]==got[1]&&got[1]==got[2]?"":" WRONG");}
}}