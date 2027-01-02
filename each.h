#define EACH_NUMBER(X) X(sin, double, -100, 100) X(cos, double, -100, 100) X(tan, double, -100, 100) X(exp, double, -50, 50) X(log, double, 0.001, 100) X(atan, double, -10, 10) X(tanh, double, -5, 5) X(pow, double, 0.001, 100) X(atan2, double, -10, 10) X(sinf, float, -100, 100) X(expf, float, -50, 50) X(powf, float, 0.001, 100) \
  X(asin, double, -1, 1) X(acos, double, -1, 1) X(sinh, double, -5, 5) X(cosh, double, -5, 5) X(log2, double, 0.001, 100) X(log10, double, 0.001, 100) X(exp2, double, -50, 50) X(cbrt, double, -100, 100) X(hypot, double, -10, 10) X(fmod, double, -100, 100)
EACH_NUMBER(DECLARE)
#ifdef RUST
