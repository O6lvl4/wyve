#include <stdio.h>
#include <stdlib.h>
typedef struct { long head; int key; } N;
int main(void){ int sum=0; for(int t=0;t<20000;t++){ N **all=0; size_t n=0,room=0; for(int i=0;i<1000;i++){ N*o=malloc(sizeof*o); o->key=i; if(n==room){room=room?room*2:4; all=realloc(all,room*8);} all[n++]=o; } sum=(sum+all[t%1000]->key)&1048575; for(size_t i=0;i<n;i++) free(all[i]); free(all);} printf("%d\n",sum); }
