#define _GNU_SOURCE
#include <dlfcn.h>
#include <pthread.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <ucontext.h>
#include <unistd.h>
#include <sys/wait.h>
void Deep_all_at_into_count_(int,const int*,int*,size_t); int Deep_down_at_(int,const int*); int Deep_two_at_(int,const int*);
struct job{void*(*f)(void*);void*a;};
static void *with(void*p){ struct job j=*(struct job*)p; stack_t z={.ss_sp=malloc(262144),.ss_size=262144}; sigaltstack(&z,0); return j.f(j.a); }
static int attrs,made; int pthread_create(pthread_t*t,const pthread_attr_t*a,void*(*f)(void*),void*x){ static int(*real)(pthread_t*,const pthread_attr_t*,void*(*)(void*),void*); if(!real) real=dlsym(RTLD_NEXT,"pthread_create"); struct job*j=malloc(sizeof*j); j->f=f;j->a=x; attrs+=a!=0; made++; return real(t,a,with,j); }
static int out; static __thread int caller; static int depth,helpers; static int at[8]={0,1,2,3,4,5,6,7}; static int r[1<<20];
static void *big(void*_){ caller=1; for(int k=0;k<40;k++) Deep_all_at_into_count_(depth,at,r,1<<14); return 0; }
struct told{long guard,past,other,wrote,main;};
static void hit(int x,siginfo_t*i,void*c){ (void)x; ucontext_t*u=c; unsigned long at=(unsigned long)i->si_addr,sp;
#ifdef __x86_64__
 sp=u->uc_mcontext.gregs[REG_RSP];
#else
 sp=u->uc_mcontext.sp;
#endif
 struct told t={0,0,0,0,caller}; FILE*f=fopen("/proc/self/maps","r"); char l[400]; unsigned long text0=0,text1=0;
 while(fgets(l,400,f)){ unsigned long a,b; char p[8]; sscanf(l,"%lx-%lx %7s",&a,&b,p); if(p[2]=='x'&&!text0){text0=a;text1=b;}
  if(a<=at&&at<b){ t.guard=p[0]=='-'?(long)(b-a):-1; t.past=sp<a?(long)(a-sp):0; } if(a<=sp&&sp<b) t.other=p[1]=='w'; }
 if(t.other&&t.past){ unsigned long w=*(unsigned long*)sp; t.wrote=w>=text0&&w<text1+0x100000; }
 write(out,&t,sizeof t); _exit(0); }
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
int main(void){ int past=0,clean=0,fine=0,shown=0,mn=0; 
 for(int n=100;n<114;n++) for(int q=0;q<5;q++){ int p[2]; pipe(p); out=p[1]; fflush(stdout); pid_t c=fork();
  if(!c){ stack_t z={.ss_sp=malloc(262144),.ss_size=262144}; sigaltstack(&z,0); struct sigaction s={.sa_sigaction=hit,.sa_flags=SA_ONSTACK|SA_SIGINFO}; sigaction(SIGSEGV,&s,0); sigaction(SIGBUS,&s,0); depth=n; pthread_attr_t a; pthread_attr_init(&a); pthread_attr_setstacksize(&a,64<<20); pthread_t t; pthread_create(&t,&a,big,0); pthread_join(t,0); _exit(made>1?0:3); }
  close(p[1]); struct told t; int got=read(p[0],&t,sizeof t); close(p[0]); int st; waitpid(c,&st,0); helpers+=!(WIFEXITED(st)&&WEXITSTATUS(st)==3);
  if(got!=sizeof t) fine++; else if(t.main) mn++; else if(t.past&&t.other){ past++; if(shown++<2) printf("row depth %d: guard %ld bytes; the frame began %ld bytes BEHIND it, in memory that can be written; a return address there: %ld\n",n,t.guard,t.past,t.wrote);} else { clean++; if(shown++<2) printf("row depth %d: guard %ld bytes, stopped at it (sp past it by %ld)\n",n,t.guard,t.past);} }
 printf("row parallel loop: fine %d, stopped at the guard %d, BEHIND THE GUARD %d, in the caller %d; runs with helpers %d\n",fine,clean,past,mn,helpers);
 int (*fs[2])(int,const int*)={Deep_down_at_,Deep_two_at_}; for(int f=0;f<2;f++){ double b=1e18; volatile int s=0; for(int k=0;k<30;k++){ double t=now(); for(int i=0;i<20000;i++) s+=fs[f](1,at); t=(now()-t)/40000; if(t<b)b=t; } printf("row one call, frame of %d KB: %.1f ns\n",f?8:80,b); } }
int sysctlbyname(const char*n,void*o,size_t*l,void*a,size_t b){ (void)n;(void)a;(void)b; memset(o,0,*l); *(int*)o=4; return 0; }
