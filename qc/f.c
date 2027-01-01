#include <arm_neon.h>
#include <stdio.h>
#include <stdint.h>
#include <time.h>
double now(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
#define T(name,body) {double b=1e9;for(int t=0;t<50;t++){double s=now();for(int j=0;j<20000;j++){int32x4_t v=vdupq_n_s32(j);for(int k=0;k<4;k++)asm volatile("sqadd %0.4s,%0.4s,%1.4s":"+w"(v):"w"(v));body;asm volatile(""::"w"(v));}s=(now()-s)/20000;if(s<b)b=s;}printf("%-34s %.2f ns\n",name,b);}
int main(){uint64_t f;
T("nothing",);
T("read",asm volatile("mrs %0,fpsr":"=r"(f)));
T("read and branch",asm volatile("mrs %0,fpsr":"=r"(f));if(f>>27&1)asm volatile("msr fpsr,xzr"));
T("clear",asm volatile("msr fpsr,xzr"));
T("clear and read",asm volatile("msr fpsr,xzr\nmrs %0,fpsr":"=r"(f)));
T("two reads",asm volatile("mrs %0,fpsr":"=r"(f));asm volatile("mrs %0,fpsr":"=r"(f)));
}
