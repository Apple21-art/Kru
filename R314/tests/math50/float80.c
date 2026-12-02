/* Native extended arithmetic independent C long-double oracle, development only. */
#include "kru_f8050.h"
#include <math.h>
#include <float.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <fenv.h>
#include <stdlib.h>
static uint64_t seed = UINT64_C(0xBADBADBEEFF50);
static uint64_t next(void) {seed^=seed<<13;seed^=seed>>7;seed^=seed<<17;return seed;}
static void raw(long double v,uint8_t o[10]){memcpy(o,&v,10);}
static void check(const char *op, int rc, const uint8_t *got,const uint8_t *ref, int i){
  if(rc || memcmp(got,ref,10)) {
    fprintf(stderr,"f80 %s mismatch case %d: rc=%d\n",op,i,rc);
    for(int j=0;j<10;j++) fprintf(stderr,"%02x",got[j]);
    fprintf(stderr," != ");
    for(int j=0;j<10;j++) fprintf(stderr,"%02x",ref[j]);
    fprintf(stderr,"\n");exit(1);
  }
}
int main(void){
#if !(defined(__x86_64__) && LDBL_MANT_DIG == 64)
  return 77;
#endif
  fesetround(FE_TONEAREST);
  uint8_t a[10],b[10],o[10],expected[10];
  volatile long double x,y,z;
  for(int i=0;i<12000;i++){
    int ex=(int)(next()%240)-120, ey=(int)(next()%240)-120;
    x=ldexpl((long double)(next()>>1)/ldexpl(1.0L,63),ex);
    y=ldexpl((long double)(next()>>1)/ldexpl(1.0L,63),ey);
    if (i%37==0) x=1.0L;
    if (i%37==1) {x=1.0L; y=ldexpl(1.0L,-63);}
    if (i%41==0) y=-y;
    raw(x,a);raw(y,b);
    z=x+y; raw(z,expected);check("add",kru_f8050_add(a,b,o),o,expected,i);
    z=x-y; raw(z,expected);check("sub",kru_f8050_sub(a,b,o),o,expected,i);
    z=x*y; raw(z,expected);check("mul",kru_f8050_mul(a,b,o),o,expected,i);
    if(y!=0){z=x/y;raw(z,expected);check("div",kru_f8050_div(a,b,o),o,expected,i);}
    z=sqrtl(fabsl(x));raw(z,expected);raw(fabsl(x),a);
    check("sqrt",kru_f8050_sqrt(a,o),o,expected,i);
  }
  /* Extreme exponents, subnormals, infinities, signed zeros and NaNs.
   * Compare finite encodings exactly and nonfinite by class when payload
   * propagation can differ across C library implementations. */
  const long double specials[]={0.0L,-0.0L,1.0L,-1.0L,
    0x1p-16445L,0x1p-16382L,0x1p+16383L,-0x1p+16383L,
    INFINITY,-INFINITY,NAN};
  for(size_t i=0;i<sizeof(specials)/sizeof(specials[0]);i++) {
    x=specials[i];raw(x,a);
    for(size_t j=0;j<sizeof(specials)/sizeof(specials[0]);j++){
      y=specials[j];raw(y,b);
      z=x+y;raw(z,expected);
      if(kru_f8050_add(a,b,o)!=0) return 7;
      long double received=0;memcpy(&received,o,10);
      if(isnan(z)?!isnan(received):(memcmp(expected,o,10)!=0)) return 8;
      z=x*y;raw(z,expected);
      if(kru_f8050_mul(a,b,o)!=0) return 9;
      memcpy(&received,o,10);
      if(isnan(z)?!isnan(received):(memcmp(expected,o,10)!=0)) return 10;
    }
  }
  raw(1.0L,a);raw(2.0L,b);
  memset(o,0x77,10);
  if(kru_f8050_add(a,b,a)!=-2) return 2;
  if(kru_f8050_mul(NULL,b,o)!=-1) return 3;
  if(kru_f8050_sqrt(o,o)!=-2) return 4;
  if(kru_f8050_div(a,b,o)!=0) return 5;
  puts("R50 binary80: 60,000-operation oracle PASS");
  return 0;
}
