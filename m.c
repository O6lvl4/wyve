// the sum of a list in each form that a CPU may be given: short lists, and numbers with many digits
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
typedef uint64_t U; typedef int64_t I; typedef const uint8_t* P;
__attribute__((noinline)) I c_sum(P s,U n){I sum=0,v=0;for(U i=0;i<n;i++)if(s[i]==','){sum+=v;v=0;}else v=v*10+s[i]-48;return sum+v;}
I w0(P,U);I w1(P,U);I w2(P,U);I w3(P,U);I w4(P,U);I w5(P,U);I w6(P,U);I w7(P,U);I w8(P,U);
static struct{const char*n;I(*f)(P,U);}v[]={{"c",c_sum},{"small_-",w0},{"small_few8",w1},{"small_few8_no8",w2},{"small_few12_no8",w3},{"many_-",w4},{"many_few8",w5},{"many_few8_no8",w6},{"many_few12_no8",w7},{"many_few8_no8_24",w8}};enum{K=10};
static double now(void){struct timespec q;clock_gettime(CLOCK_MONOTONIC,&q);return q.tv_sec*1e9+q.tv_nsec;}
static int cmp(const void*a,const void*b){double x=*(double*)a,y=*(double*)b;return(x>y)-(x<y);}
static uint8_t t[1<<20];
int main(void){
  U ns[]={5,12,20,40,60,100,300,1<<20};int ds[]={1,3,6,9,0};
  for(int di=0;di<5;di++)for(int a=0;a<8;a++){
    srand(1);U n=ns[a];int d=ds[di];
    for(U i=0,k=0;i<sizeof t;i++){if(k==0&&i){t[i]=',';k=d?d:1+rand()%6;}else{if(k==0)k=d?d:3;t[i]='1'+rand()%9;k--;}}
    static double e[K][61];U z=n<5000?(1u<<18)/n:1;
    for(int r=0;r<61;r++)for(int j=0;j<K;j++){int k=(j+r)%K;I g=0;double x=now();
      for(U q=0;q<z;q++)g+=v[k].f(t+(q*n)%((1<<20)-n+1),n);
      e[k][r]=(now()-x)/z;static I want;if(j==0)want=g;else if(g!=want)puts("WRONG");}
    printf("row %d %llu",d,(unsigned long long)n);for(int k=0;k<K;k++){qsort(e[k],61,8,cmp);printf(" %s %.2f",v[k].n,e[k][30]/e[0][30]);}puts("");}
}
