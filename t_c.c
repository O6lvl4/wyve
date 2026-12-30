#include <stdint.h>
#include <stddef.h>
typedef size_t UInteger;
int c_cols16(const int*xs,int*ys,const float*fs,float*gs,size_t n){UInteger w = n / 16; for (UInteger c = 0; c < w; c++) { int s = 0; for (UInteger r = 0; r < 16; r++) { s += xs[r * w + c]; } ys[c] = s; } return ys[3];}
int c_cols4(const int*xs,int*ys,const float*fs,float*gs,size_t n){UInteger w = n / 4; for (UInteger c = 0; c < w; c++) { int s = 0; for (UInteger r = 0; r < 4; r++) { s += xs[r * w + c]; } ys[c] = s; } return ys[3];}
int c_rgb(const int*xs,int*ys,const float*fs,float*gs,size_t n){UInteger w = n / 3; for (UInteger i = 0; i < w; i++) { int s = 0; for (UInteger k = 0; k < 3; k++) { s += xs[i * 3 + k]; } ys[i] = s; } return ys[3];}
int c_rows4(const int*xs,int*ys,const float*fs,float*gs,size_t n){UInteger w = n / 4; int t = 0; for (UInteger i = 0; i < w; i++) { for (UInteger k = 0; k < 4; k++) { t += xs[i * 4 + k]; } } return t;}
int c_blur3(const int*xs,int*ys,const float*fs,float*gs,size_t n){for (UInteger i = 0; i + 3 <= n; i++) { int s = 0; for (UInteger k = 0; k < 3; k++) { s += xs[i + k]; } ys[i] = s; } return ys[3];}
int c_blur8(const int*xs,int*ys,const float*fs,float*gs,size_t n){for (UInteger i = 0; i + 8 <= n; i++) { int s = 0; for (UInteger k = 0; k < 8; k++) { s += xs[i + k]; } ys[i] = s; } return ys[3];}
int c_colmax(const int*xs,int*ys,const float*fs,float*gs,size_t n){UInteger w = n / 8; for (UInteger c = 0; c < w; c++) { int m = 0; for (UInteger r = 0; r < 8; r++) { if (xs[r * w + c] > m) { m = xs[r * w + c]; } } ys[c] = m; } return ys[3];}
int c_fcols(const int*xs,int*ys,const float*fs,float*gs,size_t n){UInteger w = n / 16; for (UInteger c = 0; c < w; c++) { float s = 0.0f; for (UInteger r = 0; r < 16; r++) { s += fs[r * w + c]; } gs[c] = s; } return (int)gs[3];}
int c_fblur(const int*xs,int*ys,const float*fs,float*gs,size_t n){for (UInteger i = 0; i + 4 <= n; i++) { float s = 0.0f; for (UInteger k = 0; k < 4; k++) { s += fs[i + k] * 0.25f; } gs[i] = s; } return (int)gs[3];}
int c_frgb(const int*xs,int*ys,const float*fs,float*gs,size_t n){UInteger w = n / 3; for (UInteger i = 0; i < w; i++) { float s = 0.0f; for (UInteger k = 0; k < 3; k++) { s += fs[i * 3 + k]; } gs[i] = s; } return (int)gs[3];}
