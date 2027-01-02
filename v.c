#include <stdio.h>
#include <stdint.h>
#include <stddef.h>
#include <time.h>
#define MAX(a,b) ((a)>(b)?(a):(b))
int V_i_1prev_into_to_count_(const int*,int*restrict,int,size_t);
int V_u_1prev_into_to_count_(const int*,int*restrict,size_t,size_t);
__attribute__((noinline)) int c_prev(const int*restrict xs,int*restrict out,int k){int s=0;for(int i=1;i < k;i++){out[i] = xs[i] - xs[i - 1];}return s;}
int V_i_1next_into_to_count_(const int*,int*restrict,int,size_t);
int V_u_1next_into_to_count_(const int*,int*restrict,size_t,size_t);
__attribute__((noinline)) int c_next(const int*restrict xs,int*restrict out,int k){int s=0;for(int i=0;i < k - 1;i++){out[i] = xs[i + 1] - xs[i];}return s;}
int V_i_1next2_into_to_count_(const int*,int*restrict,int,size_t);
int V_u_1next2_into_to_count_(const int*,int*restrict,size_t,size_t);
__attribute__((noinline)) int c_next2(const int*restrict xs,int*restrict out,int k){int s=0;for(int i=0;i + 1 < k;i++){out[i] = xs[i + 1] - xs[i];}return s;}
int V_i_1three_into_to_count_(const int*,int*restrict,int,size_t);
int V_u_1three_into_to_count_(const int*,int*restrict,size_t,size_t);
__attribute__((noinline)) int c_three(const int*restrict xs,int*restrict out,int k){int s=0;for(int i=1;i < k - 1;i++){out[i] = xs[i - 1] + xs[i] + xs[i + 1];}return s;}
int V_i_1turn_into_to_count_(const int*,int*restrict,int,size_t);
int V_u_1turn_into_to_count_(const int*,int*restrict,size_t,size_t);
__attribute__((noinline)) int c_turn(const int*restrict xs,int*restrict out,int k){int s=0;for(int i=0;i < k;i++){out[i] = xs[k - 1 - i];}return s;}
int V_i_1pairs_into_to_count_(const int*,int*restrict,int,size_t);
int V_u_1pairs_into_to_count_(const int*,int*restrict,size_t,size_t);
__attribute__((noinline)) int c_pairs(const int*restrict xs,int*restrict out,int k){int s=0;for(int i=0;i < k / 2;i++){out[i] = xs[2 * i] + xs[2 * i + 1];}return s;}
int V_i_1sumprev_into_to_count_(const int*,int*restrict,int,size_t);
int V_u_1sumprev_into_to_count_(const int*,int*restrict,size_t,size_t);
__attribute__((noinline)) int c_sumprev(const int*restrict xs,int*restrict out,int k){int s=0;for(int i=1;i < k;i++){s += xs[i] == xs[i - 1] ? 1 : 0;}return s;}
int V_i_1maxdiff_into_to_count_(const int*,int*restrict,int,size_t);
int V_u_1maxdiff_into_to_count_(const int*,int*restrict,size_t,size_t);
__attribute__((noinline)) int c_maxdiff(const int*restrict xs,int*restrict out,int k){int s=0;for(int i=1;i < k;i++){s = MAX(s, xs[i] - xs[i - 1]);}return s;}
int V_i_1lag_into_to_count_(const int*,int*restrict,int,size_t);
int V_u_1lag_into_to_count_(const int*,int*restrict,size_t,size_t);
__attribute__((noinline)) int c_lag(const int*restrict xs,int*restrict out,int k){int s=0;for(int i=8;i < k;i++){out[i] = xs[i] - xs[i - 8];}return s;}
int V_i_1shift_into_to_count_(const int*,int*restrict,int,size_t);
int V_u_1shift_into_to_count_(const int*,int*restrict,size_t,size_t);
__attribute__((noinline)) int c_shift(const int*restrict xs,int*restrict out,int k){int s=0;for(int i=0;i < k - 3;i++){out[i] = xs[i + 3];}return s;}
int V_i_1run_into_to_count_(const int*,int*restrict,int,size_t);
int V_u_1run_into_to_count_(const int*,int*restrict,size_t,size_t);
__attribute__((noinline)) int c_run(const int*restrict xs,int*restrict out,int k){int s=0;for(int i=1;i < k;i++){out[i] = out[i - 1] + xs[i];}return s;}
int V_i_1same_into_to_count_(const int*,int*restrict,int,size_t);
int V_u_1same_into_to_count_(const int*,int*restrict,size_t,size_t);
__attribute__((noinline)) int c_same(const int*restrict xs,int*restrict out,int k){int s=0;for(int i=0;i < k;i++){out[i] = xs[i] * 3;}return s;}
static double now(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
static uint64_t r=88172645463325252ull;static uint64_t rn(){r^=r<<13;r^=r>>7;r^=r<<17;return r;}
static int x[8192],o[8192];volatile int sink;
#define T(i,call) t=now();for(int k=0;k<K;k++){sink=call;__asm__ volatile("":::"memory");}t=(now()-t)/K;if(t<b[i])b[i]=t;
int main(void){int M[]={30,300,8000};printf("row what     places   int  UInteger (by C)\n");
for(int z=0;z<3;z++){int m=M[z],K=1500000/m;double b[3]={1e30,1e30,1e30},t;for(int q=0;q<25;q++){for(int i=0;i<8192;i++)x[i]=rn()%1000;o[0]=0;T(0,V_i_1prev_into_to_count_(x,o,m,8192))T(1,V_u_1prev_into_to_count_(x,o,m,8192))T(2,c_prev(x,o,m))}printf("row %-8s%6d %6.2f %6.2f   %.1f ns\n","prev",m,b[0]/b[2],b[1]/b[2],b[2]);}
for(int z=0;z<3;z++){int m=M[z],K=1500000/m;double b[3]={1e30,1e30,1e30},t;for(int q=0;q<25;q++){for(int i=0;i<8192;i++)x[i]=rn()%1000;o[0]=0;T(0,V_i_1next_into_to_count_(x,o,m,8192))T(1,V_u_1next_into_to_count_(x,o,m,8192))T(2,c_next(x,o,m))}printf("row %-8s%6d %6.2f %6.2f   %.1f ns\n","next",m,b[0]/b[2],b[1]/b[2],b[2]);}
for(int z=0;z<3;z++){int m=M[z],K=1500000/m;double b[3]={1e30,1e30,1e30},t;for(int q=0;q<25;q++){for(int i=0;i<8192;i++)x[i]=rn()%1000;o[0]=0;T(0,V_i_1next2_into_to_count_(x,o,m,8192))T(1,V_u_1next2_into_to_count_(x,o,m,8192))T(2,c_next2(x,o,m))}printf("row %-8s%6d %6.2f %6.2f   %.1f ns\n","next2",m,b[0]/b[2],b[1]/b[2],b[2]);}
for(int z=0;z<3;z++){int m=M[z],K=1500000/m;double b[3]={1e30,1e30,1e30},t;for(int q=0;q<25;q++){for(int i=0;i<8192;i++)x[i]=rn()%1000;o[0]=0;T(0,V_i_1three_into_to_count_(x,o,m,8192))T(1,V_u_1three_into_to_count_(x,o,m,8192))T(2,c_three(x,o,m))}printf("row %-8s%6d %6.2f %6.2f   %.1f ns\n","three",m,b[0]/b[2],b[1]/b[2],b[2]);}
for(int z=0;z<3;z++){int m=M[z],K=1500000/m;double b[3]={1e30,1e30,1e30},t;for(int q=0;q<25;q++){for(int i=0;i<8192;i++)x[i]=rn()%1000;o[0]=0;T(0,V_i_1turn_into_to_count_(x,o,m,8192))T(1,V_u_1turn_into_to_count_(x,o,m,8192))T(2,c_turn(x,o,m))}printf("row %-8s%6d %6.2f %6.2f   %.1f ns\n","turn",m,b[0]/b[2],b[1]/b[2],b[2]);}
for(int z=0;z<3;z++){int m=M[z],K=1500000/m;double b[3]={1e30,1e30,1e30},t;for(int q=0;q<25;q++){for(int i=0;i<8192;i++)x[i]=rn()%1000;o[0]=0;T(0,V_i_1pairs_into_to_count_(x,o,m,8192))T(1,V_u_1pairs_into_to_count_(x,o,m,8192))T(2,c_pairs(x,o,m))}printf("row %-8s%6d %6.2f %6.2f   %.1f ns\n","pairs",m,b[0]/b[2],b[1]/b[2],b[2]);}
for(int z=0;z<3;z++){int m=M[z],K=1500000/m;double b[3]={1e30,1e30,1e30},t;for(int q=0;q<25;q++){for(int i=0;i<8192;i++)x[i]=rn()%1000;o[0]=0;T(0,V_i_1sumprev_into_to_count_(x,o,m,8192))T(1,V_u_1sumprev_into_to_count_(x,o,m,8192))T(2,c_sumprev(x,o,m))}printf("row %-8s%6d %6.2f %6.2f   %.1f ns\n","sumprev",m,b[0]/b[2],b[1]/b[2],b[2]);}
for(int z=0;z<3;z++){int m=M[z],K=1500000/m;double b[3]={1e30,1e30,1e30},t;for(int q=0;q<25;q++){for(int i=0;i<8192;i++)x[i]=rn()%1000;o[0]=0;T(0,V_i_1maxdiff_into_to_count_(x,o,m,8192))T(1,V_u_1maxdiff_into_to_count_(x,o,m,8192))T(2,c_maxdiff(x,o,m))}printf("row %-8s%6d %6.2f %6.2f   %.1f ns\n","maxdiff",m,b[0]/b[2],b[1]/b[2],b[2]);}
for(int z=0;z<3;z++){int m=M[z],K=1500000/m;double b[3]={1e30,1e30,1e30},t;for(int q=0;q<25;q++){for(int i=0;i<8192;i++)x[i]=rn()%1000;o[0]=0;T(0,V_i_1lag_into_to_count_(x,o,m,8192))T(1,V_u_1lag_into_to_count_(x,o,m,8192))T(2,c_lag(x,o,m))}printf("row %-8s%6d %6.2f %6.2f   %.1f ns\n","lag",m,b[0]/b[2],b[1]/b[2],b[2]);}
for(int z=0;z<3;z++){int m=M[z],K=1500000/m;double b[3]={1e30,1e30,1e30},t;for(int q=0;q<25;q++){for(int i=0;i<8192;i++)x[i]=rn()%1000;o[0]=0;T(0,V_i_1shift_into_to_count_(x,o,m,8192))T(1,V_u_1shift_into_to_count_(x,o,m,8192))T(2,c_shift(x,o,m))}printf("row %-8s%6d %6.2f %6.2f   %.1f ns\n","shift",m,b[0]/b[2],b[1]/b[2],b[2]);}
for(int z=0;z<3;z++){int m=M[z],K=1500000/m;double b[3]={1e30,1e30,1e30},t;for(int q=0;q<25;q++){for(int i=0;i<8192;i++)x[i]=rn()%1000;o[0]=0;T(0,V_i_1run_into_to_count_(x,o,m,8192))T(1,V_u_1run_into_to_count_(x,o,m,8192))T(2,c_run(x,o,m))}printf("row %-8s%6d %6.2f %6.2f   %.1f ns\n","run",m,b[0]/b[2],b[1]/b[2],b[2]);}
for(int z=0;z<3;z++){int m=M[z],K=1500000/m;double b[3]={1e30,1e30,1e30},t;for(int q=0;q<25;q++){for(int i=0;i<8192;i++)x[i]=rn()%1000;o[0]=0;T(0,V_i_1same_into_to_count_(x,o,m,8192))T(1,V_u_1same_into_to_count_(x,o,m,8192))T(2,c_same(x,o,m))}printf("row %-8s%6d %6.2f %6.2f   %.1f ns\n","same",m,b[0]/b[2],b[1]/b[2],b[2]);}
}
