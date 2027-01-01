#include <stdio.h>
extern long all(void) __asm__("D_all");
int main(void) { printf("%ld wrong\n", all()); return 0; }
