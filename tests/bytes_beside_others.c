// What bytes_beside_others.wyv says, against the same in C. The bytes end where memory ends that may be read, so that one too far stops this program.
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/resource.h>
#include <sys/wait.h>
#include <unistd.h>
int32_t Beside_three_and_count_from_(const uint8_t *, const uint8_t *, uint64_t, int32_t);
int32_t Beside_two_and_count_from_(const uint8_t *, const uint8_t *, uint64_t, int32_t);
int32_t Beside_other_and_count_from_(const uint8_t *, const uint8_t *, uint64_t, int32_t);
int32_t Beside_either_and_count_from_(const uint8_t *, const uint8_t *, uint64_t, int32_t);
int32_t Beside_added_and_count_from_(const uint8_t *, const uint8_t *, uint64_t, int32_t);
int32_t Beside_least_and_count_from_(const uint8_t *, const uint8_t *, uint64_t, int32_t);
int32_t Beside_near_and_count_from_(const uint8_t *, const uint8_t *, uint64_t, int32_t);
int32_t Beside_words_and_count_from_(const uint8_t *, const uint8_t *, uint64_t, int32_t);
static uint64_t seed = 88172645463325252u;
static uint64_t dice(uint64_t n) { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return (seed >> 11) % n; }
static bool over;
#define STEP(d) do { k += (d); over |= k > INT32_MAX; } while (0)
static int32_t model(int which, const uint8_t *bs, const uint8_t *cs, uint64_t n, int32_t start)
{
    int64_t k = start; over = false;
    switch (which) {
    case 0: for (uint64_t i = 0; i + 3 <= n; i++) { if (bs[i] == 97 && bs[i + 1] == 98 && bs[i + 2] == 99) { STEP(1); } } break;
    case 1: for (uint64_t i = 0; i + 2 <= n; i++) { if (bs[i] == 97 && bs[i + 1] == 98) { STEP(1); } } break;
    case 2: for (uint64_t i = 0; i < n; i++) { if (bs[i] == 97 && cs[i] == 98) { STEP(1); } } break;
    case 3: for (uint64_t i = 0; i < n; i++) { if (bs[i] == 97 || cs[i] == 98) { STEP(3); } } break;
    case 4: for (uint64_t i = 0; i + 1 < n; i++) { if (bs[i] < bs[i + 1]) { STEP((int)cs[i] * 7); } } break;
    case 5: for (uint64_t i = 0; i + 1 < n; i++) { if (bs[i] == 97) { if ((int)cs[i + 1] - 100 < k) k = (int)cs[i + 1] - 100; } } break;
    case 6: for (uint64_t i = 0; i < n; i++) { if (bs[i] == 97) { if (cs[i] != 98) { STEP((int)cs[i]); } } } break;
    case 7: for (uint64_t i = 0; i < n; i++) { if (bs[i] == 32 && (i == 0 || bs[i - 1] != 32)) { STEP(1); } } break;
    }
    return (int32_t)k;
}
static int32_t ask(int which, const uint8_t *bs, const uint8_t *cs, uint64_t n, int32_t start)
{
    switch (which) {
    case 0: return Beside_three_and_count_from_(bs, cs, n, start);
    case 1: return Beside_two_and_count_from_(bs, cs, n, start);
    case 2: return Beside_other_and_count_from_(bs, cs, n, start);
    case 3: return Beside_either_and_count_from_(bs, cs, n, start);
    case 4: return Beside_added_and_count_from_(bs, cs, n, start);
    case 5: return Beside_least_and_count_from_(bs, cs, n, start);
    case 6: return Beside_near_and_count_from_(bs, cs, n, start);
    case 7: return Beside_words_and_count_from_(bs, cs, n, start);
    default: abort();
    }
}
int main(void)
{
    struct rlimit none = {0, 0}; setrlimit(RLIMIT_CORE, &none);
    uint64_t page = (uint64_t)sysconf(_SC_PAGESIZE), wrong = 0, same = 0, stops = 0, on = 0; uint8_t *ends[2];
    for (int k = 0; k < 2; k++) { uint8_t *m = mmap(0, 2 * page, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANON, -1, 0); mprotect(m + page, page, PROT_NONE); ends[k] = m + page; }
    for (uint64_t round = 0; round < 200000; round++) {
        int which = (int)dice(8); uint64_t n = dice(dice(4) ? 70 : 700), few = dice(3); uint8_t *bs = ends[0] - n, *cs = ends[1] - n;
        for (uint64_t i = 0; i < n; i++) { bs[i] = which == 7 ? (dice(3) ? 32 : 97) : few ? 97 + dice(few + 1) : (uint8_t)dice(256); cs[i] = few ? 97 + dice(few + 1) : (uint8_t)dice(256); }
        int32_t start = dice(8) ? (int32_t)dice(1000) : INT32_MAX - (int32_t)dice(40), is = model(which, bs, cs, n, start);
        if (!over) { same++; if (ask(which, bs, cs, n, start) != is) { if (!wrong++) printf("kind %d of %llu\n", which, (unsigned long long)n); } continue; }
        if (stops >= 300) continue;
        stops++; fflush(stdout); pid_t child = fork();
        if (!child) { close(2); ask(which, bs, cs, n, start); _exit(0); }
        int end; waitpid(child, &end, 0); if (WIFEXITED(end) && WEXITSTATUS(end) == 0) on++;
    }
    printf("%s, %llu wrong; %llu have to stop, %llu go on\n", same > 100000 ? "many" : "few", (unsigned long long)wrong, (unsigned long long)stops, (unsigned long long)on);
    return wrong || on;
}
