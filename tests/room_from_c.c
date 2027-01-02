// More in an array than it has room for: only C can say so, and then the program stops at the door instead of reading what lies behind
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
typedef struct { int *at; int64_t room, had; } Hand;
int Door_sum_(int *, int64_t, int64_t, Hand *);
int main(int argc, char **argv)
{
    int *p = malloc(4 * sizeof *p); Hand h;
    for (int i = 0; i < 4; i++) p[i] = i + 1;
    printf("%d\n", Door_sum_(p, 4, atoi(argv[1]), &h));
}
