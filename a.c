#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#define NI __attribute__((noinline))
// as C has it
NI int plain(const int*x,size_t n){int m=0;for(size_t i=1;i<n;i++)if(x[i]>x[m])m=(int)i;return m;}
// as Wyve does it now
NI int asked(const int*x,size_t n){int m=0;for(size_t i=1;i<n;i++){if((size_t)(uint32_t)m>=n)__builtin_trap();if(x[i]>x[m]){if(i>INT32_MAX)__builtin_trap();m=(int)i;}}return m;}
// the largest kept beside its place
NI int kept(const int*x,size_t n){int m=0,b=x[0];for(size_t i=1;i<n;i++)if(x[i]>b){b=x[i];m=(int)i;}return m;}
// row by row: is there a larger one in it?
NI int rows(const int*x,size_t n){int m=0,b=x[0];size_t i=1;for(;i+16<=n;i+=16){int t=x[i];for(int k=0;k<16;k++)t=x[i+k]>t?x[i+k]:t;if(t>b){for(int k=0;k<16;k++)if(x[i+k]>b){b=x[i+k];m=(int)(i+k);}}}for(;i<n;i++)if(x[i]>b){b=x[i];m=(int)i;}return m;}
// the largest first, and then where it is
NI int twice(const int*x,size_t n){int b=x[0];for(size_t i=1;i<n;i++)b=x[i]>b?x[i]:b;size_t i=0;for(;i+16<=n;i+=16){int t=0;for(int k=0;k<16;k++)t|=x[i+k]==b;if(t)break;}while(x[i]!=b)i++;return(int)i;}
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
int main(void){size_t N[]={8,16,31,100,250,1000,10000};int(*f[])(const int*,size_t)={plain,asked,kept,rows,twice};const char*nm[]={"plain","asked","kept","rows","twice"};
printf("row %-8s","");for(int q=0;q<7;q++)printf("%8zu",N[q]);puts("");
double b[5][7];static int xs[40][10000];for(int a=0;a<40;a++)for(int i=0;i<10000;i++)xs[a][i]=rand()%1000000;
for(int k=0;k<5;k++)for(int q=0;q<7;q++)b[k][q]=1e18;
for(int r=0;r<15;r++)for(int q=0;q<7;q++)for(int k=0;k<5;k++){size_t n=N[q],z=200000/n+1;long s=0;double t=now();for(size_t j=0;j<z;j++)s+=f[k](xs[(j*7+r)%40],n);t=(now()-t)/z/n;volatile long v=s;(void)v;if(t<b[k][q])b[k][q]=t;}
for(int k=0;k<5;k++){printf("row %-8s",nm[k]);for(int q=0;q<7;q++)printf("%8.3f",b[k][q]);puts("");}
for(int a=0;a<40;a++)for(int n=1;n<300;n++)for(int k=1;k<5;k++)if(f[k](xs[a],n)!=plain(xs[a],n)){printf("WRONG %s %d\n",nm[k],n);return 1;}}
