// What numbers_from_lists.wyv says, against the same in C: lists of up to 300 bytes, with numbers of up to 20 digits, and some with bytes that are no digits, so
// that a number can be below 0. Where the sum does not fit 64 bits on the way, or a number 32 for the largest, the list is left out: there the program in
// Wyve stops.
#include <stdint.h>
#include <stdio.h>
int64_t Lists_sumOf_count_(const uint8_t *, uint64_t), Lists_sumAndCountOf_count_(const uint8_t *, uint64_t);
int32_t Lists_largestOf_count_(const uint8_t *, uint64_t);

static uint64_t seed = 88172645463325252u;
static uint64_t dice(uint64_t n) { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return (seed >> 11) % n; }

int main(void)
{
    static uint8_t list[300];
    long all = 0, wrong = 0, left = 0;
    for (int go = 0; go < 400000; go++) {
        uint64_t n = go % 4 ? dice(100) : dice(301), longest = 1 + dice(20), odd = dice(4) ? 0 : 1 + dice(20);
        for (uint64_t i = 0, k = dice(longest + 1); i < n; i++) {
            if (k == 0) { list[i] = ','; k = dice(longest + 1); } else { list[i] = odd && dice(odd) == 0 ? (uint8_t)dice(256) : (uint8_t)('0' + dice(10)); k--; }
        }
        int32_t most = 0, small = 0;
        int large = 0;
        for (uint64_t i = 0; i < n; i++) {
            if (list[i] == ',') { if (small > most) most = small; small = 0; }
            else { large |= __builtin_mul_overflow(small, 10, &small); large |= __builtin_add_overflow(small, list[i], &small); large |= __builtin_sub_overflow(small, 48, &small); }
        }
        if (!large) { all++; wrong += Lists_largestOf_count_(list, n) != (small > most ? small : most); }
        int64_t sum = 0, value = 0, many = 1;
        int over = 0;
        for (uint64_t i = 0; i < n; i++) {
            if (list[i] == ',') { over |= __builtin_add_overflow(sum, value, &sum); value = 0; many++; }
            else { over |= __builtin_mul_overflow(value, 10, &value); over |= __builtin_add_overflow(value, list[i], &value); over |= __builtin_sub_overflow(value, 48, &value); }
        }
        over |= __builtin_add_overflow(sum, value, &sum) || sum > INT64_MAX - 400;
        if (over) { left++; continue; }
        all += 2;
        wrong += Lists_sumOf_count_(list, n) != sum;
        wrong += Lists_sumAndCountOf_count_(list, n) != sum + many;
    }
    printf("%s, %s, %ld wrong\n", all > 500000 ? "many" : "too few", left > 1000 ? "some left out" : "none left out", wrong);
    return wrong != 0;
}
