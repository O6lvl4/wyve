#include <stdint.h>
#include <math.h>
typedef uint64_t U; typedef double D; typedef float F; typedef struct{D x,y,z,u,v,w,heavy;}S;
void c_threes(const D*restrict a,const D*restrict b,D*restrict c,U n){for(U at=0;at+9<=n;at+=9)for(U i=0;i<3;i++)for(U j=0;j<3;j++){D s=0;for(U k=0;k<3;k++)s+=a[at+i*3+k]*b[at+k*3+j];c[at+i*3+j]=s;}}
void c_fours(const F*restrict a,const F*restrict b,F*restrict c,U n){for(U at=0;at+16<=n;at+=16)for(U i=0;i<4;i++)for(U j=0;j<4;j++){F s=0;for(U k=0;k<4;k++)s+=a[at+i*4+k]*b[at+k*4+j];c[at+i*4+j]=s;}}
void c_turned(const D*restrict p,D*restrict o,U n){const D m[9]={.8,-.6,0,.6,.8,0,0,0,1};for(U at=0;at+3<=n;at+=3)for(U i=0;i<3;i++){D s=0;for(U j=0;j<3;j++)s+=m[i*3+j]*p[at+j];o[at+i]=s;}}
void c_blur(const F*restrict x,F*restrict y,U w,U n){const F k[9]={1,2,1,2,4,2,1,2,1};if(w<3)return;for(U b=1;(b+2)*w<=n;b++)for(U a=1;a+1<w;a++){F s=0;for(U j=0;j<3;j++)for(U i=0;i<3;i++)s+=k[j*3+i]*x[(b+j-1)*w+a+i-1];y[b*w+a]=s*.0625f;}}
void c_pulls(S*s,U n){if(n!=5)return;for(U i=0;i<5;i++)for(U j=i+1;j<5;j++){D a=s[i].x-s[j].x,b=s[i].y-s[j].y,c=s[i].z-s[j].z,d=a*a+b*b+c*c+.01,f=.01/(d*sqrt(d)),p=s[j].heavy*f,q=s[i].heavy*f;s[i].u-=a*p;s[i].v-=b*p;s[i].w-=c*p;s[j].u+=a*q;s[j].v+=b*q;s[j].w+=c*q;}for(U i=0;i<5;i++){s[i].x+=.01*s[i].u;s[i].y+=.01*s[i].v;s[i].z+=.01*s[i].w;}}
