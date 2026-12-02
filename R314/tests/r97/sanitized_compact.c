/* ASan/UBSan and GMP low-level parity, including canary-protected buffers.
 * Development-only; never compiled/linked during Kru production use. */
#include <gmp.h>
#include <stdint.h>
#include <stdlib.h>
#include <stdio.h>
#include "kru_bigint53.h"
static uint64_t rng=0x975251c3dcULL;
static uint64_t next(void){rng^=rng<<13;rng^=rng>>7;rng^=rng<<17;return rng;}
int main(void){
 size_t cases=0;
 for(size_t n=1;n<=256;n=n<8?n+1:n*2){
  for(size_t j=0;j<28;j++){
   uint64_t *a=calloc(n,8),*b=calloc(n,8),*q_guard=malloc(3*8),*r_guard=malloc((n+2)*8);
   uint64_t *qr=calloc(1,8),*rr=calloc(n,8),*scratch=NULL;
   if(!a||!b||!q_guard||!r_guard||!qr||!rr)return 2;
   for(size_t i=0;i<n;i++){a[i]=next();b[i]=next();}
   b[n-1]|=UINT64_C(1)<<63;a[n-1]|=UINT64_C(1)<<63;
   if(j==0){for(size_t i=0;i<n;i++)a[i]=b[i];}
   if(j==1){for(size_t i=0;i<n;i++)a[i]=b[i];a[0]++;}
   q_guard[0]=UINT64_C(0x123456789abcdef0);q_guard[2]=UINT64_C(0xfedcba9876543210);
   r_guard[0]=UINT64_C(0x2123456789abcdef);r_guard[n+1]=UINT64_C(0xfedcba9876543212);
   int status=kru_big53_udivrem_compact(a,n,b,n,q_guard+1,1,r_guard+1,n,scratch,0);
   if(status){fprintf(stderr,"status %d at %zu:%zu\n",status,n,j);return 3;}
   mpn_tdiv_qr(qr,rr,0,a,n,b,n);
   if(q_guard[1]!=qr[0])return 4;
   for(size_t i=0;i<n;i++)if(r_guard[i+1]!=rr[i])return 5;
   if(q_guard[0]!=UINT64_C(0x123456789abcdef0)||q_guard[2]!=UINT64_C(0xfedcba9876543210)||
      r_guard[0]!=UINT64_C(0x2123456789abcdef)||r_guard[n+1]!=UINT64_C(0xfedcba9876543212))return 6;
   cases++;
   free(a);free(b);free(q_guard);free(r_guard);free(qr);free(rr);free(scratch);
  }
 }
 printf("R97 sanitizer compact ABI PASS %zu cases\n",cases);
 return 0;
}
