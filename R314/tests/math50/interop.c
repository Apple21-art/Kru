#include "kru_mp50.h"
#include <stdint.h>
#include <stdio.h>
int main(void) {
  const uint64_t a[4]={UINT64_MAX,UINT64_MAX,0,0};
  const uint64_t b[4]={1,0,0,0};
  uint64_t d[8]={0};
  if(kru_mp50_add(a,b,d,4)!=0 || d[0]!=0 || d[1]!=0 || d[2]!=1) return 1;
  if(kru_mp50_sub(a,b,d,4)!=0 || d[0]!=UINT64_MAX-1) return 2;
  if(kru_mp50_mul(a,b,d,4)!=0 || d[0]!=UINT64_MAX || d[1]!=UINT64_MAX || d[2]!=0 || d[4]!=0) return 3;
  uint64_t q[4]={0},rem=0;
  if(kru_mp50_div_word(a,q,4,10,&rem)!=0) return 4;
  if(rem!=(((__uint128_t)UINT64_MAX*((__uint128_t)1<<64)+UINT64_MAX)%10)) return 5;
  if(kru_mp50_add(a,b,(uint64_t *)a,4)!=-2) return 6;
  puts("R50 C ABI PASS");
  return 0;
}
