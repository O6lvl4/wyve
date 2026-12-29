// A list: each object owns the next.
#define FIELDS STRONG next;
#define UNTIE(o) do { } while (0)
#define DROP(o) do { } while (0)
#define WATCHED 0
#include "refs.h"

static STRONG head;

// `n` objects, linked in an order that is not the one in memory.
static void build(uint64_t n) {
    LOCAL *all = malloc(n * sizeof *all);
    for (uint64_t i = 0; i < n; i++) { Object *o = take(); o->key = i; o->value = i * 7; o->next = own(NIL); all[i] = named(o); }
    for (uint64_t i = n - 1; i > 0; i--) { uint64_t j = next_random() % (i + 1); LOCAL t = all[i]; all[i] = all[j]; all[j] = t; }
    for (uint64_t i = 0; i + 1 < n; i++) at(all[i])->next = own(all[i + 1]);
    head = own(all[0]);
    free(all);
}

__attribute__((noinline)) static uint64_t walk(void) {
    uint64_t sum = 0;
    for (LOCAL o = owned(head); is(o); o = owned(at(o)->next)) sum += at(o)->value;
    return sum;
}

// Every 8th object is freed, and a new one put in after it.
__attribute__((noinline)) static uint64_t churn(void) {
    uint64_t sum = 0, i = 0;
    for (LOCAL o = owned(head); is(o); o = owned(at(o)->next)) {
        sum += at(o)->value;
        if (++i % 8) continue;
        LOCAL old = owned(at(o)->next);
        if (!is(old)) break;
        NOTE(o);
        moved(&at(o)->next);
        STRONG rest = moved(&at(old)->next);
        uint64_t value = at(old)->value + 1;
        give(at(old));
        STILL(o);
        Object *new = take();
        new->key = i; new->value = value; new->next = rest;
        keep(&at(o)->next, own(named(new)));
    }
    return sum;
}

int main(int count, char **words) {
    uint64_t n = count > 1 ? strtoull(words[1], 0, 10) : 1000;
    open_pool(); build(n);
    MEASURE("list-walk", n, walk());
    MEASURE("list-churn", n, churn());
}
