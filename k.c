#include <stdio.h>
#include <stdint.h>
#include <time.h>
#include <stddef.h>
double P_dsin_and_(double,double);
double Q_dsin_and_(double,double);
float P_fsin_and_(float,float);
float Q_fsin_and_(float,float);
double P_dcos_and_(double,double);
double Q_dcos_and_(double,double);
float P_fcos_and_(float,float);
float Q_fcos_and_(float,float);
double P_dtan_and_(double,double);
double Q_dtan_and_(double,double);
float P_ftan_and_(float,float);
float Q_ftan_and_(float,float);
double P_datan_and_(double,double);
double Q_datan_and_(double,double);
float P_fatan_and_(float,float);
float Q_fatan_and_(float,float);
double P_dasin_and_(double,double);
double Q_dasin_and_(double,double);
float P_fasin_and_(float,float);
float Q_fasin_and_(float,float);
double P_dacos_and_(double,double);
double Q_dacos_and_(double,double);
float P_facos_and_(float,float);
float Q_facos_and_(float,float);
double P_dsinh_and_(double,double);
double Q_dsinh_and_(double,double);
float P_fsinh_and_(float,float);
float Q_fsinh_and_(float,float);
double P_dcosh_and_(double,double);
double Q_dcosh_and_(double,double);
float P_fcosh_and_(float,float);
float Q_fcosh_and_(float,float);
double P_dtanh_and_(double,double);
double Q_dtanh_and_(double,double);
float P_ftanh_and_(float,float);
float Q_ftanh_and_(float,float);
double P_dlog_and_(double,double);
double Q_dlog_and_(double,double);
float P_flog_and_(float,float);
float Q_flog_and_(float,float);
double P_dlog2_and_(double,double);
double Q_dlog2_and_(double,double);
float P_flog2_and_(float,float);
float Q_flog2_and_(float,float);
double P_dlog10_and_(double,double);
double Q_dlog10_and_(double,double);
float P_flog10_and_(float,float);
float Q_flog10_and_(float,float);
double P_dexp_and_(double,double);
double Q_dexp_and_(double,double);
float P_fexp_and_(float,float);
float Q_fexp_and_(float,float);
double P_dexp2_and_(double,double);
double Q_dexp2_and_(double,double);
float P_fexp2_and_(float,float);
float Q_fexp2_and_(float,float);
double P_dcbrt_and_(double,double);
double Q_dcbrt_and_(double,double);
float P_fcbrt_and_(float,float);
float Q_fcbrt_and_(float,float);
double P_dpow_and_(double,double);
double Q_dpow_and_(double,double);
float P_fpow_and_(float,float);
float Q_fpow_and_(float,float);
double P_datan2_and_(double,double);
double Q_datan2_and_(double,double);
float P_fatan2_and_(float,float);
float Q_fatan2_and_(float,float);
double P_dfmod_and_(double,double);
double Q_dfmod_and_(double,double);
float P_ffmod_and_(float,float);
float Q_ffmod_and_(float,float);
double P_dhypot_and_(double,double);
double Q_dhypot_and_(double,double);
float P_fhypot_and_(float,float);
float Q_fhypot_and_(float,float);
static double now(){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec*1e9+t.tv_nsec;}
static uint64_t r=88172645463325252ull;static double rnd(){r^=r<<13;r^=r>>7;r^=r<<17;return (r>>11)*0x1p-53;}
#define N 2000
static double x[N],y[N];static float xf[N],yf[N];volatile double sink;
#define RUN(n,T,X,Y) {double b[2]={1e30,1e30};T(*g[2])(T,T)={P_##n##_and_,Q_##n##_and_};for(int q=0;q<40;q++){for(int i=0;i<N;i++){x[i]=rnd()*0.98+0.01;y[i]=rnd()*3+0.1;xf[i]=x[i];yf[i]=y[i];}for(int i=0;i<2;i++){double t=now();for(int k=0;k<15;k++){T s=0;for(int j=0;j<N;j++)s+=g[i](X[j],Y[j]);sink=s;}t=(now()-t)/N/15;if(t<b[i])b[i]=t;}}printf("row %-8s %7.3f ns %.3f\n",#n,b[0],b[1]/b[0]);}
int main(void){
RUN(dsin,double,x,y)
RUN(fsin,float,xf,yf)
RUN(dcos,double,x,y)
RUN(fcos,float,xf,yf)
RUN(dtan,double,x,y)
RUN(ftan,float,xf,yf)
RUN(datan,double,x,y)
RUN(fatan,float,xf,yf)
RUN(dasin,double,x,y)
RUN(fasin,float,xf,yf)
RUN(dacos,double,x,y)
RUN(facos,float,xf,yf)
RUN(dsinh,double,x,y)
RUN(fsinh,float,xf,yf)
RUN(dcosh,double,x,y)
RUN(fcosh,float,xf,yf)
RUN(dtanh,double,x,y)
RUN(ftanh,float,xf,yf)
RUN(dlog,double,x,y)
RUN(flog,float,xf,yf)
RUN(dlog2,double,x,y)
RUN(flog2,float,xf,yf)
RUN(dlog10,double,x,y)
RUN(flog10,float,xf,yf)
RUN(dexp,double,x,y)
RUN(fexp,float,xf,yf)
RUN(dexp2,double,x,y)
RUN(fexp2,float,xf,yf)
RUN(dcbrt,double,x,y)
RUN(fcbrt,float,xf,yf)
RUN(dpow,double,x,y)
RUN(fpow,float,xf,yf)
RUN(datan2,double,x,y)
RUN(fatan2,float,xf,yf)
RUN(dfmod,double,x,y)
RUN(ffmod,float,xf,yf)
RUN(dhypot,double,x,y)
RUN(fhypot,float,xf,yf)
}
