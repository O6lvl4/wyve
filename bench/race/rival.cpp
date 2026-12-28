// The strings in C++, as its library compares and searches them. The other programs would be c.c over again.
#include <cstdint>
#include <string_view>
using U = uint64_t;
static std::string_view at(const char* p, U from, U n) { return {p + from, n}; }
extern "C" {
U p_equal(const char* a, const char* b, const U* starts, const U* lengths, U n) {
  U same = 0;
  for (U i = 0; i < n; i++) same += at(a, starts[i], lengths[i]) == at(b, starts[i], lengths[i]);
  return same;
}
int64_t p_order(const char* a, const char* b, const U* starts, const U* lengths, U n) {
  int64_t sum = 0;
  for (U i = 0; i < n; i++) { int d = at(a, starts[i], lengths[i]).compare(at(b, starts[i], lengths[i])); sum += (d > 0) - (d < 0); }
  return sum;
}
U p_find(const char* part, U m, const char* text, U n) { auto at = std::string_view(text, n).find(std::string_view(part, m)); return at == std::string_view::npos ? n : at; }
}
