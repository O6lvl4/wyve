// What numbers_that_drift.wyv says, against the same in C: from small numbers, from some around the limits at which fewer questions are asked, and from some so
// near the ends of the type that a step may not fit. Where one does not, the program in Wyve stops, which is looked at in a process of its own.
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/resource.h>
#include <sys/wait.h>
#include <unistd.h>
#define ARGS const uint8_t *, uint64_t
int32_t Drifting_steps_count_from_(ARGS, int32_t), Drifting_low_count_from_(ARGS, int32_t), Drifting_depth_count_from_(ARGS, int32_t), Drifting_doubled_count_from_(ARGS, int32_t);
int32_t Drifting_before_count_from_last_(ARGS, int32_t, int32_t);
int64_t Drifting_balance_count_from_(ARGS, int64_t);
int32_t Drifting_least_count_from_start_(ARGS, int32_t, int32_t), Drifting_most_count_from_start_(ARGS, int32_t, int32_t), Drifting_back_count_from_start_(ARGS, int32_t, int32_t);
int64_t Drifting_span_count_from_start_most_(ARGS, int32_t, int32_t, int32_t);

static uint64_t seed = 88172645463325252u;
static uint64_t dice(uint64_t n) { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return (seed >> 11) % n; }

// 128 bits have room for all; `over` if a step leaves those of the type
static int64_t model(int which, const uint8_t *xs, uint64_t n, int64_t from, int64_t last, bool *over)
{
    int64_t high = which == 1 ? INT64_MAX : INT32_MAX, low = -high - 1;
    __int128 v = from, best = 0, least = last, most = which == 8 ? -last : last;
    for (uint64_t i = 0; i < n; i++) {
        int x = xs[i];
#define STEP(d) do { v += (d); *over |= v > high || v < low; } while (0)
        if (which == 0) { if (x > 127) { STEP(x); STEP(-127); } else { STEP(-127); STEP(x); } }
        if (which == 1) STEP(x - 127);
        if (which == 2) STEP(x - 128);
        if (which == 3) { if (x == '(') STEP(1); else if (x == ')') STEP(-1); }
        if (which == 4) { STEP(last); last = x - 100; }
        if (which == 5) { if (x == 0) STEP(v); else STEP(-1); }
        if (which >= 6) STEP(x - 128);
        if (*over) return 0;
        if (v < least) least = v;
        if (v > most) most = v;
        if (which == 9 && x == 7) v = least;
        if (which < 2 && v > best) best = v;
        if (which == 2 && v < best) best = v;
        if (which == 3 && x == '(' && v > best) best = v;
    }
    return (int64_t)(which < 4 ? best : which == 6 ? least : which == 7 ? most : which == 8 ? most - least : v);
}

static int64_t ask(int which, const uint8_t *xs, uint64_t n, int64_t from, int64_t last)
{
    switch (which) {
    case 0: return Drifting_steps_count_from_(xs, n, (int32_t)from);
    case 1: return Drifting_balance_count_from_(xs, n, from);
    case 2: return Drifting_low_count_from_(xs, n, (int32_t)from);
    case 3: return Drifting_depth_count_from_(xs, n, (int32_t)from);
    case 4: return Drifting_before_count_from_last_(xs, n, (int32_t)from, (int32_t)last);
    case 5: return Drifting_doubled_count_from_(xs, n, (int32_t)from);
    case 6: return Drifting_least_count_from_start_(xs, n, (int32_t)from, (int32_t)last);
    case 7: return Drifting_most_count_from_start_(xs, n, (int32_t)from, (int32_t)last);
    case 8: return Drifting_span_count_from_start_most_(xs, n, (int32_t)from, (int32_t)last, (int32_t)-last);
    default: return Drifting_back_count_from_start_(xs, n, (int32_t)from, (int32_t)last);
    }
}

int main(void)
{
    static uint8_t xs[3000];
    long fits = 0, wrong = 0, stops = 0, goes = 0;
    struct rlimit none = {0, 0};
    setrlimit(RLIMIT_CORE, &none);
    for (int go = 0; go < 200000; go++) {
        int which = (int)dice(10), kind = (int)dice(4);
        uint64_t n = go % 8 ? dice(200) : dice(3000);
        for (uint64_t i = 0; i < n; i++) xs[i] = which == 3 ? (uint8_t)"() x"[dice(4)] : which == 5 && dice(200) ? 1 : (uint8_t)(kind == 1 ? dice(256) : kind == 2 ? dice(140) : 110 + dice(146));
        int bits = which == 1 ? 63 : 31, at = (int)dice(5);
        int64_t near = (int64_t)dice(2000) - 1000, from = near, last = (int64_t)dice(2000) - 1000;
        if (at == 1) from = ((int64_t)1 << (bits - 1 - dice(2))) + near;
        if (at == 2) from = -((int64_t)1 << (bits - 1 - dice(2))) + near;
        if (at == 3) from = (which == 1 ? INT64_MAX : INT32_MAX) - (int64_t)dice(3000);
        if (at == 4) from = (which == 1 ? INT64_MIN : INT32_MIN) + (int64_t)dice(3000);
        if (which >= 6 && dice(4)) last = which == 7 ? INT32_MIN : INT32_MAX;
        bool over = false;
        int64_t want = model(which, xs, n, from, last, &over);
        if (!over) { fits++; wrong += ask(which, xs, n, from, last) != want; continue; }
        if (stops >= 400) continue;
        stops++;
        fflush(stdout);
        pid_t child = fork();
        if (child == 0) { freopen("/dev/null", "w", stderr); ask(which, xs, n, from, last); _exit(0); }
        int status = 0;
        waitpid(child, &status, 0);
        goes += WIFEXITED(status) && WEXITSTATUS(status) == 0;
    }
    printf("%s, %ld wrong; %ld have to stop, %ld go on\n", fits > 50000 ? "many" : "too few", wrong, stops, goes);
    return wrong || goes;
}
