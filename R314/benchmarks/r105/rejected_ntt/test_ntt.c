#include <stdint.h>
#include <stddef.h>
#include <stdlib.h>
#include <stdio.h>
#include <string.h>
#include <gmp.h>
size_t kru_r105_ntt_scratch_limbs(size_t);
int kru_r105_ntt_mul(const uint64_t*,const uint64_t*,uint64_t*,size_t,uint64_t*,size_t);
static uint64_t state=0x4d9ac90d8ba38d7aULL;
static uint64_t rnd(void){state^=state<<13;state^=state>>7;return state^=state<<17;}
int main(int argc,char**argv){int cases=atoi(argc>1?argv[1]:"500"); for(int c=0;c<cases;c++){
 size_t n=(c<60)?(size_t)c+1:(size_t)(rnd()%2048)+1;
 uint64_t *a=calloc(n,8),*b=calloc(n,8),*actual=calloc(2*n,8),*ref=calloc(2*n,8);
 size_t sn=kru_r105_ntt_scratch_limbs(n);
 uint64_t *scratch=calloc(sn+2,8);
 for(size_t i=0;i<n;i++){a[i]=rnd();b[i]=rnd();}
 mpn_mul_n(ref,a,b,n);
 int ret=kru_r105_ntt_mul(a,b,actual,n,scratch,sn);
 if(ret || memcmp(ref,actual,n*16)){fprintf(stderr,"failed n=%zu c=%d ret=%d\n",n,c,ret);return 2;}
 if(kru_r105_ntt_mul(a,b,actual,n,scratch,sn-1)!=-1){puts("bad scratch guard");return 3;}
 free(a);free(b);free(actual);free(ref);free(scratch);
 }
 printf("PASS %d exact GMP results\n",cases);
}
