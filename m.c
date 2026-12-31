#include <stdio.h>
#include <stdint.h>
#include <stddef.h>
#include <time.h>
int64_t S_hash_from_by_(int64_t,int64_t,int64_t),S_days_from_(int,int),S_buckets_(size_t),S_read_count_(const int64_t*,size_t),S_rows_count_(const int*,size_t);
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
static int64_t ls[4096]; static int xs[4096]; volatile int64_t out; volatile int64_t far=1ll<<40;
#define R(name,e) do{ printf("row %-8s",name); for(int q=0;q<6;q++){ size_t n=ns[q]; int turns=400000/(n+20); double b=1e18; for(int z=0;z<9;z++){ double t=now(); for(int r=0;r<turns;r++) out=e; t=now()-t; if(t<b)b=t;} printf(" %8.1f",b/turns);} puts(""); }while(0)
int main(void){ size_t ns[]={1,4,16,64,512,4096}; for(int i=0;i<4096;i++){ls[i]=i*7919ll*7919*7919;xs[i]=(int)(i*2654435761u);}
 R("hash",S_hash_from_by_(n,0,r&7)); R("hash far",S_hash_from_by_(n,far,r&7)); R("days",S_days_from_(n,r&7)); R("buckets",S_buckets_(n)); R("read",S_read_count_(ls,n)); R("rows",S_rows_count_(xs,n)); return 0; }
