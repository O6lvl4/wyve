#include <stdio.h>
#include <stdint.h>
#include <time.h>
typedef double F(int64_t,int64_t,double);
F Eight_points_most_by_,One_points_most_by_;
F Eight_same_most_by_,One_same_most_by_;
F Eight_uneven_most_by_,One_uneven_most_by_;
F Eight_small_most_by_,One_small_most_by_;
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
static double T(F*f,int64_t n,int64_t m,double*r){double b=1e18;long k=3000000/(n*m+30)+1;for(int q=0;q<7;q++){double t=now();for(long i=0;i<k;i++)*r=f(n,m,2.0/n);t=(now()-t)/k;if(t<b)b=t;}return b;}
int main(void){int64_t ns[]={7,8,64,1000},ms[]={1,3,10,50,500};struct{const char*n;F*a,*b;}v[]={{"points",Eight_points_most_by_,One_points_most_by_},{"same",Eight_same_most_by_,One_same_most_by_},{"uneven",Eight_uneven_most_by_,One_uneven_most_by_},{"small",Eight_small_most_by_,One_small_most_by_}};int wrong=0;
printf("row outer        7 (1 3 10 50 500 rounds)         | 8                                | 64                               | 1000\n");
for(int j=0;j<4;j++){printf("row %-7s",v[j].n);for(int a=0;a<4;a++){for(int m=0;m<5;m++){double x,y;double b=T(v[j].b,ns[a],ms[m],&y),e=T(v[j].a,ns[a],ms[m],&x);wrong+=x!=y;printf("%6.2f",e/b);}printf(" |");}puts("");}printf("row %d wrong\n",wrong);}
