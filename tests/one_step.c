// Sums as they are, next to those of one_step.wyv, which have to stop where a sum on the way does not fit.
#include <signal.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/wait.h>
#include <unistd.h>
extern int OneStep_sum_count_from_(const int *, size_t, int), OneStep_sumAfterFirst_count_(const int *, size_t), OneStep_rows_count_(const int *, size_t);
struct reading { int at, value; };
extern int OneStep_values_count_(const struct reading *, size_t);
static uint64_t seed = 88172645463325252u;
static uint32_t any(void) { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return (uint32_t)(seed >> 16); }

static int number(int kind)
{
    switch (kind) {
    case 0: return any() % 1000;
    case 1: return (int)(any() % 1000) - 500;
    case 2: return (int)(any() % (1 << 22)) - (1 << 21);
    case 3: return any() % 40 ? (int)(any() % 9) - 4 : (int)any();
    case 4: return any() % 200 ? (int)(any() % 9) : INT32_MIN + (int)(any() % 9);
    case 5: return any() % 200 ? 0 : (any() % 2 ? INT32_MAX - (int)(any() % 9) : -(1 << 20) - (int)(any() % 3) + 1);
    default: return any() % 2097152;
    }
}

// What it is, or that it does not fit on the way
static int is_whole(const int *x, size_t n, int start, int *sum)
{
    *sum = start;
    for (size_t i = 0; i < n; i++) if (__builtin_add_overflow(*sum, x[i], sum)) return 0;
    return 1;
}

// so that no system keeps a record of each crash, which takes it longer than all the rest
static void stopped(int how) { (void)how; _exit(3); }

static int stops(const int *x, size_t n, int start)
{
    fflush(stdout);
    pid_t p = fork();
    if (p == 0) { signal(SIGTRAP, stopped); signal(SIGILL, stopped); volatile int s = OneStep_sum_count_from_(x, n, start); (void)s; _exit(0); }
    int how;
    waitpid(p, &how, 0);
    return WIFEXITED(how) && WEXITSTATUS(how) == 3;
}

int main(void)
{
    // nothing may be read after the last one, or before the first
    size_t page = (size_t)sysconf(_SC_PAGESIZE), room = 4 * page;
    char *m = mmap(0, room + 2 * page, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANON, -1, 0);
    mprotect(m, page, PROT_NONE), mprotect(m + page + room, page, PROT_NONE);
    int starts[] = {0, 0, 1 << 30, -(1 << 30), INT32_MIN, INT32_MIN + 7, INT32_MAX - 5000, -(1 << 30) - 1};
    int wrong = 0, fit = 0, not = 0;
    for (int r = 0; r < 40000; r++) {
        size_t n = any() % (r % 8 ? 300 : 4000);
        int *x = r % 2 ? (int *)(m + page + room) - n : (int *)(m + page), sum;
        int kind = any() % 7, start = starts[any() % 8];
        for (size_t i = 0; i < n; i++) x[i] = number(kind);
        if (is_whole(x, n, start, &sum)) {
            fit++;
            wrong += OneStep_sum_count_from_(x, n, start) != sum;
        } else if (not < 300) {
            not++;
            wrong += !stops(x, n, start);
        }
        if (n > 0 && is_whole(x + 1, n - 1, 0, &sum)) wrong += OneStep_sumAfterFirst_count_(x, n) != sum;
        static struct reading rs[4000];
        for (size_t i = 0; i < n; i++) rs[i] = (struct reading){any() % 100, x[i]};
        if (is_whole(x, n, 0, &sum)) wrong += OneStep_values_count_(rs, n) != sum;
        int most = 0, fine = 1;
        for (size_t k = 0; k + 20 <= n; k += 20) {
            fine = fine && is_whole(x + k, 20, 0, &sum);
            most = sum > most ? sum : most;
        }
        if (fine) wrong += OneStep_rows_count_(x, n) != most;
    }
    printf("%d wrong, %s\n", wrong, fit > 10000 && not >= 300 ? "enough of both" : "too few");
    return wrong != 0;
}
