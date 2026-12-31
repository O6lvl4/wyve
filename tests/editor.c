// What Xcode's editor makes of a file: it reads with libclang, which goes on after fatal errors.
// editor <libclang> <file> <flags…> prints the errors; <file>@<text> where the first <text> in it is defined.
#include <dlfcn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef struct { const void *data; unsigned flags; } Str;
typedef struct { const void *data[2]; unsigned at; } Place;
typedef struct { int kind, more; const void *data[3]; } Cursor;
enum { KeepGoing = 0x200, Preamble = 0x4 };
static void *lib;
static void *named(const char *name) { void *f = dlsym(lib, name); if (!f) { fprintf(stderr, "libclang has no %s\n", name); exit(1); } return f; }
#define C(gives, name, takes) ((gives (*) takes)named("clang_" #name))
static char *read_all(const char *path) {
    FILE *f = fopen(path, "rb"); if (!f) return 0; fseek(f, 0, SEEK_END); long n = ftell(f); rewind(f);
    char *s = malloc((size_t)n + 1); if (fread(s, 1, (size_t)n, f) != (size_t)n) return 0; s[n] = 0; fclose(f); return s;
}
int main(int n, char **words) {
    if (n < 3) return 2;
    if (!(lib = dlopen(words[1], RTLD_NOW))) { fprintf(stderr, "%s\n", dlerror()); return 1; }
    char *file = words[2], *text = strchr(file, '@'); if (text) *text++ = 0;
    void *index = C(void *, createIndex, (int, int))(0, 0);
    void *unit = C(void *, parseTranslationUnit, (void *, const char *, char **, int, void *, unsigned, unsigned))(index, file, words + 3, n - 3, 0, 0, KeepGoing | Preamble);
    if (!unit) { fprintf(stderr, "nothing read\n"); return 1; }
    // as after a key is pressed: then it takes the `#import`s at the top from what it kept
    for (int k = 0; k < 3; k++) if (C(int, reparseTranslationUnit, (void *, unsigned, void *, unsigned))(unit, 0, 0, KeepGoing | Preamble)) { fprintf(stderr, "not read again\n"); return 1; }
    const char *(*shown)(Str) = C(const char *, getCString, (Str));
    if (!text) {
        unsigned all = C(unsigned, getNumDiagnostics, (void *))(unit);
        for (unsigned i = 0; i < all; i++) puts(shown(C(Str, formatDiagnostic, (void *, unsigned))(C(void *, getDiagnostic, (void *, unsigned))(unit, i), 1)));
        return 0;
    }
    char *source = read_all(file), *at = source ? strstr(source, text) : 0; if (!at) { fprintf(stderr, "%s is not in %s\n", text, file); return 1; }
    Place here = C(Place, getLocationForOffset, (void *, void *, unsigned))(unit, C(void *, getFile, (void *, const char *))(unit, file), (unsigned)(at - source));
    Cursor what = C(Cursor, getCursorReferenced, (Cursor))(C(Cursor, getCursor, (void *, Place))(unit, here));
    void *there = 0; unsigned line = 0, x, y; C(void, getSpellingLocation, (Place, void **, unsigned *, unsigned *, unsigned *))(C(Place, getCursorLocation, (Cursor))(what), &there, &line, &x, &y);
    printf("%s %u\n", there ? shown(C(Str, getFileName, (void *))(there)) : "nowhere", line);
    return 0;
}
