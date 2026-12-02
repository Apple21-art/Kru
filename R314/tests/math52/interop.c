#include "kru_mp52.h"
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <limits.h>
int main(void){
 uint64_t a[2]={UINT64_MAX,1},b[2]={2,0},out[5]={0};
 if(kru_mp52_mul(a,b,out,2,0,0))return 1;
 if(out[0]!=UINT64_MAX-1||out[1]!=3||out[2]!=0||out[3]!=0)return 2;
 if(kru_mp52_mul(a,b,a,2,0,0)!=-2)return 3;
 if(kru_mp52_mul(a,b,out,SIZE_MAX,0,0)!=-1)return 4;
 if(kru_mp52_mul(0,0,0,0,0,0))return 5;
 return 0;
}
