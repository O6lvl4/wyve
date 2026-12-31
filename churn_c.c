#include <stdio.h>
#include <stdlib.h>
int main(void){long total=0;for(long r=0;r<500;r++){long*v=malloc(8000000);for(long i=0;i<1000000;i++)v[i]=(i*17+r)%997;long s=0;for(long i=0;i<1000000;i++)s+=v[i];total+=s;free(v);}printf("%ld\n",total);}
