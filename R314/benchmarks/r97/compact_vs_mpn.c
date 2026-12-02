#define _POSIX_C_SOURCE 200809L
#include <gmp.h>
#include <dlfcn.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include "kru_bigint53.h"
static uint64_t seed=0x97a55b12ULL;
static uint64_t rnd(void){seed^=seed<<13;seed^=seed>>7;seed^=seed<<17;return seed;}
static uint64_t now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC_RAW,&t);return (uint64_t)t.tv_sec*1000000000ULL+t.tv_nsec;}
static int cmpd(const void*a,const void*b){double x=*(double*)a,y=*(double*)b;return (x>y)-(x<y);}
int main(void){puts("bits,kru_compact_ns,gmp_mpn_ns,kru_over_mpn");
for(size_t n=256;n<=16384;n*=2){
 uint64_t *a=calloc(n,8),*b=calloc(n,8),*q=calloc(1,8),*mq=calloc(1,8),*r=calloc(n,8),*mr=calloc(n,8),*work=calloc(2*n+1,8);
 for(size_t i=0;i<n;i++){a[i]=rnd();b[i]=rnd();}
 a[n-1]|=UINT64_C(1)<<63;b[n-1]|=UINT64_C(1)<<63;
 double k[31],g[31];
 for(int t=0;t<31;t++){
  uint64_t st;
  if(t&1){st=now();mpn_tdiv_qr(mq,mr,0,a,n,b,n);g[t]=now()-st;st=now();if(kru_big53_udivrem_compact(a,n,b,n,q,1,r,n,work,0))return 3;k[t]=now()-st;}
  else{st=now();if(kru_big53_udivrem_compact(a,n,b,n,q,1,r,n,work,0))return 2;k[t]=now()-st;st=now();mpn_tdiv_qr(mq,mr,0,a,n,b,n);g[t]=now()-st;}
 }
 if(q[0]!=mq[0])return 4;
 for(size_t i=0;i<n;i++)if(r[i]!=mr[i]){fprintf(stderr,"error at %zu\n",i);return 5;}
 qsort(k,31,sizeof(double),cmpd);qsort(g,31,sizeof(double),cmpd);
 printf("%zu,%.0f,%.0f,%.3f\n",n*64,k[15],g[15],k[15]/g[15]);
 free(a);free(b);free(q);free(mq);free(r);free(mr);free(work);
}
}
