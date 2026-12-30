#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
typedef uint64_t U; typedef int64_t I; typedef uint32_t W;
#define NI __attribute__((noinline))
#define AI static inline __attribute__((always_inline))
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
AI U hash(int k){U h=(U)(W)((W)k*0x9E3779B1u);return h^(h>>16);}
typedef struct{U room,n;U*slots;int*keys;I*vals;int g;char*raw;}D;
static void newslots(D*d){free(d->raw);d->raw=malloc(8*d->room+128);d->slots=(U*)(((uintptr_t)d->raw+63)/64*64+(d->g==2?0:16));}
typedef W v16 __attribute__((ext_vector_type(16),aligned(4))); typedef W v8 __attribute__((ext_vector_type(8)));
AI U one(const D*d,int k){U h=hash(k),l=d->room-1,at=h&l;while(d->slots[at]){if(d->slots[at]>>32==h)return (W)d->slots[at];at=(at+1)&l;}return 0;}
AI U grp(const D*d,int k){U h=hash(k),l=d->room-1,at=h&l&~7ull;for(;;){v16 v=*(const v16*)(d->slots+at);
 v8 lo=__builtin_shufflevector(v,v,0,2,4,6,8,10,12,14),hi=__builtin_shufflevector(v,v,1,3,5,7,9,11,13,15);
 v8 r=lo&(v8)(hi==(W)h);U x=__builtin_reduce_or(r);if(__builtin_expect((x!=0)|(d->slots[at+7]==0),1))return x;at=(at+8)&l;}}
// a group is filled from its front, so how many are taken tells which is free
AI U room8(const U*slots,U l,U at){for(;;){v16 v=*(const v16*)(slots+at);v8 lo=__builtin_shufflevector(v,v,0,2,4,6,8,10,12,14);W c=-__builtin_reduce_add((v8)(lo!=0));if(__builtin_expect(c<8,1))return at+c;at=(at+8)&l;}}
static void note(D*d){memset(d->slots,0,8*d->room);U l=d->room-1;for(U k=1;k<d->n;k++){U h=hash(d->keys[k]),at=h&l;if(d->g&&d->room<=256){at&=~7ull;while(d->slots[at])at=(at+1)&l;}else if(d->g)at=room8(d->slots,l,at&~7ull);else while(d->slots[at])at=(at+1)&l;d->slots[at]=h<<32|k;}}
#define GROW if((d->n+1)*2>d->room){d->room*=2;newslots(d);note(d);}
#define NEW d->slots[at]=h<<32|d->n;d->keys[d->n]=k;d->vals[d->n]=0;return d->n++;
AI U p1(D*d,int k){GROW U x=one(d,k);if(x)return x;U h=hash(k),l=d->room-1,at=h&l;while(d->slots[at])at=(at+1)&l;NEW}
AI U p8(D*d,int k){GROW if(d->room<=256){U h=hash(k),l=d->room-1,at=h&l&~7ull;while(d->slots[at]){if(d->slots[at]>>32==h)return (W)d->slots[at];at=(at+1)&l;}NEW}U x=grp(d,k);if(x)return x;U h=hash(k),l=d->room-1,at=room8(d->slots,l,h&l&~7ull);NEW}
static D*make(U n,int g){D*d=calloc(1,sizeof*d);d->g=g;d->room=16;newslots(d);memset(d->slots,0,128);d->keys=malloc(4*n+8);d->vals=malloc(8*n+16);d->vals[0]=0;d->n=1;return d;}
NI void f1(D*d,const int*k,U n){for(U i=0;i<n;i++)d->vals[p1(d,k[i])]=i+1;}
NI void f8(D*d,const int*k,U n){for(U i=0;i<n;i++)d->vals[p8(d,k[i])]=i+1;}
NI I s1(D*d,const int*a,U n){U s=0;for(U i=0;i<n;i++)s+=d->vals[one(d,a[i])];return s;}
NI I s8(D*d,const int*a,U n){U s=0;for(U i=0;i<n;i++)s+=d->vals[grp(d,a[i])];return s;}
static void drop(D*d){free(d->raw);free(d->keys);free(d->vals);free(d);}
extern void*r_make(const int*,U);extern I r_find(void*,const int*,U);extern void r_free(void*);
static U seed=88172645463325252u;static W any(void){seed^=seed<<13;seed^=seed>>7;seed^=seed<<17;return seed>>16;}
int main(void){U ns[]={10,100,1000,7000,30000,200000,1000000};
 for(int z=0;z<7;z++){U n=ns[z],m=n<20000?20000:n;int*k=malloc(4*n),*A[3];D*c=make(n,0);for(U i=0;i<n;i++){do k[i]=any();while(one(c,k[i]));p1(c,k[i]);}drop(c);
 for(int q=0;q<3;q++){A[q]=malloc(4*m);for(U i=0;i<m;i++)A[q][i]=q==0||(q==2&&any()&1)?k[any()%n]:(int)any();}
 double t[4][4];for(int i=0;i<16;i++)t[i/4][i%4]=1e18;int P=n>100000?8:60;void*o[4]={0};
 for(int p=0;p<P;p++)for(int i=0;i<4;i++){if(o[i]){if(i==3)r_free(o[i]);else drop(o[i]);}
  double s=now();if(i==3)o[3]=r_make(k,n);else{o[i]=make(n,i);(i?f8:f1)(o[i],k,n);}s=(now()-s)/n;if(s<t[i][3])t[i][3]=s;
  for(int q=0;q<3;q++){s=now();volatile I v=i==3?r_find(o[3],A[q],m):(i?s8:s1)(o[i],A[q],m);s=(now()-s)/m;if(s<t[i][q])t[i][q]=s;if(i&&v!=s1(o[0],A[q],m))puts("WRONG");}}
 const char*nm[]={"now","eight","lined","Rust"};for(int i=0;i<4;i++)printf("row %7llu %-6s there %6.2f  not %6.2f  half %6.2f  build %6.2f\n",(unsigned long long)n,nm[i],t[i][0],t[i][1],t[i][2],t[i][3]);}}
