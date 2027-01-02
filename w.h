#include <stdint.h>
#include <stddef.h>
#include <string.h>
typedef uint64_t U; typedef const uint8_t *P;
#define NI __attribute__((noinline))
static inline U ld(P p){U x;memcpy(&x,p,8);return x;}
NI int64_t c_sum(P p,size_t n){int64_t sum=0,value=0;for(size_t i=0;i<n;i++){if(p[i]==44){sum+=value;value=0;}else value=value*10+(p[i]-48);}return sum+value;}
NI int64_t jump(P p,size_t n){int64_t sum=0,value=0;for(size_t i=0;i<n;i++){if(__builtin_expect_with_probability(p[i]==44,0,.999)){sum+=value;value=0;}else value=value*10+(p[i]-48);}return sum+value;}
// eight bytes, the first digit lowest, whatever they are: exact as sums
static inline U eight(U t){U a=(t&0x00ff00ff00ff00ffu)*10+((t>>8)&0x00ff00ff00ff00ffu);U b=(a&0x0000ffff0000ffffu)*100+((a>>16)&0x0000ffff0000ffffu);return (b&0xffffffffu)*10000+(b>>32)-533333328u;}
static const U ten[9]={1,10,100,1000,10000,100000,1000000,10000000,100000000};
#define COMMAS 0x2c2c2c2c2c2c2c2cu
#define ZEROS 0x3030303030303030u
static inline U mark(U w){U x=w^COMMAS;return (x-0x0101010101010101u)&~x&0x8080808080808080u;}
NI int64_t whole(P p,size_t n){
  if(n<8) return c_sum(p,n);
  U sum=0,value=0; size_t i=0;
  while(n-i>=8){U w=ld(p+i),m=mark(w); if(__builtin_expect(!m,0)){value=value*100000000+eight(w);i+=8;continue;}
    U k=__builtin_ctzll(m)-7; U t=((w<<(56-k))<<8)|(ZEROS>>k); k>>=3; sum+=value*ten[k]+eight(t); value=0; i+=k+1;}
  size_t r=n-i; if(!r) return (int64_t)(sum+value);
  U w=(ld(p+n-8)>>(64-8*r))|((U)0x2c<<(8*r)); // the end is a comma, too
  for(;;){U k=__builtin_ctzll(mark(w))-7; U t=((w<<(56-k))<<8)|(ZEROS>>k); U b=k>>3; U v=value*ten[b]+eight(t); sum+=v; value=0; if(b>=r) return (int64_t)sum; r-=b+1; w=(w>>k)>>8;}
}
