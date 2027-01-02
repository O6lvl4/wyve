#include <stdint.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#define NI __attribute__((noinline))
#define MAX(a,b) ((a)>(b)?(a):(b))
#define MIN(a,b) ((a)<(b)?(a):(b))
typedef size_t U; typedef uint8_t B;
NI void c_knap(int*out,U m,U w,int v){if(!w)return;for(U j=m-1;j>=w;j--)out[j]=MAX(out[j],out[j-w]+v);}
NI int c_edit(const B*restrict a,U n,const B*restrict b,int*restrict out,U m){for(U j=0;j<m;j++)out[j]=(int)j;for(U i=1;i<n;i++){int diag=out[0];out[0]=(int)i;for(U j=1;j<m;j++){int up=out[j];int c=a[i]==b[j]?0:1;out[j]=MIN(MIN(up+1,out[j-1]+1),diag+c);diag=up;}}return out[m-1];}
NI void c_insert(int*xs,U n){for(U i=1;i<n;i++){int v=xs[i];U j=i;while(j>0&&xs[j-1]>v){xs[j]=xs[j-1];j--;}xs[j]=v;}}
NI U c_dedupe(const int*restrict xs,int*restrict out,U n){U k=0;for(U i=0;i<n;i++){if(i==0||xs[i]!=xs[i-1]){out[k]=xs[i];k++;}}return k;}
NI void c_coins(int*out,U m,U w,int v){for(U j=w;j<m;j++)out[j]+=out[j-w];}
void T_coins_size_weight_value_(int*,U,U,int);void T_knap_size_weight_value_(int*,U,U,int);int T_edit_count_with_row_size_(const B*,U,const B*,int*,U);void T_insert_count_(int*,U);U T_dedupe_into_count_(const int*,int*,U);
static double now(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
enum{S=1<<16};static int src[S],x[2][S],o[2][S];static B a[S],b[S];
static void row(const char*n,int z,double*t,int bad){printf("row %s/%d %.0f %.2f%s\n",n,z,t[0],t[1]/t[0],bad?" WRONG":"");}
int main(){int z[]={8,30,300,8000};
for(int q=0;q<4;q++){int n=z[q];double t[2]={1e18,1e18};int bad=0;for(int r=0;r<60;r++){int R=200000/n+1;double s[2]={0,0};for(int i=0;i<n;i++)x[0][i]=x[1][i]=0;for(int f=0;f<2;f++){srand(r);double y=now();for(int k=0;k<R;k++){U w=1+rand()%(n/2);int v=rand()%50;(f?T_knap_size_weight_value_:c_knap)(x[f],n,w,v);}s[f]=(now()-y)/R;if(s[f]<t[f])t[f]=s[f];}bad|=memcmp(x[0],x[1],n*4)!=0;}row("knapsack",n,t,bad);}
for(int q=0;q<4;q++){int n=z[q];double t[2]={1e18,1e18};int bad=0;for(int r=0;r<60;r++){int R=200000/n+1;double s[2]={0,0};for(int i=0;i<n;i++)x[0][i]=x[1][i]=i==0;for(int f=0;f<2;f++){srand(r);double y=now();for(int k=0;k<R;k++){if(k%6==0)for(int i=0;i<n;i++)x[f][i]=1;U w=n/8+1+rand()%(n/2);int v=rand()%50;(f?T_coins_size_weight_value_:c_coins)(x[f],n,w,v);}s[f]=(now()-y)/R;if(s[f]<t[f])t[f]=s[f];}bad|=memcmp(x[0],x[1],n*4)!=0;}row("coins",n,t,bad);}
for(int q=0;q<3;q++){int n=z[q];double t[2]={1e18,1e18};int bad=0;for(int r=0;r<40;r++){int R=100000/(n*n)+1;int g[2]={0,0};for(int i=0;i<S;i++){a[i]=97+rand()%4;b[i]=rand()%5?a[i]:97+rand()%4;}for(int f=0;f<2;f++){double y=now();for(int k=0;k<R;k++){int at=k*(n+1)%(S-n);g[f]+=f?T_edit_count_with_row_size_(a+at,n,b+at,o[f],n):c_edit(a+at,n,b+at,o[f],n);}double e=(now()-y)/R;if(e<t[f])t[f]=e;}bad|=g[0]!=g[1];}row("edit",n,t,bad);}
for(int q=0;q<3;q++){int n=z[q];double t[2]={1e18,1e18};int bad=0;for(int r=0;r<60;r++){int R=MIN(S/n,20000/n+1);for(int i=0;i<S;i++)src[i]=rand()%100000;for(int f=0;f<2;f++){memcpy(x[f],src,sizeof src);double y=now();for(int k=0;k<R;k++)(f?T_insert_count_:c_insert)(x[f]+k*n,n);double e=(now()-y)/R;if(e<t[f])t[f]=e;}bad|=memcmp(x[0],x[1],sizeof src)!=0;}row("insertion",n,t,bad);}
for(int p=2;p<30;p+=12)for(int q=0;q<4;q++){int n=z[q];double t[2]={1e18,1e18};int bad=0;for(int r=0;r<60;r++){int R=S/n;U g[2]={0,0};src[0]=0;for(int i=1;i<S;i++)src[i]=rand()%p?rand():src[i-1];for(int f=0;f<2;f++){double y=now();for(int k=0;k<R;k++)g[f]+=f?T_dedupe_into_count_(src+k*n,o[f],n):c_dedupe(src+k*n,o[f],n);double e=(now()-y)/R;if(e<t[f])t[f]=e;}bad|=g[0]!=g[1];}char nm[30];sprintf(nm,"dedupe%d",p);row(nm,n,t,bad);}}
