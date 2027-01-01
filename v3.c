#include <arm_neon.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
typedef uint64_t U; static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec+t.tv_nsec*1e-9;}
#define NI __attribute__((noinline))
#define IN static inline __attribute__((always_inline))
IN U ld(const char*p){U v;memcpy(&v,p,8);return v;}
IN int ord(U a,U b){a=__builtin_bswap64(a);b=__builtin_bswap64(b);return (a>b)-(a<b);}
IN U mask(const char*a,const char*b){return vget_lane_u64(vreinterpret_u64_u8(vshrn_n_u16(vreinterpretq_u16_u8(vceqq_u8(vld1q_u8((void*)a),vld1q_u8((void*)b))),4)),0);}
IN int at(const char*a,const char*b,U i){return (uint8_t)a[i]<(uint8_t)b[i]?-1:1;}
// as now: 16 bytes at a time on vectors, and the place of the first that differs
IN int vec(const char*a,const char*b,U n,U i){for(;i+16<=n;i+=16){U m=mask(a+i,b+i);if(m!=~0ull)return at(a,b,i+(__builtin_ctzll(~m)>>2));}if(i<n){i=n-16;U m=mask(a+i,b+i);if(m!=~0ull)return at(a,b,i+(__builtin_ctzll(~m)>>2));}return 0;}
NI int sys(const char*a,const char*b,U n){int d=memcmp(a,b,n);return (d>0)-(d<0);}
NI int now_(const char*a,const char*b,U n){return vec(a,b,n,0);}
// the first 8, or 16, or 32 in plain registers
NI int g8(const char*a,const char*b,U n){U x=ld(a),y=ld(b);if(x!=y)return ord(x,y);return vec(a,b,n,8);}
NI int g16(const char*a,const char*b,U n){U x=ld(a),y=ld(b);if(x!=y)return ord(x,y);x=ld(a+8);y=ld(b+8);if(x!=y)return ord(x,y);return vec(a,b,n,16);}
// without a jump between the two
NI int s16(const char*a,const char*b,U n){U x=ld(a),y=ld(b),p=ld(a+8),q=ld(b+8);int e=x==y;x=e?p:x;y=e?q:y;if(__builtin_expect(x!=y,1))return ord(x,y);return vec(a,b,n,16);}
// 32 on vectors, in blocks, after 16
IN int wide(const char*a,const char*b,U n,U i){for(;i+32<=n;i+=32){uint8x16_t d=vorrq_u8(veorq_u8(vld1q_u8((void*)(a+i)),vld1q_u8((void*)(b+i))),veorq_u8(vld1q_u8((void*)(a+i+16)),vld1q_u8((void*)(b+i+16))));if(vgetq_lane_u64(vreinterpretq_u64_u8(vpmaxq_u8(d,d)),0))break;}return vec(a,b,n,i);}
NI int w16(const char*a,const char*b,U n){U x=ld(a),y=ld(b);if(x!=y)return ord(x,y);x=ld(a+8);y=ld(b+8);if(x!=y)return ord(x,y);return wide(a,b,n,16);}
// one jump for 32, or for 64, and then which of them without a jump
IN U four(const char*a,const char*b){U m0=mask(a,b),m1=mask(a+16,b+16);(void)m1;return m0;}
IN int pick32(const char*a,const char*b){U m=mask(a,b),k=mask(a+16,b+16);U e=m==~0ull;U i=e?16:0;m=e?k:m;i+=__builtin_ctzll(~m)>>2;return at(a,b,i);}
IN int by32(const char*a,const char*b,U n,U i){for(;i+32<=n;i+=32){uint8x16_t d=vandq_u8(vceqq_u8(vld1q_u8((void*)(a+i)),vld1q_u8((void*)(b+i))),vceqq_u8(vld1q_u8((void*)(a+i+16)),vld1q_u8((void*)(b+i+16))));if(vget_lane_u64(vreinterpret_u64_u8(vshrn_n_u16(vreinterpretq_u16_u8(d),4)),0)!=~0ull)return pick32(a+i,b+i);}if(i<n){i=n-32;if(mask(a+i,b+i)!=~0ull||mask(a+i+16,b+i+16)!=~0ull)return pick32(a+i,b+i);}return 0;}
NI int p32(const char*a,const char*b,U n){if(n<32)return vec(a,b,n,0);return by32(a,b,n,0);}
IN uint8x16_t dif(const char*a,const char*b){return veorq_u8(vld1q_u8((void*)a),vld1q_u8((void*)b));}
NI int p64(const char*a,const char*b,U n){if(n<64)return n<32?vec(a,b,n,0):by32(a,b,n,0);U i=0;for(;i+64<=n;i+=64){uint8x16_t d=vorrq_u8(vorrq_u8(dif(a+i,b+i),dif(a+i+16,b+i+16)),vorrq_u8(dif(a+i+32,b+i+32),dif(a+i+48,b+i+48)));if(vgetq_lane_u64(vreinterpretq_u64_u8(vpmaxq_u8(d,d)),0)){
 const uint8x16_t w={1,2,4,8,16,32,64,128,1,2,4,8,16,32,64,128};uint8x16_t x0=vbicq_u8(w,vceqq_u8(vld1q_u8((void*)(a+i)),vld1q_u8((void*)(b+i)))),x1=vbicq_u8(w,vceqq_u8(vld1q_u8((void*)(a+i+16)),vld1q_u8((void*)(b+i+16)))),x2=vbicq_u8(w,vceqq_u8(vld1q_u8((void*)(a+i+32)),vld1q_u8((void*)(b+i+32)))),x3=vbicq_u8(w,vceqq_u8(vld1q_u8((void*)(a+i+48)),vld1q_u8((void*)(b+i+48))));
 uint8x16_t y=vpaddq_u8(vpaddq_u8(x0,x1),vpaddq_u8(x2,x3));y=vpaddq_u8(y,y);return at(a,b,i+__builtin_ctzll(vgetq_lane_u64(vreinterpretq_u64_u8(y),0)));}}
 return i<n?by32(a,b,n,n-64):0;}
static const uint8x16_t W={1,2,4,8,16,32,64,128,1,2,4,8,16,32,64,128};
// a bit for each of 64 bytes that differs: 32 from p and 32 from q on
IN U bits(const char*a,const char*b,U p,U q,uint8x16_t w){
 uint8x16_t x0=vbicq_u8(w,vceqq_u8(vld1q_u8((void*)(a+p)),vld1q_u8((void*)(b+p)))),x1=vbicq_u8(w,vceqq_u8(vld1q_u8((void*)(a+p+16)),vld1q_u8((void*)(b+p+16)))),x2=vbicq_u8(w,vceqq_u8(vld1q_u8((void*)(a+q)),vld1q_u8((void*)(b+q)))),x3=vbicq_u8(w,vceqq_u8(vld1q_u8((void*)(a+q+16)),vld1q_u8((void*)(b+q+16))));
 uint8x16_t y=vpaddq_u8(vpaddq_u8(x0,x1),vpaddq_u8(x2,x3));y=vpaddq_u8(y,y);return vgetq_lane_u64(vreinterpretq_u64_u8(y),0);}
IN uint8x16_t any64(const char*a,const char*b){return vorrq_u8(vorrq_u8(dif(a,b),dif(a+16,b+16)),vorrq_u8(dif(a+32,b+32),dif(a+48,b+48)));}
IN int some(uint8x16_t d){return vgetq_lane_u64(vreinterpretq_u64_u8(vpmaxq_u8(d,d)),0)!=0;}
// 33 to 64: no jump but whether they differ
IN int upto64(const char*a,const char*b,U n){U m=bits(a,b,0,n-32,W);if(!m)return 0;U k=__builtin_ctzll(m);k+=k>=32?n-64:0;return at(a,b,k);}
IN int upto32(const char*a,const char*b,U n){uint8x16_t w=W,x=vbicq_u8(w,vceqq_u8(vld1q_u8((void*)a),vld1q_u8((void*)b))),y=vbicq_u8(w,vceqq_u8(vld1q_u8((void*)(a+n-16)),vld1q_u8((void*)(b+n-16))));x=vpaddq_u8(x,y);x=vpaddq_u8(x,x);uint32_t m=vgetq_lane_u32(vreinterpretq_u32_u8(vpaddq_u8(x,x)),0);if(!m)return 0;U k=__builtin_ctz(m);k+=k>=16?n-32:0;return at(a,b,k);}
NI int m64(const char*a,const char*b,U n){if(n<=64)return n<=32?upto32(a,b,n):upto64(a,b,n);U i=0;uint8x16_t w=W;
 for(;i+64<=n;i+=64){U m=bits(a,b,i,i+32,w);if(m)return at(a,b,i+__builtin_ctzll(m));}if(i<n){i=n-64;U m=bits(a,b,i,i+32,w);if(m)return at(a,b,i+__builtin_ctzll(m));}return 0;}
// the same, and 128 at a time once the first 128 are the same
NI int m128(const char*a,const char*b,U n){if(n<=64)return n<=32?upto32(a,b,n):upto64(a,b,n);uint8x16_t w=W;U m=bits(a,b,0,32,w);if(m)return at(a,b,__builtin_ctzll(m));U i=64;
 if(n>=128){m=bits(a,b,64,96,w);if(m)return at(a,b,64+__builtin_ctzll(m));i=128;for(;i+128<=n;i+=128)if(some(vorrq_u8(any64(a+i,b+i),any64(a+i+64,b+i+64))))break;}
 for(;i+64<=n;i+=64){m=bits(a,b,i,i+32,w);if(m)return at(a,b,i+__builtin_ctzll(m));}if(i<n){i=n-64;m=bits(a,b,i,i+32,w);if(m)return at(a,b,i+__builtin_ctzll(m));}return 0;}
// the first 16 in plain registers as C does, and then so
NI int gm(const char*a,const char*b,U n){U x=ld(a),y=ld(b),p=ld(a+8),q=ld(b+8);if(x!=y||p!=q){int e=x==y;return ord(e?p:x,e?q:y);}
 if(n<=32){x=ld(a+n-16);y=ld(b+n-16);p=ld(a+n-8);q=ld(b+n-8);int e=x==y;return ord(e?p:x,e?q:y);}
 if(n<=64)return upto64(a,b,n);U i=16;uint8x16_t w=W;for(;i+64<=n;i+=64){U m=bits(a,b,i,i+32,w);if(m)return at(a,b,i+__builtin_ctzll(m));if(i>=80)break;}
 for(;i+128<=n;i+=128)if(some(vorrq_u8(any64(a+i,b+i),any64(a+i+64,b+i+64))))break;
 for(;i+64<=n;i+=64){U m=bits(a,b,i,i+32,w);if(m)return at(a,b,i+__builtin_ctzll(m));}if(i<n){i=n-64;U m=bits(a,b,i,i+32,w);if(m)return at(a,b,i+__builtin_ctzll(m));}return 0;}
IN uint32_t l4(const char*p){uint32_t v;memcpy(&v,p,4);return __builtin_bswap32(v);}
IN int sign(U a,U b){return (a>b)-(a<b);}
IN int few(const char*a,const char*b,U n){
 if(n>=8){U x=ld(a),y=ld(b),p=ld(a+n-8),q=ld(b+n-8);int e=x==y;return ord(e?p:x,e?q:y);}
 if(n>=4)return sign((U)l4(a)<<32|l4(a+n-4),(U)l4(b)<<32|l4(b+n-4));
 if(!n)return 0;const uint8_t*c=(void*)a,*d=(void*)b;return sign(c[0]<<16|c[n>>1]<<8|c[n-1],d[0]<<16|d[n>>1]<<8|d[n-1]);}
// where it is known that one differs in the 128 from i on
NI int where(const char*a,const char*b,U i){U m=bits(a,b,i,i+32,W);if(!m){i+=64;m=bits(a,b,i,i+32,W);}return at(a,b,i+__builtin_ctzll(m));}
IN int diff128(const char*a,const char*b,U i){return some(vorrq_u8(any64(a+i,b+i),any64(a+i+64,b+i+64)));}
NI int many(const char*a,const char*b,U n){uint8x16_t w=W;U m;if(n<=80){m=bits(a,b,n-64,n-32,w);return m?at(a,b,n-64+__builtin_ctzll(m)):0;}m=bits(a,b,16,48,w);if(m)return at(a,b,16+__builtin_ctzll(m));
 if(n<=144){m=bits(a,b,n-64,n-32,w);return m?at(a,b,n-64+__builtin_ctzll(m)):0;}
 m=bits(a,b,80,112,w);if(m)return at(a,b,80+__builtin_ctzll(m));
 U i=144;for(;i+128<n;i+=128)if(diff128(a,b,i))return where(a,b,i);
 return diff128(a,b,n-128)?where(a,b,n-128):0;}
NI int full(const char*a,const char*b,U n){if(n<=16)return few(a,b,n);U x=ld(a),y=ld(b),p=ld(a+8),q=ld(b+8);if(x!=y||p!=q){int e=x==y;return ord(e?p:x,e?q:y);}
 if(n<=32){x=ld(a+n-16);y=ld(b+n-16);p=ld(a+n-8);q=ld(b+n-8);int e=x==y;return ord(e?p:x,e?q:y);}
 if(n<=64)return upto64(a,b,n);return many(a,b,n);}
// ... and with a jump where C has one
int wyve_order(const char*,const char*,U);NI int jump_(const char*a,const char*b,U n){if(n<=16){if(n>=8){U x=ld(a),y=ld(b);if(x!=y)return ord(x,y);return ord(ld(a+n-8),ld(b+n-8));}return few(a,b,n);}U x=ld(a),y=ld(b);if(x!=y)return ord(x,y);x=ld(a+8),y=ld(b+8);if(x!=y)return ord(x,y);
 if(n<=32){x=ld(a+n-16);y=ld(b+n-16);U p=ld(a+n-8),q=ld(b+n-8);int e=x==y;return ord(e?p:x,e?q:y);}
 if(n<=64)return upto64(a,b,n);return many(a,b,n);}
NI int nowshort(const char*a,const char*b,U n){if(n>16)return vec(a,b,n,0);return few(a,b,n);}

typedef struct{U x,y;}P2;
IN P2 pr(const char*a,const char*b,U o){return (P2){ld(a+o),ld(b+o)};}
IN P2 pick(P2 f,P2 g){int e=f.x==f.y;return (P2){e?g.x:f.x,e?g.y:f.y};}
IN int fin(P2 p){return ord(p.x,p.y);}
// 8 to 32 without a jump: four numbers, two and two
IN int q32(const char*a,const char*b,U n){U l=n-8,o1=l<8?l:8,o2=n<16?0:n-16;return fin(pick(pick(pr(a,b,0),pr(a,b,o1)),pick(pr(a,b,o2),pr(a,b,l))));}
// one after another, as today
IN int c32(const char*a,const char*b,U n){U l=n-8,m=l<8?8:l;P2 p=pick(pr(a,b,m-8),pr(a,b,l));p=pick(pr(a,b,n-m),p);return fin(pick(pr(a,b,0),p));}
// 33 to 64: eight numbers
IN int q64(const char*a,const char*b,U n){const char*c=a+n-32,*d=b+n-32;return fin(pick(pick(pick(pr(a,b,0),pr(a,b,8)),pick(pr(a,b,16),pr(a,b,24))),pick(pick(pr(c,d,0),pr(c,d,8)),pick(pr(c,d,16),pr(c,d,24)))));}
IN int f7(const char*a,const char*b,U n){if(n>=4)return sign((U)l4(a)<<32|l4(a+n-4),(U)l4(b)<<32|l4(b+n-4));
 if(!n)return 0;const uint8_t*c=(void*)a,*d=(void*)b;return sign(c[0]<<16|c[n>>1]<<8|c[n-1],d[0]<<16|d[n>>1]<<8|d[n-1]);}
NI int many0(const char*a,const char*b,U n){P2 f=pr(a,b,0),g=pr(a,b,8);if(f.x!=f.y||g.x!=g.y)return fin(pick(f,g));return many(a,b,n);}
NI int tree(const char*a,const char*b,U n){if(n-8<=24)return q32(a,b,n);if(n<8)return f7(a,b,n);if(n<=64)return q64(a,b,n);return many0(a,b,n);}
NI int chain(const char*a,const char*b,U n){if(n-8<=24)return c32(a,b,n);if(n<8)return f7(a,b,n);if(n<=64)return q64(a,b,n);return many0(a,b,n);}
// eight and sixteen apart
NI int apart(const char*a,const char*b,U n){if(n<=16)return few(a,b,n);if(n<=32)return q32(a,b,n);if(n<=64)return q64(a,b,n);return many0(a,b,n);}
// the first 16 asked before the eight
NI int early(const char*a,const char*b,U n){if(n-8<=24)return q32(a,b,n);if(n<8)return f7(a,b,n);P2 f=pr(a,b,0),g=pr(a,b,8);if(f.x!=f.y||g.x!=g.y)return fin(pick(f,g));if(n<=64)return q64(a,b,n);return many(a,b,n);}

#define REST if(n<8)return f7(a,b,n);if(n<=64)return q64(a,b,n);return many0(a,b,n);
// fewer steps for the places: 0, k, l-k, l
IN int s32(const char*a,const char*b,U n){U l=n-8,k=l<8?l:8;const char*c=a+l,*d=b+l;return fin(pick(pick(pr(a,b,0),pr(a,b,k)),pick(pr(c,d,-k),pr(c,d,0))));}
// the place is picked, and the number there read again
IN int r32(const char*a,const char*b,U n){U l=n-8,k=l<8?l:8,j=l-k;U o=ld(a+j)==ld(b+j)?l:j;o=ld(a+k)==ld(b+k)?o:k;o=ld(a)==ld(b)?o:0;return ord(ld(a+o),ld(b+o));}
// 16 at 0 and 16 at the end for 16 on, by a pick of the halves
IN int h32(const char*a,const char*b,U n){U l=n-8,k=l<8?l:8;const char*c=a+l,*d=b+l;P2 x=pr(a,b,0),y=pr(a,b,k),z=pr(c,d,-k),w=pr(c,d,0);P2 f=pick(x,y);P2 g=pick(z,w);return fin(pick(f,g));}
NI int small(const char*a,const char*b,U n){if(n-8<=24)return s32(a,b,n);REST}
NI int again(const char*a,const char*b,U n){if(n-8<=24)return r32(a,b,n);REST}
// up to 16 asked last: only what is longer than 16 is looked at further on
NI int lean(const char*a,const char*b,U n){if(n-8<=24){U l=n-8,k=l<8?l:8;P2 f=pick(pr(a,b,0),pr(a,b,k));if(__builtin_expect(f.x!=f.y,1))return fin(f);const char*c=a+l,*d=b+l;return fin(pick(pr(c,d,-k),pr(c,d,0)));}REST}
int main(void){static char l[8192],r[8192];enum{L=4096};static U st[L],ln[L];int(*f[])(const char*,const char*,U)={sys,nowshort,wyve_order,tree,small,again,lean};const char*N[]={"c","old","new","tree","small","again","lean"};
int S[][3]={{4,7,0},{8,16,0},{4,32,0},{0,16,1},{17,32,0},{33,64,0},{1000,1000,0},{65,130,0},{300,1000,1},{1000,1000,1}};
for(int s=0;s<10;s++){srand(3);for(int i=0;i<8192;i++)l[i]=r[i]='a'+rand()%26;if(!S[s][2])for(int i=40;i<8192;i+=97)r[i]^=1;srand(7);for(U i=0;i<L;i++){st[i]=rand()%7000;ln[i]=S[s][0]+rand()%(S[s][1]-S[s][0]+1);}
double best[7]={1e9,1e9,1e9,1e9,1e9,1e9,1e9};long w=0;for(int go=0;go<60;go++)for(int k=0;k<7;k++){long q=0;double t=now();for(U i=0;i<L;i++)q+=f[k](l+st[i],r+st[i],ln[i]);t=now()-t;if(t<best[k])best[k]=t;if(!k)w=q;else if(q!=w)printf("WRONG %s\n",N[k]);}
for(int k=0;k<7;k++)printf("row %s o%d-%d%s %d\n",N[k],S[s][0],S[s][1],S[s][2]?"same":"",(int)(best[k]*1e13/L));}}
