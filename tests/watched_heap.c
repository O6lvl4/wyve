// The book of a heap that is watched: `tests/scripts/watched.wyv` puts a call to one of these into each function of `selfhost/sources/heap.ll`. The heap itself works as it
// always does. What it does is compared with what is written here, which shares no code with it. It stops with `watched heap: …` at the first thing that is wrong.
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include "watched_pool.c"

enum { PIECE = 65536, HEAD = 64, PLACES = (PIECE - HEAD) / 8, NEVER = 0, LIVE = 1, GONE = 2 };
// A piece of the heap: how large its places are, what is in each of them, and as which object of the thread it was made
typedef struct Piece { uintptr_t at; uint64_t size, strong; uint8_t is[PLACES]; uint64_t made[PLACES]; struct Piece *next; } Piece;
static Piece *pieces[1 << 16];
static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;
static _Atomic uint64_t calls, objects, releases;

// The pools of a thread that let all go at once: how many objects there were when each began. `standing` are those that did not go yet, one above the other.
static _Thread_local uint64_t count, pools[4096], depth;
static _Thread_local struct { uintptr_t *at; uint64_t many, room; } standing;

static void wrong(const char *what, uintptr_t object) {
    fflush(stdout); fprintf(stderr, "watched heap: %s (%p)\n", what, (void *)object); fflush(stderr); abort();
}
static Piece *piece(uintptr_t a) {
    uintptr_t at = a & ~(uintptr_t)(PIECE - 1);
    for (Piece *p = pieces[(at >> 16) & 65535]; p; p = p->next) { if (p->at == at) { return p; } }
    return 0;
}
// The place that `a` is in, or -1 if it is between two, or before the first
static long place(Piece *p, uintptr_t a) { uint64_t in = a - p->at; return in < HEAD ? -1 : (long)((in - HEAD) / p->size); }
static uintptr_t start(Piece *p, long i) { return p->at + HEAD + (uint64_t)i * p->size; }

void wyve_watch_made(uintptr_t object, uint64_t size, uint64_t strong) {
    pthread_mutex_lock(&lock); objects++;
    Piece *p = piece(object);
    if (!p) {
        p = calloc(1, sizeof *p); p->at = object & ~(uintptr_t)(PIECE - 1); p->size = size; p->strong = strong;
        p->next = pieces[(p->at >> 16) & 65535]; pieces[(p->at >> 16) & 65535] = p;
    }
    if (p->size != size || p->strong != strong) { wrong("an object is made in a piece for objects of another kind", object); }
    long i = place(p, object);
    if (i < 0 || start(p, i) != object) { wrong("an object is made where no place begins", object); }
    if (p->is[i] == LIVE) { wrong("an object is made where one is that did not go", object); }
    p->is[i] = LIVE; p->made[i] = ++count; pthread_mutex_unlock(&lock);
    if (depth > 0) {
        if (standing.many == standing.room) { standing.room = standing.room * 2 + 64; standing.at = realloc(standing.at, standing.room * sizeof *standing.at); }
        standing.at[standing.many++] = object;
    }
}
// `object` is one that is there
void wyve_watch_there(uintptr_t object) {
    if (!object) { return; }
    pthread_mutex_lock(&lock); calls++;
    Piece *p = piece(object); if (!p) { wrong("this is no address of an object", object); }
    long i = place(p, object); if (i < 0 || start(p, i) != object) { wrong("this is an address inside of an object, and not of one", object); }
    if (p->is[i] != LIVE) { wrong(p->is[i] == GONE ? "an object is used after it went" : "an object is used that was never made", object); }
    pthread_mutex_unlock(&lock);
}
// One more gives it up, so somebody must have it
void wyve_watch_lose(uintptr_t object) {
    if (!object) { return; }
    wyve_watch_there(object); uint32_t n = *(uint32_t *)object & 0x7FFFFFFF;
    if (n == 0) { wrong("an object is given up by more than had it", object); }
}
// The 8 bytes, or as many as `bytes`, at `offset` of what is at `at`. What is in no piece is an array or a string, which is for the watched `malloc`.
void wyve_watch_in(uintptr_t at, uint64_t offset, uint64_t bytes) {
    if (!at) { return; }
    pthread_mutex_lock(&lock); calls++;
    Piece *p = piece(at);
    if (p) {
        long i = place(p, at); if (i < 0) { wrong("the head of a piece is read or written as an object", at); }
        if (p->is[i] != LIVE) { wrong(p->is[i] == GONE ? "a property is used after its object went" : "a property is used of an object that was never made", at); }
        if (at + offset + bytes > start(p, i) + p->size) { wrong("more is read or written than the object has", at); }
    }
    pthread_mutex_unlock(&lock);
}
// What is noted may have gone, or be another one by now. But it is a place of an object, or the one word that stands for those that went.
void wyve_watch_noted(uintptr_t object, uintptr_t gone) {
    if (object == gone) { return; }
    pthread_mutex_lock(&lock); calls++;
    Piece *p = piece(object); if (!p) { wrong("what is noted is no address of an object", object); }
    long i = place(p, object); if (i < 0 || start(p, i) != object || p->is[i] == NEVER) { wrong("what is noted is no address of an object", object); }
    pthread_mutex_unlock(&lock);
}
// It goes. What is in it is no use to anybody from now on.
void wyve_watch_gone(uintptr_t object) {
    wyve_watch_there(object); releases++;
    pthread_mutex_lock(&lock); Piece *p = piece(object); long i = place(p, object); p->is[i] = GONE;
    if (p->size > 8) { memset((char *)object + 8, 0xDB, p->size - 8); }
    pthread_mutex_unlock(&lock);
}
void wyve_watch_enter(void) { if (depth == 4096) { wrong("too many pools in pools", 0); } pools[depth++] = standing.many; }
// All from `from` to `to` go at once. Strings and arrays in them were looked at, or there are none.
void wyve_watch_range(uintptr_t from, uintptr_t to, uint64_t size) {
    if (from == to) { return; }
    if (to < from) { wrong("a pool ends before it began", from); }
    pthread_mutex_lock(&lock); Piece *p = piece(from); if (!p) { wrong("a pool lets go of what is no piece", from); }
    if (p->size != size || (from - p->at - HEAD) % size != 0 || to > p->at + PIECE) { wrong("a pool lets go of something else than objects", from); }
    for (uintptr_t a = from; a < to; a += size) {
        long i = place(p, a); if (p->is[i] != LIVE) { wrong("an object goes twice", a); }
        p->is[i] = GONE; releases++; if (size > 8) { memset((char *)a + 8, 0xDB, size - 8); }
    }
    pthread_mutex_unlock(&lock);
}
// Everything that was made since the pool began must have gone
void wyve_watch_left(void) {
    if (depth == 0) { wrong("a pool ends that did not begin", 0); }
    uint64_t from = pools[--depth]; pthread_mutex_lock(&lock);
    for (uint64_t i = from; i < standing.many; i++) { Piece *p = piece(standing.at[i]); if (p->is[place(p, standing.at[i])] == LIVE) { wrong("an object stays after the pool that it was made in", standing.at[i]); } }
    pthread_mutex_unlock(&lock); standing.many = from;
}
// With `WATCHED=file` it says there how much it saw: a test that saw nothing says nothing
__attribute__((destructor)) static void last(void) {
    char *to = getenv("WATCHED"); if (!to) { return; }
    FILE *f = fopen(to, "a"); if (f) { fprintf(f, "%llu made, %llu went, %llu looked at\n", (unsigned long long)objects, (unsigned long long)releases, (unsigned long long)calls); fclose(f); }
}
