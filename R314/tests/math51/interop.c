#include "kru_mp51.h"
#include <stdint.h>
#include <string.h>
#include <stddef.h>
int main(void) {
 uint64_t a[65]={0},b[65]={0},out[130]={0};
 uint64_t work[8*65+64]={0};
 a[0]=UINT64_MAX;b[0]=UINT64_MAX;
 if(kru_mp51_scratch_limbs(65)!=8*65+64)return 1;
 if(kru_mp51_mul(a,b,out,65,work,8*65+64)!=0)return 2;
 if(out[0]!=1 || out[1]!=UINT64_MAX-1 || out[2]!=0)return 3;
 for(size_t i=2;i<130;i++)if(out[i]!=0)return 4;
 if(kru_mp51_mul(a,b,out,65,work,8*65+63)!=-4)return 5;
 uint64_t x[2]={0},y[2]={0},o[4]={0};
 x[0]=UINT64_MAX;y[0]=UINT64_MAX;
 if(kru_mp51_mul(x,y,o,2,0,0)!=0)return 6;
 if(o[0]!=1 || o[1]!=UINT64_MAX-1 || o[2] || o[3])return 7;
 if(kru_mp51_mul(0,0,0,0,0,0)!=0)return 8;
 return 0;
}
