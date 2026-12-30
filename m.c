#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
typedef uint64_t U; double G_rows_rows_cols_(const double*,U,U); void G_each_out_rows_cols_(const int*,int*,U,U),G_scale_by_rows_cols_(int*,int,U,U); int G_again_count_times_(const int*,U,int);
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
#define NI __attribute__((noinline))
NI double c_rows(const double*x,U R,U C){double s=0;for(U r=0;r<R;r++)for(U c=0;c<C;c++)s+=x[r*C+c];return s;}
NI void c_each(const int*x,int*o,U R,U C){for(U r=0;r<R;r++){int s=0;for(U c=0;c<C;c++)s+=x[r*C+c];o[r]=s;}}
NI void c_scale(int*x,int k,U R,U C){for(U r=0;r<R;r++)for(U c=0;c<C;c++)x[r*C+c]+=k;}
NI int c_again(const int*x,U n,int t){int a=0;for(int k=0;k<t;k++){int s=0;for(U i=0;i<n;i++)s+=x[i];a^=s;__asm__ volatile("":::"memory");}return a;}
#define T(e) ({double b=1e18;for(int p=0;p<40;p++){double s=now();for(int q=0;q<20;q++){__asm__ volatile("":::"memory");e;}s=(now()-s)/20/(R*C);if(s<b)b=s;}b;})
int main(void){U z[][2]={{1000,16},{300,100},{40,1000}};for(int i=0;i<3;i++){U R=z[i][0],C=z[i][1];double*d=malloc(8*R*C);int*x=malloc(4*R*C),*o=malloc(4*R);for(U k=0;k<R*C;k++){d[k]=k%7;x[k]=k%100;}volatile double v;volatile int w;
printf("row %4llu x %-5llu double sum %.3f %.3f  rows of int %.3f %.3f  += k %.3f %.3f  again %.3f %.3f\n",R,C,T(v=c_rows(d,R,C)),T(v=G_rows_rows_cols_(d,R,C)),T(c_each(x,o,R,C)),T(G_each_out_rows_cols_(x,o,R,C)),T(c_scale(x,1,R,C);c_scale(x,-1,R,C)),T(G_scale_by_rows_cols_(x,1,R,C);G_scale_by_rows_cols_(x,-1,R,C)),T(w=c_again(x,C,R)),T(w=G_again_count_times_(x,C,R)));}puts("(ns for each element: C, Wyve)");}
