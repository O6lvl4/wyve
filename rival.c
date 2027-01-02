#include <math.h>
#include <stdint.h>
#define ONE(f, t, e, small) \
  void c_##f(const t* x, const t* y, t* restrict out, uint64_t n) { for (uint64_t i = 0; i < n; i++) { t a = x[i]; out[i] = e; } } \
  t c_##f##_chain(const t* x, const t* y, uint64_t n) { t last = 0; for (uint64_t i = 0; i < n; i++) { t a = x[i] + last * small; last = e; } return last; }
ONE(sin, double, sin(a), 1e-30)
ONE(cos, double, cos(a), 1e-30)
ONE(tan, double, tan(a), 1e-30)
ONE(exp, double, exp(a), 1e-30)
ONE(log, double, log(a), 1e-30)
ONE(atan, double, atan(a), 1e-30)
ONE(tanh, double, tanh(a), 1e-30)
ONE(pow, double, pow(a, y[i]), 1e-30)
ONE(atan2, double, atan2(a, y[i]), 1e-30)
ONE(sinf, float, sinf(a), 1e-30f)
ONE(expf, float, expf(a), 1e-30f)
ONE(powf, float, powf(a, y[i]), 1e-30f)
ONE(asin, double, asin(a), 1e-30)
ONE(acos, double, acos(a), 1e-30)
ONE(sinh, double, sinh(a), 1e-30)
ONE(cosh, double, cosh(a), 1e-30)
ONE(log2, double, log2(a), 1e-30)
ONE(log10, double, log10(a), 1e-30)
ONE(exp2, double, exp2(a), 1e-30)
ONE(cbrt, double, cbrt(a), 1e-30)
ONE(hypot, double, hypot(a, y[i]), 1e-30)
ONE(fmod, double, fmod(a, y[i]), 1e-30)
