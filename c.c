#include <stdint.h>
#include <stddef.h>
#define MIN(a,b) ((a)<(b)?(a):(b))
__attribute__((noinline)) int c_moving(const int*restrict xs,int*restrict out,size_t n,size_t from){int s = 0;for(size_t i=from;i<n;i++){s += xs[i]; if (i >= 8) { s -= xs[i - 8]; } out[i] = s / 8;}return s;}
__attribute__((noinline)) int c_fewer(const int*restrict xs,int*restrict out,size_t n,size_t from){size_t k = 0;for(size_t i=from;i<n;i++){if (i == 0 || xs[i] != xs[i - 1]) { out[k] = xs[i]; k++; }}return (int)k;}
__attribute__((noinline)) int c_middle(const int*restrict xs,int*restrict out,size_t n,size_t from){int s = 0;for(size_t i=from;i<n;i++){if (i != 5) { s += xs[i]; } else { s -= 3; } out[i] = s;}return s;}
__attribute__((noinline)) int c_least(const int*restrict xs,int*restrict out,size_t n,size_t from){int k = 2147483647;for(size_t i=from;i<n;i++){if (i > 2) { k = MIN(k, xs[i] - xs[i - 3]); }}return k;}
__attribute__((noinline)) int c_steps(const int*restrict xs,int*restrict out,size_t n,size_t from){int s = 0;for(size_t i=from;i<n;i++){if (i <= 1) { s += 100; } else { if (xs[i - 1] > xs[i - 2]) { s++; } }}return s;}
__attribute__((noinline)) int c_both(const int*restrict xs,int*restrict out,size_t n,size_t from){int s = 0;for(size_t i=from;i<n;i++){if (i < 4 || (xs[i] > 0 && xs[i - 4] < 0)) { s += 2; }}return s;}
__attribute__((noinline)) int c_late(const int*restrict xs,int*restrict out,size_t n,size_t from){int s = 0;for(size_t i=from;i<n;i++){if (i == 100) { s += 1000; } s += xs[i] & 3;}return s;}
__attribute__((noinline)) int c_words(const uint8_t*restrict bs,const uint8_t*restrict cs,size_t n,int start){int k=start;for(size_t i=0;i < n;i++){if (bs[i] == 32 && (i == 0 || bs[i - 1] != 32)) { k++; }}return k;}
