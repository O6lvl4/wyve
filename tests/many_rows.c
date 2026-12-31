// The loops of many_rows.wyv as they are, for places all around each other
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <signal.h>
#include <unistd.h>
#include <sys/wait.h>
void ManyRows_columns_into_count_of_(const int*,int*,size_t,size_t);int ManyRows_last_into_count_of_(const int*,int*,size_t,size_t);void ManyRows_five_into_count_of_(const int*,int*,size_t,size_t);
static void st(int h){(void)h;_exit(3);}
int main(void){static int a[40000],b[40000],w[40000];long wrong=0,near=0,stop=0,ran=0;srand(5);
for(int t=0;t<20000;t++){size_t n=rand()%150;int k=t%3,R=k==2?5:16;for(size_t i=0;i<20*n+600;i++)a[i]=rand()%2001-1000;
int big=rand()%40==0&&n>0;if(big)a[300+rand()%(R*n)]=rand()%2?INT32_MAX:INT32_MIN;
size_t at=rand()%3?rand()%(R*n+600):(rand()%R)*n+300-(rand()%3)+1; memcpy(b,a,sizeof a);memcpy(w,a,sizeof a);
if(at>=300&&at<300+R*n)near++;
int s=7,bad=0;for(size_t c=0;c<n&&!bad;c++){s=0;for(int r=0;r<R;r++)if(__builtin_add_overflow(s,w[300+r*n+c],&s)){bad=1;break;}if(!bad)w[at+c]=s;}
if(bad){if(stop<150){stop++;fflush(0);pid_t p=fork();if(!p){signal(SIGTRAP,st);signal(SIGILL,st);if(k==0)ManyRows_columns_into_count_of_(b+300,b+at,n,R*n);else if(k==1)ManyRows_last_into_count_of_(b+300,b+at,n,R*n);else ManyRows_five_into_count_of_(b+300,b+at,n,R*n);_exit(0);}int h;waitpid(p,&h,0);if(WEXITSTATUS(h)!=3)wrong++;}continue;}
int g=s;if(k==0)ManyRows_columns_into_count_of_(b+300,b+at,n,R*n);else if(k==1)g=ManyRows_last_into_count_of_(b+300,b+at,n,R*n);else ManyRows_five_into_count_of_(b+300,b+at,n,R*n);
ran++;if(g!=s||memcmp(b,w,sizeof b)){if(wrong++<3)printf("k %d n %zu at %zd\n",k,n,(ssize_t)at-300);}}
printf("%ld wrong, ",wrong);puts(ran>10000&&near>5000&&stop>100?"enough of both":"too few of a kind");}
