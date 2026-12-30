#include <stdio.h>
#include <stdlib.h>
typedef struct S S; struct S { int (*area)(S*); int w,h; };
static int a0(S*s){return s->w * s->w;}
static int a1(S*s){return s->w * s->h;}
static int a2(S*s){return s->w * s->h / 2;}
static int a3(S*s){return s->w * s->w * 3;}
typedef struct L { S*shape; struct L*next; } L;
int main(void){ int (*f[])(S*)={a0,a1,a2,a3}; L*all=0; unsigned x=12345; for(int i=0;i<2000;i++){ x=((unsigned long long)x*1103515245ull+12345ull)%2147483648ull; int r=x>>12; L*l=malloc(sizeof*l); S*q=malloc(sizeof*q); q->w=r%7+1;q->h=r%5+1; q->area=f[r%4]; l->shape=q;l->next=all;all=l; } int sum=0; for(int t=0;t<100000;t++){ for(L*l=all;l;l=l->next) sum=(sum+l->shape->area(l->shape))&1048575; __asm__ volatile("":::"memory"); } printf("%d\n",sum); }
