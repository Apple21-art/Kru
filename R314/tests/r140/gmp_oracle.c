#include <stdint.h>
#include <stddef.h>
#include <stdlib.h>
#include <stdio.h>
#include <string.h>
typedef unsigned long mp_limb_t;
extern void __gmpn_tdiv_qr(mp_limb_t*,mp_limb_t*,long,const mp_limb_t*,long,const mp_limb_t*,long);
#define mpn_tdiv_qr __gmpn_tdiv_qr

size_t kru_big53_fast_div_scratch_limbs(size_t,size_t);
int kru_big53_udivrem_compact(const uint64_t*,size_t,const uint64_t*,size_t,uint64_t*,size_t,uint64_t*,size_t,uint64_t*,size_t);
static uint64_t state=0xab8e9d3fa1c6e23dULL;
static uint64_t rnd(void){state^=state<<13;state^=state>>7;return state^=state<<17;}
int main(int argc,char **argv){
 int cases=argc>1?atoi(argv[1]):300;
 const size_t widths[]={64,128,256,512,1024,2048,1023,1025,2047,2049};
 for(int trial=0;trial<cases;trial++){
  size_t bn=widths[trial%10];
  size_t an=bn + rnd()%(bn*2+1);
  size_t qn=an-bn+1;
  uint64_t *a=calloc(an,8),*b=calloc(bn,8),*expectedq=calloc(qn,8),*expectedr=calloc(bn,8);
  uint64_t *actualq=calloc(qn+1,8),*actualr=calloc(bn+1,8);
  size_t scratch_n=kru_big53_fast_div_scratch_limbs(an,bn);
  if(scratch_n<an+bn+1)scratch_n=an+bn+1;
  uint64_t *scratch=calloc(scratch_n+1,8);
  if(!a||!b||!expectedq||!expectedr||!actualq||!actualr||!scratch)return 6;
  for(size_t j=0;j<an;j++)a[j]=rnd();
  for(size_t j=0;j<bn;j++)b[j]=rnd();
  a[an-1]|=1;
  /* Exercise both normalized and unnormalized source limbs. */
  if(trial%2)b[bn-1]|=1ULL<<63;
  else b[bn-1]|=1;
  if(trial%23==0){for(size_t j=0;j<an;j++)a[j]=0;a[an-1]=1;}
  if(trial%31==0){for(size_t j=0;j<bn-1;j++)b[j]=0;b[bn-1]=1;}
  mpn_tdiv_qr(expectedq,expectedr,0,a,an,b,bn);
  actualq[qn]=UINT64_C(0xfedcadbfa2f78109);
  actualr[bn]=UINT64_C(0xfedcadbfa2f78109);
  scratch[scratch_n]=UINT64_C(0xfedcadbfa2f78109);
  int rc=kru_big53_udivrem_compact(a,an,b,bn,actualq,qn,actualr,bn,scratch,scratch_n);
  if(rc||memcmp(expectedq,actualq,qn*8)||memcmp(expectedr,actualr,bn*8)){
   fprintf(stderr,"FAIL t=%d an=%zu bn=%zu rc=%d scratch=%zu\n",trial,an,bn,rc,scratch_n);return 2;
  }
  if(actualq[qn]!=UINT64_C(0xfedcadbfa2f78109) || actualr[bn]!=UINT64_C(0xfedcadbfa2f78109)||scratch[scratch_n]!=UINT64_C(0xfedcadbfa2f78109)){
   fprintf(stderr,"CANARY FAIL t=%d\n",trial);return 3;
  }
  free(a);free(b);free(expectedq);free(expectedr);free(actualq);free(actualr);free(scratch);
 }
 printf("PASS %d independent GMP quotients/remainders and boundary guards\n",cases);
}
