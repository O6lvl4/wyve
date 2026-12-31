#include <stdio.h>
#include <stdint.h>
#include <math.h>
#include <time.h>
#define N __attribute__((noinline))
#define L 8
typedef int64_t I; typedef uint64_t U;
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e3+t.tv_nsec/1e6;}
N double m_one(I size){ double inv=2.0/(double)size; I total=0; for(I y=0;y<size;y++){ double ci=(double)y*inv-1.0; for(I x=0;x<size;x++){ double cr=(double)x*inv-1.5,zr=0,zi=0; I it=0; while(it<200){ double a=zr*zr,b=zi*zi; if(a+b>4.0)break; zi=2.0*zr*zi+ci; zr=a-b+cr; it++; } total+=it; } } return (double)total; }
N double n_one(I size){ double s=0; for(I x=1;x<=size*200;x++){ double v=(double)x,r=v; I it=0; while(it<60){ double q=0.5*(r+v/r); if(fabs(q-r)<=1e-9*q)break; r=q; it++; } s+=r+(double)it; } return s; }
N double c_one(I size){ I total=0; for(I x=1;x<=size*200;x++){ I n=x,s=0; while(n!=1){ if(n%2==0)n=n/2; else { I t; if(__builtin_mul_overflow(n,3,&t)||__builtin_add_overflow(t,1,&t))__builtin_trap(); n=t; } s++; } total+=s; } return (double)total; }
#define K  for(U k=0;k<L;k++)
N double m_plain(I size){ double inv=2.0/(double)size; I total=0; for(I y=0;y<size;y++){ double ci=(double)y*inv-1.0; I x=0;
  while(size-x>=L){ double cr[L],zr[L],zi[L]; I it[L]; U on[L]; K{ cr[k]=(double)(x+(I)k)*inv-1.5; zr[k]=0; zi[k]=0; it[k]=0; on[k]=1; }
    U any=1; while(any){ any=0; K{ double r=zr[k],i=zi[k]; I n=it[k]; double a=r*r,b=i*i; U go=on[k]&(U)(n<200)&(U)!(a+b>4.0); zi[k]=2.0*r*i+ci; zr[k]=a-b+cr[k]; it[k]=n+(I)go; on[k]=go; any|=go; } }
    for(U k=0;k<L;k++) total+=it[k]; x+=L; }
  for(;x<size;x++){ double cr=(double)x*inv-1.5,zr=0,zi=0; I it=0; while(it<200){ double a=zr*zr,b=zi*zi; if(a+b>4.0)break; zi=2.0*zr*zi+ci; zr=a-b+cr; it++; } total+=it; } } return (double)total; }
N double n_plain(I size){ double s=0; I x=1,to=size*200; while(to-x>=L){ double v[L],r[L]; I it[L]; U on[L]; K{ v[k]=(double)(x+(I)k); r[k]=v[k]; it[k]=0; on[k]=1; }
    U any=1; while(any){ any=0; K{ double o=r[k],q=0.5*(o+v[k]/o); I n=it[k]; U go=on[k]&(U)(n<60)&(U)!(fabs(q-o)<=1e-9*q); r[k]=go?q:o; it[k]=n+(I)go; on[k]=go; any|=go; } }
    for(U k=0;k<L;k++) s+=r[k]+(double)it[k]; x+=L; }
  for(;x<=to;x++){ double v=(double)x,r=v; I it=0; while(it<60){ double q=0.5*(r+v/r); if(fabs(q-r)<=1e-9*q)break; r=q; it++; } s+=r+(double)it; } return s; }
N double c_plain(I size){ I total=0,x=1,to=size*200; while(to-x>=L){ I n[L],s[L]; U on[L]; K{ n[k]=x+(I)k; s[k]=0; on[k]=1; }
    U any=1,bad=0; while(any){ any=0; K{ I v=n[k]; U go=on[k]&(U)(v!=1); U odd=(U)v&1; bad|=go&odd&(U)((U)v+3074457345618258602ull>6148914691236517204ull); I e=v/2,o=(I)((U)v*3+1); I w=odd?o:e; n[k]=go?w:v; s[k]+=(I)go; on[k]=go; any|=go; } if(bad)__builtin_trap(); }
    for(U k=0;k<L;k++) total+=s[k]; x+=L; }
  for(;x<=to;x++){ I n=x,s=0; while(n!=1){ if(n%2==0)n=n/2; else n=n*3+1; s++; } total+=s; } return (double)total; }
#undef K
#define K _Pragma("clang loop vectorize(enable) vectorize_width(8) interleave_count(1) unroll(disable)") for(U k=0;k<L;k++)
N double m_told(I size){ double inv=2.0/(double)size; I total=0; for(I y=0;y<size;y++){ double ci=(double)y*inv-1.0; I x=0;
  while(size-x>=L){ double cr[L],zr[L],zi[L]; I it[L]; U on[L]; K{ cr[k]=(double)(x+(I)k)*inv-1.5; zr[k]=0; zi[k]=0; it[k]=0; on[k]=1; }
    U any=1; while(any){ any=0; K{ double r=zr[k],i=zi[k]; I n=it[k]; double a=r*r,b=i*i; U go=on[k]&(U)(n<200)&(U)!(a+b>4.0); zi[k]=2.0*r*i+ci; zr[k]=a-b+cr[k]; it[k]=n+(I)go; on[k]=go; any|=go; } }
    for(U k=0;k<L;k++) total+=it[k]; x+=L; }
  for(;x<size;x++){ double cr=(double)x*inv-1.5,zr=0,zi=0; I it=0; while(it<200){ double a=zr*zr,b=zi*zi; if(a+b>4.0)break; zi=2.0*zr*zi+ci; zr=a-b+cr; it++; } total+=it; } } return (double)total; }
N double n_told(I size){ double s=0; I x=1,to=size*200; while(to-x>=L){ double v[L],r[L]; I it[L]; U on[L]; K{ v[k]=(double)(x+(I)k); r[k]=v[k]; it[k]=0; on[k]=1; }
    U any=1; while(any){ any=0; K{ double o=r[k],q=0.5*(o+v[k]/o); I n=it[k]; U go=on[k]&(U)(n<60)&(U)!(fabs(q-o)<=1e-9*q); r[k]=go?q:o; it[k]=n+(I)go; on[k]=go; any|=go; } }
    for(U k=0;k<L;k++) s+=r[k]+(double)it[k]; x+=L; }
  for(;x<=to;x++){ double v=(double)x,r=v; I it=0; while(it<60){ double q=0.5*(r+v/r); if(fabs(q-r)<=1e-9*q)break; r=q; it++; } s+=r+(double)it; } return s; }
N double c_told(I size){ I total=0,x=1,to=size*200; while(to-x>=L){ I n[L],s[L]; U on[L]; K{ n[k]=x+(I)k; s[k]=0; on[k]=1; }
    U any=1,bad=0; while(any){ any=0; K{ I v=n[k]; U go=on[k]&(U)(v!=1); U odd=(U)v&1; bad|=go&odd&(U)((U)v+3074457345618258602ull>6148914691236517204ull); I e=v/2,o=(I)((U)v*3+1); I w=odd?o:e; n[k]=go?w:v; s[k]+=(I)go; on[k]=go; any|=go; } if(bad)__builtin_trap(); }
    for(U k=0;k<L;k++) total+=s[k]; x+=L; }
  for(;x<=to;x++){ I n=x,s=0; while(n!=1){ if(n%2==0)n=n/2; else n=n*3+1; s++; } total+=s; } return (double)total; }
#undef K
int main(void){
{ double(*f[])(I)={m_one,m_plain,m_told}; double r[3],b[3]; for(int k=0;k<3;k++){ b[k]=1e9; for(int q=0;q<4;q++){ double t=now(); r[k]=f[k](1000); t=now()-t; if(t<b[k])b[k]=t; } } printf("row %-24s one %.1f ms  lanes %.2f  told %.2f %s\n","points until out",b[0],b[1]/b[0],b[2]/b[0],r[0]==r[1]&&r[0]==r[2]?"same":"WRONG"); }
{ double(*f[])(I)={n_one,n_plain,n_told}; double r[3],b[3]; for(int k=0;k<3;k++){ b[k]=1e9; for(int q=0;q<4;q++){ double t=now(); r[k]=f[k](1000); t=now()-t; if(t<b[k])b[k]=t; } } printf("row %-24s one %.1f ms  lanes %.2f  told %.2f %s\n","square roots by Newton",b[0],b[1]/b[0],b[2]/b[0],r[0]==r[1]&&r[0]==r[2]?"same":"WRONG"); }
{ double(*f[])(I)={c_one,c_plain,c_told}; double r[3],b[3]; for(int k=0;k<3;k++){ b[k]=1e9; for(int q=0;q<4;q++){ double t=now(); r[k]=f[k](1000); t=now()-t; if(t<b[k])b[k]=t; } } printf("row %-24s one %.1f ms  lanes %.2f  told %.2f %s\n","collatz",b[0],b[1]/b[0],b[2]/b[0],r[0]==r[1]&&r[0]==r[2]?"same":"WRONG"); }
}
