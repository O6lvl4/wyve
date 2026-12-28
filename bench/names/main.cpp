// Read names into an array of structs, and sort those by name. See README.md.
#include <algorithm>
#include <chrono>
#include <cstdint>
#include <cstdio>
#include <random>
#include <string>
#include <vector>
typedef int64_t F(const char *, size_t);
extern "C" { F N_build_, N_sort_, r_build, r_sort;
#ifdef BLOOD
F b_build, b_sorted;
#endif
}
struct P { std::string name; int score; };
static std::vector<P> read(const char *t, size_t n) {
    std::vector<P> v; size_t start = 0;
    for (size_t i = 0; i < n; i++) if (t[i] == ';') { v.push_back(P{std::string(t + start, i - start), (int)(i - start)}); start = i + 1; }
    return v;
}
static int64_t check(const std::vector<P> &v) { int64_t s = 0; for (auto &p : v) s = (s * 31 + p.score + (unsigned char)p.name[0]) % 1000003; return s; }
static int64_t c_build(const char *t, size_t n) { return check(read(t, n)); }
static int64_t c_sort(const char *t, size_t n) {
    auto v = read(t, n); std::stable_sort(v.begin(), v.end(), [](const P &a, const P &b) { return a.name < b.name; }); return check(v);
}
static double now() { return std::chrono::duration<double, std::nano>(std::chrono::steady_clock::now().time_since_epoch()).count(); }

int main() {
    std::mt19937 r(7);
    const char *shapes[] = {"random", "one start", "in order", "few"};
    struct { const char *name; F *build, *sort; } all[] = {{"Wyve", N_build_, N_sort_}, {"C++", c_build, c_sort}, {"Rust", r_build, r_sort},
#ifdef BLOOD
        {"Blood", b_build, b_sorted},
#endif
    };
    int wrong = 0;
    for (int len : {8, 40}) for (int shape = -1; shape < 4; shape++) for (int n : {50, 1000, 20000, 100000}) {
        std::vector<std::string> names;
        for (int i = 0; i < n; i++) {
            std::string s = shape == 1 || shape == 3 ? "customer-" : ""; int k = len / 2 + r() % len;
            for (int j = 0; j < k; j++) s += (char)('a' + r() % 26);
            names.push_back(shape == 3 ? s.substr(0, 10) : s);
        }
        if (shape == 2) std::sort(names.begin(), names.end());
        std::string t; for (auto &x : names) t += x + ";";
        printf("%-10s about %2d letters  n=%-7d", shape < 0 ? "read only" : shapes[shape], len, n);
        int64_t want = (shape < 0 ? c_build : c_sort)(t.data(), t.size()); int reps = std::max(1, 200000 / n);
        double best[4] = {1e18, 1e18, 1e18, 1e18};
        for (int round = 0; round < 9; round++) { int q = 0; for (auto &a : all) {
            F *f = shape < 0 ? a.build : a.sort; double from = now(); int64_t got = 0;
            for (int i = 0; i < reps; i++) got = f(t.data(), t.size());
            best[q] = std::min(best[q], (now() - from) / reps / n); q++; wrong += got != want;
        } }
        int q = 0; for (auto &a : all) printf("  %s %6.1f", a.name, best[q++]);
        puts("");
    }
    puts(wrong ? "WRONG RESULTS" : "all results agree"); return wrong != 0;
}
