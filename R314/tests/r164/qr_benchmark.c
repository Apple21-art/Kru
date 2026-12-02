/* Development measurement observer, never linked into production images.
 * Direct SysV calls versus direct native LAPACK calls, no Python kernel timing.
 * Both sides allocate once, use binary64, one thread, identical input/factors.
 */
#define _POSIX_C_SOURCE 200809L
#include "kru_science164.h"
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
extern void dgeqrf_(int*,int*,double*,int*,double*,double*,int*,int*);
extern void dorgqr_(int*,int*,int*,double*,int*,double*,double*,int*,int*);
extern void dormqr_(char*,char*,int*,int*,int*,double*,int*,double*,double*,int*,double*,int*,int*);
extern void dtrtrs_(char*,char*,char*,int*,int*,double*,int*,double*,int*,int*);
static volatile double sink;
static void require(int ok,const char *what) { if(!ok) {fprintf(stderr,"QR observer failed: %s\n",what);exit(2);} }
static double now(void) {struct timespec t;require(clock_gettime(CLOCK_MONOTONIC_RAW,&t)==0,"clock");return t.tv_sec+t.tv_nsec*1e-9;}
static double *alloc(size_t n) {double *p=calloc(n,sizeof(double));require(p!=NULL,"allocation");return p;}
static void column(double *dst,const double *src,int m,int n) {for(int i=0;i<m;i++)for(int j=0;j<n;j++)dst[i+j*m]=src[i*n+j];}
static int cmp(const void *a,const void *b) {double x=*(const double*)a,y=*(const double*)b;return (x>y)-(x<y);}
struct state {int m,n,mn,lw,info;double *a,*ac,*qr,*qrc,*tau,*out,*lo,*work,*lwk,*b,*factor_tau;};
static void call(struct state *s,int op,int native) {
 int m=s->m,n=s->n,one=1,info=0;char left='L',tr=op==3?'N':'T',upper='U',normal='N',nonunit='N';
 if(native) {
  int rc=op==0?kru_sci164_qr_factor(s->a,m,n,s->out,s->mn,s->factor_tau,n,s->work,s->mn+n):
    op==1?kru_sci164_qr_solve(s->qr,s->tau,m,n,s->b,s->out,n,s->work,m):
    op==4?kru_sci164_qr_thin_q(s->qr,s->tau,m,n,s->out,s->mn,s->work,s->mn):
    kru_sci164_qr_apply(s->qr,s->tau,m,n,s->b,op==2,s->out,m,s->work,m);
  require(rc==0,"native status");sink=s->out[0];
 } else {
  if(op==0) {memcpy(s->lo,s->ac,s->mn*sizeof(double));dgeqrf_(&m,&n,s->lo,&m,s->factor_tau,s->lwk,&s->lw,&info);}
  else if(op==4) {memcpy(s->lo,s->qrc,s->mn*sizeof(double));dorgqr_(&m,&n,&n,s->lo,&m,s->tau,s->lwk,&s->lw,&info);}
  else {memcpy(s->lo,s->b,m*sizeof(double));dormqr_(&left,&tr,&m,&one,&n,s->qrc,&m,s->tau,s->lo,&m,s->lwk,&s->lw,&info);
   if(op==1 && info==0)dtrtrs_(&upper,&normal,&nonunit,&n,&one,s->qrc,&m,s->lo,&m,&info);}
  require(info==0,"LAPACK info");sink=s->lo[0];
 }
}
int main(int argc,char **argv) {
 int m=argc>1?atoi(argv[1]):32,n=argc>2?atoi(argv[2]):16,it=argc>3?atoi(argv[3]):100,rounds=argc>4?atoi(argv[4]):5;
 require(m>=n&&n>0&&m<=2048&&it>=0&&it<=1000000&&rounds>0&&rounds<=31&&(rounds&1),"arguments (samples must be odd, 1..31)");
 struct state s={0};s.m=m;s.n=n;s.mn=m*n;s.lw=64*(m+n);
 s.a=alloc(s.mn);s.ac=alloc(s.mn);s.qr=alloc(s.mn);s.qrc=alloc(s.mn);s.tau=alloc(n);s.factor_tau=alloc(n);
 s.out=alloc(s.mn);s.lo=alloc(s.mn);s.work=alloc(s.mn+n);s.lwk=alloc(s.lw);s.b=alloc(m);
 uint64_t seed=164;
 for(int i=0;i<s.mn;i++){seed^=seed<<13;seed^=seed>>7;seed^=seed<<17;s.a[i]=((double)(seed>>11)*0x1p-53-.5)*2;}
 for(int i=0;i<m;i++)s.b[i]=sin((double)i*.17);
 column(s.ac,s.a,m,n);
 require(kru_sci164_qr_factor(s.a,m,n,s.qr,s.mn,s.tau,n,s.work,s.mn+n)==0,"factor setup");
 column(s.qrc,s.qr,m,n);
 const char *names[]={"factor","solve","apply_qt","apply_q","thin_q"};
 double largest=0;
 /* Independent native LAPACK evaluates the exact same native compact factors;
  * factor conventions need not be identical, so factor is checked externally. */
 for(int op=1;op<5;op++) {
  call(&s,op,1);call(&s,op,0);
  int count=op==1?n:op==4?s.mn:m;
  for(int i=0;i<count;i++){double expected=op==4?s.lo[(i/n)+(i%n)*m]:s.lo[i];double d=fabs(s.out[i]-expected);if(d>largest)largest=d;require(d<1e-10,"LAPACK numerical agreement");}
 }
 printf("{\"m\":%d,\"n\":%d,\"dtype\":\"binary64\",\"iterations\":%d,\"samples\":%d,\"max_lapack_difference\":%.17g,\"results\":[",m,n,it,rounds,largest);
 if(it)for(int op=0;op<5;op++) {
  double times[2][31];
  for(int r=0;r<rounds;r++)for(int k=0;k<2;k++) {
   int native=((r&1)?1-k:k);call(&s,op,native);
   double start=now();for(int j=0;j<it;j++)call(&s,op,native);
   times[native][r]=(now()-start)*1e9/it;
  }
  qsort(times[0],rounds,sizeof(double),cmp);qsort(times[1],rounds,sizeof(double),cmp);
  printf("%s{\"operation\":\"%s\",\"native_ns_median\":%.9g,\"lapack_ns_median\":%.9g,\"native_over_lapack\":%.9g,\"native_ns_samples_sorted\":[",op?",":"",names[op],times[1][rounds/2],times[0][rounds/2],times[1][rounds/2]/times[0][rounds/2]);
  for(int r=0;r<rounds;r++)printf("%s%.9g",r?",":"",times[1][r]);
  printf("],\"lapack_ns_samples_sorted\":[");
  for(int r=0;r<rounds;r++)printf("%s%.9g",r?",":"",times[0][r]);
  printf("]}");
 }
 puts("]}");
 free(s.a);free(s.ac);free(s.qr);free(s.qrc);free(s.tau);free(s.factor_tau);free(s.out);free(s.lo);free(s.work);free(s.lwk);free(s.b);
 return sink==HUGE_VAL;
}
