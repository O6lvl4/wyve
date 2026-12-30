#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <time.h>
#ifdef __APPLE__
#define CLK CLOCK_MONOTONIC_RAW
#else
#define CLK CLOCK_MONOTONIC
#endif
static double now(void){struct timespec t;clock_gettime(CLK,&t);return t.tv_sec*1e9+t.tv_nsec;}
extern int c_cols16(const int*,int*,const float*,float*,size_t),O_cols16_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_cols4(const int*,int*,const float*,float*,size_t),O_cols4_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_rgb(const int*,int*,const float*,float*,size_t),O_rgb_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_rows4(const int*,int*,const float*,float*,size_t),O_rows4_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_blur3(const int*,int*,const float*,float*,size_t),O_blur3_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_blur8(const int*,int*,const float*,float*,size_t),O_blur8_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_colmax(const int*,int*,const float*,float*,size_t),O_colmax_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_fcols(const int*,int*,const float*,float*,size_t),O_fcols_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_fblur(const int*,int*,const float*,float*,size_t),O_fblur_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_frgb(const int*,int*,const float*,float*,size_t),O_frgb_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
int main(void){static int xs[4096],ys[4096],zs[4096];static float fs[4096],gs[4096],hs[4096];for(int i=0;i<4096;i++){xs[i]=rand()%2000-1000;fs[i]=rand()%100;}
size_t N[]={64,256,1000,4000};
#define B(k) {printf("%-8s",#k);for(int z=0;z<4;z++){size_t n=N[z];double a=1e18,b=1e18;volatile int v,w;for(int q=0;q<25;q++){int R=100000/n+1;double t=now();for(int r=0;r<R;r++)v=c_##k(xs,ys,fs,gs,n);t=(now()-t)/R;if(t<a)a=t;t=now();for(int r=0;r<R;r++)w=O_##k##_into_floats_to_count_(xs,zs,fs,hs,n);t=(now()-t)/R;if(t<b)b=t;}int bad=v!=w;for(size_t i=0;i<n;i++)bad+=ys[i]!=zs[i]||gs[i]!=hs[i];printf(" %7.3f %5.2f%s",a/n,b/a,bad?" WRONG":"");}puts("");}
B(cols16)B(cols4)B(rgb)B(rows4)B(blur3)B(blur8)B(colmax)B(fcols)B(fblur)B(frgb)}
