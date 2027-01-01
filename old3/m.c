#include <stdio.h>
#include <time.h>
int WYVProgram_main(void);
static double t(void){struct timespec q;clock_gettime(CLOCK_MONOTONIC,&q);return q.tv_sec*1e3+q.tv_nsec/1e6;}
int main(int c,char**a){double b=1e9;int r=0;for(int k=0;k<9;k++){double s=t();r=WYVProgram_main();s=t()-s;if(s<b)b=s;}printf("row %-16s %6.2f ms %d\n",a[1],b,r);}
