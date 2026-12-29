// A search tree: an object owns two others, and sees its parent.
#define FIELDS STRONG left, right; BACK parent;
#define UNTIE(o) ((o)->parent = 0)
#define DROP(o) unsee((o)->parent)
#define WATCHED 0
#include "refs.h"

static STRONG root;

static void insert(uint64_t key) {
    LOCAL parent = NIL, o = owned(root);
    int right = 0;
    while (is(o)) { parent = o; right = key > at(o)->key; if (key == at(o)->key) { at(o)->value++; return; } o = owned(right ? at(o)->right : at(o)->left); }
    Object *new = take();
    new->key = key; new->value = 1; new->left = own(NIL); new->right = own(NIL); FIRST(new->parent, tie(parent));
    keep(!is(parent) ? &root : right ? &at(parent)->right : &at(parent)->left, own(named(new)));
}

static inline LOCAL first(LOCAL o) { while (is(owned(at(o)->left))) o = owned(at(o)->left); return o; }

static inline LOCAL after(LOCAL o) {
    if (is(owned(at(o)->right))) return first(owned(at(o)->right));
    LOCAL up = back(at(o)->parent);
    while (is(up) && same(o, owned(at(up)->right))) { o = up; up = back(at(up)->parent); }
    return up;
}

static LOCAL find(uint64_t key) {
    LOCAL o = owned(root);
    while (is(o) && at(o)->key != key) o = owned(key > at(o)->key ? at(o)->right : at(o)->left);
    return o;
}

// Puts `b`, which may be nil, where `a` is, and hands `a` out.
static STRONG replace(LOCAL a, STRONG b) {
    LOCAL up = back(at(a)->parent), below = owned(b);
    STRONG *slot = !is(up) ? &root : same(owned(at(up)->left), a) ? &at(up)->left : &at(up)->right;
    STRONG out = moved(slot);
    keep(slot, b);
    if (is(below)) SET(at(below)->parent, tie(up));
    return out;
}

static void erase(LOCAL o) {
    STRONG left = moved(&at(o)->left), right = moved(&at(o)->right);
    if (!is(owned(left))) replace(o, right);
    else if (!is(owned(right))) replace(o, left);
    else {
        LOCAL next = first(owned(right));
        STRONG n = right;
        if (!same(next, owned(right))) {
            n = replace(next, moved(&at(next)->right));
            keep(&at(next)->right, right);
            SET(at(owned(right))->parent, tie(next));
        }
        replace(o, n);
        keep(&at(next)->left, left);
        SET(at(owned(left))->parent, tie(next));
    }
    give(at(o));
}

static uint64_t *keys, many;

__attribute__((noinline)) static uint64_t look(void) {
    uint64_t sum = 0;
    for (uint64_t i = 0; i < many; i++) sum += at(find(keys[i]))->value;
    return sum;
}

__attribute__((noinline)) static uint64_t walk(void) {
    uint64_t sum = 0;
    for (LOCAL o = first(owned(root)); is(o); o = after(o)) sum = sum * 3 + at(o)->key;
    return sum;
}

// Takes one in 4 keys out, and puts others in.
__attribute__((noinline)) static uint64_t churn(void) {
    for (uint64_t i = 0; i < many; i += 4) { erase(find(keys[i])); keys[i] += 2; insert(keys[i]); }
    return at(owned(root))->key;
}

int main(int count, char **words) {
    many = count > 1 ? strtoull(words[1], 0, 10) : 1000;
    open_pool(); keys = malloc(many * sizeof *keys);
    // far enough apart that they stay different
    for (uint64_t i = 0; i < many; i++) keys[i] = i << 32;
    for (uint64_t i = many - 1; i > 0; i--) { uint64_t j = next_random() % (i + 1), t = keys[i]; keys[i] = keys[j]; keys[j] = t; }
    for (uint64_t i = 0; i < many; i++) insert(keys[i]);
    MEASURE("tree-find", many, look());
    MEASURE("tree-walk", many, walk());
    MEASURE("tree-churn", many / 4, churn());
}
