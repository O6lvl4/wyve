#include <stdio.h>
#include <stdlib.h>
typedef struct S { int kind; int w,h; } S;
static inline int area(S*s){if(!s)__builtin_trap(); switch(s->kind){case 0: return s->w * s->w;case 1: return s->w * s->h;case 2: return s->w * s->h / 2;case 3: return s->w * s->w * 3;} __builtin_trap(); }
typedef struct L { S*shape; struct L*next; } L;
int main(void){  L*all=0; unsigned x=12345; for(int i=0;i<2000;i++){ x=((unsigned long long)x*1103515245ull+12345ull)%2147483648ull; int r=x>>12; L*l=malloc(sizeof*l); S*q=malloc(sizeof*q); q->w=r%7+1;q->h=r%5+1; q->kind=r%4; l->shape=q;l->next=all;all=l; } int sum=0; for(int t=0;t<100000;t++){ for(L*l=all;l;l=l->next) sum=(sum+area(l->shape))&1048575; __asm__ volatile("":::"memory"); } printf("%d\n",sum); }
