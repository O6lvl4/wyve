#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
typedef uint64_t U,UInteger; typedef uint8_t B,Byte; typedef uint32_t UInt32; typedef _Bool BOOL;
#ifdef __APPLE__
#define CLK CLOCK_UPTIME_RAW
#else
#define CLK CLOCK_MONOTONIC
#endif
#define YES 1
#define NO 0
#define MAX(a,b) ({__typeof__(a) x_=(a);__typeof__(b) y_=(b);x_>y_?x_:y_;})
#define MIN(a,b) ({__typeof__(a) x_=(a);__typeof__(b) y_=(b);x_<y_?x_:y_;})
#define N static __attribute__((noinline))
N int c_runs(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ int most = 0, now = 0; for (UInteger i = 1; i < n; i++) { if (xs[i] > xs[i - 1]) { now++; } else { now = 0; } most = MAX(most, now); } return most; }
int H_runs_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_kadane(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ int best = 0, now = 0; for (UInteger i = 0; i < n; i++) { now = MAX(0, now + xs[i] - 500); best = MAX(best, now); } return best; }
int H_kadane_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_profit(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ int low = xs[0], best = 0; for (UInteger i = 0; i < n; i++) { low = MIN(low, xs[i]); best = MAX(best, xs[i] - low); } return best; }
int H_profit_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_second(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ int a = 0, b = 0; for (UInteger i = 0; i < n; i++) { if (xs[i] > a) { b = a; a = xs[i]; } else if (xs[i] > b) { b = xs[i]; } } return a + b; }
int H_second_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_argmax(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ UInteger at = 0; for (UInteger i = 1; i < n; i++) { if (xs[i] > xs[at]) { at = i; } } return (int)at; }
int H_argmax_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_inversions(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ int k = 0; for (UInteger i = 1; i < n; i++) { if (xs[i] < xs[i - 1]) { k++; } } return k; }
int H_inversions_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_histogram(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ for (UInteger i = 0; i < n; i++) { cnt[bs[i]] += 1; } return cnt[7]; }
int H_histogram_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_wordcount(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ int k = 0; BOOL in = NO; for (UInteger i = 0; i < n; i++) { BOOL space = bs[i] <= 64; if (!space && !in) { k++; } in = !space; } return k; }
int H_wordcount_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_balance(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ int d = 0; for (UInteger i = 0; i < n; i++) { if (bs[i] < 32) { d++; } else if (bs[i] < 64) { d--; if (d < 0) { return -1; } } if (d > 100000) { return -2; } } return d; }
int H_balance_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_hexvalue(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ int s = 0; for (UInteger i = 0; i < n; i++) { Byte c = bs[i]; int v = c >= 97 ? (int)c - 87 : c >= 65 ? (int)c - 55 : (int)c - 48; s += v; } return s; }
int H_hexvalue_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_toupper(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ for (UInteger i = 0; i < n; i++) { Byte c = bs[i]; if (c >= 97 && c <= 122) { c = (Byte)(c - 32); } ob[i] = c; } return ob[5]; }
int H_toupper_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_prefix(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ int s = 0; for (UInteger i = 0; i < n; i++) { s += xs[i]; out[i] = s; } return out[n - 1]; }
int H_prefix_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_delta(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ for (UInteger i = 1; i < n; i++) { out[i] = xs[i] - xs[i - 1]; } return out[n - 1]; }
int H_delta_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_movingavg(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ int s = 0; for (UInteger i = 0; i < n; i++) { s += xs[i]; if (i >= 8) { s -= xs[i - 8]; } out[i] = s / 8; } return out[n - 1]; }
int H_movingavg_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_filter(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ UInteger k = 0; for (UInteger i = 0; i < n; i++) { if (xs[i] > 500) { out[k] = xs[i]; k++; } } return (int)k; }
int H_filter_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_dedupe(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ UInteger k = 0; for (UInteger i = 0; i < n; i++) { if (i == 0 || xs[i] != xs[i - 1]) { out[k] = xs[i]; k++; } } return (int)k; }
int H_dedupe_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_merge(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ UInteger a = 0, b = 0, k = 0; UInteger h = n / 2; while (a < h && b < h) { if (so[a] <= so[h + b]) { out[k] = so[a]; a++; } else { out[k] = so[h + b]; b++; } k++; } return out[k - 1]; }
int H_merge_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_reverse(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ for (UInteger i = 0; i < n; i++) { out[i] = xs[n - 1 - i]; } return out[3]; }
int H_reverse_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_gcds(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ int s = 0; for (UInteger i = 1; i < n / 16; i++) { int a = xs[i] + 1, b = xs[i - 1] + 1; while (b != 0) { int t = a % b; a = b; b = t; } s += a; } return s; }
int H_gcds_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_digitsum(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ int s = 0; for (UInteger i = 0; i < n; i++) { int v = xs[i]; while (v > 0) { s += v % 10; v /= 10; } } return s; }
int H_digitsum_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_binsearch(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ int s = 0; for (UInteger i = 0; i < n / 8; i++) { UInteger lo = 0, hi = n; while (lo < hi) { UInteger mid = lo + (hi - lo) / 2; if (so[mid] < xs[i]) { lo = mid + 1; } else { hi = mid; } } s += (int)(lo & 255); } return s; }
int H_binsearch_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N double c_variance(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ double m = 0, s = 0; for (UInteger i = 0; i < n; i++) { double d = ds[i] - m; m += d / (double)(i + 1); s += d * (ds[i] - m); } return s; }
double H_variance_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_clampsum(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ int s = 0; for (UInteger i = 0; i < n; i++) { s += MIN(MAX(xs[i], 100), 800); } return s; }
int H_clampsum_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_bitcount(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ int s = 0; for (UInteger i = 0; i < n; i++) { int v = xs[i]; while (v != 0) { s += v & 1; v >>= 1; } } return s; }
int H_bitcount_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_matchpos(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ int k = 0; for (UInteger i = 0; i + 3 <= n; i++) { if (bs[i] == 97 && bs[i + 1] == 98 && bs[i + 2] == 99) { k++; } } return k; }
int H_matchpos_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_bubble(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ UInteger m = n < 300 ? n : 300; for (UInteger i = 0; i < m; i++) { out[i] = xs[i]; } for (UInteger i = 0; i < m; i++) { for (UInteger j = 0; j + 1 < m - i; j++) { if (out[j] > out[j + 1]) { int t = out[j]; out[j] = out[j + 1]; out[j + 1] = t; } } } return out[m - 1]; }
int H_bubble_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_insertion(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ UInteger m = n < 300 ? n : 300; for (UInteger i = 0; i < m; i++) { int v = xs[i]; UInteger j = i; while (j > 0 && out[j - 1] > v) { out[j] = out[j - 1]; j--; } out[j] = v; } return out[m - 1]; }
int H_insertion_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_lis(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ UInteger m = n < 400 ? n : 400; int best = 0; for (UInteger i = 0; i < m; i++) { int k = 1; for (UInteger j = 0; j < i; j++) { if (xs[j] < xs[i]) { k = MAX(k, out[j] + 1); } } out[i] = k; best = MAX(best, k); } return best; }
int H_lis_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_editdist(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ UInteger m = n / 2 < 257 ? n / 2 - 1 : 256; for (UInteger j = 0; j <= m; j++) { out[j] = (int)j; } for (UInteger i = 1; i <= m; i++) { int diag = out[0]; out[0] = (int)i; for (UInteger j = 1; j <= m; j++) { int up = out[j]; int c = bs[i] == bs[m + j] ? 0 : 1; out[j] = MIN(MIN(up + 1, out[j - 1] + 1), diag + c); diag = up; } } return out[m]; }
int H_editdist_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_knapsack(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ UInteger m = n - 1; for (UInteger j = 0; j <= m; j++) { out[j] = 0; } for (UInteger i = 0; i < 20; i++) { UInteger w = (UInteger)(xs[i] % 90) + 1; int v = xs[n - 1 - i]; for (UInteger j = m; j >= w; j--) { out[j] = MAX(out[j], out[j - w] + v); } } return out[m]; }
int H_knapsack_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_rle(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ UInteger k = 0, i = 0; while (i < n) { UInteger j = i + 1; while (j < n && rb[j] == rb[i]) { j++; } out[k] = (int)(j - i); k++; i = j; } return (int)k; }
int H_rle_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
N int c_crcbits(const int*restrict xs,const int*restrict so,const B*restrict bs,const B*restrict rb,const double*restrict ds,int*restrict out,B*restrict ob,int*restrict cnt,U n){ UInt32 c = 0xffffffffu; for (UInteger i = 0; i < n / 8; i++) { c ^= (UInt32)bs[i]; for (int k = 0; k < 8; k++) { c = (c & 1) == 1 ? (c >> 1) ^ 0xedb88320u : c >> 1; } } return (int)(c & 65535); }
int H_crcbits_so_bytes_runs_doubles_into_obytes_counts_count_(const int*,const int*,const B*,const B*,const double*,int*,B*,int*,U);
enum{P=1<<17};static int xs[P],so[P],out[P],cnt[256];static B bs[P],rb[P],ob[P];static double ds[P];
static int cmp(const void*a,const void*b){return *(int*)a-*(int*)b;}
static double now(void){struct timespec t;clock_gettime(CLK,&t);return t.tv_sec+t.tv_nsec*1e-9;}
static int cd(const void*a,const void*b){double d=*(double*)a-*(double*)b;return d<0?-1:d>0;}
static void fresh(U n){static int seed=3;srand(seed++);for(int i=0;i<P;i++){xs[i]=(rand()>>8)%1000;so[i]=xs[i];bs[i]=rand()>>9;rb[i]=(rand()>>9)%8?(i?rb[i-1]:0):rand()>>9;ds[i]=(rand()>>8)%1000/7.0;}
for(U b=0;b+n<=P;b+=n){qsort(so+b,n/2,4,cmp);qsort(so+b+n/2,n-n/2,4,cmp);}}
enum{R=21};
#define CC(name,b) c_##name(xs+b,so+b,bs+b,rb+b,ds+b,out,ob,cnt,n)
#define WW(name,b) H_##name##_so_bytes_runs_doubles_into_obytes_counts_count_(xs+b,so+b,bs+b,rb+b,ds+b,out,ob,cnt,n)
#define GO(name,T) {static double q[2][R];int bad=0;for(int g=0;g<R;g++){fresh(n);for(int i=0;i<256;i++)cnt[i]=0;if(!g)for(U b=0;b+n<=P;b+=n){for(int i=0;i<256;i++)cnt[i]=0;T x=CC(name,b);for(int i=0;i<256;i++)cnt[i]=0;T y=WW(name,b);bad+=x!=y;}if(!g)fresh(n);volatile T z=0;U k=P/n;for(int h=0;h<2;h++){int w=(g^h)&1;double t=now();for(U b=(U)h;b<k;b+=2)z=w?WW(name,b*n):CC(name,b*n);q[w][g]=(now()-t)/((k-(U)h+1)/2);}}qsort(q[0],R,8,cd);qsort(q[1],R,8,cd);printf("row %s/%d %.3f %.1f%s\n",#name,(int)n,q[1][R/2]/q[0][R/2],q[0][R/2]*1e9,bad?" WRONG":"");fflush(stdout);}
int main(void){U ns[]={30,300,16384};for(int a=0;a<3;a++){U n=ns[a];
GO(runs,int)
GO(kadane,int)
GO(profit,int)
GO(second,int)
GO(argmax,int)
GO(inversions,int)
GO(histogram,int)
GO(wordcount,int)
GO(balance,int)
GO(hexvalue,int)
GO(toupper,int)
GO(prefix,int)
GO(delta,int)
GO(movingavg,int)
GO(filter,int)
GO(dedupe,int)
GO(merge,int)
GO(reverse,int)
GO(gcds,int)
GO(digitsum,int)
GO(binsearch,int)
GO(variance,double)
GO(clampsum,int)
GO(bitcount,int)
GO(matchpos,int)
GO(bubble,int)
GO(insertion,int)
GO(lis,int)
GO(editdist,int)
GO(knapsack,int)
GO(rle,int)
GO(crcbits,int)
}}
