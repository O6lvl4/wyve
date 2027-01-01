#include <stddef.h>
#define MAX(a,b) ((a)>(b)?(a):(b))
#define MIN(a,b) ((a)<(b)?(a):(b))
__attribute__((noinline)) int c_kadane(const int*xs,size_t n){int best=0,now=0;for(size_t i=0;i<n;i++){now=MAX(0,now+xs[i]-500);best=MAX(best,now);}return best;}
__attribute__((noinline)) int c_profit(const int*xs,size_t n){int low=xs[0],best=0;for(size_t i=0;i<n;i++){low=MIN(low,xs[i]);best=MAX(best,xs[i]-low);}return best;}
