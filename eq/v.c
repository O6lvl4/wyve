#include <arm_neon.h>
#include <stdint.h>
#include <string.h>
typedef const uint8_t*P; typedef uint64_t U;
static inline uint8x16_t D(P a,P b){return veorq_u8(vld1q_u8(a),vld1q_u8(b));}
static inline uint8x16_t D2(P a,P b){uint8x16x2_t x=vld1q_u8_x2(a),y=vld1q_u8_x2(b);return vorrq_u8(veorq_u8(x.val[0],y.val[0]),veorq_u8(x.val[1],y.val[1]));}
static inline uint8x16_t D4(P a,P b){return vorrq_u8(D2(a,b),D2(a+32,b+32));}
static inline uint8x16_t D8(P a,P b){return vorrq_u8(D4(a,b),D4(a+64,b+64));}
static inline int any(uint8x16_t v){return vgetq_lane_u64(vreinterpretq_u64_u32(vpmaxq_u32(vreinterpretq_u32_u8(v),vreinterpretq_u32_u8(v))),0)!=0;}
#define HEAD if(n<=256)return n<=128?!memcmp(a,b,n):!any(vorrq_u8(D8(a,b),D8(a+n-128,b+n-128))); if(any(D8(a,b)))return 0;
__attribute__((noinline)) int plain128(P a,P b,U n){HEAD for(U i=128;i<n-128;i+=128)if(any(D8(a+i,b+i)))return 0;return !any(D8(a+n-128,b+n-128));}
__attribute__((noinline)) int line128(P a,P b,U n){HEAD for(U i=128-((U)a&31);i<n-128;i+=128)if(any(D8(a+i,b+i)))return 0;return !any(D8(a+n-128,b+n-128));}
__attribute__((noinline)) int plain64(P a,P b,U n){HEAD for(U i=128;i<n-64;i+=64)if(any(D4(a+i,b+i)))return 0;return !any(D4(a+n-64,b+n-64));}
__attribute__((noinline)) int line64(P a,P b,U n){HEAD for(U i=128-((U)a&63);i<n-64;i+=64)if(any(D4(a+i,b+i)))return 0;return !any(D4(a+n-64,b+n-64));}
// what comes after the first 128 has no branch in the middle up to 1024 or so: two blocks at a time
__attribute__((noinline)) int two128(P a,P b,U n){HEAD U i=128;for(;i+256<=n;i+=256)if(any(vorrq_u8(D8(a+i,b+i),D8(a+i+128,b+i+128))))return 0; if(n-i>128){if(any(D8(a+i,b+i)))return 0;}return !any(D8(a+n-128,b+n-128));}
