// Calls narrow.wyv, and is called by it, with numbers of 8 bits. On a 64-bit Arm that is not Apple's, nobody has to clear the bits above them in
// a register, whoever passes one or gives it back, and clang does not. So there they are set here on purpose, in assembly, as compiled code may leave
// them. Elsewhere the one who passes a number clears them, and these are plain functions.
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
int Narrow_twice_(uint8_t); int Narrow_isBeyondAscii_(uint8_t); int Narrow_pick_(bool); int Narrow_first_second_third_fourth_(int, uint8_t, bool, uint8_t);
uint8_t Narrow_same_(uint8_t); bool Narrow_not_(bool); int Narrow_takeByte_(uint32_t); int Narrow_takeBool_(uint32_t); size_t Narrow_countOf_(uint32_t);
#if defined(__aarch64__) && !defined(__APPLE__)
#define DIRT "movk w16, #0xabcd, lsl #16\n mov w17, #0x5600\n orr w16, w16, w17\n"
#define SET(r) " and " r ", " r ", #255\n orr " r ", " r ", w16\n"
__asm__(".text\n"
    ".globl given_byte\n.type given_byte, %function\ngiven_byte:\n mov w16, #0\n " DIRT SET("w0") " ret\n"
    ".globl given_bool\n.type given_bool, %function\ngiven_bool:\n and w0, w0, #1\n mov w16, #0\n " DIRT SET("w0") " ret\n"
    ".globl twice\ntwice:\n mov w16, #0\n " DIRT SET("w0") " b Narrow_twice_\n"
    ".globl beyond\nbeyond:\n mov w16, #0\n " DIRT SET("w0") " b Narrow_isBeyondAscii_\n"
    ".globl pick\npick:\n mov w16, #0\n " DIRT SET("w0") " b Narrow_pick_\n"
    ".globl four\nfour:\n mov w16, #0\n " DIRT SET("w1") SET("w2") SET("w3") " b Narrow_first_second_third_fourth_\n"
    ".globl same\nsame:\n mov w16, #0\n " DIRT SET("w0") " b Narrow_same_\n"
    ".globl not_\nnot_:\n mov w16, #0\n " DIRT SET("w0") " b Narrow_not_\n");
int twice(uint8_t); int beyond(uint8_t); int pick(bool); int four(int, uint8_t, bool, uint8_t); uint8_t same(uint8_t); bool not_(bool);
#else
#define APART __attribute__((noinline))
APART uint8_t given_byte(uint32_t x) { return (uint8_t)x; }
APART bool given_bool(uint32_t x) { return x & 1; }
#define twice Narrow_twice_
#define beyond Narrow_isBeyondAscii_
#define pick Narrow_pick_
#define four Narrow_first_second_third_fourth_
#define same Narrow_same_
#define not_ Narrow_not_
#endif
static int wrong;
static void is(const char *what, unsigned x, long got, long want) { if (got != want) { wrong = 1; printf("%s of %#x: %ld, not %ld\n", what, x, got, want); } }
int main(void)
{
    for (unsigned x = 0; x < 512; x++) {
        unsigned b = x & 255; bool o = x & 1;
        is("twice", x, twice((uint8_t)x), b * 2); is("isBeyondAscii", x, beyond((uint8_t)x), b >= 128); is("pick", x, pick(o), o);
        is("four", x, four(7, (uint8_t)x, o, (uint8_t)(x >> 1)), 7 + b * 10 + (o ? 5 : 0) + ((x >> 1) & 255)); is("same", x, same((uint8_t)x), b); is("not", x, not_(o), !o);
        is("takeByte", x, Narrow_takeByte_(x), b * 2); is("takeBool", x, Narrow_takeBool_(x), o); is("countOf", x, (long)Narrow_countOf_(x), b);
    }
    if (!wrong) { puts("all as they should be"); }
    return wrong;
}
