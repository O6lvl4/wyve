#include <stdint.h>
#include <stddef.h>
#define MAX(a,b) ((a)>(b)?(a):(b))
__attribute__((noinline)) int c_highest(const int*restrict xs,const int*restrict ys,size_t n,int v,int start){int k=start;for(size_t i=0;i<n;i++){k=MAX(k,ys[i]+1);}return k;}
__attribute__((noinline)) int c_chosen(const int*restrict xs,const int*restrict ys,size_t n,int v,int start){int k=start;for(size_t i=0;i<n;i++){if(xs[i]<v)k=MAX(k,ys[i]+1);}return k;}
__attribute__((noinline)) int c_sum(const int*restrict xs,const int*restrict ys,size_t n,int v,int start){int k=start;for(size_t i=0;i<n;i++){if(xs[i]<v)k+=ys[i];}return k;}
__attribute__((noinline)) int c_both(const int*restrict xs,const int*restrict ys,size_t n,int v,int start){int k=start;for(size_t i=0;i<n;i++){k=MAX(k,xs[i]+ys[i]);}return k;}
__attribute__((noinline)) int c_product(const int*restrict xs,const int*restrict ys,size_t n,int v,int start){int k=start;for(size_t i=0;i<n;i++){if(xs[i]>=v)k=MAX(k,ys[i]*3-xs[i]);}return k;}
__attribute__((noinline)) int64_t c_wide(const int*restrict xs,const int*restrict ys,size_t n,int v,int start){int64_t k=start;for(size_t i=0;i<n;i++){if(xs[i]<v)k+=(int64_t)ys[i]*5;}return k;}
__attribute__((noinline)) int c_within(const int*restrict xs,const int*restrict ys,size_t n,int v,int start){int k=start;for(size_t i=0;i<n;i++){if(xs[i]<v){if(ys[i]>7)k=MAX(k,ys[i]-xs[i]);}}return k;}
