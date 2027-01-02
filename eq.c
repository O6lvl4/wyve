#include <stdint.h>
#include <stdio.h>
#include <string.h>
#define L 65536
void Numbers_sinf_and_into_count_(const float*,const float*,float*,uint64_t); float Numbers_sinfChain_and_count_(const float*,const float*,uint64_t);
#define D(f) void Numbers_##f##_and_into_count_(const double*,const double*,double*,uint64_t);double Numbers_##f##Chain_and_count_(const double*,const double*,uint64_t);
D(sin) D(cos)
static float a[L],o[L]; static double d[L],e[L]; static uint64_t h=1469598103934665603u; static void mix(const void*p,size_t n){const uint64_t*q=p;for(size_t i=0;i<n/8;i++)h=(h^q[i])*1099511628211u,h^=h>>29;}
int main(){ for(uint64_t i=0;i<1ull<<32;i+=L){for(uint32_t j=0;j<L;j++){uint32_t u=(uint32_t)(i+j);memcpy(a+j,&u,4);}Numbers_sinf_and_into_count_(a,a,o,L);for(int j=0;j<L;j++)if(o[j]!=o[j])o[j]=7;mix(o,sizeof o);} printf("sinf %016llx\n",(unsigned long long)h);
 uint64_t s=88172645463325252u; for(int r=0;r<3000;r++){for(int j=0;j<L;j++){s^=s<<13;s^=s>>7;s^=s<<17;double x=((s>>11)*0x1p-53-.5)*(r%3==0?10:r%3==1?1e5:3e9);if(r%50==49)memcpy(&x,&s,8);d[j]=x;}
  Numbers_sin_and_into_count_(d,d,e,L);for(int j=0;j<L;j++)if(e[j]!=e[j])e[j]=7;mix(e,sizeof e);Numbers_cos_and_into_count_(d,d,e,L);for(int j=0;j<L;j++)if(e[j]!=e[j])e[j]=7;mix(e,sizeof e);
  // one at a time
  for(int j=0;j<2000;j++){double v=Numbers_sinChain_and_count_(d+j,d,1),w=Numbers_cosChain_and_count_(d+j,d,1);float f=(float)d[j],g=Numbers_sinfChain_and_count_(&f,&f,1);if(v!=v)v=7;if(w!=w)w=7;if(g!=g)g=7;double t[3]={v,w,g};mix(t,sizeof t);}}
 printf("all %016llx\n",(unsigned long long)h);}
