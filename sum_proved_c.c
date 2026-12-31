#include <stdio.h>
#include <stdlib.h>
int main(void){long n=100000000,*a=malloc(8*n),s=0;for(long i=0;i<n;i++)a[i]=(i*13+7)&255;for(long i=0;i<n;i++)s+=a[i];printf("%ld\n",s);}
