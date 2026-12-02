/* R106 ABI compatibility oracle: fast workspace is optional, never hidden.
 * GMP is used only as a development-time reference. */
#include <stdint.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef unsigned long mp_limb_t;
extern void __gmpn_tdiv_qr(mp_limb_t*,mp_limb_t*,long,const mp_limb_t*,long,const mp_limb_t*,long);
#define mpn_tdiv_qr __gmpn_tdiv_qr

size_t kru_big53_fast_div_scratch_limbs(size_t,size_t);
int kru_big53_udivrem_compact(const uint64_t*,size_t,const uint64_t*,size_t,
 uint64_t*,size_t,uint64_t*,size_t,uint64_t*,size_t);
static uint64_t state=0x729acbfa13badd5bULL;
static uint64_t rnd(void){state^=state<<13;state^=state>>7;return state^=state<<17;}
int main(void){
 const size_t widths[]={64,128,256,512,1024,2048,257,511};
 int count=0;
 for(size_t k=0;k<sizeof(widths)/sizeof(widths[0]);k++)for(int seed=0;seed<8;seed++){
  size_t bn=widths[k],an=bn*2,qn=an-bn+1;
  uint64_t *a=calloc(an,8),*b=calloc(bn,8),*gq=calloc(qn,8),*gr=calloc(bn,8);
  uint64_t *q=calloc(qn,8),*r=calloc(bn,8);
  size_t min=an+bn+1,fast=kru_big53_fast_div_scratch_limbs(an,bn);
  size_t max=(fast>min?fast:min);
  uint64_t *scratch=calloc(max+1,8);
  if(!a||!b||!gq||!gr||!q||!r||!scratch)return 2;
  for(size_t i=0;i<an;i++)a[i]=rnd();
  for(size_t i=0;i<bn;i++)b[i]=rnd();
  b[bn-1]|=1ULL<<63;a[an-1]|=1ULL<<63;
  mpn_tdiv_qr(gq,gr,0,a,an,b,bn);
  /* First run with legacy minimum; then with opt-in fast scratch. */
  for(int mode=0;mode<2;mode++){
   size_t sc=mode?max:min;
   memset(q,0,qn*8);memset(r,0,bn*8);
   scratch[sc]=0xBAADF00DD00D1234ULL;
   int rc=kru_big53_udivrem_compact(a,an,b,bn,q,qn,r,bn,scratch,sc);
   if(rc||memcmp(q,gq,qn*8)||memcmp(r,gr,bn*8)||scratch[sc]!=0xBAADF00DD00D1234ULL){
    fprintf(stderr,"FAIL width=%zu seed=%d mode=%d rc=%d min=%zu fast=%zu\n",bn,seed,mode,rc,min,fast);
    return 3;
   }
   count++;
  }
  free(a);free(b);free(gq);free(gr);free(q);free(r);free(scratch);
 }
 printf("PASS %d legacy/fast scratch ABI GMP comparisons\n",count);
 return 0;
}
