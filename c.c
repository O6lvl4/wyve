#include <stddef.h>
typedef size_t UInteger;
int c_ge(const int*xs,size_t n){int s=0;for (int i = (int)n - 1; i >= 0; i--) { s += xs[i]; } return s;}
int c_post(const int*xs,size_t n){int s=0;for (UInteger i = n; i-- > 0;) { s += xs[i]; } return s;}
int c_while(const int*xs,size_t n){int s=0;UInteger i = n; while (i > 0) { i--; s += xs[i]; } return s;}
int c_intup(const int*xs,size_t n){int s=0;for (int i = 0; i < (int)n; i += 2) { s += xs[i]; } return s;}
int c_whileup(const int*xs,size_t n){int s=0;UInteger i = 0; while (i < n) { s += xs[i]; i++; } return s;}
int c_le(const int*xs,size_t n){int s=0;for (UInteger i = 1; i <= n; i++) { s += xs[i - 1]; } return s;}
int c_two(const int*xs,size_t n){int s=0;UInteger j = n; for (UInteger i = 0; i < n; i++) { j -= 1; s += xs[i] ^ xs[j]; } return s;}
int c_mirror(const int*xs,size_t n){int s=0;for (UInteger i = 0; i < n; i++) { s += xs[i] ^ xs[n - 1 - i]; } return s;}
int c_intmid(const int*xs,size_t n){int s=0;for (int i = 0; i < (int)n - 1; i++) { s += xs[i] ^ xs[i + 1]; } return s;}
int c_half(const int*xs,size_t n){int s=0;for (UInteger i = 0; i < n / 2; i++) { s += xs[2 * i] - xs[2 * i + 1]; } return s;}
