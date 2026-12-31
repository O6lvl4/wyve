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
I T_before(const B*,U), T_after(const B*,U);
#define M (1<<20)
static B d[4][M+64];
int main(void){ const char*what[]={"7 each","1-6 digits","1-6, 90% 3","runs"}; srand(7);
 for(int k=0;k<4;k++){ U i=0; int run=0,len=3; while(i<M){ int g; if(k==0)g=6; else if(k==1)g=1+rand()%6; else if(k==2)g=rand()%10?3:1+rand()%6; else { if(!run){run=200+rand()%3000;len=rand()%2?6:0;} run--; g=len?len:1+rand()%6; } for(int q=0;q<g&&i<M;q++)d[k][i++]=48+(q?rand()%10:1+rand()%9); if(i<M)d[k][i++]=','; } }
 struct{const char*n;I(*f)(const B*,U);}f[]={{"as C",plain},{"before",T_before},{"now",T_after}};
 U ns[]={M,65536,12000,8192,600,60};
 for(int k=0;k<4;k++)for(int a=0;a<6;a++){ U n=ns[a]; printf("row %-11s %7lu:",what[k],(unsigned long)n); double c=0; for(int j=0;j<3;j++){ double b=1e18; I x=0; for(int q=0;q<7;q++){ U parts=M/n; double t=now(); for(U m=0;m<parts;m++) x+=f[j].f(d[k]+m*n,n); t=(now()-t)/parts; if(t<b)b=t; } if(!j)c=b; I want=0; for(U m=0;m<M/n;m++)want+=plain(d[k]+m*n,n); printf(" %s %.2f%s",f[j].n,b/c,x==want*7?"":" WRONG"); } puts(""); } }
