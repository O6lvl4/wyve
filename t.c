#define _GNU_SOURCE
#include <pthread.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include <sys/wait.h>
#include <signal.h>
#include <stdlib.h>
int Deep_down_at_(int,const int*);
static pthread_barrier_t ready,done; static int changed,n,at[8],answer;
static volatile unsigned char *theirs; static int out;
static void hit(int x){ int c=0; for(int i=0;i<200000;i++) c+=theirs[i]!=0x55; int r[2]={c,-1}; write(out,r,8); _exit(0); }
static void *high(void*_){ stack_t z={.ss_sp=malloc(65536),.ss_size=65536}; sigaltstack(&z,0); struct sigaction q={.sa_handler=hit,.sa_flags=SA_ONSTACK}; sigaction(SIGSEGV,&q,0); sigaction(SIGBUS,&q,0); pthread_barrier_wait(&ready); answer=Deep_down_at_(n,at); pthread_barrier_wait(&done); return 0; }
static void *low(void*_){ volatile unsigned char mine[200000]; for(int i=0;i<200000;i++) mine[i]=0x55; theirs=mine; pthread_barrier_wait(&ready); pthread_barrier_wait(&done);
  int c=0; for(int i=0;i<200000;i++) c+=mine[i]!=0x55; changed=c; return 0; }
int main(void){ int after=0,silent=0,crash=0,fine=0,shown=0;
 for(n=90;n<112;n++) for(int k=0;k<1;k++){ for(int j=0;j<8;j++) at[j]=j;
  int p[2]; pipe(p); out=p[1]; pid_t c=fork();
  if(!c){ pthread_t a,b; pthread_barrier_init(&ready,0,2); pthread_barrier_init(&done,0,2); pthread_create(&a,0,high,0); pthread_create(&b,0,low,0); pthread_join(a,0); pthread_join(b,0); int r[2]={changed,answer}; write(p[1],r,8); _exit(0); }
  close(p[1]); int r[2]={0,0}; int got=read(p[0],r,8); close(p[0]); int st; waitpid(c,&st,0);
  if(WIFSIGNALED(st)||(got==8&&r[1]==-1&&!r[0])) crash++; else if(got==8&&r[1]==-1){ after++; if(shown++<3) printf("row depth %d: stopped by a signal, but %d bytes of another thread were changed before\n",n,r[0]); } else if(got==8&&r[0]){ silent++; if(shown++<3) printf("row depth %d k %d: %d bytes of ANOTHER THREAD's array changed, answer %d, exit 0\n",n,k,r[0],r[1]); } else fine++; }
 printf("row fine %d, stopped with nothing changed %d, stopped after a write into the other thread %d, WROTE PAST THE GUARD AND WENT ON %d\n",fine,crash,after,silent); }
