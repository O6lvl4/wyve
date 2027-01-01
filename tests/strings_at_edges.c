// The order of two strings, and whether they are equal, against memcmp: each length up to 1000, with the first difference at each place, and the byte after
// it the other way round. The strings stand against a page that nobody may read, once behind them and once before them.
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>
int Edges_orderOf_with_(const char *, uint64_t, const char *, uint64_t);
bool Edges_is_sameAs_(const char *, uint64_t, const char *, uint64_t);

static char *edge(bool after)
{
    long page = sysconf(_SC_PAGESIZE);
    char *two = mmap(0, 2 * page, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANON, -1, 0);
    if (two == MAP_FAILED || mprotect(after ? two + page : two, page, PROT_NONE)) return 0;
    return two + page;
}

int main(void)
{
    char *edges[2][2] = {{edge(true), edge(true)}, {edge(false), edge(false)}};
    long all = 0, wrong = 0;
    for (int side = 0; side < 2; side++) {
        if (!edges[side][0] || !edges[side][1]) return 2;
        for (int n = 0; n <= 1000; n++) {
            char *a = side ? edges[1][0] : edges[0][0] - n, *b = side ? edges[1][1] : edges[0][1] - n;
            for (int i = 0; i < n; i++) a[i] = b[i] = (char)(i * 37 + n);
            for (int at = -1; at < n; at++) {
                for (int way = 0; way < 2; way++) {
                    if (at >= 0) b[at] += way ? 1 : 0x80;
                    if (at >= 0 && at + 1 < n) b[at + 1] += way ? 0x80 : 1;
                    int is = n ? memcmp(a, b, n) : 0;
                    is = (is > 0) - (is < 0);
                    all += 3;
                    wrong += Edges_orderOf_with_(a, n, b, n) != is;
                    wrong += Edges_orderOf_with_(b, n, a, n) != -is;
                    wrong += Edges_is_sameAs_(a, n, b, n) != (is == 0);
                    if (at >= 0) b[at] = a[at];
                    if (at >= 0 && at + 1 < n) b[at + 1] = a[at + 1];
                }
            }
        }
    }
    printf("%ld comparisons, %ld wrong\n", all, wrong);
    return wrong != 0;
}
