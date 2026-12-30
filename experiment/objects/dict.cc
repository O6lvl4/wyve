#include <chrono>
#include <cstdio>
#include <string>
#include <unordered_map>
#include <vector>
struct N { long head; int key; };
int main() {
    std::vector<std::string> names; for (int i = 0; i < 1000; i++) names.push_back("name" + std::to_string((long)i * 7919 % 100003));
    std::unordered_map<std::string, N *> d; for (int i = 0; i < 1000; i++) d[names[i]] = new N{0, i};
    auto now = [] { return std::chrono::duration<double>(std::chrono::steady_clock::now().time_since_epoch()).count(); };
    int s = 0; double a = now(); for (int t = 0; t < 10000; t++) for (int i = 0; i < 1000; i++) s ^= d.find(names[i])->second->key;
    double b = now(); for (int t = 0; t < 1000; t++) { std::unordered_map<std::string, N *> e; for (int i = 0; i < 1000; i++) e[names[i]] = d[names[i]]; s ^= (int)e.size(); }
    double c = now(); printf("%d: C++ look %.1f, put %.1f ns\n", s, (b - a) * 100, (c - b) * 1000);
}
