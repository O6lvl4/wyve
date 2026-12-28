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
void S_order(Ball *, size_t); void S_ints(int *, size_t);
void r_stable(Ball *, size_t); void r_unstable(Ball *, size_t); void r_ints(int *, size_t); void r_ints_u(int *, size_t);
#ifdef BLOOD
void b_order(Ball *, size_t);
#endif
}
static bool less(const Ball &a, const Ball &b) { return a.speed != b.speed ? a.speed < b.speed : a.hits < b.hits; }
static double now() { return std::chrono::duration<double, std::nano>(std::chrono::steady_clock::now().time_since_epoch()).count(); }
struct Way { const char *name; void (*sort)(Ball *, size_t); bool stable; };
static const Way ways[] = {
  {"Wyve", S_order, true}, {"Rust sort_by", r_stable, true}, {"C++ stable_sort", [](Ball *p, size_t n) { std::stable_sort(p, p + n, less); }, true},
#ifdef BLOOD
  {"Blood sort_by", b_order, false},
#endif
  {"Rust sort_unstable_by", r_unstable, false}, {"C++ sort", [](Ball *p, size_t n) { std::sort(p, p + n, less); }, false}};
static float key(int kind, size_t i, size_t n) {
  switch (kind) { case 1: return i; case 2: return n - i; case 3: return rand() % 4; case 4: return rand() % 100 ? i : rand() % n; default: return rand() % 50000; }
}
int main() {
  const char *kinds[] = {"random", "in order", "reversed", "4 values", "nearly"};
  printf("%-10s %8s", "", "n"); for (auto &w : ways) printf(" %21s", w.name); puts("");
  for (int kind = 0; kind < 5; kind++) for (size_t n : {10, 50, 1000, 20000, 1000000}) {
    if (kind && n != 20000) continue;
    size_t all = n < 200000 ? 200000 / n * n : n; std::vector<std::vector<double>> t(std::size(ways)); std::vector<Ball> v(all), w, want;
    for (int round = 0; round < 15; round++) {
      for (size_t i = 0; i < all; i++) v[i] = {(float)rand(), key(kind, i % n, n), rand() % 1000};
      want = v; for (size_t i = 0; i < all; i += n) std::stable_sort(&want[i], &want[i] + n, less);
      for (size_t k = 0; k < std::size(ways); k++) {
        auto &way = ways[(k + round) % std::size(ways)]; w = v; double a = now();
        for (size_t i = 0; i < all; i += n) way.sort(&w[i], n);
        t[&way - ways].push_back((now() - a) / all);
        if (way.stable && memcmp(w.data(), want.data(), all * sizeof(Ball))) printf("%s is WRONG\n", way.name);
      }
    }
    printf("%-10s %8zu", kinds[kind], n); for (auto &x : t) { std::sort(x.begin(), x.end()); printf(" %21.1f", x[x.size() / 2]); } puts("");
  }
}
