void use(char*);
__attribute__((noinline)) int Deep_down_at_(int n,const int*at){ int r=at[2]+n; if(n<0){ char b[80000]; use(b); return b[at[0]]; } if(n==0) return r; r=Deep_down_at_(n-1,at); return r^at[3]; }
void use(char*b){ b[0]=1; __asm__(""::"r"(b):"memory"); }
