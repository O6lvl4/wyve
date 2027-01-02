// peak_of PROGRAM KIND FEW MANY: runs it with few rounds and with many, and says whether many need more memory than few. What a round made has to go with it.
#include <stdio.h>
#include <sys/resource.h>
#include <sys/wait.h>
#include <unistd.h>
static long run(char *program, char *kind, char *rounds) {
    pid_t p = fork(); int status; struct rusage u;
    if (p == 0) { execl(program, program, kind, rounds, (char *)0); _exit(127); }
    if (wait4(p, &status, 0, &u) < 0 || status != 0) { printf("stopped\n"); return -1; }
#ifdef __APPLE__
    return u.ru_maxrss / 1024;
#else
    return u.ru_maxrss;
#endif
}
int main(int c, char **v) {
    if (c != 5) { return 2; }
    long few = run(v[1], v[2], v[3]), many = run(v[1], v[2], v[4]);
    if (few < 0 || many < 0) { return 1; }
    if (many > few + 3072) { printf("grows from %ld KB to %ld KB\n", few, many); return 1; }
    return 0;
}
