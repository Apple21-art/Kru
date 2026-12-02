/* DEVELOPMENT SOURCE / audit reference only. Shipped runtime source is the
 * frozen freestanding AMD64 assembly image, linked by Kru R0/R2 stages.
 * No libc, malloc, mmap, syscalls, or imported symbols.
 * All arrays are unsigned little-endian 64-bit limbs.
 */
#include <stdint.h>
#include <stddef.h>
#include <stdint.h>
#define LIMB uint64_t
#define W __uint128_t
#define THRESHOLD 16u
#define PUBLIC_SMALL_THRESHOLD 32u

static void zero_limbs(LIMB *p, size_t n) { for(size_t i=0;i<n;++i) p[i]=0; }
static void base_mul(const LIMB *a,const LIMB *b,LIMB *o,size_t n) {
  zero_limbs(o,2*n);
  for (size_t i=0;i<n;i++) {
    W carry=0;
    for(size_t j=0;j<n;j++) {
      W x=(W)a[i]*b[j]+o[i+j]+carry;
      o[i+j]=(LIMB)x;
      carry=x>>64;
    }
    o[i+n]=(LIMB)carry;
  }
}
static LIMB add_halves(const LIMB *lo,size_t ln,const LIMB *hi,size_t hn,LIMB *out) {
  W carry=0;
  for(size_t i=0;i<hn;i++) {
    W sum=(W)hi[i]+(i<ln?lo[i]:0)+carry;
    out[i]=(LIMB)sum;
    carry=sum>>64;
  }
  out[hn]=(LIMB)carry;
  return (LIMB)carry;
}
/* v has at least len limbs, operand has sub limbs; difference >=0. */
static void subtract_from(LIMB *v,size_t len,const LIMB *operand,size_t sub) {
  LIMB borrow=0;
  size_t j=0;
  for(;j<sub;j++) {
    LIMB x=v[j], y=operand[j];
    LIMB d=x-y-borrow;
    borrow=(x<y) | ((x==y)&borrow);
    v[j]=d;
  }
  while(borrow && j<len) {
    LIMB x=v[j]; v[j]=x-1; borrow=(x==0); ++j;
  }
}
static void add_into(LIMB *out,size_t available,const LIMB *x,size_t n) {
  W carry=0;
  size_t j=0;
  for(;j<n;j++) {
    W v=(W)out[j]+x[j]+carry;
    out[j]=(LIMB)v;carry=v>>64;
  }
  while(carry && j<available) {
    W v=(W)out[j]+carry;
    out[j]=(LIMB)v;carry=v>>64; j++;
  }
}
static void mul_recursive(const LIMB *a,const LIMB *b,LIMB *o,size_t n,LIMB *scratch) {
  if (n<=THRESHOLD) { base_mul(a,b,o,n); return; }
  size_t lo=n/2,hi=n-lo, q=hi+1;
  /* High and low products sit in separate output regions. */
  mul_recursive(a,b,o,lo,scratch);
  mul_recursive(a+lo,b+lo,o+2*lo,hi,scratch);
  LIMB *sa=scratch,*sb=sa+q,*mid=sb+q,*next=mid+2*q;
  add_halves(a,lo,a+lo,hi,sa);
  add_halves(b,lo,b+lo,hi,sb);
  mul_recursive(sa,sb,mid,q,next);
  subtract_from(mid,2*q,o,2*lo);
  subtract_from(mid,2*q,o+2*lo,2*hi);
  add_into(o+lo,2*n-lo,mid,2*q);
}
static int span(const void *p,size_t len,uintptr_t *start,uintptr_t *end) {
  uintptr_t a=(uintptr_t)p;
  if(!p || len>UINTPTR_MAX-a) return 0;
  *start=a;*end=a+len;return 1;
}
static int overlap(uintptr_t a,uintptr_t ae,uintptr_t b,uintptr_t be) {
  return a<be && b<ae;
}
/* Returns 0, -1 bad pointer/count/span, -2 overlapping mutable memory,
 * -4 insufficient scratch. Failure does not mutate output or scratch.
 * Required caller scratch: 8*n+64 limbs for n>32; null for smaller n.
 */
__attribute__((visibility("default")))
int kru_mp51_mul(const LIMB *a,const LIMB *b,LIMB *out,size_t n,
                 LIMB *scratch,size_t scratch_n) {
  if(!n) return 0;
  if (n > (SIZE_MAX/8-64)/8) return -1;
  uintptr_t as,ae,bs,be,os,oe,ss=0,se=0;
  if (!span(a,n*8,&as,&ae) || !span(b,n*8,&bs,&be) ||
      !span(out,2*n*8,&os,&oe)) return -1;
  if(overlap(os,oe,as,ae) || overlap(os,oe,bs,be))return -2;
  if(n>PUBLIC_SMALL_THRESHOLD) {
    size_t needed=8*n+64;
    if(scratch_n<needed)return -4;
    if(!span(scratch,needed*8,&ss,&se))return -1;
    if(overlap(ss,se,as,ae)||overlap(ss,se,bs,be)||overlap(ss,se,os,oe))return -2;
  }
  if(n<=PUBLIC_SMALL_THRESHOLD)base_mul(a,b,out,n);
  else mul_recursive(a,b,out,n,scratch);
  return 0;
}
__attribute__((visibility("default")))
size_t kru_mp51_scratch_limbs(size_t n) {
  if(n<=PUBLIC_SMALL_THRESHOLD)return 0;
  if(n>(SIZE_MAX/8-64)/8)return 0;
  return 8*n+64;
}
