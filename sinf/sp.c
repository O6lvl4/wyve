#include "f.h"
#define L(n,e) __attribute__((noinline)) void n(const float*restrict x,float*restrict o,int c){for(int i=0;i<c;i++)o[i]=e;} __attribute__((noinline)) float n##_one(const float*x,int c){float l=0;for(int i=0;i<c;i++){float v=x[i]+l*1e-30f;l=({float save=v; float r_; {const float x_[1]={save};(void)x_;} r_=n##_1(save);r_;});}return l;}
#define O(n,f) static inline float n##_1(float a){return f;}
O(sin_old,old_(a,0)) O(sin_new,new_sin(a)) O(sin_lib,sinf(a)) O(cos_old,old_(a,1)) O(cos_new,new_cos(a)) O(cos_lib,cosf(a))
L(sin_old,old_(x[i],0)) L(sin_new,new_sin(x[i])) L(sin_lib,sinf(x[i])) L(cos_old,old_(x[i],1)) L(cos_new,new_cos(x[i])) L(cos_lib,cosf(x[i]))
