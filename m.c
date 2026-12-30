#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <sys/resource.h>
typedef uint64_t U; typedef int64_t I;
I Bench_tree_pri_count_find_(const int*,const unsigned*,U,int),Bench_treap_pri_count_(const int*,const unsigned*,U),Bench_queue_(U);
extern I Plain_tree_pri_count_find_(const int*,const unsigned*,U,int),Plain_treap_pri_count_(const int*,const unsigned*,U);
typedef struct T{int key;unsigned pri;struct T*l,*r;}T; typedef struct L{I v;struct L*next;}L;
static void put(T*at,int k){for(;;){if(k<at->key){if(!at->l){T*m=calloc(1,sizeof*m);m->key=k;m->pri=(unsigned)k/3;at->l=m;return;}at=at->l;}else if(k>at->key){if(!at->r){T*m=calloc(1,sizeof*m);m->key=k;m->pri=(unsigned)k/3;at->r=m;return;}at=at->r;}else return;}}
static I sum(T*n){return n?sum(n->l)+n->key+sum(n->r):0;} static void drop(T*n){if(n){drop(n->l);drop(n->r);free(n);}}
__attribute__((noinline)) static I tree(const int*a,const unsigned*b,U n,int rounds){T*r=calloc(1,sizeof*r);r->key=a[0];r->pri=(unsigned)a[0]/3;for(U i=1;i<n;i++)put(r,a[i]);I s=0;for(int q=0;q<rounds;q++)for(U i=0;i<n;i++){T*at=r;int k=a[i];while(at->key!=k)at=k<at->key?at->l:at->r;s+=at->pri;}s=rounds?s:sum(r);drop(r);return s;}
static T*into(T*n,int k,unsigned p){if(!n){T*m=calloc(1,sizeof*m);m->key=k;m->pri=p;return m;}if(k<n->key){T*c=into(n->l,k,p);if(c!=n->l)n->l=c;if(c->pri>n->pri){n->l=c->r;c->r=n;return c;}}else if(k>n->key){T*c=into(n->r,k,p);if(c!=n->r)n->r=c;if(c->pri>n->pri){n->r=c->l;c->l=n;return c;}}return n;}
__attribute__((noinline)) static I treap(const int*a,const unsigned*b,U n){T*r=0;for(U i=0;i<n;i++)r=into(r,a[i],b[i]);I s=sum(r);drop(r);return s;}
__attribute__((noinline)) static I queue(U n){L*h=calloc(1,sizeof*h),*last=calloc(1,sizeof*last);h->next=last;I s=0;for(U i=0;i<n;i++){L*m=calloc(1,sizeof*m);m->v=i;last->next=m;last=m;L*f=h->next;s+=f->v;h->next=f->next;free(f);}return s;}
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
int main(void){U ns[]={1000,30000,1000000};int R[]={100,15,3};for(int z=0;z<3;z++){U n=ns[z];int*a=malloc(4*n);unsigned*b=malloc(4*n);for(U i=0;i<n;i++){a[i]=arc4random()>>1;b[i]=arc4random();}
 double t[8]; for(int i=0;i<8;i++)t[i]=1e18; I g[8];int P=z==2?4:z==1?15:100;
 for(int p=0;p<P;p++)for(int q=0;q<8;q++){double s=now();
  g[q]=q==0?tree(a,b,n,0):q==1?Bench_tree_pri_count_find_(a,b,n,0):q==2?treap(a,b,n):q==3?Bench_treap_pri_count_(a,b,n):q==4?tree(a,b,n,1):q==5?Bench_tree_pri_count_find_(a,b,n,1):q==6?tree(a,b,n,1+R[z]):Bench_tree_pri_count_find_(a,b,n,1+R[z]);
  s=now()-s;if(s<t[q])t[q]=s;}
 double c=(t[6]-t[4])/n/R[z],w=(t[7]-t[5])/n/R[z]; int same=1; for(int q=0;q<8;q+=2)same&=g[q]==g[q+1];
 printf("row %8llu build C %6.1f Wyve %.2f   turned C %6.1f Wyve %.2f   find C %6.1f Wyve %.2f %s\n",n,t[0]/n,t[1]/t[0],t[2]/n,t[3]/t[2],c,w/c,same?"":"WRONG");}
 U n=5000000;double c=1e18,w=1e18;I x=0,y=0;for(int p=0;p<4;p++){double s=now();x=queue(n);s=(now()-s)/n;if(s<c)c=s;s=now();y=Bench_queue_(n);s=(now()-s)/n;if(s<w)w=s;}printf("row queue C %.1f Wyve %.2f %s\n",c,w/c,x==y?"":"WRONG");}
