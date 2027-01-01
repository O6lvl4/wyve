#include <stddef.h>
static const int *kept; static size_t many;
void keep_it(const int *xs, size_t n) { kept = xs; many = n; }
int look_again(int far) { return kept[many - 1 + far]; }
