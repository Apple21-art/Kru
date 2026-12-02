/* Development-only ASan/UBSan buffer-boundary and fast/compat parity test.
 * Host allocations are solely part of the test; Kru's library allocates none.
 */
#include <stdint.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include "kru_bigint53.h"
static uint64_t seed=0xabcde910b16ULL;
static uint64_t step(void){seed^=seed<<13;seed^=seed>>7;seed^=seed<<17;return seed;}
static void die(const char*m){fprintf(stderr,"FAIL %s\n",m);exit(1);}
int main(void){
 const size_t sizes[]={64,65,128,129,256,512,1024,2048};
 for(size_t case_no=0;case_no<120;case_no++){
  size_t bn=sizes[case_no%8],an=bn*(1+(case_no%3));
  uint64_t *a=calloc(an+2,8),*b=calloc(bn+2,8);
  uint64_t *q=calloc(an+2,8),*r=calloc(bn+2,8);
  uint64_t *qc=calloc(an+2,8),*rc=calloc(bn+2,8);
  size_t min=an+bn+1,fast=kru_big53_fast_div_scratch_limbs(an,bn);
  size_t need=fast>min?fast:min;
  uint64_t *s=calloc(need+2,8),*sc=calloc(min+2,8);
  if(!a||!b||!q||!r||!qc||!rc||!s||!sc)die("allocation");
  for(size_t j=0;j<an;j++)a[j]=step();
  for(size_t j=0;j<bn;j++)b[j]=step();
  b[bn-1]|=UINT64_C(1)<<63;
  if(case_no%5==0 && bn>1){for(size_t k=0;k<bn/4;k++)b[k]=0;}
  s[need]=UINT64_C(0xdecafbaddecafbad);
  sc[min]=UINT64_C(0xaaaabbbbccccdddd);
  int f=kru_big53_udivrem(a,an,b,bn,q,an,r,bn,s,need);
  int c=kru_big53_udivrem(a,an,b,bn,qc,an,rc,bn,sc,min);
  if(f||c)die("status");
  for(size_t j=0;j<an;j++)if(q[j]!=qc[j])die("quotient mismatch");
  for(size_t j=0;j<bn;j++)if(r[j]!=rc[j])die("remainder mismatch");
  if(s[need]!=UINT64_C(0xdecafbaddecafbad)||sc[min]!=UINT64_C(0xaaaabbbbccccdddd))die("guard corruption");
  free(a);free(b);free(q);free(r);free(qc);free(rc);free(s);free(sc);
 }
 puts("R96 sanitizer/fast-versus-compat parity PASS (120 cases)");
 return 0;
}
