#include <stdio.h>
#include <stdlib.h>
typedef struct { long head; int key; } N;
int main(void){ N **all=0; size_t n=0,room=0; for(int i=0;i<2000;i++){ N*o=calloc(1,sizeof*o); o->key=i*7%1000; if(n==room){room=room?room*2:4; all=realloc(all,room*8);} all[n++]=o; }
 int sum=0; for(int t=0;t<200000;t++){ for(size_t i=0;i<n;i++) sum=(sum+all[i]->key)&1048575; if(t%1000==0) all[t%2000]->key=t%77; __asm__ volatile("":::"memory"); } printf("%d\n",sum); }
