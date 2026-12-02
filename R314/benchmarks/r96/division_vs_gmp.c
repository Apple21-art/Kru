/* Native development benchmark. Matches GMP and Kru byte-for-byte on quotient
 * and remainder, uses caller-provided scratch for R96's optional fast path.
 * No C or GMP dependency in Kru's runtime or compiler. */
#define _POSIX_C_SOURCE 200809L
#include <stdint.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <gmp.h>
#include "kru_bigint53.h"
static uint64_t seed=0x964967e3ULL;
static uint64_t next(void){seed^=seed<<13;seed^=seed>>7;seed^=seed<<17;return seed;}
static uint64_t now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC_RAW,&t);return (uint64_t)t.tv_sec*1000000000ULL+t.tv_nsec;}
static int cmp(const void*a,const void*b){double x=*(double*)a,y=*(double*)b;return (x>y)-(x<y);}
int main(void){
 printf("dividend_bits,divisor_bits,kru_ns,gmp_ns,kru_over_gmp,scratch_kib\n");
 for(size_t bn=512;bn<=8192;bn*=2){
  size_t an=2*bn;
  uint64_t *a=calloc(an,8),*b=calloc(bn,8),*q=calloc(an,8),*r=calloc(bn,8);
#ifdef KRU_LEGACY_REFERENCE
  size_t sc=an+bn+1;
#else
  size_t sc=kru_big53_fast_div_scratch_limbs(an,bn);
#endif
  if(sc<an+bn+1)sc=an+bn+1;
  uint64_t *scratch=calloc(sc,8);
  if(!a||!b||!q||!r||!scratch)return 2;
  for(size_t i=0;i<an;i++)a[i]=next();
  for(size_t i=0;i<bn;i++)b[i]=next();
  a[an-1]|=UINT64_C(1)<<63;b[bn-1]|=UINT64_C(1)<<63;
  mpz_t za,zb,zq,zr,tmp;mpz_inits(za,zb,zq,zr,tmp,NULL);
  mpz_import(za,an,-1,8,0,0,a);mpz_import(zb,bn,-1,8,0,0,b);
  double kr[7],gp[7];
  for(int trial=0;trial<7;trial++){
   if(trial&1){
    uint64_t st=now();mpz_tdiv_qr(zq,zr,za,zb);gp[trial]=(double)(now()-st);
    st=now();if(kru_big53_udivrem(a,an,b,bn,q,an,r,bn,scratch,sc))return 3;
    kr[trial]=(double)(now()-st);
   }else{
    uint64_t st=now();if(kru_big53_udivrem(a,an,b,bn,q,an,r,bn,scratch,sc))return 4;
    kr[trial]=(double)(now()-st);
    st=now();mpz_tdiv_qr(zq,zr,za,zb);gp[trial]=(double)(now()-st);
   }
  }
  mpz_import(tmp,an,-1,8,0,0,q);if(mpz_cmp(tmp,zq))return 5;
  mpz_import(tmp,bn,-1,8,0,0,r);if(mpz_cmp(tmp,zr))return 6;
  qsort(kr,7,sizeof(double),cmp);qsort(gp,7,sizeof(double),cmp);
  double k=kr[3],g=gp[3];
  printf("%zu,%zu,%.0f,%.0f,%.2f,%.1f\n",an*64,bn*64,k,g,k/g,sc*8/1024.0);
  mpz_clears(za,zb,zq,zr,tmp,NULL);
  free(a);free(b);free(q);free(r);free(scratch);
 }
 return 0;
}
