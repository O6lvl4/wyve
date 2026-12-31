#include <stdio.h>
#include <stdlib.h>
int main(void){long*v=malloc(8000000);for(long i=0;i<1000000;i++)v[i]=(i*17+3)%997;long acc=0;for(int p=0;p<500;p++)for(long i=0;i<1000000;i++)acc+=v[i];printf("%ld\n",acc);}
