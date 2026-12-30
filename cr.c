#include <stddef.h>
void c_sums(const int*restrict xs,size_t rows,size_t wide,int*restrict out){for(size_t r=0;r<rows;r++){int s=0;for(size_t c=0;c<wide;c++)s+=xs[r*wide+c];out[r]=s;}}
int c_sum(const int*xs,size_t n){int s=0;for(size_t i=0;i<n;i++)s+=xs[i];return s;}
