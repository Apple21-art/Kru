
#include <complex.h>
#include <math.h>
#include <stdint.h>
#include <string.h>
typedef struct { uint64_t re,im; } Pair;
static double val(uint64_t x){ double d;memcpy(&d,&x,8);return d; }
static uint64_t bits(double x){ uint64_t u;memcpy(&u,&x,8);return u; }
Pair ref_mul(uint64_t ar,uint64_t ai,uint64_t br,uint64_t bi){
 double complex a=CMPLX(val(ar),val(ai)),b=CMPLX(val(br),val(bi)),z=a*b;
 return (Pair){bits(creal(z)),bits(cimag(z))};
}
Pair ref_div(uint64_t ar,uint64_t ai,uint64_t br,uint64_t bi){
 double complex a=CMPLX(val(ar),val(ai)),b=CMPLX(val(br),val(bi)),z=a/b;
 return (Pair){bits(creal(z)),bits(cimag(z))};
}
uint64_t ref_norm(uint64_t ar,uint64_t ai,uint64_t br,uint64_t bi){
 (void)br;(void)bi;return bits(hypot(val(ar),val(ai)));
}
