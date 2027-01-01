#include <stdint.h>
#include <stddef.h>
typedef uint64_t U; typedef unsigned __int128 W;
#define TEN9 1000000000
void c_times(const U*restrict a,U n,const U*restrict b,U m,U*restrict o){for(U i=0;i<n;i++){U c=0;for(U j=0;j<m;j++){c+=o[i+j]+a[i]*b[j];o[i+j]=c%TEN9;c/=TEN9;}o[i+m]=c;}}
U c_scale(U*a,U n,U x){U c=0;for(U k=0;k<n;k++){c+=a[k]*x;a[k]=c%TEN9;c/=TEN9;}return c;}
#define T __builtin_trap()
/* with every check, no questions of places */
void k_times(const U*restrict a,U n,const U*restrict b,U m,U*restrict o){for(U i=0;i<n;i++){U c=0;for(U j=0;j<m;j++){U p,q;if(__builtin_mul_overflow(a[i],b[j],&p))T;if(__builtin_add_overflow(o[i+j],p,&q))T;if(__builtin_add_overflow(c,q,&c))T;o[i+j]=c%TEN9;c/=TEN9;}o[i+m]=c;}}
