// What things.wyv calls: it counts what is open, and stops if something is used or closed that is not.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef struct { int name, open; char text[32]; } Thing;
static int made, there, most;
int thing_open(const char *name, Thing **out) {
  if (!strcmp(name, "none")) { *out = NULL; return 1; }
  Thing *t = malloc(sizeof *t); t->name = ++made; t->open = 1; snprintf(t->text, sizeof t->text, "%s", name);
  if (++there > most) most = there;
  *out = t; return 0;
}
Thing *thing_make(int fails) { Thing *t; return thing_open(fails ? "none" : "made", &t), t; }
void thing_close(Thing *t) { if (!t || !t->open) abort(); t->open = 0; there--; printf("-%d ", t->name); fflush(stdout); }
int thing_name(Thing *t) { if (!t || !t->open) abort(); return t->name; }
const char *thing_text(Thing *t, int which) { if (!t->open) abort(); return which ? t->text : NULL; }
int thing_both(Thing *a, Thing *b) { return thing_name(a) * 100 + thing_name(b); }
int things_there(void) { return there; }
int text_length(const char *s) { return (int)strlen(s); }
