// A cache that forgets what was not used for longest: a table that sees the objects, and a list that owns them.
#define FIELDS STRONG next; WEAK before, chain;
#include "refs.h"

static STRONG newest;
static WEAK oldest, *table;
static uint64_t capacity, held, mask;

static inline uint64_t place(uint64_t key) { return (key * 0x9E3779B97F4A7C15ull >> 32) & mask; }

static LOCAL find(uint64_t key) {
    LOCAL o = seen(table[place(key)]);
    while (is(o) && at(o)->key != key) o = seen(at(o)->chain);
    return o;
}

// Takes it out of the list, and hands it out.
static STRONG unlink_(LOCAL o) {
    LOCAL before = seen(at(o)->before), next = owned(at(o)->next);
    STRONG *slot = is(before) ? &at(before)->next : &newest;
    STRONG out = moved(slot);
    keep(slot, moved(&at(o)->next));
    if (is(next)) at(next)->before = see(before); else oldest = see(before);
    return out;
}

static void push(STRONG s) {
    LOCAL o = owned(s), next = owned(newest);
    at(o)->before = see(NIL);
    if (is(next)) at(next)->before = see(o); else oldest = see(o);
    keep(&at(o)->next, moved(&newest));
    keep(&newest, s);
}

static void forget(void) {
    LOCAL o = seen(oldest);
    unlink_(o);
    WEAK *slot = &table[place(at(o)->key)];
    LOCAL p = seen(*slot);
    if (same(p, o)) *slot = at(o)->chain;
    else { while (!same(seen(at(p)->chain), o)) p = seen(at(p)->chain); at(p)->chain = at(o)->chain; }
    give(at(o)); held--;
}

static uint64_t get(uint64_t key) {
    LOCAL o = find(key);
    if (is(o)) { if (!same(o, owned(newest))) push(unlink_(o)); return at(o)->value; }
    if (held == capacity) forget();
    Object *new = take();
    new->key = key; new->value = key * 3; new->chain = table[place(key)]; new->next = own(NIL); new->before = see(NIL);
    table[place(key)] = see(named(new));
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
