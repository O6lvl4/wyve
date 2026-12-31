// The loops of marked.wyv as they are. `bad`: a number that does not fit, and then Wyve has to stop.
#include <signal.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>
static int bad;
static uint64_t seed = 88172645463325252u;
static uint32_t any(void) { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return (uint32_t)(seed >> 16); }
// so that no system keeps a record of each crash
static void stopped(int how) { (void)how; _exit(3); }
#define STOPS(call) ({ fflush(stdout); pid_t p = fork(); if (p == 0) { signal(SIGTRAP, stopped); signal(SIGILL, stopped); call; _exit(0); } int how; waitpid(p, &how, 0); WIFEXITED(how) && WEXITSTATUS(how) == 3; })
#define A(a, b) ({ T r_; if (__builtin_add_overflow((T)(a), (T)(b), &r_)) bad = 1; r_; })
#define S(a, b) ({ T r_; if (__builtin_sub_overflow((T)(a), (T)(b), &r_)) bad = 1; r_; })
#define M(a, b) ({ T r_; if (__builtin_mul_overflow((T)(a), (T)(b), &r_)) bad = 1; r_; })
#define X(i) xs[i]
#define Y(i) ys[i]
extern void Marked_longAdd_with_into_count_by_(const int64_t *, const int64_t *, int64_t *, size_t, int64_t);
static void c_longAdd(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int64_t T; const T *xs = x, *ys = y; T *out = o, k = (T)by; (void)ys; (void)k; for (size_t i = 0; !bad && i < n; i++) { T e = A(X(i), Y(i)); if (!bad) out[i] = e; } }
static void w_longAdd(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_longAdd_with_into_count_by_(x, y, o, n, (int64_t)by); }
extern void Marked_longSub_with_into_count_by_(const int64_t *, const int64_t *, int64_t *, size_t, int64_t);
static void c_longSub(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int64_t T; const T *xs = x, *ys = y; T *out = o, k = (T)by; (void)ys; (void)k; for (size_t i = 0; !bad && i < n; i++) { T e = S(X(i), Y(i)); if (!bad) out[i] = e; } }
static void w_longSub(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_longSub_with_into_count_by_(x, y, o, n, (int64_t)by); }
extern void Marked_longNeg_with_into_count_by_(const int64_t *, const int64_t *, int64_t *, size_t, int64_t);
static void c_longNeg(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int64_t T; const T *xs = x, *ys = y; T *out = o, k = (T)by; (void)ys; (void)k; for (size_t i = 0; !bad && i < n; i++) { T e = S(0, X(i)); if (!bad) out[i] = e; } }
static void w_longNeg(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_longNeg_with_into_count_by_(x, y, o, n, (int64_t)by); }
extern void Marked_longThree_with_into_count_by_(const int64_t *, const int64_t *, int64_t *, size_t, int64_t);
static void c_longThree(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int64_t T; const T *xs = x, *ys = y; T *out = o, k = (T)by; (void)ys; (void)k; for (size_t i = 0; !bad && i < n; i++) { T e = A(M(X(i), 3), 1); if (!bad) out[i] = e; } }
static void w_longThree(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_longThree_with_into_count_by_(x, y, o, n, (int64_t)by); }
extern void Marked_longFive_with_into_count_by_(const int64_t *, const int64_t *, int64_t *, size_t, int64_t);
static void c_longFive(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int64_t T; const T *xs = x, *ys = y; T *out = o, k = (T)by; (void)ys; (void)k; for (size_t i = 0; !bad && i < n; i++) { T e = S(7, M(X(i), 5)); if (!bad) out[i] = e; } }
static void w_longFive(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_longFive_with_into_count_by_(x, y, o, n, (int64_t)by); }
extern void Marked_longBeside_with_into_count_by_(const int64_t *, const int64_t *, int64_t *, size_t, int64_t);
static void c_longBeside(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int64_t T; const T *xs = x, *ys = y; T *out = o, k = (T)by; (void)ys; (void)k; for (size_t i = 1; !bad && i + 1 < n; i++) { T e = A(S(X(i - 1), M(2, X(i))), X(i + 1)); if (!bad) out[i] = e; } }
static void w_longBeside(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_longBeside_with_into_count_by_(x, y, o, n, (int64_t)by); }
extern void Marked_longWith_with_into_count_by_(const int64_t *, const int64_t *, int64_t *, size_t, int64_t);
static void c_longWith(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int64_t T; const T *xs = x, *ys = y; T *out = o, k = (T)by; (void)ys; (void)k; for (size_t i = 0; !bad && i < n; i++) { T e = S(A(X(i), k), Y(i)); if (!bad) out[i] = e; } }
static void w_longWith(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_longWith_with_into_count_by_(x, y, o, n, (int64_t)by); }
extern void Marked_plainAdd_with_into_count_by_(const uint32_t *, const uint32_t *, uint32_t *, size_t, uint32_t);
static void c_plainAdd(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef uint32_t T; const T *xs = x, *ys = y; T *out = o, k = (T)by; (void)ys; (void)k; for (size_t i = 0; !bad && i < n; i++) { T e = A(X(i), Y(i)); if (!bad) out[i] = e; } }
static void w_plainAdd(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_plainAdd_with_into_count_by_(x, y, o, n, (uint32_t)by); }
extern void Marked_plainSub_with_into_count_by_(const uint32_t *, const uint32_t *, uint32_t *, size_t, uint32_t);
static void c_plainSub(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef uint32_t T; const T *xs = x, *ys = y; T *out = o, k = (T)by; (void)ys; (void)k; for (size_t i = 0; !bad && i < n; i++) { T e = S(X(i), Y(i)); if (!bad) out[i] = e; } }
static void w_plainSub(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_plainSub_with_into_count_by_(x, y, o, n, (uint32_t)by); }
extern void Marked_plainThree_with_into_count_by_(const uint32_t *, const uint32_t *, uint32_t *, size_t, uint32_t);
static void c_plainThree(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef uint32_t T; const T *xs = x, *ys = y; T *out = o, k = (T)by; (void)ys; (void)k; for (size_t i = 0; !bad && i < n; i++) { T e = A(M(X(i), 3), 1); if (!bad) out[i] = e; } }
static void w_plainThree(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_plainThree_with_into_count_by_(x, y, o, n, (uint32_t)by); }
extern void Marked_plainWith_with_into_count_by_(const uint32_t *, const uint32_t *, uint32_t *, size_t, uint32_t);
static void c_plainWith(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef uint32_t T; const T *xs = x, *ys = y; T *out = o, k = (T)by; (void)ys; (void)k; for (size_t i = 0; !bad && i < n; i++) { T e = S(A(X(i), k), Y(i)); if (!bad) out[i] = e; } }
static void w_plainWith(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_plainWith_with_into_count_by_(x, y, o, n, (uint32_t)by); }
extern void Marked_shortAdd_with_into_count_by_(const int32_t *, const int32_t *, int32_t *, size_t, int32_t);
static void c_shortAdd(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int32_t T; const T *xs = x, *ys = y; T *out = o, k = (T)by; (void)ys; (void)k; for (size_t i = 0; !bad && i < n; i++) { T e = A(X(i), Y(i)); if (!bad) out[i] = e; } }
static void w_shortAdd(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_shortAdd_with_into_count_by_(x, y, o, n, (int32_t)by); }
extern void Marked_shortNeg_with_into_count_by_(const int32_t *, const int32_t *, int32_t *, size_t, int32_t);
static void c_shortNeg(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int32_t T; const T *xs = x, *ys = y; T *out = o, k = (T)by; (void)ys; (void)k; for (size_t i = 0; !bad && i < n; i++) { T e = S(0, X(i)); if (!bad) out[i] = e; } }
static void w_shortNeg(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_shortNeg_with_into_count_by_(x, y, o, n, (int32_t)by); }
extern void Marked_shortBeside_with_into_count_by_(const int32_t *, const int32_t *, int32_t *, size_t, int32_t);
static void c_shortBeside(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int32_t T; const T *xs = x, *ys = y; T *out = o, k = (T)by; (void)ys; (void)k; for (size_t i = 1; !bad && i + 1 < n; i++) { T e = A(S(X(i - 1), M(2, X(i))), X(i + 1)); if (!bad) out[i] = e; } }
static void w_shortBeside(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_shortBeside_with_into_count_by_(x, y, o, n, (int32_t)by); }
extern void Marked_longColumns_with_into_count_by_(const int64_t *, const int64_t *, int64_t *, size_t, int64_t);
static void c_longColumns(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int64_t T; const T *xs = x, *ys = y; T *out = o; (void)ys; (void)by; size_t w = n / 8; for (size_t c = 0; !bad && c < w; c++) { T s = 0; for (size_t r = 0; !bad && r < 8; r++) s = A(s, xs[r * w + c]); if (!bad) out[c] = s; } }
static void w_longColumns(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_longColumns_with_into_count_by_(x, y, o, n, (int64_t)by); }
extern void Marked_longAfter_with_into_count_by_(const int64_t *, const int64_t *, int64_t *, size_t, int64_t);
static void c_longAfter(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int64_t T; const T *xs = x, *ys = y; T *out = o; (void)ys; (void)by; size_t w = n / 4; T s = 0; for (size_t c = 0; !bad && c < w; c++) { s = 0; for (size_t r = 0; !bad && r < 4; r++) s = A(s, xs[r * w + c]); if (!bad) out[c] = s; } if (!bad && n > 0) out[n - 1] = s; }
static void w_longAfter(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_longAfter_with_into_count_by_(x, y, o, n, (int64_t)by); }
extern void Marked_longWindow_with_into_count_by_(const int64_t *, const int64_t *, int64_t *, size_t, int64_t);
static void c_longWindow(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int64_t T; const T *xs = x, *ys = y; T *out = o; (void)ys; (void)by; for (size_t i = 0; !bad && i + 3 <= n; i++) { T s = 0; for (size_t r = 0; !bad && r < 3; r++) s = A(s, xs[i + r]); if (!bad) out[i] = s; } }
static void w_longWindow(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_longWindow_with_into_count_by_(x, y, o, n, (int64_t)by); }
extern void Marked_plainColumns_with_into_count_by_(const uint32_t *, const uint32_t *, uint32_t *, size_t, uint32_t);
static void c_plainColumns(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef uint32_t T; const T *xs = x, *ys = y; T *out = o; (void)ys; (void)by; size_t w = n / 4; for (size_t c = 0; !bad && c < w; c++) { T s = 0; for (size_t r = 0; !bad && r < 4; r++) s = A(s, xs[r * w + c]); if (!bad) out[c] = s; } }
static void w_plainColumns(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_plainColumns_with_into_count_by_(x, y, o, n, (uint32_t)by); }
extern void Marked_shortColumns_with_into_count_by_(const int32_t *, const int32_t *, int32_t *, size_t, int32_t);
static void c_shortColumns(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int32_t T; const T *xs = x, *ys = y; T *out = o; (void)ys; (void)by; size_t w = n / 4; for (size_t c = 0; !bad && c < w; c++) { T s = 0; for (size_t r = 0; !bad && r < 4; r++) s = A(s, xs[r * w + c]); if (!bad) out[c] = s; } }
static void w_shortColumns(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_shortColumns_with_into_count_by_(x, y, o, n, (int32_t)by); }
extern void Marked_shortMany_with_into_count_by_(const int32_t *, const int32_t *, int32_t *, size_t, int32_t);
static void c_shortMany(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int32_t T; const T *xs = x, *ys = y; T *out = o; (void)ys; (void)by; size_t w = n / 16; for (size_t c = 0; !bad && c < w; c++) { T s = 0; for (size_t r = 0; !bad && r < 16; r++) s = A(s, xs[r * w + c]); if (!bad) out[c] = s; } }
static void w_shortMany(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_shortMany_with_into_count_by_(x, y, o, n, (int32_t)by); }
extern void Marked_shortWindow_with_into_count_by_(const int32_t *, const int32_t *, int32_t *, size_t, int32_t);
static void c_shortWindow(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int32_t T; const T *xs = x, *ys = y; T *out = o; (void)ys; (void)by; for (size_t i = 0; !bad && i + 3 <= n; i++) { T s = 0; for (size_t r = 0; !bad && r < 3; r++) s = A(s, xs[i + r]); if (!bad) out[i] = s; } }
static void w_shortWindow(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_shortWindow_with_into_count_by_(x, y, o, n, (int32_t)by); }
extern void Marked_shortWide_with_into_count_by_(const int32_t *, const int32_t *, int32_t *, size_t, int32_t);
static void c_shortWide(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int32_t T; const T *xs = x, *ys = y; T *out = o; (void)ys; (void)by; for (size_t i = 0; !bad && i + 8 <= n; i++) { T s = 0; for (size_t r = 0; !bad && r < 8; r++) s = A(s, xs[i + r]); if (!bad) out[i] = s; } }
static void w_shortWide(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_shortWide_with_into_count_by_(x, y, o, n, (int32_t)by); }
extern void Marked_shortAfter_with_into_count_by_(const int32_t *, const int32_t *, int32_t *, size_t, int32_t);
static void c_shortAfter(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int32_t T; const T *xs = x, *ys = y; T *out = o; (void)ys; (void)by; size_t w = n / 8; T s = 0; for (size_t c = 0; !bad && c < w; c++) { s = 0; for (size_t r = 0; !bad && r < 8; r++) s = A(s, xs[r * w + c]); if (!bad) out[c] = s; } if (!bad && n > 0) out[n - 1] = s; }
static void w_shortAfter(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_shortAfter_with_into_count_by_(x, y, o, n, (int32_t)by); }
extern void Marked_shortThree_with_into_count_by_(const int32_t *, const int32_t *, int32_t *, size_t, int32_t);
static void c_shortThree(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int32_t T; const T *xs = x, *ys = y; T *out = o; (void)ys; (void)by; size_t w = n / 3; for (size_t i = 0; !bad && i < w; i++) { T s = 0; for (size_t r = 0; !bad && r < 3; r++) s = A(s, xs[i * 3 + r]); if (!bad) out[i] = s; } }
static void w_shortThree(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_shortThree_with_into_count_by_(x, y, o, n, (int32_t)by); }
extern void Marked_longFour_with_into_count_by_(const int64_t *, const int64_t *, int64_t *, size_t, int64_t);
static void c_longFour(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int64_t T; const T *xs = x, *ys = y; T *out = o; (void)ys; (void)by; size_t w = n / 4; for (size_t i = 0; !bad && i < w; i++) { T s = 0; for (size_t r = 0; !bad && r < 4; r++) s = A(s, xs[i * 4 + r]); if (!bad) out[i] = s; } }
static void w_longFour(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_longFour_with_into_count_by_(x, y, o, n, (int64_t)by); }
extern void Marked_plainTwo_with_into_count_by_(const uint32_t *, const uint32_t *, uint32_t *, size_t, uint32_t);
static void c_plainTwo(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef uint32_t T; const T *xs = x, *ys = y; T *out = o; (void)ys; (void)by; size_t w = n / 2; for (size_t i = 0; !bad && i < w; i++) { T s = 0; for (size_t r = 0; !bad && r < 2; r++) s = A(s, xs[i * 2 + r]); if (!bad) out[i] = s; } }
static void w_plainTwo(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_plainTwo_with_into_count_by_(x, y, o, n, (uint32_t)by); }
extern void Marked_shortMixed_with_into_count_by_(const int32_t *, const int32_t *, int32_t *, size_t, int32_t);
static void c_shortMixed(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int32_t T; const T *xs = x, *ys = y; T *out = o; (void)ys; (void)by; size_t w = n / 3; for (size_t i = 0; !bad && i < w; i++) { T e = A(S(xs[i * 3 + 2], xs[i * 3]), xs[i * 3 + 1]); if (!bad) out[i] = e; } }
static void w_shortMixed(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_shortMixed_with_into_count_by_(x, y, o, n, (int32_t)by); }
extern void Marked_longMixed_with_into_count_by_(const int64_t *, const int64_t *, int64_t *, size_t, int64_t);
static void c_longMixed(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int64_t T; const T *xs = x, *ys = y; T *out = o; (void)ys; (void)by; size_t w = n / 3; for (size_t i = 0; !bad && i < w; i++) { T e = A(S(xs[i * 3 + 2], xs[i * 3]), xs[i * 3 + 1]); if (!bad) out[i] = e; } }
static void w_longMixed(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_longMixed_with_into_count_by_(x, y, o, n, (int64_t)by); }
extern void Marked_shortSome_with_into_count_by_(const int32_t *, const int32_t *, int32_t *, size_t, int32_t);
static void c_shortSome(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int32_t T; const T *xs = x, *ys = y; T *out = o; (void)ys; (void)by; size_t w = n / 4; for (size_t i = 0; !bad && i < w; i++) { T e = S(xs[i * 4 + 1], xs[i * 4 + 3]); if (!bad) out[i] = e; } }
static void w_shortSome(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_shortSome_with_into_count_by_(x, y, o, n, (int32_t)by); }
extern void Marked_shortSpread_with_into_count_by_(const int32_t *, const int32_t *, int32_t *, size_t, int32_t);
static void c_shortSpread(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int32_t T; const T *xs = x, *ys = y; T *out = o; (void)ys; (void)by; size_t w = n / 3; for (size_t i = 0; !bad && i < w; i++) { T e = A(S(xs[i * 3], xs[i * 3 + 1]), xs[i * 3 + 2]); if (!bad) out[i * 2 + 1] = e; } }
static void w_shortSpread(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_shortSpread_with_into_count_by_(x, y, o, n, (int32_t)by); }
extern void Marked_shortWhereup_with_into_count_by_(const int32_t *, const int32_t *, int32_t *, size_t, int32_t);
static void c_shortWhereup(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int32_t T; const T *xs = x, *ys = y; T *out = o; (void)ys; (void)by; T left = 0, was = 0; for (size_t i = 1; !bad && i < n; i++) { T x = xs[i], v; if (ys[i] % 3 != 1) v = A(was, 1200); else v = x > left ? x : left; was = x; left = v; if (!bad) out[i] = v; } }
static void w_shortWhereup(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_shortWhereup_with_into_count_by_(x, y, o, n, (int32_t)by); }
extern void Marked_shortWheredown_with_into_count_by_(const int32_t *, const int32_t *, int32_t *, size_t, int32_t);
static void c_shortWheredown(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int32_t T; const T *xs = x, *ys = y; T *out = o; (void)ys; (void)by; T left = 0, was = 0; for (size_t i = 1; !bad && i < n; i++) { T x = xs[i], v; if (ys[i] % 3 != 1) v = S(was, 1200); else v = x > left ? x : left; was = x; left = v; if (!bad) out[i] = v; } }
static void w_shortWheredown(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_shortWheredown_with_into_count_by_(x, y, o, n, (int32_t)by); }
extern void Marked_shortWhereless_with_into_count_by_(const int32_t *, const int32_t *, int32_t *, size_t, int32_t);
static void c_shortWhereless(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int32_t T; const T *xs = x, *ys = y; T *out = o; (void)ys; (void)by; T left = 0, was = 0; for (size_t i = 1; !bad && i < n; i++) { T x = xs[i], v; if (ys[i] % 3 != 1) v = A(was, (0 - 1200)); else v = x > left ? x : left; was = x; left = v; if (!bad) out[i] = v; } }
static void w_shortWhereless(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_shortWhereless_with_into_count_by_(x, y, o, n, (int32_t)by); }
extern void Marked_shortBounds_with_into_count_by_(const int32_t *, const int32_t *, int32_t *, size_t, int32_t);
static void c_shortBounds(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int32_t T; const T *xs = x, *ys = y; T *out = o; (void)ys; (void)by; for (size_t i = 0; !bad && i < n; i++) { T e = S(M(xs[i], 3) / 2, 5); if (e < 0) e = 0; if (e > 255) e = 255; if (e >= ys[i]) e = ys[i]; if (!bad) out[i] = e; } }
static void w_shortBounds(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_shortBounds_with_into_count_by_(x, y, o, n, (int32_t)by); }
extern void Marked_shortRows_with_into_count_by_(const int32_t *, const int32_t *, int32_t *, size_t, int32_t);
static void c_shortRows(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int32_t T; const T *xs = x, *ys = y; T *out = o; (void)ys; (void)by; size_t wide = 5, w = n / wide, r = 0, c = 0; for (r = 0; !bad && r < w; r++) for (c = 0; !bad && c < wide; c++) { T e = A(xs[r * wide + c], ys[r * wide + c]); if (!bad) out[r * wide + c] = e; } if (!bad && n > 0) out[(r * 7 + c) % n] = 5; }
static void w_shortRows(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_shortRows_with_into_count_by_(x, y, o, n, (int32_t)by); }
extern void Marked_longRows_with_into_count_by_(const int64_t *, const int64_t *, int64_t *, size_t, int64_t);
static void c_longRows(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int64_t T; const T *xs = x, *ys = y; T *out = o; (void)ys; (void)by; size_t wide = (n % 7 + 1), w = n / wide, r = 0, c = 0; for (r = 0; !bad && r < w; r++) for (c = 0; !bad && c < wide; c++) { T e = A(xs[r * wide + c], ys[r * wide + c]); if (!bad) out[r * wide + c] = e; } if (!bad && n > 0) out[(r * 7 + c) % n] = 5; }
static void w_longRows(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_longRows_with_into_count_by_(x, y, o, n, (int64_t)by); }
extern void Marked_shortOthers_with_into_count_by_(const int32_t *, const int32_t *, int32_t *, size_t, int32_t);
static void c_shortOthers(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int32_t T; const T *xs = x, *ys = y; T *out = o; (void)ys; (void)by; if (n > 0) { T s = (T)by; for (size_t i = 0; !bad && i < n / 2; i++) s = A(s, S(xs[2 * i], xs[2 * i + 1])); if (!bad) out[0] = s; } }
static void w_shortOthers(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_shortOthers_with_into_count_by_(x, y, o, n, (int32_t)by); }
extern void Marked_shortTotal_with_into_count_by_(const int32_t *, const int32_t *, int32_t *, size_t, int32_t);
static void c_shortTotal(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int32_t T; const T *xs = x, *ys = y; T *out = o; (void)ys; (void)by; if (n > 0) { T s = (T)by; size_t w = n / 4; for (size_t r = 0; !bad && r < w * 4; r++) s = A(s, xs[r]); if (!bad) out[0] = s; } }
static void w_shortTotal(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_shortTotal_with_into_count_by_(x, y, o, n, (int32_t)by); }
extern void Marked_shortDown_with_into_count_by_(const int32_t *, const int32_t *, int32_t *, size_t, int32_t);
static void c_shortDown(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int32_t T; const T *xs = x, *ys = y; T *out = o; (void)ys; (void)by; if (n > 0) { T s = (T)by; for (size_t i = n; !bad && i > 0; i--) s = A(s, xs[i - 1]); if (!bad) out[0] = s; } }
static void w_shortDown(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_shortDown_with_into_count_by_(x, y, o, n, (int32_t)by); }
extern void Marked_shortDownfrom_with_into_count_by_(const int32_t *, const int32_t *, int32_t *, size_t, int32_t);
static void c_shortDownfrom(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int32_t T; const T *xs = x, *ys = y; T *out = o; (void)ys; (void)by; if (n > 0) { T s = (T)by; for (size_t i = n; !bad && i > 0; i--) s = A(s, xs[i - 1]); if (!bad) out[0] = s; } }
static void w_shortDownfrom(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_shortDownfrom_with_into_count_by_(x, y, o, n, (int32_t)by); }
extern void Marked_shortUp_with_into_count_by_(const int32_t *, const int32_t *, int32_t *, size_t, int32_t);
static void c_shortUp(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef int32_t T; const T *xs = x, *ys = y; T *out = o; (void)ys; (void)by; if (n > 0) { T s = (T)by; for (size_t i = 0; !bad && i < n; i++) s = A(s, xs[i]); if (!bad) out[0] = s; } }
static void w_shortUp(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_shortUp_with_into_count_by_(x, y, o, n, (int32_t)by); }
extern void Marked_plainUp_with_into_count_by_(const uint32_t *, const uint32_t *, uint32_t *, size_t, uint32_t);
static void c_plainUp(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef uint32_t T; const T *xs = x, *ys = y; T *out = o; (void)ys; (void)by; if (n > 0) { T s = (T)by; for (size_t i = 0; !bad && i < n; i++) s = A(s, xs[i]); if (!bad) out[0] = s; } }
static void w_plainUp(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_plainUp_with_into_count_by_(x, y, o, n, (uint32_t)by); }
extern void Marked_plainDown_with_into_count_by_(const uint32_t *, const uint32_t *, uint32_t *, size_t, uint32_t);
static void c_plainDown(const void *x, const void *y, void *o, size_t n, uint64_t by) { typedef uint32_t T; const T *xs = x, *ys = y; T *out = o; (void)ys; (void)by; if (n > 0) { T s = (T)by; for (size_t i = n; !bad && i > 0; i--) s = A(s, xs[i - 1]); if (!bad) out[0] = s; } }
static void w_plainDown(const void *x, const void *y, void *o, size_t n, uint64_t by) { Marked_plainDown_with_into_count_by_(x, y, o, n, (uint32_t)by); }
typedef void loop(const void *, const void *, void *, size_t, uint64_t);
int main(void)
{
    static const struct { loop *c, *w; int size, sign; } all[] = {{c_longAdd, w_longAdd, 8, 1}, {c_longSub, w_longSub, 8, 1}, {c_longNeg, w_longNeg, 8, 1}, {c_longThree, w_longThree, 8, 1}, {c_longFive, w_longFive, 8, 1}, {c_longBeside, w_longBeside, 8, 1}, {c_longWith, w_longWith, 8, 1}, {c_plainAdd, w_plainAdd, 4, 0}, {c_plainSub, w_plainSub, 4, 0}, {c_plainThree, w_plainThree, 4, 0}, {c_plainWith, w_plainWith, 4, 0}, {c_shortAdd, w_shortAdd, 4, 1}, {c_shortNeg, w_shortNeg, 4, 1}, {c_shortBeside, w_shortBeside, 4, 1}, {c_longColumns, w_longColumns, 8, 1}, {c_longAfter, w_longAfter, 8, 1}, {c_longWindow, w_longWindow, 8, 1}, {c_plainColumns, w_plainColumns, 4, 0}, {c_shortColumns, w_shortColumns, 4, 1}, {c_shortMany, w_shortMany, 4, 1}, {c_shortWindow, w_shortWindow, 4, 1}, {c_shortWide, w_shortWide, 4, 1}, {c_shortAfter, w_shortAfter, 4, 1}, {c_shortThree, w_shortThree, 4, 1}, {c_longFour, w_longFour, 8, 1}, {c_plainTwo, w_plainTwo, 4, 0}, {c_shortMixed, w_shortMixed, 4, 1}, {c_longMixed, w_longMixed, 8, 1}, {c_shortSome, w_shortSome, 4, 1}, {c_shortSpread, w_shortSpread, 4, 1}, {c_shortWhereup, w_shortWhereup, 4, 1}, {c_shortWheredown, w_shortWheredown, 4, 1}, {c_shortWhereless, w_shortWhereless, 4, 1}, {c_shortBounds, w_shortBounds, 4, 1}, {c_shortRows, w_shortRows, 4, 1}, {c_longRows, w_longRows, 8, 1}, {c_shortOthers, w_shortOthers, 4, 1}, {c_shortTotal, w_shortTotal, 4, 1}, {c_shortDown, w_shortDown, 4, 1}, {c_shortDownfrom, w_shortDownfrom, 4, 1}, {c_shortUp, w_shortUp, 4, 1}, {c_plainUp, w_plainUp, 4, 0}, {c_plainDown, w_plainDown, 4, 0}};
    enum { KINDS = 43, SUMS = KINDS - 7, ROOM = 3000 };
    static uint64_t was[ROOM], a[ROOM], b[ROOM];
    int wrong = 0, enough = 1, fit[KINDS] = {0}, not[KINDS] = {0};
    for (int r = 0; r < 60000; r++) {
        int k = r % KINDS, size = all[k].size;
        uint64_t top = size == 8 ? INT64_MAX : all[k].sign ? INT32_MAX : UINT32_MAX;
        // around where the mark is used first, and around whole turns
        size_t n = any() % 3 ? 100 + any() % 220 : any() % 900;
        for (size_t i = 0; i < ROOM; i++) {
            uint64_t v = any() % 1000;
            // of numbers without a sign the first are larger, so that a difference may fit
            if (!all[k].sign) v += i < 1000 ? 100000 : 0; else if (any() % 2) v = -v;
            if (size == 8) was[i] = v; else ((uint32_t *)was)[i] = (uint32_t)v;
        }
        // x, y and where it goes: apart, the same, or one that lies in another
        size_t x = any() % 4, y = 1000 + any() % 4, o = any() % 3 ? 2000 + any() % 4 : any() % 2 ? x : any() % 2 ? y : x + (any() % 2 ? any() % 40 : n ? any() % n : 0);
        if (any() % 2) {
            size_t at = (any() % 2 ? x : y) + (n ? any() % n : 0);
            uint64_t v = (any() % 3 ? top : top >> (1 + any() % 2)) - any() % 1200;
            if (all[k].sign && any() % 2) v = -v;
            if (!all[k].sign && any() % 2) v = any() % 3;
            // the least of all is the one that has no other sign
            if (all[k].sign && any() % 4 == 0) v = top + 1;
            if (size == 8) was[at] = v; else ((uint32_t *)was)[at] = (uint32_t)v;
        }
        uint64_t by = any() % 500;
        // these only read, and store one number at the end: then there is room for longer ones
        if (k >= SUMS) { n = any() % 3 ? n * 3 : n; o = ROOM - 1; if (any() % 4 == 0) by = top - any() % 300000; }
        memcpy(a, was, sizeof a); memcpy(b, was, sizeof b);
        char *p = (char *)a, *q = (char *)b;
        bad = 0;
        all[k].c(p + x * size, p + y * size, p + o * size, n, by);
        if (bad) {
            if (++not[k] <= 60 && !STOPS(all[k].w(q + x * size, q + y * size, q + o * size, n, by))) { wrong++; printf("kind %d, %zu: does not stop\n", k, n); }
        } else {
            fit[k]++;
            all[k].w(q + x * size, q + y * size, q + o * size, n, by);
            if (memcmp(a, b, sizeof a)) { wrong++; printf("kind %d, %zu of x %zu y %zu o %zu: not the same\n", k, n, x, y, o); }
        }
    }
    for (int k = 0; k < KINDS; k++) if (fit[k] < 100 || not[k] < 20) { enough = 0; fprintf(stderr, "kind %d: %d fit and %d not\n", k, fit[k], not[k]); }
    printf("%d wrong, %s\n", wrong, enough ? "enough of both" : "too few");
    return wrong != 0;
}
