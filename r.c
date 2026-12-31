#include <stdint.h>
#define N __attribute__((noinline))
N void wide(int64_t*restrict v,int64_t i,int64_t n,int64_t k){ for(;i<n;i++) *v++=(i*17+k)%997; }
// known to be within 32 bits
N void narrow(int64_t*restrict v,int64_t i,int64_t n,int64_t k){ int a=(int)i,m=(int)n,c=(int)k; int64_t t=n-i; for(int64_t j=0;j<t;j++) v[j]=(int64_t)(((int)((uint32_t)a+(uint32_t)j)*17+c)%997); }
// known not to be below 0 as well
N void plain(int64_t*restrict v,int64_t i,int64_t n,int64_t k){ uint32_t a=(uint32_t)i,c=(uint32_t)k; int64_t t=n-i; for(int64_t j=0;j<t;j++) v[j]=(int64_t)(((a+(uint32_t)j)*17+c)%997); }
