// Prints, for every case, the median time of C, Wyve, C++, Rust, Blood and Zig, or `-` where one does not run.
// They take turns, on the same memory. RUST, BLOOD and ZIGLANG are defined if those are there.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
typedef uint64_t U; typedef int64_t I; typedef struct { float x, speed; int32_t hits; } Ball;
void c_scale(float, const float*, float*, U), c_move(Ball*, U, float), c_sort(int32_t*, U), c_multiply(const float*, const float*, float*, U);
U c_primes(U), c_find(const uint8_t*, U, const uint8_t*, U), c_collatz(U), c_hash(const uint8_t*, U), c_equal(const char*, const char*, const U*, const U*, U);
I c_sum(const uint8_t*, U), c_fib(int32_t), c_total(const int32_t*, U), c_order(const char*, const char*, const U*, const U*, U);
void Work_scale_of_onto_count_(float, const float*, float*, U), Work_move_count_by_(Ball*, U, float), Work_sort_count_from_to_(int32_t*, U, U, U);
void Textbook_multiply_by_into_rows_inner_columns_(const float*, const float*, float*, U, U, U);
U Work_primesBelow_(U), Work_find_in_(const uint8_t*, U, const uint8_t*, U), Work_collatzBelow_(U), Work_hash_count_(const uint8_t*, U);
int32_t c_largest(const uint8_t*, U), r_largest(const uint8_t*, U), z_largest(const uint8_t*, U), Race_largestOf_count_(const uint8_t*, U); I Race_sumOf_count_(const uint8_t*, U);
I Work_sumOf_(const uint8_t*, U), Work_fibonacci_(int32_t), Work_total_count_(const int32_t*, U);
U Race_equal_and_starts_lengths_count_(const char*, U, const char*, U, const U*, const U*, U); I Race_order_and_starts_lengths_count_(const char*, U, const char*, U, const U*, const U*, U);
U p_equal(const char*, const char*, const U*, const U*, U), p_find(const uint8_t*, U, const uint8_t*, U); I p_order(const char*, const char*, const U*, const U*, U);
void r_scale(float, const float*, float*, U), r_move(Ball*, U, float), r_sort(int32_t*, U), r_multiply(const float*, const float*, float*, U);
void z_scale(float, const float*, float*, U), z_move(Ball*, U, float), z_sort(int32_t*, U), z_multiply(const float*, const float*, float*, U);
U r_primes(U), r_find(const uint8_t*, U, const uint8_t*, U), r_collatz(U), r_hash(const uint8_t*, U), r_equal(const char*, const char*, const U*, const U*, U);
U z_primes(U), z_find(const uint8_t*, U, const uint8_t*, U), z_collatz(U), z_hash(const uint8_t*, U), z_equal(const char*, const char*, const U*, const U*, U);
I r_sum(const uint8_t*, U), r_fib(int32_t), r_total(const int32_t*, U), r_order(const char*, const char*, const U*, const U*, U);
I z_sum(const uint8_t*, U), z_fib(int32_t), z_total(const int32_t*, U), z_order(const char*, const char*, const U*, const U*, U);
// a slice of Blood's is a pointer and a length
void b_scale(float, const float*, U, float*, U), b_move(Ball*, U, float), b_sort(int32_t*, U), b_multiply(const float*, U, const float*, U, float*, U, U);
U b_primes(U), b_find(const uint8_t*, U, const uint8_t*, U), b_collatz(U), b_hash(const uint8_t*, U), b_equal(const char*, U, const char*, U, const U*, U, const U*, U);
I b_sum(const uint8_t*, U), b_fib(int32_t), b_total(const int32_t*, U), b_order(const char*, U, const char*, U, const U*, U, const U*, U);
// what numbers.wyv, rival.c and rival.rs have for each function: of an array, and one after the other
#define EACH_NUMBER(X) X(sin, double, -100, 100) X(cos, double, -100, 100) X(tan, double, -100, 100) X(exp, double, -50, 50) X(log, double, 0.001, 100) X(atan, double, -10, 10) X(tanh, double, -5, 5) X(pow, double, 0.001, 100) X(atan2, double, -10, 10) X(sinf, float, -100, 100) X(expf, float, -50, 50) X(powf, float, 0.001, 100) \
  X(asin, double, -1, 1) X(acos, double, -1, 1) X(sinh, double, -5, 5) X(cosh, double, -5, 5) X(log2, double, 0.001, 100) X(log10, double, 0.001, 100) X(exp2, double, -50, 50) X(cbrt, double, -100, 100) X(hypot, double, -10, 10) X(fmod, double, -100, 100)
#define DECLARE(f, t, lo, hi) void c_##f(const t*, const t*, t*, U), r_##f(const t*, const t*, t*, U), z_##f(const t*, const t*, t*, U), Numbers_##f##_and_into_count_(const t*, const t*, t*, U); \
  t c_##f##_chain(const t*, const t*, U), r_##f##_chain(const t*, const t*, U), z_##f##_chain(const t*, const t*, U), Numbers_##f##Chain_and_count_(const t*, const t*, U);
EACH_NUMBER(DECLARE)
#ifdef RUST
#define R_(e) e; return 1
#else
#define R_(e) return 0
#endif
#ifdef ZIGLANG
#define Z_(e) e; return 1
#else
#define Z_(e) return 0
#endif
#ifdef BLOOD
#define B_(e) e; return 1
#else
#define B_(e) return 0
#endif

static double now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1e6 + t.tv_nsec * 1e-3; }
static int cmp(const void* a, const void* b) { double x = *(double*)a, y = *(double*)b; return (x > y) - (x < y); }
enum { N = 4096, T = 1 << 20, M = 256, L = 1 << 17, R = 25 };
static float x[N], y[N], y0[N], A[M * M], B[M * M], C[M * M];
static Ball balls[N], balls0[N]; static int32_t src[20000], xs[20000]; static uint8_t text[T], uneven[T], alike[T];
static char left[8192], right[8192], again[8192]; static U starts[L], lengths[L], n;
static volatile I sink;
enum { CC, WYVE, CPP, RS, BL, ZIG, ALL };
// where C++ is C, it does not run again
#define FOUR(c, w, r, b, z) switch (who) { case CC: c; return 1; case WYVE: w; return 1; case CPP: return 0; case RS: R_(r); case ZIG: Z_(z); default: B_(b); }
#define FIVE(c, w, p, r, b, z) { if (who == CPP) { p; return 1; } FOUR(c, w, r, b, z) }
static I floats(const float* f, U n) { I h = 0; for (U i = 0; i < n; i++) h += (I)(f[i] * 16); return h; }
static const char* names[] = {"scale 4096 floats", "move 4096 structs", "sum 20000 ints", "quicksort 20000 ints", "primes below 1000000",
  "sum a 1 MB list", "find text in 1 MB", "hash 1 MB", "fibonacci 30", "collatz below 50000", "multiply 256x256",
  // the same places again and again, which the processor learns; then without a pattern, as in sorting
  "equal, 4-7 bytes", "equal, 8-16 bytes", "equal, 17-32 bytes", "equal, 33-64 bytes", "equal, 1000 bytes", "equal, 4-32 bytes",
  "order, 4-7 bytes", "order, 8-16 bytes", "order, 17-32 bytes", "order, 33-64 bytes", "order, 1000 bytes", "order, 4-32 bytes",
  "equal, 4-7 bytes, mixed", "equal, 8-16 bytes, mixed", "equal, 17-32 bytes, mixed", "equal, 33-64 bytes, mixed", "equal, 1000 bytes, mixed", "equal, 4-32 bytes, mixed",
  "order, 4-7 bytes, mixed", "order, 8-16 bytes, mixed", "order, 17-32 bytes, mixed", "order, 33-64 bytes, mixed", "order, 1000 bytes, mixed", "order, 4-32 bytes, mixed",
  // the same as the list of 1 MB, a few bytes at a time: here the start and the end count
  "sum lists of 12 bytes", "sum lists of 25 bytes", "sum lists of 60 bytes",
  // the numbers of 1 to 6 digits, without a pattern
  "sum lists of 12 bytes, mixed", "sum lists of 25 bytes, mixed", "sum lists of 60 bytes, mixed",
  "equal, 1000 bytes, all the same", "order, 1000 bytes, all the same",
  // with one length for all, how often a loop goes round may suit one way and not another by luck
  "equal, 300-1000 bytes, all the same", "order, 300-1000 bytes, all the same", "equal, 129-300 bytes, all the same", "order, 129-300 bytes, all the same",
  // with `int`, where a check is about 32 bits; then the sums again, spelled with `continue`
  "largest of 12 bytes, mixed", "largest of 25 bytes, mixed", "largest of 60 bytes, mixed",
  "sum lists of 12 bytes, in other words, mixed", "sum lists of 25 bytes, in other words, mixed", "sum lists of 60 bytes, in other words, mixed",
#define NAMES(f, t, lo, hi) #f " of 4096 numbers", #f ", one after another",
  EACH_NUMBER(NAMES)
  // the numbers of 1 to 6 digits again
  "sum a 1 MB list, mixed",
  // nine numbers of ten have five digits, as where a list holds things of one kind
  "sum lists of 12 bytes, mostly alike", "sum lists of 25 bytes, mostly alike", "sum lists of 60 bytes, mostly alike",
  "largest of 12 bytes, mostly alike", "largest of 25 bytes, mostly alike", "largest of 60 bytes, mostly alike"};
enum { LISTS = 35, SAME = 41, WORDS = 47, NUMBERS = 53 };
#define PLACES(f, t, lo, hi) AT_##f, CHAIN_##f,
enum { BEFORE = NUMBERS - 1, EACH_NUMBER(PLACES) MIXED };
// so many are not learned by heart: the branches in the system's functions go the way they went the last time if 4096 come again
static double na[L], nb[L], nc[N]; static float fa[L], fb[L], fc[N];
#define ARRAYS_double na, nb
#define ARRAYS_float fa, fb
// an array of 4096 is another one each time, for the same reason: of the same ones a Neoverse-V3 knew each branch, and was twice as fast there
static U place;
#define HERE_double na + place, nb + place
#define HERE_float fa + place, fb + place
#define OUT_double nc
#define OUT_float fc
static const U sizes[] = {12, 25, 60};
#define EACH(f) I h = 0; for (U i = 0; i + size <= T; i += size) h += f(list + i, size); *out = r = h
static const int spans[][2] = {{4, 7}, {8, 16}, {17, 32}, {33, 64}, {1000, 1000}, {4, 32}}, whole[][2] = {{1000, 1000}, {300, 1000}, {129, 300}};
static void prepare(int t) {
  place = 0; memcpy(y, y0, sizeof y); memcpy(balls, balls0, sizeof balls); memcpy(xs, src, sizeof xs); memset(C, 0, sizeof C);
  if (t >= 11 && t < LISTS) { const int* s = spans[(t - 11) % 6]; int mixed = t >= 23; n = mixed ? L : 8192; srand(7);
    for (U i = 0; i < n; i++) { starts[i] = mixed ? rand() % 7000 : i % 64; lengths[i] = s[0] + rand() % (s[1] - s[0] + 1); } }
#define FILL(f, t_, lo, hi) if (t == AT_##f || t == CHAIN_##f) { srand(3); for (int i = 0; i < L; i++) { na[i] = fa[i] = lo + (hi - (lo)) * (rand() / (double)RAND_MAX); nb[i] = fb[i] = 6.0 * (rand() / (double)RAND_MAX) - 3; } }
  EACH_NUMBER(FILL)
  if (t >= SAME && t < WORDS) { const int* s = whole[(t - SAME) / 2]; n = L; srand(7);
    for (U i = 0; i < n; i++) { starts[i] = rand() % 7000; lengths[i] = s[0] + rand() % (s[1] - s[0] + 1); } }
}
#ifdef RUST
#define RUST_CHAIN(f, t) case RS: last = r_##f##_chain(ARRAYS_##t, L); break;
#else
#define RUST_CHAIN(f, t)
#endif
#ifdef ZIGLANG
#define ZIG_CHAIN(f, t) case ZIG: last = z_##f##_chain(ARRAYS_##t, L); break;
#else
#define ZIG_CHAIN(f, t)
#endif
static I near(double x) { char s[32]; snprintf(s, sizeof s, "%.4e", x); I h = 0; for (char* p = s; *p; p++) h = h * 31 + *p; return h; }
static int run(int t, int who, I* out) { I r = 0; const uint8_t* part = (const uint8_t*)"12345678,9"; const char *a = left, *b = right; const U *s = starts, *l = lengths;
#define V *out = r =
  switch (t) {
  case 0: FOUR(c_scale(1.5f, x, y, N), Work_scale_of_onto_count_(1.5f, x, y, N), r_scale(1.5f, x, y, N), b_scale(1.5f, x, N, y, N), z_scale(1.5f, x, y, N))
  case 1: FOUR(c_move(balls, N, 0.01f), Work_move_count_by_(balls, N, 0.01f), r_move(balls, N, 0.01f), b_move(balls, N, 0.01f), z_move(balls, N, 0.01f))
  case 2: FOUR(V c_total(src, 20000), V Work_total_count_(src, 20000), V r_total(src, 20000), V b_total(src, 20000), V z_total(src, 20000))
  case 3: memcpy(xs, src, sizeof xs); FOUR(c_sort(xs, 20000), Work_sort_count_from_to_(xs, 20000, 0, 19999), r_sort(xs, 20000), b_sort(xs, 20000), z_sort(xs, 20000))
  case 4: FOUR(V c_primes(1000000), V Work_primesBelow_(1000000), V r_primes(1000000), V b_primes(1000000), V z_primes(1000000))
  case 5: FOUR(V c_sum(text, T), V Work_sumOf_(text, T), V r_sum(text, T), V b_sum(text, T), V z_sum(text, T))
  case MIXED: FOUR(V c_sum(uneven, T), V Work_sumOf_(uneven, T), V r_sum(uneven, T), V b_sum(uneven, T), V z_sum(uneven, T))
  case MIXED + 1: case MIXED + 2: case MIXED + 3: { U size = sizes[t - MIXED - 1]; const uint8_t* list = alike; FOUR({ EACH(c_sum); }, { EACH(Work_sumOf_); }, { EACH(r_sum); }, { EACH(b_sum); }, { EACH(z_sum); }) }
  case MIXED + 4: case MIXED + 5: case MIXED + 6: { U size = sizes[t - MIXED - 4]; const uint8_t* list = alike; FOUR({ EACH(c_largest); }, { EACH(Race_largestOf_count_); }, { EACH(r_largest); }, return 0, { EACH(z_largest); }) }
  case 6: FIVE(V c_find(part, 10, text, T), V Work_find_in_(part, 10, text, T), V p_find(part, 10, text, T), V r_find(part, 10, text, T), V b_find(part, 10, text, T), V z_find(part, 10, text, T))
  case 7: FOUR(V c_hash(text, T), V Work_hash_count_(text, T), V r_hash(text, T), V b_hash(text, T), V z_hash(text, T))
  case 8: FOUR(V c_fib(30), V Work_fibonacci_(30), V r_fib(30), V b_fib(30), V z_fib(30))
  case 9: FOUR(V c_collatz(50000), V Work_collatzBelow_(50000), V r_collatz(50000), V b_collatz(50000), V z_collatz(50000))
  case 10: FOUR(c_multiply(A, B, C, M), Textbook_multiply_by_into_rows_inner_columns_(A, B, C, M, M, M), r_multiply(A, B, C, M), b_multiply(A, M * M, B, M * M, C, M * M, M), z_multiply(A, B, C, M))
  case LISTS: case LISTS + 1: case LISTS + 2: case LISTS + 3: case LISTS + 4: case LISTS + 5: {
    U size = sizes[(t - LISTS) % 3]; const uint8_t* list = t < LISTS + 3 ? text : uneven; FOUR({ EACH(c_sum); }, { EACH(Work_sumOf_); }, { EACH(r_sum); }, { EACH(b_sum); }, { EACH(z_sum); }) }
  case WORDS: case WORDS + 1: case WORDS + 2: { U size = sizes[t - WORDS]; const uint8_t* list = uneven; FOUR({ EACH(c_largest); }, { EACH(Race_largestOf_count_); }, { EACH(r_largest); }, return 0, { EACH(z_largest); }) }
  case WORDS + 3: case WORDS + 4: case WORDS + 5: { U size = sizes[t - WORDS - 3]; const uint8_t* list = uneven; FOUR({ EACH(c_sum); }, { EACH(Race_sumOf_count_); }, { EACH(r_sum); }, { EACH(b_sum); }, { EACH(z_sum); }) }
  // the last places may differ from the system's, which are not the same everywhere: so it is seen to four digits
#define RUN(f, t, lo, hi) case AT_##f: FOUR(c_##f(HERE_##t, OUT_##t, N), Numbers_##f##_and_into_count_(HERE_##t, OUT_##t, N), r_##f(HERE_##t, OUT_##t, N), return 0, z_##f(HERE_##t, OUT_##t, N)) \
  case CHAIN_##f: { double last; switch (who) { case CC: last = c_##f##_chain(ARRAYS_##t, L); break; case WYVE: last = Numbers_##f##Chain_and_count_(ARRAYS_##t, L); break; RUST_CHAIN(f, t) ZIG_CHAIN(f, t) default: return 0; } *out = r = near(last); return 1; }
  EACH_NUMBER(RUN)
  case SAME: case SAME + 1: case SAME + 2: case SAME + 3: case SAME + 4: case SAME + 5: b = again; // the same, but not in the same place, or Zig's library does not look. On to the next
  default:
    if ((t >= SAME && (t - SAME) % 2 == 0) || (t < LISTS && (t - 11) / 6 % 2 == 0)) FIVE(V c_equal(a, b, s, l, n), V Race_equal_and_starts_lengths_count_(a, 8192, b, 8192, s, l, n), V p_equal(a, b, s, l, n), V r_equal(a, b, s, l, n), V b_equal(a, 8192, b, 8192, s, n, l, n), V z_equal(a, b, s, l, n))
    else FIVE(V c_order(a, b, s, l, n), V Race_order_and_starts_lengths_count_(a, 8192, b, 8192, s, l, n), V p_order(a, b, s, l, n), V r_order(a, b, s, l, n), V b_order(a, 8192, b, 8192, s, n, l, n), V z_order(a, b, s, l, n)) } }
static I result(int t, I r) { switch (t) {
#define SEEN(f, t, lo, hi) case AT_##f: { I h = 0; for (int i = 0; i < N; i += 7) h = h * 31 + near(OUT_##t[i]); return h; }
  EACH_NUMBER(SEEN)
  case 0: return floats(y, N); case 1: { I h = 0; for (int i = 0; i < N; i++) h += (I)(balls[i].x * 16); return h; }
  case 3: { I h = 0; for (int i = 0; i < 20000; i++) h = h * 31 + xs[i]; return h; } case 10: { I h = 0; for (int i = 0; i < M * M; i++) h = h * 31 + (I)C[i]; return h; } default: return r; } }
int main(int argc, char** argv) {
  srand(1);
  for (int i = 0; i < N; i++) { x[i] = rand() % 1000 / 7.0f; y0[i] = x[i] / 3; balls0[i] = (Ball){x[i], x[i] / 9, i}; }
  for (int i = 0; i < 20000; i++) src[i] = rand() - (1 << 30);
  for (int i = 0; i < M * M; i++) { A[i] = rand() % 100; B[i] = rand() % 100; }
  for (int i = 0; i < T; i++) text[i] = i % 7 == 6 ? ',' : '0' + rand() % 10;
  for (int i = 0, k = 3; i < T; i++) if (k == 0) { uneven[i] = ','; k = 1 + rand() % 6; } else { uneven[i] = '0' + rand() % 10; k--; }
  for (int i = 0, k = 5; i < T; i++) if (k == 0) { alike[i] = ','; k = rand() % 10 ? 5 : 1 + rand() % 8; } else { alike[i] = '0' + rand() % 10; k--; }
  for (int i = 0; i < 8192; i++) left[i] = right[i] = 'a' + rand() % 26;
  memcpy(again, left, sizeof again);
  for (int i = 40; i < 8192; i += 97) right[i] ^= 1;
  int count = sizeof names / sizeof *names;
  for (int t = 0; t < count; t++) {
    if (argc > 1) { int asked = 0; for (int i = 1; i < argc; i++) asked |= !strcmp(argv[i], names[t]); if (!asked) continue; }
    I got[ALL]; int there[ALL], same = 1;
    for (int w = 0; w < ALL; w++) { I r = 0; prepare(t); there[w] = run(t, w, &r); got[w] = result(t, r); same &= !there[w] || got[w] == got[0]; }
    prepare(t);
    I r = 0; long reps = 1; for (;; reps *= 2) { double s = now(); for (long i = 0; i < reps; i++) { run(t, CC, &r); place = (place + N) % L; } if (now() - s > 2000) break; }
    double time[ALL][R];
    for (int k = 0; k < R; k++) for (int j = 0; j < ALL; j++) { int w = (j + k) % ALL; if (!there[w]) continue;
      place = (U)k * N % L; double s = now(); for (long i = 0; i < reps; i++) { run(t, w, &r); place = (place + N) % L; } time[w][k] = (now() - s) / reps; }
    sink = r;
    printf("%s", names[t]);
    for (int w = 0; w < ALL; w++) if (there[w]) { qsort(time[w], R, sizeof(double), cmp); printf("\t%.4f", time[w][R / 2]); } else printf("\t-");
    printf("\t%s\n", same ? "same" : "DIFFERENT"); fflush(stdout);
  } }
