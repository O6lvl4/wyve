#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>
void c_prod(const int*restrict x,const int*restrict y,size_t rows,size_t mid,size_t wide,int*restrict out){for(size_t r=0;r<rows;r++)for(size_t c=0;c<wide;c++){int s=0;for(size_t k=0;k<mid;k++)s+=x[r*mid+k]*y[k*wide+c];out[r*wide+c]=s;}}
void c_grey(const uint8_t*restrict b,size_t n,int*restrict o){for(size_t r=0;r<n;r++){int s=0;for(size_t c=0;c<4;c++)s+=b[r*4+c];o[r]=s/4;}}
void c_threes(const int*restrict x,size_t n,int*restrict o,double*restrict m){for(size_t r=0;r<n;r++){int s=0,t=-1;for(size_t c=0;c<3;c++){s+=x[r*3+c];t+=x[r*3+c]*2;}o[r]=t;m[r]=(double)s/3.0;}}
void c_apart(const int*restrict x,const int*restrict y,size_t rows,size_t wide,int*restrict o){for(size_t r=0;r<rows;r++){int s=5;for(size_t c=0;c<wide;c++)s+=abs(x[r+c]-y[c]);o[r]=s;}}
