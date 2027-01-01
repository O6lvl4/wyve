#include <stdint.h>
#include <stddef.h>
#define MIN(a,b) ((a)<(b)?(a):(b))
__attribute__((noinline)) int c_three(const uint8_t*restrict bs,const uint8_t*restrict cs,size_t n,int start){int k=start;for(size_t i=0;i + 3 <= n;i++){if (bs[i] == 97 && bs[i + 1] == 98 && bs[i + 2] == 99) { k++; }}return k;}
__attribute__((noinline)) int c_two(const uint8_t*restrict bs,const uint8_t*restrict cs,size_t n,int start){int k=start;for(size_t i=0;i + 2 <= n;i++){if (bs[i] == 97 && bs[i + 1] == 98) { k++; }}return k;}
__attribute__((noinline)) int c_other(const uint8_t*restrict bs,const uint8_t*restrict cs,size_t n,int start){int k=start;for(size_t i=0;i < n;i++){if (bs[i] == 97 && cs[i] == 98) { k++; }}return k;}
__attribute__((noinline)) int c_either(const uint8_t*restrict bs,const uint8_t*restrict cs,size_t n,int start){int k=start;for(size_t i=0;i < n;i++){if (bs[i] == 97 || cs[i] == 98) { k += 3; }}return k;}
__attribute__((noinline)) int c_added(const uint8_t*restrict bs,const uint8_t*restrict cs,size_t n,int start){int k=start;for(size_t i=0;i + 1 < n;i++){if (bs[i] < bs[i + 1]) { k += (int)cs[i] * 7; }}return k;}
__attribute__((noinline)) int c_least(const uint8_t*restrict bs,const uint8_t*restrict cs,size_t n,int start){int k=start;for(size_t i=0;i + 1 < n;i++){if (bs[i] == 97) { k = MIN(k, (int)cs[i + 1] - 100); }}return k;}
__attribute__((noinline)) int c_near(const uint8_t*restrict bs,const uint8_t*restrict cs,size_t n,int start){int k=start;for(size_t i=0;i < n;i++){if (bs[i] == 97) { if (cs[i] != 98) { k += (int)cs[i]; } }}return k;}
__attribute__((noinline)) int c_words(const uint8_t*restrict bs,const uint8_t*restrict cs,size_t n,int start){int k=start;for(size_t i=0;i < n;i++){if (bs[i] == 32 && (i == 0 || bs[i - 1] != 32)) { k++; }}return k;}
