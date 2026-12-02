/* R52 development-only native timing. No Python/alloc/I/O inside timed calls. */
#define _POSIX_C_SOURCE 200809L
#include <gmp.h>
#include <stdint.h>
#include <stdlib.h>
#include <stdio.h>
#include <string.h>
#include <time.h>
#include "kru_mp51.h"
#include "kru_mp52.h"
static volatile uint64_t witness;
static uint64_t now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC_RAW,&t);return (uint64_t)t.tv_sec*1000000000ULL+t.tv_nsec;}
static int cmp(const void*a,const void*b){double x=*(const double*)a,y=*(const double*)b;return (x>y)-(x<y);}
int main(void){
 const size_t sizes[]={4,16,32,64,128,256,512,768,1023,1024,1025,1536,2048,4096,8192,16384};
 puts("bits,r51_ns,r52_ns,gmp_ns");
 for(size_t k=0;k<sizeof(sizes)/sizeof(sizes[0]);k++){
  size_t n=sizes[k],w51=kru_mp51_scratch_limbs(n),w52=kru_mp52_scratch_limbs(n);
  uint64_t *a=calloc(n,8),*b=calloc(n,8),*o1=calloc(2*n,8),*o2=calloc(2*n,8),*og=calloc(2*n,8),*s1=calloc(w51?w51:1,8),*s2=calloc(w52?w52:1,8);
  if(!a||!b||!o1||!o2||!og||!s1||!s2)return 2;
  for(size_t i=0;i<n;i++){a[i]=i*0x9e3779b97f4a7c15ull+0xfedcba9876543210ull;b[i]=i*0xd6e8feb86659fd93ull+0x123456789abcdef0ull;}
  if(kru_mp51_mul(a,b,o1,n,s1,w51)||kru_mp52_mul(a,b,o2,n,s2,w52))return 3;
  mpn_mul_n((mp_ptr)og,(mp_srcptr)a,(mp_srcptr)b,(mp_size_t)n);
  if(memcmp(o1,o2,16*n)||memcmp(o2,og,16*n)){fprintf(stderr,"mismatch %zu\n",n);return 4;}
  int iterations=n<=64?2000:n<=512?500:n<=2048?100: n<=8192?25:8;
  double trials[3][9]={0};
  for(int run=0;run<9;run++)for(int j=0;j<3;j++){
   int method=(j+run)%3;uint64_t start=now();
   for(int it=0;it<iterations;it++){
    if(method==0){if(kru_mp51_mul(a,b,o1,n,s1,w51))return 5;}
    if(method==1){if(kru_mp52_mul(a,b,o2,n,s2,w52))return 6;}
    if(method==2)mpn_mul_n((mp_ptr)og,(mp_srcptr)a,(mp_srcptr)b,(mp_size_t)n);
   }
   trials[method][run]=(double)(now()-start)/iterations;
   witness^=method==0?o1[0]:method==1?o2[0]:og[0];
  }
  for(int method=0;method<3;method++)qsort(trials[method],9,sizeof(double),cmp);
  printf("%zu,%.0f,%.0f,%.0f\n",64*n,trials[0][4],trials[1][4],trials[2][4]);fflush(stdout);
  free(a);free(b);free(o1);free(o2);free(og);free(s1);free(s2);
 }
 return witness==0xffffffffffffffffull?8:0;
}
