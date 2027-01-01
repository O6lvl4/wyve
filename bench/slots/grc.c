// Tables that are looked at a group at a time and keep the order of the keys; the same hash, no checks. FORM 0: 8 slots of 64 bits (hash, number). 1: 16 marks of a
// byte, and numbers of 32 bits apart. 2: 8 slots of 32 bits (a part of the hash, number).
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <time.h>
#include <sys/mman.h>
typedef uint64_t u64; typedef uint32_t u32; typedef uint8_t u8;
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec+t.tv_nsec*1e-9;}
#ifdef CHECK
#define CK(x) if(__builtin_expect(!(x),0))__builtin_trap()
#else
#define CK(x)
#endif
static inline u32 hash(u64 k){u64 h=(u32)k*0x9E3779B1ull^(k>>32)*0x85EBCA77ull;return (u32)(h^(h>>32));}
typedef struct{long*K,*V;long n;u64 room;
#if FORM==0
u64*S;
#elif FORM==1
u8*C;u32*I;
#else
u32*S;u32 bits;
#endif
}T;
#if FORM==0
#define G 8
typedef u64 X __attribute__((ext_vector_type(8)));typedef _Bool B __attribute__((ext_vector_type(8)));
#define SLOTS 8
static inline u32 same(T*t,u64 g,u32 h){CK(t->room>=G&&g<=t->room-G);X v=*(X*)(t->S+g);B b=__builtin_convertvector((v>>32)==(X)(u64)h,B);u8 m;memcpy(&m,&b,1);return m&(u8)~0;}
static inline u32 none(T*t,u64 g){CK(t->room>=G&&g<=t->room-G);X v=*(X*)(t->S+g);B b=__builtin_convertvector(v==(X)0ul,B);u8 m;memcpy(&m,&b,1);return m;}
#define NUM(t,a) ((u32)(t)->S[a])
#define SET(t,a,h,j) (t)->S[a]=(u64)(h)<<32|(j)
#define WIPE1(t,a) (t)->S[a]=0
#define FREE(t,a) ((t)->S[a]==0)
#elif FORM==1
#define G 16
typedef u8 X __attribute__((ext_vector_type(16)));typedef _Bool B __attribute__((ext_vector_type(16)));
#define SLOTS 5
#define TAG(h) (u8)((h)>>25|128)
static inline u32 same(T*t,u64 g,u32 h){CK(t->room>=G&&g<=t->room-G);X v=*(X*)(t->C+g);B b=__builtin_convertvector(v==(X)TAG(h),B);uint16_t m;memcpy(&m,&b,2);return m;}
static inline u32 none(T*t,u64 g){CK(t->room>=G&&g<=t->room-G);X v=*(X*)(t->C+g);B b=__builtin_convertvector(v==(X)(u8)0,B);uint16_t m;memcpy(&m,&b,2);return m;}
#define NUM(t,a) (t)->I[a]
#define SET(t,a,h,j) ((t)->C[a]=TAG(h),(t)->I[a]=(u32)(j))
#define WIPE1(t,a) (t)->C[a]=0
#define FREE(t,a) ((t)->C[a]==0)
#else
#define G 8
typedef u32 X __attribute__((ext_vector_type(8)));typedef _Bool B __attribute__((ext_vector_type(8)));
#define SLOTS 4
#define TAG(t,h) ((h)>>(t)->bits<<(t)->bits)
static inline u32 same(T*t,u64 g,u32 h){CK(t->room>=G&&g<=t->room-G);X v=*(X*)(t->S+g);B b=__builtin_convertvector(((v>>t->bits)==(X)(h>>t->bits))&(v!=(X)0u),B);u8 m;memcpy(&m,&b,1);return m;}
static inline u32 none(T*t,u64 g){CK(t->room>=G&&g<=t->room-G);X v=*(X*)(t->S+g);B b=__builtin_convertvector(v==(X)0u,B);u8 m;memcpy(&m,&b,1);return m;}
#define NUM(t,a) ((t)->S[a]&((1u<<(t)->bits)-1))
#define SET(t,a,h,j) (t)->S[a]=TAG(t,h)|(u32)(j)
#define WIPE1(t,a) (t)->S[a]=0
#define FREE(t,a) ((t)->S[a]==0)
#endif
static size_t bytes(u64 room){return room*SLOTS+64;}
// the slot of a key, or ~0 with where the search ended in e
static inline u64 find(T*t,long k,u32 h,u64*e){u64 L=t->room-1,g=h&L&~(u64)(G-1);for(;;){u32 m=same(t,g,h);while(m){u64 a=g+__builtin_ctz(m);if(({u32 q=NUM(t,a);CK(q<=(u64)t->n);t->K[q]==k;}))return a;m&=m-1;}if(none(t,g)){*e=g;return ~0ul;}g=(g+G)&L;}}
static void note(T*t){u64 L=t->room-1;
#if FORM==0
memset(t->S,0,t->room*8);
#elif FORM==1
memset(t->C,0,t->room);
#else
memset(t->S,0,t->room*4);
#endif
for(long j=1;j<=t->n;j++){u32 h=hash(t->K[j]);u64 g=h&L&~(u64)(G-1);u32 m;while(!(m=none(t,g)))g=(g+G)&L;u64 a=g+__builtin_ctz(m);SET(t,a,h,j);}}
static void room(T*t,u64 r){t->room=r;
#if FORM==0
t->S=aligned_alloc(64,(r*8+63)&~63ul);
#elif FORM==1
t->C=aligned_alloc(64,(r+63)&~63ul);t->I=malloc(r*4);
#else
t->S=aligned_alloc(64,(r*4+63)&~63ul);t->bits=__builtin_ctzl(r);
#endif
}
static void drop_room(T*t){
#if FORM==1
free(t->C);free(t->I);
#else
free(t->S);
#endif
}
static void make(T*t,long cap){u64 r=16;while(r<(u64)cap*2)r*=2;t->n=0;room(t,r);t->K=malloc((r/2+1)*8);t->V=malloc((r/2+1)*8);t->K[0]=-1;note(t);}
static void gone(T*t){drop_room(t);free(t->K);free(t->V);}
static inline void put(T*t,long k,long v){u32 h=hash(k);u64 g=0,a=find(t,k,h,&g);if(a!=~0ul){u32 q=NUM(t,a);CK(q<=(u64)t->n);t->V[q]=v;return;}
 if((u64)(t->n+1)*2>t->room){drop_room(t);u64 r=t->room*2;room(t,r);t->K=realloc(t->K,(r/2+1)*8);t->V=realloc(t->V,(r/2+1)*8);note(t);g=h&(r-1)&~(u64)(G-1);while(!none(t,g))g=(g+G)&(r-1);}
 a=g+__builtin_ctz(none(t,g));t->n++;CK(a<t->room);SET(t,a,h,t->n);CK((u64)t->n<=t->room/2);t->K[t->n]=k;t->V[t->n]=v;}
static inline long ask(T*t,long k){u64 g=0,a=find(t,k,hash(k),&g);if(a==~0ul)return 0;u32 q=NUM(t,a);CK(q<=(u64)t->n);return t->V[q];}
static void drop(T*t,long k){u64 L=t->room-1,e=0,a=find(t,k,hash(k),&e);if(a==~0ul)return;u32 j=NUM(t,a);long z=t->K[t->n];u32 hz=hash(z);u64 b=find(t,z,hz,&e);CK(b<t->room&&j<=(u64)t->n);SET(t,b,hz,j);t->K[j]=z;t->V[j]=t->V[t->n];t->n--;
 // what a search goes past the full group for moves into the hole
 u64 g=a&~(u64)(G-1);int full=!none(t,g);while(full){u64 f=g;int moved=0;do{f=(f+G)&L;full=!none(t,f);for(int i=0;i<G;i++){u64 c=f+i;if(FREE(t,c))continue;CK(c<t->room);u32 qc=NUM(t,c);CK(qc<=(u64)t->n);u32 hc=hash(t->K[qc]);if(((f-(hc&L&~(u64)(G-1)))&L)>=((f-g)&L)){SET(t,a,hc,NUM(t,c));a=c;g=f;moved=1;break;}}}while(!moved&&full);if(!moved)break;}
 CK(a<t->room);WIPE1(t,a);}
#define M(x,y) {double z=(y);if(z<x)x=z;}
int main(void){volatile long big=1000000;long r=0;
 {double B[4]={1e9,1e9,1e9,1e9};for(int q=0;q<9;q++){T t;double a=now();make(&t,big);long m=big;for(long i=0;i<m;i++)put(&t,(i*2654435761)&2147483647,i*3+7);double b=now();long acc=0;for(long i=0;i<m;i++)acc+=ask(&t,(i*2654435761)&2147483647);double c=now();for(long i=0;i<m/2;i++)drop(&t,(i*2654435761)&2147483647);double d=now();r+=acc+t.n;gone(&t);M(B[0],b-a)M(B[1],c-b)M(B[2],d-c)M(B[3],d-a)}
 printf("1M ms: put %.1f ask %.1f take %.1f all %.1f",B[0]*1e3,B[1]*1e3,B[2]*1e3,B[3]*1e3);}
 long sizes[]={10,100,1000,100000};for(int s=0;s<4;s++){long n=sizes[s],again=300000/n;double B[5]={1e9,1e9,1e9,1e9,1e9};for(int q=0;q<12;q++){double P[5]={0};for(long g=0;g<again;g++){T t;double a=now();make(&t,8);for(long i=0;i<n;i++)put(&t,(i*48271+g)%2147483647,i);double b=now();long acc=0;for(long i=0;i<n;i++)acc+=ask(&t,(i*48271+g)%2147483647);double c=now();for(long i=0;i<n;i++)acc+=ask(&t,(i*48271+g)%2147483647+(1l<<33));double d=now();for(long i=0;i<n;i+=2)drop(&t,(i*48271+g)%2147483647);double e=now();r+=acc+t.n;gone(&t);P[0]+=b-a;P[1]+=c-b;P[2]+=d-c;P[3]+=e-d;}for(int w=0;w<4;w++)M(B[w],P[w]*1e9/(double)(n*again)*(w==3?2:1))}
 printf(" | %ld ns: grow %.1f ask %.1f none %.1f take %.1f",n,B[0],B[1],B[2],B[3]);}
 printf(" (%ld)\n",r);}
