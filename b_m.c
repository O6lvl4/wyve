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
extern int c_prefix(const int*,int*,const float*,float*,size_t),O_prefix_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_runmax(const int*,int*,const float*,float*,size_t),O_runmax_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_stencil(const int*,int*,const float*,float*,size_t),O_stencil_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_fstencil(const int*,int*,const float*,float*,size_t),O_fstencil_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_transp(const int*,int*,const float*,float*,size_t),O_transp_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_matmul(const int*,int*,const float*,float*,size_t),O_matmul_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_fmatmul(const int*,int*,const float*,float*,size_t),O_fmatmul_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_fibdp(const int*,int*,const float*,float*,size_t),O_fibdp_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_knap(const int*,int*,const float*,float*,size_t),O_knap_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_lcs(const int*,int*,const float*,float*,size_t),O_lcs_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_clamp(const int*,int*,const float*,float*,size_t),O_clamp_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_poly(const int*,int*,const float*,float*,size_t),O_poly_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_swapends(const int*,int*,const float*,float*,size_t),O_swapends_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_rotate(const int*,int*,const float*,float*,size_t),O_rotate_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_interl(const int*,int*,const float*,float*,size_t),O_interl_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_evens(const int*,int*,const float*,float*,size_t),O_evens_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_avg(const int*,int*,const float*,float*,size_t),O_avg_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_var(const int*,int*,const float*,float*,size_t),O_var_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_bubble(const int*,int*,const float*,float*,size_t),O_bubble_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_pairs(const int*,int*,const float*,float*,size_t),O_pairs_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_gather(const int*,int*,const float*,float*,size_t),O_gather_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
extern int c_hist2(const int*,int*,const float*,float*,size_t),O_hist2_into_floats_to_count_(const int*,int*,const float*,float*,size_t);
int main(void){static int xs[4096],ys[4096],zs[4096];static float fs[4096],gs[4096],hs[4096];for(int i=0;i<4096;i++){xs[i]=rand()%2000-1000;fs[i]=rand()%100;}
size_t N[]={64,256,1000,4000};
#define B(k) {printf("%-8s",#k);for(int z=0;z<4;z++){size_t n=N[z];double a=1e18,b=1e18;volatile int v,w;for(int q=0;q<25;q++){int R=100000/n+1;double t=now();for(int r=0;r<R;r++)v=c_##k(xs,ys,fs,gs,n);t=(now()-t)/R;if(t<a)a=t;t=now();for(int r=0;r<R;r++)w=O_##k##_into_floats_to_count_(xs,zs,fs,hs,n);t=(now()-t)/R;if(t<b)b=t;}int bad=v!=w;for(size_t i=0;i<n;i++)bad+=ys[i]!=zs[i]||gs[i]!=hs[i];printf(" %7.3f %5.2f%s",a/n,b/a,bad?" WRONG":"");}puts("");}
B(prefix)B(runmax)B(stencil)B(fstencil)B(transp)B(matmul)B(fmatmul)B(fibdp)B(knap)B(lcs)B(clamp)B(poly)B(swapends)B(rotate)B(interl)B(evens)B(avg)B(var)B(bubble)B(pairs)B(gather)B(hist2)}
