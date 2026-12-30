#include <arm_neon.h>
#include <stdint.h>
#include <stddef.h>
typedef int32x4_t V;
#define CLR() asm volatile("msr fpsr, xzr":::"memory")
#define QC() ({uint64_t f;asm volatile("mrs %0, fpsr":"=r"(f)::"memory");(f>>27)&1;})
#define A(a,b) ({V r_;asm volatile("sqadd %0.4s,%1.4s,%2.4s":"=w"(r_):"w"(a),"w"(b));r_;})
#define SH(a,k) do{V r_;asm volatile("sqshl %0.4s,%1.4s,#" #k:"=w"(r_):"w"(a));}while(0)
#define L(p,k) vld1q_s32((p)+i+4*(k))
#define S(k,v) vst1q_s32(o+i+4*(k),v)
#define F4(M) M(0) M(1) M(2) M(3)
int c_add(const int*restrict x,const int*restrict y,int*restrict o,size_t n){for(size_t i=0;i<n;i++)o[i]=x[i]+y[i];return 0;}
int q_add(const int*restrict x,const int*restrict y,int*restrict o,size_t n){CLR();size_t i=0;
#define M(k) S(k,A(L(x,k),L(y,k)));
for(;i+16<=n;i+=16){F4(M)} int b=QC();for(;i<n;i++)b|=__builtin_add_overflow(x[i],y[i],o+i);return b;}
#undef M
int c_mean(const int*restrict x,const int*restrict y,int*restrict o,size_t n){for(size_t i=0;i<n;i++)o[i]=(x[i]+y[i])/2;return 0;}
int q_mean(const int*restrict x,const int*restrict y,int*restrict o,size_t n){CLR();size_t i=0;
#define M(k) {V t=A(L(x,k),L(y,k));t=vreinterpretq_s32_u32(vsraq_n_u32(vreinterpretq_u32_s32(t),vreinterpretq_u32_s32(t),31));S(k,vshrq_n_s32(t,1));}
for(;i+16<=n;i+=16){F4(M)} int b=QC(),t;for(;i<n;i++){b|=__builtin_add_overflow(x[i],y[i],&t);o[i]=t/2;}return b;}
#undef M
int c_scale(const int*restrict x,const int*restrict y,int*restrict o,size_t n){for(size_t i=0;i<n;i++)o[i]=x[i]*3+1;return 0;}
int q_scale(const int*restrict x,const int*restrict y,int*restrict o,size_t n){CLR();size_t i=0;V one=vdupq_n_s32(1);
#define M(k) {V a=L(x,k);S(k,A(A(A(a,a),a),one));}
for(;i+16<=n;i+=16){F4(M)} int b=QC();for(;i<n;i++)o[i]=x[i]*3+1;return b;}
#undef M
int s_scale(const int*restrict x,const int*restrict y,int*restrict o,size_t n){CLR();size_t i=0;V one=vdupq_n_s32(1),th=vdupq_n_s32(3);
#define M(k) {V a=L(x,k);SH(a,2);S(k,vmlaq_s32(one,a,th));}
for(;i+16<=n;i+=16){F4(M)} int b=QC();for(;i<n;i++)o[i]=x[i]*3+1;return b;}
#undef M
int c_dot(const int*restrict x,const int*restrict y,int*restrict o,size_t n){int s=0;for(size_t i=0;i<n;i++)s+=x[i]*y[i];return s;}
int q_dot(const int*restrict x,const int*restrict y,int*restrict o,size_t n){CLR();size_t i=0;V a0=vdupq_n_s32(0),a1=a0,a2=a0,a3=a0;
#define M(k) {V p=L(x,k),q=L(y,k);SH(p,19);SH(q,19);a##k=vmlaq_s32(a##k,p,q);}
int s=0,b=0;while(i+16<=n){size_t e=i+112<n-15?i+112:n-15;a0=a1=a2=a3=vdupq_n_s32(0);for(;i<e;i+=16){F4(M)} b|=__builtin_add_overflow(s,vaddvq_s32(vaddq_s32(vaddq_s32(a0,a1),vaddq_s32(a2,a3))),&s);}
b|=QC();for(;i<n;i++)s+=x[i]*y[i];return b?-1:s;}
#undef M
int o_dot(const int*restrict x,const int*restrict y,int*restrict o,size_t n){size_t i=0;V a0=vdupq_n_s32(0),a1=a0,a2=a0,a3=a0,z=a0;V u0=z,u1=z,u2=z,u3=z,w0=z,w1=z,w2=z,w3=z;
#define M(k) {V p=L(x,k),q=L(y,k);u##k=vorrq_s32(u##k,p);w##k=vorrq_s32(w##k,q);a##k=vmlaq_s32(a##k,p,q);}
int s=0,b=0;while(i+16<=n){size_t e=i+112<n-15?i+112:n-15;a0=a1=a2=a3=z;for(;i<e;i+=16){F4(M)} b|=__builtin_add_overflow(s,vaddvq_s32(vaddq_s32(vaddq_s32(a0,a1),vaddq_s32(a2,a3))),&s);}
b|=vmaxvq_s32(vorrq_s32(vorrq_s32(vorrq_s32(u0,u1),vorrq_s32(u2,u3)),vorrq_s32(vorrq_s32(w0,w1),vorrq_s32(w2,w3))))==77;for(;i<n;i++)s+=x[i]*y[i];return b?-1:s;}
