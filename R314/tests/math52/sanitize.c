/* ASan/UBSan development-source audit, using exact scratch sizes and guard limbs. */
#include "kru_mp52.h"
#include <stdlib.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
static uint64_t x=0x52ac21fa33;
static uint64_t rnd(void){x^=x<<13;x^=x>>7;x^=x<<17;return x;}
int main(void){
 const size_t sizes[]={1,2,16,17,31,32,33,63,127,255,511,512,513,767,1023,1024,1025,1537,2049};
 for(size_t z=0;z<sizeof(sizes)/sizeof(sizes[0]);z++){
  size_t n=sizes[z],need=kru_mp52_scratch_limbs(n);
  uint64_t *a=calloc(n,8),*b=calloc(n,8),*o=calloc(2*n+1,8),*s=calloc(need+1,8);
  if(!a||!b||!o||!s)return 2;
  s[need]=0x123443216789abcdull;o[2*n]=0x9876543210abcdefull;
  for(unsigned rep=0;rep<20;rep++){
   for(size_t i=0;i<n;i++){a[i]=rnd();b[i]=rnd();}
   if(kru_mp52_mul(a,b,o,n,s,need))return 3;
   if(s[need]!=0x123443216789abcdull||o[2*n]!=0x9876543210abcdefull)return 4;
   if(need&&kru_mp52_mul(a,b,o,n,s,need-1)!=-4)return 5;
  }
  free(a);free(b);free(o);free(s);
 }
 puts("R52 ASan/UBSan development-source audit PASS");return 0;
}
