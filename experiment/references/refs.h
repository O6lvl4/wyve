// The ways to refer to an object that are compared here. One is chosen with -DWAY=…
//
//   0  plain pointers, malloc
//   1  plain pointers, the allocator of the others. Only the references differ between this and the next
//   2  a place and a number in 64 bits, compared at every use
//   3  the same, but only a weak reference is compared, when it is read: what a compiler could do where nothing is freed
//   4  a pointer and a number, 16 bytes, compared at every use
//   5  an owner is a plain pointer, a weak reference is a pointer and a number, 16 bytes, compared when it is read
//   6  the same in 8 bytes: 44 bits of the pointer, whose last three are 0, and 20 of the number
//   7  as 6, and an object may have several owners, which are counted. A variable is only counted where something
//      is freed while it is in use: what a compiler could leave of the counting (Perceus)
//
// STRONG and WEAK are what an object keeps, LOCAL is what a variable of a function has.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <time.h>

#ifndef WAY
#error "say which with -DWAY=0 to 7"
#endif

#define NUMBERED (WAY >= 2)
typedef struct Object Object;

#if WAY == 2
typedef uint64_t STRONG, WEAK, LOCAL;
#elif WAY == 3
typedef uint64_t STRONG, WEAK; typedef Object *LOCAL;
#elif WAY == 4
typedef struct { Object *at; uint64_t number; } STRONG; typedef STRONG WEAK, LOCAL;
#elif WAY == 5
typedef Object *STRONG, *LOCAL; typedef struct { Object *at; uint64_t number; } WEAK;
#elif WAY >= 6
typedef Object *STRONG, *LOCAL; typedef uint64_t WEAK;
#else
typedef Object *STRONG, *WEAK, *LOCAL;
#endif

struct Object {
#if NUMBERED
    uint32_t number;      // one more each time the place is freed
    uint32_t owners;      // only counted by way 7
#endif
#ifdef PAD
    uint64_t room;        // with plain pointers: what the size alone costs
#endif
    uint64_t key, value;
    FIELDS
};

// The place of all objects: address space that is there from the start, so that it never moves.
static char *base;
#define LAST (WAY >= 6 ? 0xFFFFFu : 0xFFFFFFFFu)      // a place with this number is used up, and never taken again
static uint64_t used = 64, gone;      // the first bytes are nil, whose number is never asked for
#define ROOM (1ull << 34)
static void open_pool(void) {
    base = mmap(0, ROOM, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANON | MAP_NORESERVE, -1, 0);
    if (base == MAP_FAILED) { perror("mmap"); exit(1); }
#if NUMBERED
    ((Object *)base)->number = LAST;
#endif
}
static inline void dead(void) { __builtin_trap(); }

static inline Object *take(void) {
#if WAY == 0
    return malloc(sizeof(Object));
#else
    if (gone) {
        Object *o = (Object *)(base + gone); gone = o->key;
#if WAY == 7
        o->owners = 1;
#endif
        return o;
    }
    Object *o = (Object *)(base + used); used += sizeof(Object);
    if (used > ROOM) dead();
#if NUMBERED
    o->number = 1; o->owners = 1;
#endif
    return o;
#endif
}
// One owner less.
static inline void give(Object *o) {
#if WAY == 7
    if (--o->owners) return;
#endif
#if WAY == 0
    free(o);
#else
#if NUMBERED
    if (++o->number == LAST) return;
#endif
    o->key = gone; gone = (uint64_t)((char *)o - base);
#endif
}

#define PACK(o) ((uint64_t)(o)->number << 32 | (uint64_t)((char *)(o) - base) >> 3)
#define PLACE(r) ((Object *)(base + ((uint64_t)(uint32_t)(r) << 3)))

#if WAY == 2
#define NIL 0
static inline int is(LOCAL l) { return l != 0; }
static inline int same(LOCAL a, LOCAL b) { return a == b; }
static inline Object *at(LOCAL l) { Object *o = PLACE(l); if (__builtin_expect(o->number != l >> 32, 0)) dead(); return o; }
static inline LOCAL named(Object *o) { return PACK(o); }
static inline LOCAL owned(STRONG s) { return s; }
static inline LOCAL seen(WEAK w) { return w; }
static inline STRONG own(LOCAL l) { return l; }
static inline WEAK see(LOCAL l) { return l; }
#elif WAY == 3
#define NIL 0
static inline int is(LOCAL l) { return l != 0; }
static inline int same(LOCAL a, LOCAL b) { return a == b; }
static inline Object *at(LOCAL l) { return l; }
static inline LOCAL named(Object *o) { return o; }
static inline LOCAL owned(STRONG s) { return s ? PLACE(s) : 0; }
static inline LOCAL seen(WEAK w) { if (!w) return 0; Object *o = PLACE(w); if (__builtin_expect(o->number != w >> 32, 0)) dead(); return o; }
static inline STRONG own(LOCAL l) { return l ? PACK(l) : 0; }
static inline WEAK see(LOCAL l) { return l ? PACK(l) : 0; }
#elif WAY == 4
#define NIL ((LOCAL){0, 0})
static inline int is(LOCAL l) { return l.at != 0; }
static inline int same(LOCAL a, LOCAL b) { return a.at == b.at; }
static inline Object *at(LOCAL l) { if (__builtin_expect(l.at->number != l.number, 0)) dead(); return l.at; }
static inline LOCAL named(Object *o) { return (LOCAL){o, o->number}; }
static inline LOCAL owned(STRONG s) { return s; }
static inline LOCAL seen(WEAK w) { return w; }
static inline STRONG own(LOCAL l) { return l; }
static inline WEAK see(LOCAL l) { return l; }
#elif WAY == 5
#define NIL 0
static inline int is(LOCAL l) { return l != 0; }
static inline int same(LOCAL a, LOCAL b) { return a == b; }
static inline Object *at(LOCAL l) { return l; }
static inline LOCAL named(Object *o) { return o; }
static inline LOCAL owned(STRONG s) { return s; }
static inline LOCAL seen(WEAK w) { if (w.at && __builtin_expect(w.at->number != w.number, 0)) dead(); return w.at; }
static inline STRONG own(LOCAL l) { return l; }
static inline WEAK see(LOCAL l) { return (WEAK){l, l ? l->number : 0}; }
#elif WAY >= 6
#define NIL 0
static inline int is(LOCAL l) { return l != 0; }
static inline int same(LOCAL a, LOCAL b) { return a == b; }
static inline Object *at(LOCAL l) { return l; }
static inline LOCAL named(Object *o) { return o; }
static inline LOCAL owned(STRONG s) { return s; }
static inline LOCAL seen(WEAK w) { if (!w) return 0; Object *o = (Object *)((w & ((1ull << 44) - 1)) << 3); if (__builtin_expect(o->number != w >> 44, 0)) dead(); return o; }
static inline STRONG own(LOCAL l) { return l; }
static inline WEAK see(LOCAL l) { return l ? (uint64_t)l->number << 44 | (uint64_t)l >> 3 : 0; }
#else
#define NIL 0
static inline int is(LOCAL l) { return l != 0; }
static inline int same(LOCAL a, LOCAL b) { return a == b; }
static inline Object *at(LOCAL l) { return l; }
static inline LOCAL named(Object *o) { return o; }
static inline LOCAL owned(STRONG s) { return s; }
static inline LOCAL seen(WEAK w) { return w; }
static inline STRONG own(LOCAL l) { return l; }
static inline WEAK see(LOCAL l) { return l; }
#endif

// An owner that is taken out leaves nil, and one that is written over has what it owned freed. With plain
// pointers both are the duty of whoever writes the program.
static inline STRONG moved(STRONG *from) { STRONG s = *from; if (NUMBERED) *from = own(NIL); return s; }
static inline void keep(STRONG *to, STRONG s) { if (NUMBERED && __builtin_expect(is(owned(*to)), 0)) give(at(owned(*to))); *to = s; }

// A variable is asked again after something was freed. Where every use is compared, there is no need to.
#if WAY == 3 || WAY == 5 || WAY == 6
#define NOTE(l) uint32_t noted = (l)->number
#define STILL(l) do { if (__builtin_expect((l)->number != noted, 0)) dead(); } while (0)
#elif WAY == 7
#define NOTE(l) Object *held_ = (l); held_->owners++
#define STILL(l) give(held_)
#else
#define NOTE(l) do { } while (0)
#define STILL(l) do { } while (0)
#endif

static uint64_t luck = 88172645463325252ull;
static inline uint64_t next_random(void) { luck ^= luck << 13; luck ^= luck >> 7; luck ^= luck << 17; return luck; }
#ifdef __APPLE__
static double now(void) { return (double)clock_gettime_nsec_np(CLOCK_UPTIME_RAW); }
#else
static double now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1e9 + t.tv_nsec; }
#endif

// Runs `work` again and again for a while, at least 200000 steps between two looks at the clock, and says the least
// time of one step, and a sum of what came out of the first rounds, which has to be the same for all ways.
#define MEASURE(name, steps, work) do { \
    double least = 1e300, end = now() + 150e6; uint64_t sum = 0, laps = 200000 / (steps) + 1; \
    for (int rounds = 0; rounds < 5 || (now() < end); rounds++) { \
        uint64_t s = 0; double t = now(); \
        for (uint64_t lap = 0; lap < laps; lap++) { __asm__ volatile("" ::: "memory"); s = s * 31 + work; } \
        t = now() - t; if (t < least) least = t; if (rounds < 5) sum = sum * 31 + s; \
    } \
    printf("%s %.4f %llu\n", name, least / (double)((steps) * laps), (unsigned long long)sum); } while (0)
