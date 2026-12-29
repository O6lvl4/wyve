// A cache that forgets what was not used for longest: a table that sees the objects, and a list that owns them.
#if WAY == 11
#define TABLE STRONG
#else
#define TABLE WEAK
#endif
#define FIELDS STRONG next; BACK before; TABLE chain;
#define UNTIE(o) ((o)->before = 0)
#define DROP(o) (unsee((o)->before), unsee((o)->chain))
#define WATCHED 1
#include "refs.h"

static STRONG newest;
static WEAK oldest;
static TABLE *table;
static uint64_t capacity, held, mask;

static inline uint64_t place(uint64_t key) { return (key * 0x9E3779B97F4A7C15ull >> 32) & mask; }

#if WAY == 11
static inline LOCAL listed(TABLE t) { return owned(t); }
static inline void enter(TABLE *slot, Object *new) { new->chain = *slot; *slot = new; new->owners++; }
static inline void leave(TABLE *slot, LOCAL o) { *slot = o->chain; o->chain = NIL; give(o); }
#else
static inline LOCAL listed(TABLE t) { return seen(t); }
static inline void enter(TABLE *slot, Object *new) { FIRST(new->chain, *slot); SET(*slot, see(named(new))); }
static inline void leave(TABLE *slot, LOCAL o) { SET(*slot, at(o)->chain); }
#endif

static LOCAL find(uint64_t key) {
    LOCAL o = listed(table[place(key)]);
    while (is(o) && at(o)->key != key) o = listed(at(o)->chain);
    return o;
}

// Takes it out of the list, and hands it out.
static STRONG unlink_(LOCAL o) {
    LOCAL before = back(at(o)->before), next = owned(at(o)->next);
    STRONG *slot = is(before) ? &at(before)->next : &newest;
    STRONG out = moved(slot);
    keep(slot, moved(&at(o)->next));
    if (is(next)) SET(at(next)->before, tie(before)); else SET(oldest, see(before));
    return out;
}

static void push(STRONG s) {
    LOCAL o = owned(s), next = owned(newest);
    SET(at(o)->before, tie(NIL));
    keep(&at(o)->next, moved(&newest));
    if (is(next)) SET(at(next)->before, tie(o)); else SET(oldest, see(o));
    keep(&newest, s);
}

static void forget(void) {
    LOCAL o = seen(oldest);
    unlink_(o);
    TABLE *slot = &table[place(at(o)->key)];
    LOCAL p = listed(*slot);
    if (same(p, o)) leave(slot, o);
    else { while (!same(listed(at(p)->chain), o)) p = listed(at(p)->chain); leave(&at(p)->chain, o); }
    give(at(o)); held--;
}

static uint64_t get(uint64_t key) {
    LOCAL o = find(key);
    if (is(o)) { if (!same(o, owned(newest))) push(unlink_(o)); return at(o)->value; }
    if (held == capacity) forget();
    Object *new = take();
    new->key = key; new->value = key * 3; new->next = own(NIL); FIRST(new->before, tie(NIL));
    enter(&table[place(key)], new);
    push(own(named(new))); held++;
    return 1;
}

static uint64_t *asked, many = 100000;

__attribute__((noinline)) static uint64_t use(void) {
    uint64_t sum = 0;
    for (uint64_t i = 0; i < many; i++) sum += get(asked[i]);
    return sum;
}

int main(int count, char **words) {
    capacity = count > 1 ? strtoull(words[1], 0, 10) : 1000;
    if (capacity > many / 4) many = capacity * 4;
    uint64_t size = 1; while (size < capacity) size *= 2;
    mask = size - 1;
    open_pool(); table = calloc(size, sizeof *table); asked = malloc(many * sizeof *asked);
    // most are in the cache; about one in ten is not
    for (uint64_t i = 0; i < many; i++) asked[i] = next_random() % 10 < 8 ? next_random() % (capacity / 2) : next_random() % (capacity * 2);
    MEASURE("lru-get", many, use());
}
