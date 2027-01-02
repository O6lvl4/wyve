#include <stdio.h>
long long wyve_argc; char **wyve_argv;
int WYVProgram_main(void);
int main(int n, char **a) { wyve_argc = n; wyve_argv = a; int r = WYVProgram_main(); fflush(stdout); return r; }
