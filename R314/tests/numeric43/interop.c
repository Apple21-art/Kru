/* Host C test client only: not included in Kru's compiler or runtime build. */
#include "kru_numeric43.h"
#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#define N 1000003
static double x[N],y[N],z[N];
static int32_t a[N],b[N],c[N];
int main(void) {
  for(size_t i=0;i<N;i++) { x[i]=(double)(i%31);y[i]=(double)(i%19);
    a[i]=(int32_t)(i%109);b[i]=(int32_t)(i%67); }
  assert(kru_f64_add_mt(z,x,y,N,0)==0);
  for(size_t i=0;i<N;i++) assert(z[i]==x[i]+y[i]);
  assert(kru_f64_mul_mt(z,x,y,N,0)==0);
  for(size_t i=0;i<N;i++) assert(z[i]==x[i]*y[i]);
  assert(kru_i32_add_mt(c,a,b,N,0)==0);
  for(size_t i=0;i<N;i++) assert(c[i]==a[i]+b[i]);
  double s=0,d=0;int32_t isum=0;
  assert(kru_f64_sum_mt(&s,x,N,0)==0);
  assert(kru_f64_dot_mt(&d,x,y,N,0)==0);
  assert(kru_i32_sum_mt(&isum,a,N,0)==0);
  double es=0,ed=0;int32_t ei=0;
  for(size_t i=0;i<N;i++) {es+=x[i];ed+=x[i]*y[i];ei+=a[i];}
  assert(es==s && ed==d && ei==isum);
  puts("R43_C_ABI_PASS");
  return 0;
}
