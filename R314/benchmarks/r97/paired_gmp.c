#define _POSIX_C_SOURCE 200809L
#include <gmp.h>
#include <dlfcn.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include "kru_bigint53.h"
typedef int(*divfn)(const uint64_t*,size_t,const uint64_t*,size_t,uint64_t*,size_t,uint64_t*,size_t,uint64_t*,size_t);
typedef size_t(*scratchfn)(size_t,size_t);
static uint64_t state=0x973357abcd8127ULL;
static uint64_t rng(void){state^=state<<13;state^=state>>7;state^=state<<17;return state;}
static uint64_t now(void){struct timespec ts;clock_gettime(CLOCK_MONOTONIC_RAW,&ts);return (uint64_t)ts.tv_sec*1000000000ull+ts.tv_nsec;}
static int cmpd(const void *a,const void *b){double x=*(const double*)a,y=*(const double*)b;return (x>y)-(x<y);}
static int match(mpz_t expected,const uint64_t *limbs,size_t n){mpz_t got;mpz_init(got);mpz_import(got,n,-1,8,0,0,limbs);int ok=mpz_cmp(expected,got)==0;mpz_clear(got);return ok;}
int main(int argc,char **argv){
 if(argc!=3){fprintf(stderr,"usage: paired_gmp R96.so R97.so\n");return 2;}
 void *handle[2];divfn divs[2];scratchfn needs[2];
 for(int j=0;j<2;j++){
  handle[j]=dlopen(argv[j+1],RTLD_NOW|RTLD_LOCAL);
  if(!handle[j]){fprintf(stderr,"dlopen: %s\n",dlerror());return 2;}
  divs[j]=(divfn)dlsym(handle[j],"kru_big53_udivrem");
  needs[j]=(scratchfn)dlsym(handle[j],"kru_big53_fast_div_scratch_limbs");
  if(!divs[j]||!needs[j])return 3;
 }
 printf("family,dividend_bits,divisor_bits,r96_ms,r97_ms,gmp_ms,r97_vs_r96,r97_vs_gmp,scratch_kib,gmp_mpn_ms,r97_vs_mpn\n");
 const size_t scales[]={512,2048,8192,16384};
 for(size_t s=0;s<4;s++)for(int family=0;family<4;family++){
  size_t nb=scales[s],an=(family==0||family==2)?2*nb:nb;
  uint64_t *a=calloc(an,8),*b=calloc(nb,8),*q=calloc(an,8),*r=calloc(nb,8);
  for(size_t i=0;i<an;i++)a[i]=rng();
  for(size_t i=0;i<nb;i++)b[i]=rng();
  a[an-1]|=UINT64_C(1)<<63;b[nb-1]|=UINT64_C(1)<<63;
  if(family==2){size_t low=nb/4;for(size_t i=0;i<low;i++)b[i]=0;}
  if(family==3){for(size_t i=0;i<an;i++)a[i]=b[i];a[0]+=1;}
  size_t cap=an+nb+1;
  for(int j=0;j<2;j++){size_t x=needs[j](an,nb);if(x>cap)cap=x;}
  uint64_t *work=calloc(cap,8);
  uint64_t *mpnq=calloc(an-nb+1,8),*mpnr=calloc(nb,8);
  if(!a||!b||!q||!r||!work)return 5;
  mpz_t za,zb,zq,zr;
  mpz_inits(za,zb,zq,zr,NULL);
  mpz_import(za,an,-1,8,0,0,a);mpz_import(zb,nb,-1,8,0,0,b);
  mpz_init2(zq,an*64);mpz_init2(zr,nb*64);
  const int trials=9;double t[4][9];
  for(int trial=0;trial<trials;trial++){
   for(int k=0;k<4;k++){
    int which=(k+trial)%4;
    uint64_t begin=now();
    if(which==2){mpz_tdiv_qr(zq,zr,za,zb);}
    else if(which==3){mpn_tdiv_qr(mpnq,mpnr,0,a,an,b,nb);}
    else{if(divs[which](a,an,b,nb,q,an,r,nb,work,cap))return 10;}
    t[which][trial]=(double)(now()-begin)/1e6;
   }
  }
  mpz_tdiv_qr(zq,zr,za,zb);
  for(int j=0;j<2;j++){
   if(divs[j](a,an,b,nb,q,an,r,nb,work,cap)||!match(zq,q,an)||!match(zr,r,nb)){
    fprintf(stderr,"mismatch family %d n %zu impl %d\n",family,nb,j);return 9;
   }
  }
  for(int j=0;j<4;j++)qsort(t[j],trials,sizeof(double),cmpd);
  double x=t[0][4],y=t[1][4],z=t[2][4],w=t[3][4];
  printf("%s,%zu,%zu,%.6f,%.6f,%.6f,%.3f,%.3f,%.1f,%.6f,%.3f\n",
   (const char*[]){"dense_2n","equal_random","zero_prefix_2n","equal_small_quotient"}[family],an*64,nb*64,x,y,z,x/y,y/z,cap*8/1024.0,w,y/w);
  fflush(stdout);
  mpz_clears(za,zb,zq,zr,NULL);free(a);free(b);free(q);free(r);free(work);free(mpnq);free(mpnr);
 }
 for(int j=0;j<2;j++)dlclose(handle[j]);
 return 0;
}
