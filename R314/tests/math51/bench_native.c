/* Development-only: C timing driver calls the frozen native assembly ABIs.
 * No Python, ctypes, allocation or I/O inside the timed functions.
 */
#define _POSIX_C_SOURCE 200809L
#include <gmp.h>
#include <stdint.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include "kru_mp50.h"
#include "kru_mp51.h"
static volatile uint64_t witness;
static uint64_t clk_ns(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC_RAW,&t);return (uint64_t)t.tv_sec*1000000000ull+(uint64_t)t.tv_nsec;}
static int cmp(const void *a,const void *b){const double x=*(const double*)a,y=*(const double*)b;return (x>y)-(x<y);}
int main(void){
 const size_t sizes[]={4,16,32,33,64,128,256,512,1024,2048,4096};
 printf("bits,r50_ns,r51_ns,gmp_ns\n");
 for(size_t k=0;k<sizeof(sizes)/sizeof(sizes[0]);k++){
  size_t n=sizes[k],w=kru_mp51_scratch_limbs(n);
  uint64_t *a=calloc(n,sizeof(uint64_t)),*b=calloc(n,sizeof(uint64_t)),*o0=calloc(2*n,sizeof(uint64_t)),*o1=calloc(2*n,sizeof(uint64_t)),*o2=calloc(2*n,sizeof(uint64_t)),*scratch=calloc(w?w:1,sizeof(uint64_t));
  if(!a||!b||!o0||!o1||!o2||!scratch)return 2;
  for(size_t i=0;i<n;i++){a[i]=(uint64_t)i*0x9e3779b97f4a7c15ULL+0xFEDCBA9876543210ULL;b[i]=(uint64_t)i*0xd6e8feb86659fd93ULL+0x123456789abcdef0ULL;}
  if(kru_mp50_mul(a,b,o0,n)||kru_mp51_mul(a,b,o1,n,scratch,w))return 3;
  mpn_mul_n((mp_ptr)o2,(mp_srcptr)a,(mp_srcptr)b,(mp_size_t)n);
  if(memcmp(o0,o1,n*16)||memcmp(o0,o2,n*16))return 4;
  double trials[3][9]={0};
  int iter=n<=64?4000:n<=512?1000:n<=2048?120:35;
  for(int run=0;run<9;run++){
    for(int j=0;j<3;j++){
      int method=(j+run)%3;
      uint64_t start=clk_ns();
      for(int z=0;z<iter;z++){
        if(method==0){if(kru_mp50_mul(a,b,o0,n))return 5;}
        else if(method==1){if(kru_mp51_mul(a,b,o1,n,scratch,w))return 6;}
        else mpn_mul_n((mp_ptr)o2,(mp_srcptr)a,(mp_srcptr)b,(mp_size_t)n);
      }
      uint64_t diff=clk_ns()-start;
      trials[method][run]=(double)diff/iter;
      witness^=method==0?o0[0]:method==1?o1[0]:o2[0];
    }
  }
  for(int j=0;j<3;j++)qsort(trials[j],9,sizeof(double),cmp);
  printf("%zu,%.0f,%.0f,%.0f\n",64*n,trials[0][4],trials[1][4],trials[2][4]);
  free(a);free(b);free(o0);free(o1);free(o2);free(scratch);
 }
 return witness==0xffffffffffffffffULL?8:0;
}
