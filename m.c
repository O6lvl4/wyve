#include <stdio.h>
#include <stdlib.h>
#include <time.h>
extern int Z_ge_count_(const int*,size_t),c_ge(const int*,size_t);
extern int Z_while_count_(const int*,size_t),c_while(const int*,size_t);
extern int Z_intup_count_(const int*,size_t),c_intup(const int*,size_t);
extern int Z_whileup_count_(const int*,size_t),c_whileup(const int*,size_t);
extern int Z_le_count_(const int*,size_t),c_le(const int*,size_t);
extern int Z_two_count_(const int*,size_t),c_two(const int*,size_t);
extern int Z_mirror_count_(const int*,size_t),c_mirror(const int*,size_t);
extern int Z_intmid_count_(const int*,size_t),c_intmid(const int*,size_t);
extern int Z_half_count_(const int*,size_t),c_half(const int*,size_t);
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
int main(void){size_t N[]={16,64,250,2000};static int x[2000];for(int i=0;i<2000;i++)x[i]=rand()%200-100;
printf("%-10s","ge");for(int q=0;q<4;q++){size_t n=N[q],z=300000/n+1;double b[2]={1e18,1e18};for(int r=0;r<9;r++)for(int v=0;v<2;v++){double t=now();int s=0;for(size_t j=0;j<z;j++){__asm__ volatile(""::"r"(x):"memory");s+=v?c_ge(x,n):Z_ge_count_(x,n);}t=(now()-t)/z/n;volatile int k=s;(void)k;if(t<b[v])b[v]=t;}printf("%7.3f %5.2f ",b[0],b[0]/b[1]);}puts("");
printf("%-10s","while");for(int q=0;q<4;q++){size_t n=N[q],z=300000/n+1;double b[2]={1e18,1e18};for(int r=0;r<9;r++)for(int v=0;v<2;v++){double t=now();int s=0;for(size_t j=0;j<z;j++){__asm__ volatile(""::"r"(x):"memory");s+=v?c_while(x,n):Z_while_count_(x,n);}t=(now()-t)/z/n;volatile int k=s;(void)k;if(t<b[v])b[v]=t;}printf("%7.3f %5.2f ",b[0],b[0]/b[1]);}puts("");
printf("%-10s","intup");for(int q=0;q<4;q++){size_t n=N[q],z=300000/n+1;double b[2]={1e18,1e18};for(int r=0;r<9;r++)for(int v=0;v<2;v++){double t=now();int s=0;for(size_t j=0;j<z;j++){__asm__ volatile(""::"r"(x):"memory");s+=v?c_intup(x,n):Z_intup_count_(x,n);}t=(now()-t)/z/n;volatile int k=s;(void)k;if(t<b[v])b[v]=t;}printf("%7.3f %5.2f ",b[0],b[0]/b[1]);}puts("");
printf("%-10s","whileup");for(int q=0;q<4;q++){size_t n=N[q],z=300000/n+1;double b[2]={1e18,1e18};for(int r=0;r<9;r++)for(int v=0;v<2;v++){double t=now();int s=0;for(size_t j=0;j<z;j++){__asm__ volatile(""::"r"(x):"memory");s+=v?c_whileup(x,n):Z_whileup_count_(x,n);}t=(now()-t)/z/n;volatile int k=s;(void)k;if(t<b[v])b[v]=t;}printf("%7.3f %5.2f ",b[0],b[0]/b[1]);}puts("");
printf("%-10s","le");for(int q=0;q<4;q++){size_t n=N[q],z=300000/n+1;double b[2]={1e18,1e18};for(int r=0;r<9;r++)for(int v=0;v<2;v++){double t=now();int s=0;for(size_t j=0;j<z;j++){__asm__ volatile(""::"r"(x):"memory");s+=v?c_le(x,n):Z_le_count_(x,n);}t=(now()-t)/z/n;volatile int k=s;(void)k;if(t<b[v])b[v]=t;}printf("%7.3f %5.2f ",b[0],b[0]/b[1]);}puts("");
printf("%-10s","two");for(int q=0;q<4;q++){size_t n=N[q],z=300000/n+1;double b[2]={1e18,1e18};for(int r=0;r<9;r++)for(int v=0;v<2;v++){double t=now();int s=0;for(size_t j=0;j<z;j++){__asm__ volatile(""::"r"(x):"memory");s+=v?c_two(x,n):Z_two_count_(x,n);}t=(now()-t)/z/n;volatile int k=s;(void)k;if(t<b[v])b[v]=t;}printf("%7.3f %5.2f ",b[0],b[0]/b[1]);}puts("");
printf("%-10s","mirror");for(int q=0;q<4;q++){size_t n=N[q],z=300000/n+1;double b[2]={1e18,1e18};for(int r=0;r<9;r++)for(int v=0;v<2;v++){double t=now();int s=0;for(size_t j=0;j<z;j++){__asm__ volatile(""::"r"(x):"memory");s+=v?c_mirror(x,n):Z_mirror_count_(x,n);}t=(now()-t)/z/n;volatile int k=s;(void)k;if(t<b[v])b[v]=t;}printf("%7.3f %5.2f ",b[0],b[0]/b[1]);}puts("");
printf("%-10s","intmid");for(int q=0;q<4;q++){size_t n=N[q],z=300000/n+1;double b[2]={1e18,1e18};for(int r=0;r<9;r++)for(int v=0;v<2;v++){double t=now();int s=0;for(size_t j=0;j<z;j++){__asm__ volatile(""::"r"(x):"memory");s+=v?c_intmid(x,n):Z_intmid_count_(x,n);}t=(now()-t)/z/n;volatile int k=s;(void)k;if(t<b[v])b[v]=t;}printf("%7.3f %5.2f ",b[0],b[0]/b[1]);}puts("");
printf("%-10s","half");for(int q=0;q<4;q++){size_t n=N[q],z=300000/n+1;double b[2]={1e18,1e18};for(int r=0;r<9;r++)for(int v=0;v<2;v++){double t=now();int s=0;for(size_t j=0;j<z;j++){__asm__ volatile(""::"r"(x):"memory");s+=v?c_half(x,n):Z_half_count_(x,n);}t=(now()-t)/z/n;volatile int k=s;(void)k;if(t<b[v])b[v]=t;}printf("%7.3f %5.2f ",b[0],b[0]/b[1]);}puts("");
}
