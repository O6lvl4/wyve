// ns per element, the median of rounds in which each takes its turn, on new data every time.
#include <algorithm>
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <vector>
struct Ball { float x, speed; int hits; };
extern "C" {
void S_order_count_(Ball *, size_t); void S_ints_count_(int *, size_t); void S_doubles_count_(double *, size_t);
void r_stable(Ball *, size_t); void r_unstable(Ball *, size_t); void r_ints(int *, size_t); void r_doubles(double *, size_t);
#ifdef BLOOD
void b_order(Ball *, size_t); void b_ints(int *, size_t);
#endif
}
static bool less(const Ball &a, const Ball &b) { return a.speed != b.speed ? a.speed < b.speed : a.hits < b.hits; }
static double now() { return std::chrono::duration<double, std::nano>(std::chrono::steady_clock::now().time_since_epoch()).count(); }
template <class T> struct Way { const char *name; void (*sort)(T *, size_t); bool stable; };
static float key(int kind, size_t i, size_t n) {
  switch (kind) { case 1: return i; case 2: return n - i; case 3: return rand() % 4; case 4: return rand() % 100 ? i : rand() % n; default: return rand() % 50000; }
}
static void make(Ball &b, int kind, size_t i, size_t n) { b = {(float)rand(), key(kind, i, n), rand() % 1000}; }
static void make(int &x, int kind, size_t i, size_t n) { x = kind ? (int)key(kind, i, n) : rand() - RAND_MAX / 2; }
static void make(double &x, int kind, size_t i, size_t n) { x = kind ? key(kind, i, n) : rand() / 1000.0; }
template <class T, class Less> void race(const char *what, std::vector<Way<T>> ways, Less less) {
  const char *kinds[] = {"random", "in order", "reversed", "4 values", "nearly"};
  printf("\n%-10s %8s", what, "n"); for (auto &w : ways) printf(" %21s", w.name); puts("");
  for (int kind = 0; kind < 5; kind++) for (size_t n : {10, 50, 1000, 20000, 1000000}) {
    if (kind && n != 20000 && n != 1000) continue;
    size_t all = n < 200000 ? 200000 / n * n : n; std::vector<std::vector<double>> t(ways.size()); std::vector<T> v(all), w, want;
    for (int round = 0; round < 15; round++) {
      for (size_t i = 0; i < all; i++) make(v[i], kind, i % n, n);
      want = v; for (size_t i = 0; i < all; i += n) std::stable_sort(&want[i], &want[i] + n, less);
      for (size_t k = 0; k < ways.size(); k++) {
        auto &way = ways[(k + round) % ways.size()]; w = v; double a = now();
        for (size_t i = 0; i < all; i += n) way.sort(&w[i], n);
        t[&way - &ways[0]].push_back((now() - a) / all);
        if (way.stable && memcmp(w.data(), want.data(), all * sizeof(T))) printf("%s is WRONG\n", way.name);
      }
    }
    printf("%-10s %8zu", kinds[kind], n); for (auto &x : t) { std::sort(x.begin(), x.end()); printf(" %21.1f", x[x.size() / 2]); } puts("");
  }
}
int main() {
  race<Ball>("structs", {{"Wyve", S_order_count_, true}, {"Rust sort_by", r_stable, true}, {"C++ stable_sort", [](Ball *p, size_t n) { std::stable_sort(p, p + n, less); }, true},
#ifdef BLOOD
    {"Blood sort_by", b_order, false},
#endif
    {"Rust sort_unstable_by", r_unstable, false}, {"C++ sort", [](Ball *p, size_t n) { std::sort(p, p + n, less); }, false}}, less);
  race<int>("int", {{"Wyve", S_ints_count_, true}, {"Rust sort_unstable", r_ints, true}, {"C++ sort", [](int *p, size_t n) { std::sort(p, p + n); }, true},
#ifdef BLOOD
    {"Blood sort", b_ints, true},
#endif
    }, std::less<int>());
  race<double>("double", {{"Wyve", S_doubles_count_, true}, {"Rust sort_unstable_by", r_doubles, true}, {"C++ sort", [](double *p, size_t n) { std::sort(p, p + n); }, true}}, std::less<double>());
}
