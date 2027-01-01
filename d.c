#include <stdio.h>
#include <stdint.h>
int late(void); int ask(void){ return 1; }
void use(void *p){ uintptr_t s; __asm__ volatile("mov %0, sp" : "=r"(s)); static int n; if (!n++) printf("row place %% 16 = %d, sp %% 16 = %d\n", (int)((uintptr_t)p % 16), (int)(s % 16)); fflush(stdout); }
int main(void){ printf("row late gives %d\n", late()); }
