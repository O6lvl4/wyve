#include <stdint.h>
#include <stddef.h>
#include <stdlib.h>
#include <math.h>
typedef size_t UInteger;typedef int64_t Int64;typedef uint8_t Byte;typedef uint32_t UInt32;typedef struct{double x,y,m;}Point;
#include <stdio.h>
#include <time.h>
#include <string.h>
#ifdef __APPLE__
#define CLK CLOCK_MONOTONIC_RAW
#else
#define CLK CLOCK_MONOTONIC
#endif
static double now(void){struct timespec t;clock_gettime(CLK,&t);return t.tv_sec*1e9+t.tv_nsec;}
extern int c_gray(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_gray_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
extern int c_blend(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_blend_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
extern int c_bright(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_bright_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
extern int c_thresh(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_thresh_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
extern int c_invert(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_invert_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
extern int c_bblur(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_bblur_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
extern int c_lookup(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_lookup_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
extern int c_sad(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_sad_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
extern int c_bsum(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_bsum_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
extern int c_lprefix(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_lprefix_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
extern int c_lmatmul(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_lmatmul_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
extern int c_modmul(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_modmul_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
extern int c_dmatmul(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_dmatmul_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
extern int c_lcols(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_lcols_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
extern int c_lstencil(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_lstencil_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
extern int c_lscale(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_lscale_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
extern int c_ldot(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_ldot_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
extern int c_uadd(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_uadd_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
extern int c_ushift(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_ushift_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
extern int c_popc(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_popc_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
extern int c_horner(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_horner_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
extern int c_itof(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_itof_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
extern int c_ftoi(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_ftoi_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
extern int c_norm(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_norm_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
extern int c_energy(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_energy_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
extern int c_step(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_step_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
extern int c_nbody(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_nbody_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
extern int c_cumax(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_cumax_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
extern int c_runlen(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_runlen_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
extern int c_merge(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);extern int G_merge_and_into_longs_to_reals_results_words_out_points_count_(const Byte *bs,const Byte *cs,Byte *os,const Int64 *ls,Int64 *ms,const double *ds,double *es,const UInt32 *us,UInt32 *vs,Point *ps,size_t);
static Byte bs[4096],cs[4096],oa[4096],ob[4096];static Int64 ls[4096],ma[4096],mb[4096];static double ds[4096],ea[4096],eb[4096];static UInt32 us[4096],va[4096],vb[4096];static Point pa[4096],pb[4096];
int main(void){size_t N[]={64,256,1000,4000};
#define B(k,W) {printf("%-9s",#k);for(int z=0;z<4;z++){size_t n=N[z];for(int i=0;i<4096;i++){bs[i]=rand();cs[i]=rand();ls[i]=rand()%2000-1000;ds[i]=rand()%1000*.25;us[i]=rand();ma[i]=mb[i]=rand()%100;pa[i].x=pb[i].x=rand()%100;pa[i].y=pb[i].y=rand()%100;pa[i].m=pb[i].m=rand()%10+1;}double a=1e18,b=1e18;volatile int v,w;for(int q=0;q<25;q++){int R=60000/n+1;double t=now();for(int r=0;r<R;r++)v=c_##k(bs,cs,oa,ls,ma,ds,ea,us,va,pa,n);t=(now()-t)/R;if(t<a)a=t;t=now();for(int r=0;r<R;r++)w=W(bs,cs,ob,ls,mb,ds,eb,us,vb,pb,n);t=(now()-t)/R;if(t<b)b=t;}int bad=v!=w||memcmp(oa,ob,n)||memcmp(ma,mb,n*8)||memcmp(ea,eb,n*8)||memcmp(va,vb,n*4)||memcmp(pa,pb,n*24);printf(" %7.3f %5.2f%s",a/n,b/a,bad?" WRONG":"");}puts("");}
B(gray,G_gray_and_into_longs_to_reals_results_words_out_points_count_)
B(blend,G_blend_and_into_longs_to_reals_results_words_out_points_count_)
B(bright,G_bright_and_into_longs_to_reals_results_words_out_points_count_)
B(thresh,G_thresh_and_into_longs_to_reals_results_words_out_points_count_)
B(invert,G_invert_and_into_longs_to_reals_results_words_out_points_count_)
B(bblur,G_bblur_and_into_longs_to_reals_results_words_out_points_count_)
B(lookup,G_lookup_and_into_longs_to_reals_results_words_out_points_count_)
B(sad,G_sad_and_into_longs_to_reals_results_words_out_points_count_)
B(bsum,G_bsum_and_into_longs_to_reals_results_words_out_points_count_)
B(lprefix,G_lprefix_and_into_longs_to_reals_results_words_out_points_count_)
B(lmatmul,G_lmatmul_and_into_longs_to_reals_results_words_out_points_count_)
B(modmul,G_modmul_and_into_longs_to_reals_results_words_out_points_count_)
B(dmatmul,G_dmatmul_and_into_longs_to_reals_results_words_out_points_count_)
B(lcols,G_lcols_and_into_longs_to_reals_results_words_out_points_count_)
B(lstencil,G_lstencil_and_into_longs_to_reals_results_words_out_points_count_)
B(lscale,G_lscale_and_into_longs_to_reals_results_words_out_points_count_)
B(ldot,G_ldot_and_into_longs_to_reals_results_words_out_points_count_)
B(uadd,G_uadd_and_into_longs_to_reals_results_words_out_points_count_)
B(ushift,G_ushift_and_into_longs_to_reals_results_words_out_points_count_)
B(popc,G_popc_and_into_longs_to_reals_results_words_out_points_count_)
B(horner,G_horner_and_into_longs_to_reals_results_words_out_points_count_)
B(itof,G_itof_and_into_longs_to_reals_results_words_out_points_count_)
B(ftoi,G_ftoi_and_into_longs_to_reals_results_words_out_points_count_)
B(norm,G_norm_and_into_longs_to_reals_results_words_out_points_count_)
B(energy,G_energy_and_into_longs_to_reals_results_words_out_points_count_)
B(step,G_step_and_into_longs_to_reals_results_words_out_points_count_)
B(nbody,G_nbody_and_into_longs_to_reals_results_words_out_points_count_)
B(cumax,G_cumax_and_into_longs_to_reals_results_words_out_points_count_)
B(runlen,G_runlen_and_into_longs_to_reals_results_words_out_points_count_)
B(merge,G_merge_and_into_longs_to_reals_results_words_out_points_count_)
}
