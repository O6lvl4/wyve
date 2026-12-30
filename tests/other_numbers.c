// The loops of other_numbers.wyv as they are. `bad` says that something on the way does not fit, and then Wyve has to stop.
#include <signal.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/wait.h>
#include <unistd.h>
static int bad;
static uint64_t seed = 88172645463325252u;
static uint32_t any(void) { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return (uint32_t)(seed >> 16); }
// so that no system keeps a record of each crash
static void stopped(int how) { (void)how; _exit(3); }
#define STOPS(call) ({ fflush(stdout); pid_t p = fork(); if (p == 0) { signal(SIGTRAP, stopped); signal(SIGILL, stopped); call; _exit(0); } int how; waitpid(p, &how, 0); WIFEXITED(how) && WEXITSTATUS(how) == 3; })
#define A(s, e) do { if (__builtin_add_overflow(s, e, &s)) { bad = 1; return s; } } while (0)
#define O(op, a, b) ({ T r; if (__builtin_##op##_overflow((T)(a), (T)(b), &r)) bad = 1; r; })
#define T int64_t
extern T OtherNumbers_longSum_with_count_from_(const T *, const T *, size_t, T);
static T c_longSum(const T *x, const T *y, size_t n, T s) { T most = 0; for (size_t i = 0; i < n; i++) { A(s, x[i]); if (x[i] > most) most = x[i]; } return s; }
extern T OtherNumbers_longSome_with_count_from_(const T *, const T *, size_t, T);
static T c_longSome(const T *x, const T *y, size_t n, T s) { T most = 0; for (size_t i = 0; i < n; i++) { if (x[i] > y[i]) A(s, x[i]); if (x[i] > most) most = x[i]; } return s; }
extern T OtherNumbers_longCount_with_count_from_(const T *, const T *, size_t, T);
static T c_longCount(const T *x, const T *y, size_t n, T s) { T most = 0; for (size_t i = 0; i < n; i++) { if (x[i] == y[i]) A(s, 5); if (x[i] > most) most = x[i]; } return s; }
extern T OtherNumbers_longBoth_with_count_from_(const T *, const T *, size_t, T);
static T c_longBoth(const T *x, const T *y, size_t n, T s) { T most = 0; for (size_t i = 0; i < n; i++) { A(s, x[i]); if (x[i] > most) most = x[i]; } return s > 5 ? s : s + (most > 9 ? 1 : 0); }
extern void OtherNumbers_longAdd_with_into_count_(const T *, const T *, T *, size_t);
static void c_longAdd(const T *x, const T *y, T *o, size_t n) { for (size_t i = 0; i < n && !bad; i++) o[i] = O(add, x[i], y[i]); }
extern void OtherNumbers_longTake_with_into_count_(const T *, const T *, T *, size_t);
static void c_longTake(const T *x, const T *y, T *o, size_t n) { for (size_t i = 0; i < n && !bad; i++) o[i] = O(sub, x[i], y[i]); }
extern void OtherNumbers_longThree_with_into_count_(const T *, const T *, T *, size_t);
static void c_longThree(const T *x, const T *y, T *o, size_t n) { for (size_t i = 0; i < n && !bad; i++) o[i] = ({ T t = O(add, x[i], y[i]); O(sub, t, 7); }); }
extern void OtherNumbers_longFrom_with_into_count_(const T *, const T *, T *, size_t);
static void c_longFrom(const T *x, const T *y, T *o, size_t n) { for (size_t i = 0; i < n && !bad; i++) o[i] = O(sub, 100, x[i]); }
static int test_long(int *wrong)
{
    T (*c[])(const T *, const T *, size_t, T) = {c_longSum, c_longSome, c_longCount, c_longBoth};
    T (*w[])(const T *, const T *, size_t, T) = {OtherNumbers_longSum_with_count_from_, OtherNumbers_longSome_with_count_from_, OtherNumbers_longCount_with_count_from_, OtherNumbers_longBoth_with_count_from_};
    void (*cv[])(const T *, const T *, T *, size_t) = {c_longAdd, c_longTake, c_longThree, c_longFrom};
    void (*wv[])(const T *, const T *, T *, size_t) = {OtherNumbers_longAdd_with_into_count_, OtherNumbers_longTake_with_into_count_, OtherNumbers_longThree_with_into_count_, OtherNumbers_longFrom_with_into_count_};
    const int bits = sizeof(T) * 8, is_signed = (T)-1 < 0;
    const T top = is_signed ? (T)(((uint64_t)1 << (bits - 1)) - 1) : (T)-1, low = is_signed ? (T)-top - 1 : 0;
    static T x[4000], y[4000], a[4000], z[4000];
    int fit[8] = {0}, not[8] = {0};
    for (int r = 0; r < 48000; r++) {
        size_t n = any() % (r % 16 < 13 ? 90 : 3000);
        int k = r % 8, kind = any() % 6;
        for (size_t i = 0; i < n; i++) {
            uint64_t e = (uint64_t)any() << 32 | any();
            x[i] = kind == 0 ? (T)e : kind == 1 ? (T)(e % 1000) : kind == 2 ? (T)(e >> (64 - bits + e % (bits - 1))) : kind == 3 ? (T)(e % 1000) - (is_signed ? 500 : 0) : kind == 4 ? (T)(e % 200 ? e % 9 + 7 : e) : (T)((T)1 << (e % (bits - 1)));
            e = (uint64_t)any() << 32 | any();
            y[i] = any() % 4 == 0 ? x[i] : kind == 0 ? (T)e : (T)(e % 8);
            if (kind == 3 && any() % 2) y[i] = x[i];
        }
        if (n > 0 && r % 5 == 0) x[any() % n] = any() % 2 ? top - any() % 3 : low + any() % 3;
        bad = 0;
        if (k < 4) {
            T from[] = {0, 0, top / 2, top - 100, low, low / 2}, start = from[any() % 6];
            T s = c[k](x, y, n, start);
            if (!bad) { fit[k]++; *wrong += w[k](x, y, n, start) != s; }
            else if (not[k] < 40) { not[k]++; *wrong += !STOPS({ volatile T v = w[k](x, y, n, start); (void)v; }); }
            continue;
        }
        // into another array, or into the first
        int same = any() % 2;
        cv[k - 4](x, y, a, n);
        if (bad) { if (not[k] < 40) { not[k]++; *wrong += !STOPS(wv[k - 4](x, y, z, n)); } continue; }
        fit[k]++;
        T *into = same ? x : z, after = into[n];
        wv[k - 4](x, y, into, n);
        *wrong += into[n] != after;
        for (size_t i = 0; i < n; i++) *wrong += into[i] != a[i];
    }
    int enough = 1;
    for (int k = 0; k < 8; k++) enough = enough && fit[k] > 200 && not[k] >= 20;
    if (!enough) for (int k = 0; k < 8; k++) fprintf(stderr, "long %d: %d %d\n", k, fit[k], not[k]);
    return enough;
}
#undef T
#define T uint32_t
extern T OtherNumbers_plainSum_with_count_from_(const T *, const T *, size_t, T);
static T c_plainSum(const T *x, const T *y, size_t n, T s) { T most = 0; for (size_t i = 0; i < n; i++) { A(s, x[i]); if (x[i] > most) most = x[i]; } return s; }
extern T OtherNumbers_plainSome_with_count_from_(const T *, const T *, size_t, T);
static T c_plainSome(const T *x, const T *y, size_t n, T s) { T most = 0; for (size_t i = 0; i < n; i++) { if (x[i] > y[i]) A(s, x[i]); if (x[i] > most) most = x[i]; } return s; }
extern T OtherNumbers_plainCount_with_count_from_(const T *, const T *, size_t, T);
static T c_plainCount(const T *x, const T *y, size_t n, T s) { T most = 0; for (size_t i = 0; i < n; i++) { if (x[i] == y[i]) A(s, 5); if (x[i] > most) most = x[i]; } return s; }
extern T OtherNumbers_plainBoth_with_count_from_(const T *, const T *, size_t, T);
static T c_plainBoth(const T *x, const T *y, size_t n, T s) { T most = 0; for (size_t i = 0; i < n; i++) { A(s, x[i]); if (x[i] > most) most = x[i]; } return s > 5 ? s : s + (most > 9 ? 1 : 0); }
extern void OtherNumbers_plainAdd_with_into_count_(const T *, const T *, T *, size_t);
static void c_plainAdd(const T *x, const T *y, T *o, size_t n) { for (size_t i = 0; i < n && !bad; i++) o[i] = O(add, x[i], y[i]); }
extern void OtherNumbers_plainTake_with_into_count_(const T *, const T *, T *, size_t);
static void c_plainTake(const T *x, const T *y, T *o, size_t n) { for (size_t i = 0; i < n && !bad; i++) o[i] = O(sub, x[i], y[i]); }
extern void OtherNumbers_plainThree_with_into_count_(const T *, const T *, T *, size_t);
static void c_plainThree(const T *x, const T *y, T *o, size_t n) { for (size_t i = 0; i < n && !bad; i++) o[i] = ({ T t = O(add, x[i], y[i]); O(sub, t, 7); }); }
extern void OtherNumbers_plainFrom_with_into_count_(const T *, const T *, T *, size_t);
static void c_plainFrom(const T *x, const T *y, T *o, size_t n) { for (size_t i = 0; i < n && !bad; i++) o[i] = O(sub, 100, x[i]); }
static int test_plain(int *wrong)
{
    T (*c[])(const T *, const T *, size_t, T) = {c_plainSum, c_plainSome, c_plainCount, c_plainBoth};
    T (*w[])(const T *, const T *, size_t, T) = {OtherNumbers_plainSum_with_count_from_, OtherNumbers_plainSome_with_count_from_, OtherNumbers_plainCount_with_count_from_, OtherNumbers_plainBoth_with_count_from_};
    void (*cv[])(const T *, const T *, T *, size_t) = {c_plainAdd, c_plainTake, c_plainThree, c_plainFrom};
    void (*wv[])(const T *, const T *, T *, size_t) = {OtherNumbers_plainAdd_with_into_count_, OtherNumbers_plainTake_with_into_count_, OtherNumbers_plainThree_with_into_count_, OtherNumbers_plainFrom_with_into_count_};
    const int bits = sizeof(T) * 8, is_signed = (T)-1 < 0;
    const T top = is_signed ? (T)(((uint64_t)1 << (bits - 1)) - 1) : (T)-1, low = is_signed ? (T)-top - 1 : 0;
    static T x[4000], y[4000], a[4000], z[4000];
    int fit[8] = {0}, not[8] = {0};
    for (int r = 0; r < 48000; r++) {
        size_t n = any() % (r % 16 < 13 ? 90 : 3000);
        int k = r % 8, kind = any() % 6;
        for (size_t i = 0; i < n; i++) {
            uint64_t e = (uint64_t)any() << 32 | any();
            x[i] = kind == 0 ? (T)e : kind == 1 ? (T)(e % 1000) : kind == 2 ? (T)(e >> (64 - bits + e % (bits - 1))) : kind == 3 ? (T)(e % 1000) - (is_signed ? 500 : 0) : kind == 4 ? (T)(e % 200 ? e % 9 + 7 : e) : (T)((T)1 << (e % (bits - 1)));
            e = (uint64_t)any() << 32 | any();
            y[i] = any() % 4 == 0 ? x[i] : kind == 0 ? (T)e : (T)(e % 8);
            if (kind == 3 && any() % 2) y[i] = x[i];
        }
        if (n > 0 && r % 5 == 0) x[any() % n] = any() % 2 ? top - any() % 3 : low + any() % 3;
        bad = 0;
        if (k < 4) {
            T from[] = {0, 0, top / 2, top - 100, low, low / 2}, start = from[any() % 6];
            T s = c[k](x, y, n, start);
            if (!bad) { fit[k]++; *wrong += w[k](x, y, n, start) != s; }
            else if (not[k] < 40) { not[k]++; *wrong += !STOPS({ volatile T v = w[k](x, y, n, start); (void)v; }); }
            continue;
        }
        // into another array, or into the first
        int same = any() % 2;
        cv[k - 4](x, y, a, n);
        if (bad) { if (not[k] < 40) { not[k]++; *wrong += !STOPS(wv[k - 4](x, y, z, n)); } continue; }
        fit[k]++;
        T *into = same ? x : z, after = into[n];
        wv[k - 4](x, y, into, n);
        *wrong += into[n] != after;
        for (size_t i = 0; i < n; i++) *wrong += into[i] != a[i];
    }
    int enough = 1;
    for (int k = 0; k < 8; k++) enough = enough && fit[k] > 200 && not[k] >= 20;
    if (!enough) for (int k = 0; k < 8; k++) fprintf(stderr, "plain %d: %d %d\n", k, fit[k], not[k]);
    return enough;
}
#undef T
#define T uint64_t
extern T OtherNumbers_wordSum_with_count_from_(const T *, const T *, size_t, T);
static T c_wordSum(const T *x, const T *y, size_t n, T s) { T most = 0; for (size_t i = 0; i < n; i++) { A(s, x[i]); if (x[i] > most) most = x[i]; } return s; }
extern T OtherNumbers_wordSome_with_count_from_(const T *, const T *, size_t, T);
static T c_wordSome(const T *x, const T *y, size_t n, T s) { T most = 0; for (size_t i = 0; i < n; i++) { if (x[i] > y[i]) A(s, x[i]); if (x[i] > most) most = x[i]; } return s; }
extern T OtherNumbers_wordCount_with_count_from_(const T *, const T *, size_t, T);
static T c_wordCount(const T *x, const T *y, size_t n, T s) { T most = 0; for (size_t i = 0; i < n; i++) { if (x[i] == y[i]) A(s, 5); if (x[i] > most) most = x[i]; } return s; }
extern T OtherNumbers_wordBoth_with_count_from_(const T *, const T *, size_t, T);
static T c_wordBoth(const T *x, const T *y, size_t n, T s) { T most = 0; for (size_t i = 0; i < n; i++) { A(s, x[i]); if (x[i] > most) most = x[i]; } return s > 5 ? s : s + (most > 9 ? 1 : 0); }
extern void OtherNumbers_wordAdd_with_into_count_(const T *, const T *, T *, size_t);
static void c_wordAdd(const T *x, const T *y, T *o, size_t n) { for (size_t i = 0; i < n && !bad; i++) o[i] = O(add, x[i], y[i]); }
extern void OtherNumbers_wordTake_with_into_count_(const T *, const T *, T *, size_t);
static void c_wordTake(const T *x, const T *y, T *o, size_t n) { for (size_t i = 0; i < n && !bad; i++) o[i] = O(sub, x[i], y[i]); }
extern void OtherNumbers_wordThree_with_into_count_(const T *, const T *, T *, size_t);
static void c_wordThree(const T *x, const T *y, T *o, size_t n) { for (size_t i = 0; i < n && !bad; i++) o[i] = ({ T t = O(add, x[i], y[i]); O(sub, t, 7); }); }
extern void OtherNumbers_wordFrom_with_into_count_(const T *, const T *, T *, size_t);
static void c_wordFrom(const T *x, const T *y, T *o, size_t n) { for (size_t i = 0; i < n && !bad; i++) o[i] = O(sub, 100, x[i]); }
static int test_word(int *wrong)
{
    T (*c[])(const T *, const T *, size_t, T) = {c_wordSum, c_wordSome, c_wordCount, c_wordBoth};
    T (*w[])(const T *, const T *, size_t, T) = {OtherNumbers_wordSum_with_count_from_, OtherNumbers_wordSome_with_count_from_, OtherNumbers_wordCount_with_count_from_, OtherNumbers_wordBoth_with_count_from_};
    void (*cv[])(const T *, const T *, T *, size_t) = {c_wordAdd, c_wordTake, c_wordThree, c_wordFrom};
    void (*wv[])(const T *, const T *, T *, size_t) = {OtherNumbers_wordAdd_with_into_count_, OtherNumbers_wordTake_with_into_count_, OtherNumbers_wordThree_with_into_count_, OtherNumbers_wordFrom_with_into_count_};
    const int bits = sizeof(T) * 8, is_signed = (T)-1 < 0;
    const T top = is_signed ? (T)(((uint64_t)1 << (bits - 1)) - 1) : (T)-1, low = is_signed ? (T)-top - 1 : 0;
    static T x[4000], y[4000], a[4000], z[4000];
    int fit[8] = {0}, not[8] = {0};
    for (int r = 0; r < 48000; r++) {
        size_t n = any() % (r % 16 < 13 ? 90 : 3000);
        int k = r % 8, kind = any() % 6;
        for (size_t i = 0; i < n; i++) {
            uint64_t e = (uint64_t)any() << 32 | any();
            x[i] = kind == 0 ? (T)e : kind == 1 ? (T)(e % 1000) : kind == 2 ? (T)(e >> (64 - bits + e % (bits - 1))) : kind == 3 ? (T)(e % 1000) - (is_signed ? 500 : 0) : kind == 4 ? (T)(e % 200 ? e % 9 + 7 : e) : (T)((T)1 << (e % (bits - 1)));
            e = (uint64_t)any() << 32 | any();
            y[i] = any() % 4 == 0 ? x[i] : kind == 0 ? (T)e : (T)(e % 8);
            if (kind == 3 && any() % 2) y[i] = x[i];
        }
        if (n > 0 && r % 5 == 0) x[any() % n] = any() % 2 ? top - any() % 3 : low + any() % 3;
        bad = 0;
        if (k < 4) {
            T from[] = {0, 0, top / 2, top - 100, low, low / 2}, start = from[any() % 6];
            T s = c[k](x, y, n, start);
            if (!bad) { fit[k]++; *wrong += w[k](x, y, n, start) != s; }
            else if (not[k] < 40) { not[k]++; *wrong += !STOPS({ volatile T v = w[k](x, y, n, start); (void)v; }); }
            continue;
        }
        // into another array, or into the first
        int same = any() % 2;
        cv[k - 4](x, y, a, n);
        if (bad) { if (not[k] < 40) { not[k]++; *wrong += !STOPS(wv[k - 4](x, y, z, n)); } continue; }
        fit[k]++;
        T *into = same ? x : z, after = into[n];
        wv[k - 4](x, y, into, n);
        *wrong += into[n] != after;
        for (size_t i = 0; i < n; i++) *wrong += into[i] != a[i];
    }
    int enough = 1;
    for (int k = 0; k < 8; k++) enough = enough && fit[k] > 200 && not[k] >= 20;
    if (!enough) for (int k = 0; k < 8; k++) fprintf(stderr, "word %d: %d %d\n", k, fit[k], not[k]);
    return enough;
}
#undef T
int main(void)
{
    int wrong = 0, enough = test_long(&wrong) & test_plain(&wrong) & test_word(&wrong);
    printf("%d wrong, %s\n", wrong, enough ? "enough of both" : "too few");
    return wrong != 0;
}
