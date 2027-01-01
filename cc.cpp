#include <algorithm>
#include <cstddef>
extern "C" size_t p_over(const int*xs,int*out,size_t n,int t){return std::copy_if(xs,xs+n,out,[t](int x){return x<t;})-out;}
extern "C" size_t p_fresh(const int*xs,int*out,size_t n,int){size_t k=0;for(size_t i=1;i<n;i++)if(xs[i]!=xs[i-1])out[k++]=xs[i];return k;}
