int each_letter(const char *s, void (*f)(void *, int), void *u) { int n = 0; for (; *s; s++, n++) f(u, *s); return n; }
