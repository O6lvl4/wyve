// the sum of a list of 1 MB, on the race's data: what the seam between two rounds of eight costs
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
typedef uint64_t U; typedef int64_t I; typedef const uint8_t* P;
#define NI __attribute__((noinline))
#define T __builtin_trap()
#define ADD(a,b) if(__builtin_expect(__builtin_add_overflow(a,b,&a),0))T
NI I c_sum(P s,U n){I sum=0,v=0;for(U i=0;i<n;i++)if(s[i]==',') {sum+=v;v=0;}else v=v*10+s[i]-48;return sum+v;}
#define SMALL(v) ((U)((v)+(1ll<<36))>>37==0)
#define SLOW {uint8_t c=s[i];if(c==','){ADD(sum,v);v=0;}else{if(__builtin_mul_overflow(v,10,&v))T;I d=c;ADD(v,d);I m=-48;ADD(v,m);}i++;}
#define ONE(k) {uint8_t c=s[i+k];if(c==','){ADD(sum,v);v=0;}else v=v*10+c-48;}
#define EIGHT ONE(0)ONE(1)ONE(2)ONE(3)ONE(4)ONE(5)ONE(6)ONE(7)i+=8;
#define ONEQ(k) {uint8_t c=s[i+k];if(c==','){sum+=v;v=0;}else v=v*10+c-48;}
#define EIGHTQ ONEQ(0)ONEQ(1)ONEQ(2)ONEQ(3)ONEQ(4)ONEQ(5)ONEQ(6)ONEQ(7)i+=8;
NI I now_(P s,U n){I sum=0,v=0;U i=0;while(i<n){if(n-i>=8&&__builtin_expect(SMALL(v),1)){EIGHT}else SLOW}ADD(sum,v);return sum;}
// the rounds of eight in a loop of their own
NI I nest(P s,U n){I sum=0,v=0;U i=0;while(i<n){while(n-i>=8&&__builtin_expect(SMALL(v),1)){EIGHT}if(i<n)SLOW}ADD(sum,v);return sum;}
// the same, with the last place for eight worked out before
NI I last(P s,U n){I sum=0,v=0;U i=0,e=n<8?0:n-7;while(i<n){while(i<e&&__builtin_expect(SMALL(v),1)){EIGHT}if(i<n)SLOW}ADD(sum,v);return sum;}
// the sum asked about too: no check is left in the eight
NI I both(P s,U n){I sum=0,v=0;U i=0;while(i<n){while(n-i>=8&&__builtin_expect(((U)(v+(1ll<<36))>>37|(U)(sum+(1ll<<61))>>62)==0,1)){EIGHTQ}if(i<n)SLOW}ADD(sum,v);return sum;}
#define S32(v) ((U)((v)+(1ll<<31))<(1ull<<32))
#define EX(x) __builtin_expect(x,1)
// a narrower question, which is a move and a comparison
NI I l32(P s,U n){I sum=0,v=0;U i=0,e=n<8?0:n-7;while(i<n){while(i<e&&EX(S32(v))){EIGHT}if(i<n)SLOW}ADD(sum,v);return sum;}
// the place asked about once in sixteen
NI I l16(P s,U n){I sum=0,v=0;U i=0,e=n<16?0:n-15;while(i<n){while(i<e&&EX(SMALL(v))){EIGHT if(!EX(SMALL(v)))break;EIGHT}if(i<n)SLOW}ADD(sum,v);return sum;}
NI I l3216(P s,U n){I sum=0,v=0;U i=0,e=n<16?0:n-15;while(i<n){while(i<e&&EX(S32(v))){EIGHT if(!EX(S32(v)))break;EIGHT}if(i<n)SLOW}ADD(sum,v);return sum;}
// below 2^31 and not negative: one comparison
NI I pos(P s,U n){I sum=0,v=0;U i=0,e=n<8?0:n-7;while(i<n){while(i<e&&EX((U)v<(1ull<<31))){EIGHT}if(i<n)SLOW}ADD(sum,v);return sum;}
// the sum asked about too, with the last place worked out before; and that once in sixteen
#define BOTH EX(((U)(v+(1ll<<36))>>37|(U)(sum+(1ll<<61))>>62)==0)
NI I bothl(P s,U n){I sum=0,v=0;U i=0,e=n<8?0:n-7;while(i<n){while(i<e&&BOTH){EIGHTQ}if(i<n)SLOW}ADD(sum,v);return sum;}
NI I both16(P s,U n){I sum=0,v=0;U i=0,e=n<16?0:n-15;while(i<n){while(i<e&&BOTH){EIGHTQ if(!EX(SMALL(v)))break;EIGHTQ}if(i<n)SLOW}ADD(sum,v);return sum;}
// not negative and below 2^31, asked once in eight, the place once in sixteen
#define POS(v) EX((U)(v)<(1ull<<31))
NI I pos16(P s,U n){I sum=0,v=0;U i=0,e=n<16?0:n-15;while(i<n){while(i<e&&POS(v)){EIGHT if(!POS(v))break;EIGHT}if(i<n)SLOW}ADD(sum,v);return sum;}
// and the sum below 2^61, once in sixteen: no check is left
NI I pos16b(P s,U n){I sum=0,v=0;U i=0,e=n<16?0:n-15;while(i<n){while(i<e&&POS(v)&&EX((U)sum<(1ull<<61))){EIGHTQ if(!POS(v))break;EIGHTQ}if(i<n)SLOW}ADD(sum,v);return sum;}
// the sum asked about in eight
NI I posb(P s,U n){I sum=0,v=0;U i=0,e=n<8?0:n-7;while(i<n){while(i<e&&POS(v)&&EX((U)sum<(1ull<<61))){EIGHTQ}if(i<n)SLOW}ADD(sum,v);return sum;}
// the same without a loop in the loop, which the proof as it is covers
NI I flat16b(P s,U n){I sum=0,v=0;U i=0;while(i<n){if(n-i>=16&&POS(v)&&EX((U)sum<(1ull<<61))){EIGHTQ if(POS(v)){EIGHTQ}}else SLOW}ADD(sum,v);return sum;}
// negative ones too: from -2^31 to 2^31, and the sum from -2^61 to 2^61
#define SUM61 EX((U)(sum+(1ll<<61))<(1ull<<62))
NI I sgn16b(P s,U n){I sum=0,v=0;U i=0,e=n<16?0:n-15;while(i<n){while(i<e&&EX(S32(v))&&SUM61){EIGHTQ if(!EX(S32(v)))break;EIGHTQ}if(i<n)SLOW}ADD(sum,v);return sum;}
NI I flats(P s,U n){I sum=0,v=0;U i=0;while(i<n){if(n-i>=16&&EX(S32(v))&&SUM61){EIGHTQ if(EX(S32(v))){EIGHTQ}}else SLOW}ADD(sum,v);return sum;}
typedef struct{const char*n;I(*f)(P,U);}F;
I w0(P,U);I w1(P,U);I w2(P,U);I w3(P,U);I w4(P,U);I w5(P,U);I w6(P,U);I w7(P,U);I w8(P,U);static F v[]={{"c",c_sum},{"last",last},{"pos16b",pos16b},{"S16x8x31x0",w0},{"S24x12x23x0",w1},{"S24x8x31x0",w2},{"S32x8x31x0",w3},{"S16x8x31x1",w4},{"S24x12x23x1",w5},{"S12x12x23x0",w6},{"S48x12x23x0",w7},{"Sunder",w8}};enum{K=sizeof v/sizeof*v,R=61,N=1<<20};
static uint8_t t[N];static double now(void){struct timespec q;clock_gettime(CLOCK_MONOTONIC,&q);return q.tv_sec*1e6+q.tv_nsec/1e3;}
static int cmp(const void*a,const void*b){double x=*(double*)a,y=*(double*)b;return(x>y)-(x<y);}
static void race(const char*w){static double d[K][R];I want=c_sum(t,N);for(int r=0;r<R;r++)for(int j=0;j<K;j++){int k=(j+r)%K;double x=now();I g=v[k].f(t,N);d[k][r]=now()-x;if(g!=want){printf("WRONG %s\n",v[k].n);exit(1);}}
 printf("sum %-9s",w);for(int k=0;k<K;k++){qsort(d[k],R,8,cmp);printf(" %s %.2f",v[k].n,d[k][R/2]/d[0][R/2]);}printf(" (%.0f us)\n",d[0][R/2]);}
typedef struct{float x,speed;int32_t hits;}Ball;typedef void(*M)(Ball*,U,float);
void v0(Ball*,U,float);void v1(Ball*,U,float);void v2(Ball*,U,float);void v3(Ball*,U,float);void v4(Ball*,U,float);void v5(Ball*,U,float);void v6(Ball*,U,float);void v7(Ball*,U,float);void r_move(Ball*,U,float);
NI void c_move(Ball*b,U n,float dt){for(U i=0;i<n;i++)b[i].x+=b[i].speed*dt;}
static struct{const char*n;M f;}mv[]={{"c",c_move},{"rust",r_move},{"w1i4",v0},{"free",v1},{"w1i1",v2},{"w1i2",v3},{"w1i8",v4},{"w4i1",v5},{"w8i1",v6},{"w8i2",v7}};
static void moves(void){enum{Q=sizeof mv/sizeof*mv};static double d[Q][301];static Ball b[4096];for(int i=0;i<4096;i++)b[i]=(Ball){i,i%7,i};
 for(int r=0;r<301;r++)for(int j=0;j<Q;j++){int k=(j+r)%Q;double x=now();for(int z=0;z<20;z++)mv[k].f(b,4096,1e-6f);d[k][r]=(now()-x)/20;}
 printf("move");for(int k=0;k<Q;k++){qsort(d[k],301,8,cmp);printf(" %s %.2f",mv[k].n,d[k][150]);}puts(" us");}
int main(void){srand(1);for(int i=0;i<N;i++)t[i]=i%7==6?',':'0'+rand()%10;race("every 7th");for(int i=0,k=0;i<N;i++)if(k==0){t[i]=',';k=1+rand()%6;}else{t[i]='0'+rand()%10;k--;}race("1 to 6");moves();}
