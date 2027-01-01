#include <stdint.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#define NI __attribute__((noinline))
typedef size_t U;
#define DEF(T,name,START,COND) \
NI U b_##name(const T*restrict xs,T*restrict out,U n,int t){U k=0;for(U i=START;i<n;i++){if(COND){out[k]=xs[i];k++;}}return k;}\
NI U s_##name(const T*restrict xs,T*restrict out,U n,int t){U k=0;for(U i=START;i<n;i++){int c=(COND);T o=out[k];out[k]=c?xs[i]:o;k+=c;}return k;}\
NI U v_##name(const T*restrict xs,T*restrict out,U n,int t){U k=0,i=START;T keep[32];for(;i+32<=n;){U k0=k;memcpy(keep,out+k0,sizeof keep);\
for(U e=i+32;i<e;i++){int c=(COND);out[k]=xs[i];k+=c;}if(k-k0<32)out[k]=keep[k-k0];}for(;i<n;i++){if(COND){out[k]=xs[i];k++;}}return k;}
#define DEW(T,name,START,COND) \
NI U s2_##name(const T*restrict xs,T*restrict out,U n,int t){U k=0,b=START;T keep[32];for(;b+32<=n;b+=32){T c=0;U i;for(i=b;i<b+32;i++)c+=(COND);\
if(c==0)continue;if(c==32){for(i=b;i<b+32;i++)out[k+i-b]=xs[i];k+=32;continue;}U k0=k;memcpy(keep,out+k0,sizeof keep);for(i=b;i<b+32;i++){int c=(COND);out[k]=xs[i];k+=c;}out[k]=keep[k-k0];}\
for(U i=b;i<n;i++){if(COND){out[k]=xs[i];k++;}}return k;}
DEW(int,over,0,xs[i]<t)
DEW(int,fresh,1,xs[i]!=xs[i-1])
DEW(uint8_t,bytes,0,xs[i]<t)
DEF(int,over,0,xs[i]<t)
DEF(int,fresh,1,xs[i]!=xs[i-1])
DEF(uint8_t,bytes,0,xs[i]<t)
static double now(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
enum{S=1<<17};static int src[S],o[3][S];static uint8_t bs[S],q[3][S];
U F_over_into_count_than_(const int*,int*,U,int),F_fresh_into_count_than_(const int*,int*,U,int),F_bytes_into_count_than_(const uint8_t*,uint8_t*,U,int);
int main(){int z[]={12,40,300,8000},pc[]={0,1,3,10,50,90,97,99,100};
for(int w=0;w<3;w++)for(int a=0;a<9;a++)for(int y=0;y<4;y++){int n=z[y],R=S/n;double t[3]={1e18,1e18,1e18};int bad=0;
for(int r=0;r<25;r++){for(int i=0;i<S;i++){int p=rand()%100<pc[a];src[i]=w==1?(p||!i?rand():src[i-1]):rand()%1000+(p?0:1000);bs[i]=rand()%100+(p?0:100);o[0][i]=o[1][i]=o[2][i]=i;q[0][i]=q[1][i]=q[2][i]=i;}
for(int f=0;f<3;f++){double e=now();U g=0;for(int k=0;k<R;k++)g+=w==0?(f==0?b_over:f==1?s2_over:F_over_into_count_than_)(src+k*n,o[f]+k*n,n,1000):w==1?(f==0?b_fresh:f==1?s2_fresh:F_fresh_into_count_than_)(src+k*n,o[f]+k*n,n,0):(f==0?b_bytes:f==1?s2_bytes:F_bytes_into_count_than_)(bs+k*n,q[f]+k*n,n,100);e=(now()-e)/R/n;if(e<t[f])t[f]=e;}
bad|=memcmp(o[0],o[1],sizeof src)||memcmp(o[0],o[2],sizeof src)||memcmp(q[0],q[2],sizeof bs)||memcmp(q[0],q[1],sizeof bs);}
printf("row %s/%d/%d%% c %.2f ns count %.2f wyve %.2f%s\n",w==0?"over":w==1?"fresh":"bytes",n,pc[a],t[0],t[1]/t[0],t[2]/t[0],bad?" WRONG":"");}}
