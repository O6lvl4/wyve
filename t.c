#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
typedef int64_t I; typedef uint64_t U; typedef uint8_t B;
#define N __attribute__((noinline))
typedef struct { I s,v; U late; } S;
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
static inline U ticks(void){return __builtin_readcyclecounter();}
// as in the race: with checks, as C has it (no checks), and the two forms on a part
N I plain(const B*p,U n){ I s=0,v=0; for(U i=0;i<n;i++){ B c=p[i]; if(c>=48&&c<=57) v=v*10+(c-48); else { s+=v; v=0; } } return s+v; }
// branches, eight at once where the numbers are small (noted, as Wyve does)
static inline __attribute__((always_inline)) void jumps(const B*p,U a,U b,S*r){ I s=r->s,v=r->v; U late=r->late; U i=a; for(;i+8<=b;i+=8){ late|=(U)(v|s); for(int k=0;k<8;k++){ B c=p[i+k]; if(c>=48&&c<=57) v=v*10+(c-48); else { s+=v; v=0; } } }
  for(;i<b;i++){ late|=(U)(v|s); B c=p[i]; if(c>=48&&c<=57) v=v*10+(c-48); else { s+=v; v=0; } } r->s=s; r->v=v; r->late=late; }
#define STEP(k) { U d=(U)p[i+k]-48; I w=v*10+(I)d; int is=d<10; late|=(U)v; s+=__builtin_unpredictable(is)?0:v; v=__builtin_unpredictable(is)?w:0; }
static inline __attribute__((always_inline)) void none(const B*p,U a,U b,S*r){ I s=r->s,v=r->v; U late=r->late; U i=a; for(;i+4<=b;i+=4){ STEP(0) STEP(1) STEP(2) STEP(3) } for(;i<b;i++) STEP(0) r->s=s; r->v=v; r->late=late|(U)s; }
N void jumps_(const B*p,U a,U b,S*r){ jumps(p,a,b,r); }
N void none_(const B*p,U a,U b,S*r){ none(p,a,b,r); }
N I all_jumps(const B*p,U n){ S r={0,0,0}; jumps_(p,0,n,&r); return r.late>>59?plain(p,n):r.s+r.v; }
N I all_none(const B*p,U n){ S r={0,0,0}; none_(p,0,n,&r); return r.late>>59?plain(p,n):r.s+r.v; }
// a part of TRY rounds each way, the first of the jumps for nothing, as nothing is learned yet; then the faster one for LONG rounds
#define PICK(name,TRY,LONG) N I name(const B*p,U n){ S r={0,0,0}; U i=0; while(n-i>=4*TRY){ jumps_(p,i,i+TRY,&r); U t0=ticks(); jumps_(p,i+TRY,i+2*TRY,&r); U t1=ticks(); none_(p,i+2*TRY,i+3*TRY,&r); U t2=ticks(); i+=3*TRY; U e=n-i<LONG?n:i+LONG; if(t1-t0<=t2-t1) jumps_(p,i,e,&r); else none_(p,i,e,&r); i=e; } none_(p,i,n,&r); return r.late>>59?plain(p,n):r.s+r.v; }
PICK(pick256,256,16384) PICK(pick512,512,32768) PICK(pick1024,1024,65536)
#define M (1<<20)
static B d[4][M+64];
int main(void){ const char*what[]={"7 each","1-6 digits","1-6, 90% 3","runs"}; srand(7);
 for(int k=0;k<4;k++){ U i=0; int run=0,len=3; while(i<M){ int g; if(k==0)g=6; else if(k==1)g=1+rand()%6; else if(k==2)g=rand()%10?3:1+rand()%6; else { if(!run){run=200+rand()%3000;len=rand()%2?6:0;} run--; g=len?len:1+rand()%6; } for(int q=0;q<g&&i<M;q++)d[k][i++]=48+(q?rand()%10:1+rand()%9); if(i<M)d[k][i++]=','; } }
 struct{const char*n;I(*f)(const B*,U);}f[]={{"as C",plain},{"jumps",all_jumps},{"no jumps",all_none},{"pick 256",pick256},{"pick 512",pick512},{"pick 1024",pick1024}};
 U ns[]={M,65536,8192,2048,600};
 for(int k=0;k<4;k++)for(int a=0;a<5;a++){ U n=ns[a]; printf("row %-11s %7lu:",what[k],(unsigned long)n); double c=0; for(int j=0;j<6;j++){ double b=1e18; I x=0; for(int q=0;q<7;q++){ U parts=M/n; double t=now(); for(U m=0;m<parts;m++) x+=f[j].f(d[k]+m*n,n); t=(now()-t)/parts; if(t<b)b=t; } if(!j)c=b; I want=0; for(U m=0;m<M/n;m++)want+=plain(d[k]+m*n,n); printf(" %s %.2f%s",f[j].n,b/c,x==want*7?"":" WRONG"); } puts(""); } }
