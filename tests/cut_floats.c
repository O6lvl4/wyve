// The conversions of cut_floats.wyv as they are, right where a number just fits and just does not, and of what is no number.
#include <math.h>
#include <signal.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <sys/wait.h>
#include <unistd.h>
static uint64_t seed = 88172645463325252u;
static uint32_t any(void) { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return (uint32_t)(seed >> 16); }
// so that no system keeps a record of each crash
static void stopped(int how) { (void)how; _exit(3); }
#define STOPS(call) ({ fflush(stdout); pid_t p = fork(); if (p == 0) { signal(SIGTRAP, stopped); signal(SIGILL, stopped); call; _exit(0); } int how; waitpid(p, &how, 0); WIFEXITED(how) && WEXITSTATUS(how) == 3; })
static int wrong, fits[10], stops[10];
extern void Cut_doubleToInt_into_count_(const double *, int32_t *, size_t);
static void test_doubleToInt(void)
{
    static double xs[300];
    static int32_t to[300];
    const double low = -2147483648.0, high = 2147483648.0, near[] = {low, nextafter(low, -INFINITY), nextafter(low, INFINITY), low - (double).5, low - 1, high, nextafter(high, 0), high - 1, high + 1, NAN, INFINITY, -INFINITY, -(double).99, -1, -(double)0.0};
    for (int r = 0; r < 3000; r++) {
        size_t n = any() % (any() % 2 ? 80 : 300), bad = 0;
        for (size_t i = 0; i < n; i++) xs[i] = low / 2 + (high / 2 - low / 2) * ((double)(any() % 1000) / 1000);
        if (n > 0 && any() % 2) xs[any() % n] = near[any() % (sizeof near / sizeof *near)];
        for (size_t i = 0; i < n; i++) { const double x = xs[i]; bad += !(trunc(x) >= -2147483648.0 && x < 2147483648.0); }
        if (!bad) {
            fits[0]++;
            Cut_doubleToInt_into_count_(xs, to, n);
            for (size_t i = 0; i < n; i++) wrong += to[i] != (int32_t)xs[i];
        } else if (stops[0] < 100) { stops[0]++; wrong += !STOPS(Cut_doubleToInt_into_count_(xs, to, n)); }
    }
}
extern void Cut_doubleToLong_into_count_(const double *, int64_t *, size_t);
static void test_doubleToLong(void)
{
    static double xs[300];
    static int64_t to[300];
    const double low = -9223372036854775808.0, high = 9223372036854775808.0, near[] = {low, nextafter(low, -INFINITY), nextafter(low, INFINITY), low - (double).5, low - 1, high, nextafter(high, 0), high - 1, high + 1, NAN, INFINITY, -INFINITY, -(double).99, -1, -(double)0.0};
    for (int r = 0; r < 3000; r++) {
        size_t n = any() % (any() % 2 ? 80 : 300), bad = 0;
        for (size_t i = 0; i < n; i++) xs[i] = low / 2 + (high / 2 - low / 2) * ((double)(any() % 1000) / 1000);
        if (n > 0 && any() % 2) xs[any() % n] = near[any() % (sizeof near / sizeof *near)];
        for (size_t i = 0; i < n; i++) { const double x = xs[i]; bad += !(trunc(x) >= -9223372036854775808.0 && x < 9223372036854775808.0); }
        if (!bad) {
            fits[1]++;
            Cut_doubleToLong_into_count_(xs, to, n);
            for (size_t i = 0; i < n; i++) wrong += to[i] != (int64_t)xs[i];
        } else if (stops[1] < 100) { stops[1]++; wrong += !STOPS(Cut_doubleToLong_into_count_(xs, to, n)); }
    }
}
extern void Cut_doubleToPlain_into_count_(const double *, uint32_t *, size_t);
static void test_doubleToPlain(void)
{
    static double xs[300];
    static uint32_t to[300];
    const double low = 0.0, high = 4294967296.0, near[] = {low, nextafter(low, -INFINITY), nextafter(low, INFINITY), low - (double).5, low - 1, high, nextafter(high, 0), high - 1, high + 1, NAN, INFINITY, -INFINITY, -(double).99, -1, -(double)0.0};
    for (int r = 0; r < 3000; r++) {
        size_t n = any() % (any() % 2 ? 80 : 300), bad = 0;
        for (size_t i = 0; i < n; i++) xs[i] = low / 2 + (high / 2 - low / 2) * ((double)(any() % 1000) / 1000);
        if (n > 0 && any() % 2) xs[any() % n] = near[any() % (sizeof near / sizeof *near)];
        for (size_t i = 0; i < n; i++) { const double x = xs[i]; bad += !(trunc(x) >= 0.0 && x < 4294967296.0); }
        if (!bad) {
            fits[2]++;
            Cut_doubleToPlain_into_count_(xs, to, n);
            for (size_t i = 0; i < n; i++) wrong += to[i] != (uint32_t)xs[i];
        } else if (stops[2] < 100) { stops[2]++; wrong += !STOPS(Cut_doubleToPlain_into_count_(xs, to, n)); }
    }
}
extern void Cut_doubleToByte_into_count_(const double *, uint8_t *, size_t);
static void test_doubleToByte(void)
{
    static double xs[300];
    static uint8_t to[300];
    const double low = 0.0, high = 256.0, near[] = {low, nextafter(low, -INFINITY), nextafter(low, INFINITY), low - (double).5, low - 1, high, nextafter(high, 0), high - 1, high + 1, NAN, INFINITY, -INFINITY, -(double).99, -1, -(double)0.0};
    for (int r = 0; r < 3000; r++) {
        size_t n = any() % (any() % 2 ? 80 : 300), bad = 0;
        for (size_t i = 0; i < n; i++) xs[i] = low / 2 + (high / 2 - low / 2) * ((double)(any() % 1000) / 1000);
        if (n > 0 && any() % 2) xs[any() % n] = near[any() % (sizeof near / sizeof *near)];
        for (size_t i = 0; i < n; i++) { const double x = xs[i]; bad += !(trunc(x) >= 0.0 && x < 256.0); }
        if (!bad) {
            fits[3]++;
            Cut_doubleToByte_into_count_(xs, to, n);
            for (size_t i = 0; i < n; i++) wrong += to[i] != (uint8_t)xs[i];
        } else if (stops[3] < 100) { stops[3]++; wrong += !STOPS(Cut_doubleToByte_into_count_(xs, to, n)); }
    }
}
extern void Cut_doubleToWord_into_count_(const double *, uint64_t *, size_t);
static void test_doubleToWord(void)
{
    static double xs[300];
    static uint64_t to[300];
    const double low = 0.0, high = 18446744073709551616.0, near[] = {low, nextafter(low, -INFINITY), nextafter(low, INFINITY), low - (double).5, low - 1, high, nextafter(high, 0), high - 1, high + 1, NAN, INFINITY, -INFINITY, -(double).99, -1, -(double)0.0};
    for (int r = 0; r < 3000; r++) {
        size_t n = any() % (any() % 2 ? 80 : 300), bad = 0;
        for (size_t i = 0; i < n; i++) xs[i] = low / 2 + (high / 2 - low / 2) * ((double)(any() % 1000) / 1000);
        if (n > 0 && any() % 2) xs[any() % n] = near[any() % (sizeof near / sizeof *near)];
        for (size_t i = 0; i < n; i++) { const double x = xs[i]; bad += !(trunc(x) >= 0.0 && x < 18446744073709551616.0); }
        if (!bad) {
            fits[4]++;
            Cut_doubleToWord_into_count_(xs, to, n);
            for (size_t i = 0; i < n; i++) wrong += to[i] != (uint64_t)xs[i];
        } else if (stops[4] < 100) { stops[4]++; wrong += !STOPS(Cut_doubleToWord_into_count_(xs, to, n)); }
    }
}
extern void Cut_floatToInt_into_count_(const float *, int32_t *, size_t);
static void test_floatToInt(void)
{
    static float xs[300];
    static int32_t to[300];
    const float low = -2147483648.0, high = 2147483648.0, near[] = {low, nextafterf(low, -INFINITY), nextafterf(low, INFINITY), low - (float).5, low - 1, high, nextafterf(high, 0), high - 1, high + 1, NAN, INFINITY, -INFINITY, -(float).99, -1, -(float)0.0};
    for (int r = 0; r < 3000; r++) {
        size_t n = any() % (any() % 2 ? 80 : 300), bad = 0;
        for (size_t i = 0; i < n; i++) xs[i] = low / 2 + (high / 2 - low / 2) * ((float)(any() % 1000) / 1000);
        if (n > 0 && any() % 2) xs[any() % n] = near[any() % (sizeof near / sizeof *near)];
        for (size_t i = 0; i < n; i++) { const double x = xs[i]; bad += !(trunc(x) >= -2147483648.0 && x < 2147483648.0); }
        if (!bad) {
            fits[5]++;
            Cut_floatToInt_into_count_(xs, to, n);
            for (size_t i = 0; i < n; i++) wrong += to[i] != (int32_t)xs[i];
        } else if (stops[5] < 100) { stops[5]++; wrong += !STOPS(Cut_floatToInt_into_count_(xs, to, n)); }
    }
}
extern void Cut_floatToLong_into_count_(const float *, int64_t *, size_t);
static void test_floatToLong(void)
{
    static float xs[300];
    static int64_t to[300];
    const float low = -9223372036854775808.0, high = 9223372036854775808.0, near[] = {low, nextafterf(low, -INFINITY), nextafterf(low, INFINITY), low - (float).5, low - 1, high, nextafterf(high, 0), high - 1, high + 1, NAN, INFINITY, -INFINITY, -(float).99, -1, -(float)0.0};
    for (int r = 0; r < 3000; r++) {
        size_t n = any() % (any() % 2 ? 80 : 300), bad = 0;
        for (size_t i = 0; i < n; i++) xs[i] = low / 2 + (high / 2 - low / 2) * ((float)(any() % 1000) / 1000);
        if (n > 0 && any() % 2) xs[any() % n] = near[any() % (sizeof near / sizeof *near)];
        for (size_t i = 0; i < n; i++) { const double x = xs[i]; bad += !(trunc(x) >= -9223372036854775808.0 && x < 9223372036854775808.0); }
        if (!bad) {
            fits[6]++;
            Cut_floatToLong_into_count_(xs, to, n);
            for (size_t i = 0; i < n; i++) wrong += to[i] != (int64_t)xs[i];
        } else if (stops[6] < 100) { stops[6]++; wrong += !STOPS(Cut_floatToLong_into_count_(xs, to, n)); }
    }
}
extern void Cut_floatToPlain_into_count_(const float *, uint32_t *, size_t);
static void test_floatToPlain(void)
{
    static float xs[300];
    static uint32_t to[300];
    const float low = 0.0, high = 4294967296.0, near[] = {low, nextafterf(low, -INFINITY), nextafterf(low, INFINITY), low - (float).5, low - 1, high, nextafterf(high, 0), high - 1, high + 1, NAN, INFINITY, -INFINITY, -(float).99, -1, -(float)0.0};
    for (int r = 0; r < 3000; r++) {
        size_t n = any() % (any() % 2 ? 80 : 300), bad = 0;
        for (size_t i = 0; i < n; i++) xs[i] = low / 2 + (high / 2 - low / 2) * ((float)(any() % 1000) / 1000);
        if (n > 0 && any() % 2) xs[any() % n] = near[any() % (sizeof near / sizeof *near)];
        for (size_t i = 0; i < n; i++) { const double x = xs[i]; bad += !(trunc(x) >= 0.0 && x < 4294967296.0); }
        if (!bad) {
            fits[7]++;
            Cut_floatToPlain_into_count_(xs, to, n);
            for (size_t i = 0; i < n; i++) wrong += to[i] != (uint32_t)xs[i];
        } else if (stops[7] < 100) { stops[7]++; wrong += !STOPS(Cut_floatToPlain_into_count_(xs, to, n)); }
    }
}
extern void Cut_floatToByte_into_count_(const float *, uint8_t *, size_t);
static void test_floatToByte(void)
{
    static float xs[300];
    static uint8_t to[300];
    const float low = 0.0, high = 256.0, near[] = {low, nextafterf(low, -INFINITY), nextafterf(low, INFINITY), low - (float).5, low - 1, high, nextafterf(high, 0), high - 1, high + 1, NAN, INFINITY, -INFINITY, -(float).99, -1, -(float)0.0};
    for (int r = 0; r < 3000; r++) {
        size_t n = any() % (any() % 2 ? 80 : 300), bad = 0;
        for (size_t i = 0; i < n; i++) xs[i] = low / 2 + (high / 2 - low / 2) * ((float)(any() % 1000) / 1000);
        if (n > 0 && any() % 2) xs[any() % n] = near[any() % (sizeof near / sizeof *near)];
        for (size_t i = 0; i < n; i++) { const double x = xs[i]; bad += !(trunc(x) >= 0.0 && x < 256.0); }
        if (!bad) {
            fits[8]++;
            Cut_floatToByte_into_count_(xs, to, n);
            for (size_t i = 0; i < n; i++) wrong += to[i] != (uint8_t)xs[i];
        } else if (stops[8] < 100) { stops[8]++; wrong += !STOPS(Cut_floatToByte_into_count_(xs, to, n)); }
    }
}
extern void Cut_floatToWord_into_count_(const float *, uint64_t *, size_t);
static void test_floatToWord(void)
{
    static float xs[300];
    static uint64_t to[300];
    const float low = 0.0, high = 18446744073709551616.0, near[] = {low, nextafterf(low, -INFINITY), nextafterf(low, INFINITY), low - (float).5, low - 1, high, nextafterf(high, 0), high - 1, high + 1, NAN, INFINITY, -INFINITY, -(float).99, -1, -(float)0.0};
    for (int r = 0; r < 3000; r++) {
        size_t n = any() % (any() % 2 ? 80 : 300), bad = 0;
        for (size_t i = 0; i < n; i++) xs[i] = low / 2 + (high / 2 - low / 2) * ((float)(any() % 1000) / 1000);
        if (n > 0 && any() % 2) xs[any() % n] = near[any() % (sizeof near / sizeof *near)];
        for (size_t i = 0; i < n; i++) { const double x = xs[i]; bad += !(trunc(x) >= 0.0 && x < 18446744073709551616.0); }
        if (!bad) {
            fits[9]++;
            Cut_floatToWord_into_count_(xs, to, n);
            for (size_t i = 0; i < n; i++) wrong += to[i] != (uint64_t)xs[i];
        } else if (stops[9] < 100) { stops[9]++; wrong += !STOPS(Cut_floatToWord_into_count_(xs, to, n)); }
    }
}
int main(void)
{
    test_doubleToInt();
    test_doubleToLong();
    test_doubleToPlain();
    test_doubleToByte();
    test_doubleToWord();
    test_floatToInt();
    test_floatToLong();
    test_floatToPlain();
    test_floatToByte();
    test_floatToWord();
    int enough = 1;
    for (int k = 0; k < 10; k++) enough = enough && fits[k] > 500 && stops[k] >= 100;
    if (!enough) for (int k = 0; k < 10; k++) fprintf(stderr, "%d: %d %d\n", k, fits[k], stops[k]);
    printf("%d wrong, %s\n", wrong, enough ? "enough of both" : "too few");
    return wrong != 0;
}
