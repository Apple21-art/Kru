#define _POSIX_C_SOURCE 200809L
#include "kru_bigint53.h"
#include <stdint.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <gmp.h>
static uint64_t seed=0xe7b1ab1047ULL;
static uint64_t next(void){seed^=seed<<13;seed^=seed>>7;seed^=seed<<17;return seed;}
static uint64_t ns(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC_RAW,&t);return (uint64_t)t.tv_sec*1000000000ULL+t.tv_nsec;}
static int cmp(const void*a,const void*b){const double x=*(const double*)a,y=*(const double*)b;return (x>y)-(x<y);}
int main(void){puts("dividend_bits,divisor_bits,kru_ns,gmp_ns,ratio");
 for(size_t an=256;an<=16384;an*=4){size_t bn=an/2;
  uint64_t *a=calloc(an,8),*b=calloc(bn,8),*q=calloc(an,8),*r=calloc(bn,8),*scratch=calloc(an+bn+1,8);
  if(!a||!b||!q||!r||!scratch)return 2;
  for(size_t i=0;i<an;i++)a[i]=next();
  for(size_t i=0;i<bn;i++)b[i]=next();
  a[an-1]|=UINT64_C(1)<<63;b[bn-1]|=UINT64_C(1)<<63;
  mpz_t za,zb,zq,zr;mpz_inits(za,zb,zq,zr,NULL);
  mpz_import(za,an,-1,8,0,0,a);mpz_import(zb,bn,-1,8,0,0,b);
  double kn[9],gn[9];int trials=an>=4096?5:9;
  for(int j=0;j<trials;j++){
   if(j&1){
    uint64_t t=ns();mpz_tdiv_qr(zq,zr,za,zb);gn[j]=(double)(ns()-t);
    t=ns();if(kru_big53_udivrem(a,an,b,bn,q,an,r,bn,scratch,an+bn+1))return 3;kn[j]=(double)(ns()-t);
   }else{
    uint64_t t=ns();if(kru_big53_udivrem(a,an,b,bn,q,an,r,bn,scratch,an+bn+1))return 4;kn[j]=(double)(ns()-t);
    t=ns();mpz_tdiv_qr(zq,zr,za,zb);gn[j]=(double)(ns()-t);
   }
  }
  mpz_t chk;mpz_init(chk);mpz_import(chk,an,-1,8,0,0,q);if(mpz_cmp(chk,zq))return 5;
  mpz_import(chk,bn,-1,8,0,0,r);if(mpz_cmp(chk,zr))return 6;
  qsort(kn,trials,sizeof(double),cmp);qsort(gn,trials,sizeof(double),cmp);
  double k=kn[trials/2],g=gn[trials/2];printf("%zu,%zu,%.0f,%.0f,%.2f\n",an*64,bn*64,k,g,k/g);
  mpz_clears(za,zb,zq,zr,chk,NULL);free(a);free(b);free(q);free(r);free(scratch);
 }
 return 0;
}
