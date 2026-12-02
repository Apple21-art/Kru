/* Experimental R96 Burnikel-Ziegler style recursive 2n/1n division.
 * Caller-owned scratch, no allocation, no libc. All limbs little-endian.
 * Currently used only when divisor has a power-of-two limb count >=64;
 * other inputs retain the fully tested normalized Knuth algorithm.
 * A nonzero internal status safely triggers the traditional fallback.
 */
static void bz_zero(limb *p,size_t n){for(size_t i=0;i<n;i++)p[i]=0;}
static void bz_copy(limb *p,const limb *src,size_t n){for(size_t i=0;i<n;i++)p[i]=src[i];}
static int bz_cmp(const limb*a,const limb*b,size_t n){
 for(size_t i=n;i--;){if(a[i]!=b[i])return a[i]>b[i]?1:-1;}return 0;
}
static limb bz_sub(limb*a,const limb*b,size_t n){
 limb borrow=0;
 for(size_t i=0;i<n;i++){
  wide t=(wide)b[i]+borrow,old=a[i];a[i]=(limb)(old-t);borrow=(old<t);
 }
 return borrow;
}
static limb bz_add(limb*a,const limb*b,size_t n){
 limb carry=0;
 for(size_t i=0;i<n;i++){
  wide t=(wide)a[i]+b[i]+carry;a[i]=(limb)t;carry=(limb)(t>>64);
 }
 return carry;
}
static void bz_dec(limb*a,size_t n){
 for(size_t i=0;i<n;i++)if(a[i]-- !=0)break;
}
static int bz_2n(const limb*,const limb*,size_t,limb*,limb*,limb*,size_t);
static int bz_mul(const limb*a,const limb*b,size_t n,limb*out,limb*work,size_t workcap){
 size_t need=kru_mp52_scratch_limbs(n);
 if(n>32 && !need)return BAD;
 if(need>workcap)return CAPACITY;
 return kru_mp52_mul(a,b,out,n,work,workcap);
}
/* Divide three n-limb blocks by two n-limb blocks. Quotient <= n limbs.
 * Input A is 3*n and divisor B is 2*n (n >= 32).
 */
static int bz_3n(const limb*A,const limb*B,size_t n,limb*q,limb*r,
                 limb*work,size_t cap){
 /* qhat[n], rhat[n+1], product[2n], aux[2n], candidate[2n+1] */
 if(n>SIZE_MAX/8 || cap<8*n+2)return CAPACITY;
 limb *qh=work,*rh=qh+n,*prod=rh+n+1,*aux=prod+2*n,*candidate=aux+2*n;
 limb *next=candidate+2*n+1;
 size_t rest=cap-(size_t)(next-work);
 bz_zero(qh,n);bz_zero(rh,n+1);
 if(bz_cmp(A+2*n,B+n,n)<0){
  /* A2:A1 divided by B1; the upper result is strictly below B^n. */
  int rc=bz_2n(A+n,B+n,n,qh,rh,next,rest);
  if(rc)return rc;
 }else{
  for(size_t i=0;i<n;i++)qh[i]=UINT64_MAX;
  /* rh=A2:A1 - qh*B1, necessarily nonnegative. */
  int rc=bz_mul(qh,B+n,n,aux,next,rest);
  if(rc)return rc;
  bz_copy(candidate,A+n,2*n);
  if(bz_sub(candidate,aux,2*n))return BAD;
  bz_copy(rh,candidate,n+1);
  for(size_t i=n+1;i<2*n;i++)if(candidate[i])return BAD;
 }
 int rc=bz_mul(qh,B,n,prod,next,rest);
 if(rc)return rc;
 /* candidate = rh*B^n + A0 - qhat*B0, in signed 2n+1 limbs */
 bz_zero(candidate,2*n+1);
 bz_copy(candidate,A,n);
 bz_copy(candidate+n,rh,n+1);
 limb borrow=bz_sub(candidate,prod,2*n);
 candidate[2*n]-=borrow;
 for(unsigned corrections=0;candidate[2*n];corrections++){
  if(corrections>=4)return BAD;
  bz_dec(qh,n);
  limb carry=bz_add(candidate,B,2*n);
  candidate[2*n]+=carry;
 }
 if(bz_cmp(candidate,B,2*n)>=0)return BAD;
 bz_copy(q,qh,n);bz_copy(r,candidate,2*n);
 return OK;
}
/* Divide two n-limb blocks by one n-limb block, with upper A < divisor.
 * Call recursive 3n/2n twice using half-sized blocks.
 */
static int bz_2n(const limb*A,const limb*B,size_t n,limb*q,limb*r,
                 limb*work,size_t cap){
 if(n<=32){
  if(cap<5*n+1)return CAPACITY;
  limb *qt=work,*scratch=qt+2*n;
  int rc=kru_big53_udivrem(A,2*n,B,n,qt,2*n,r,n,scratch,3*n+1);
  if(rc)return rc;
  for(size_t i=n;i<2*n;i++)if(qt[i])return BAD;
  bz_copy(q,qt,n);return OK;
 }
 if((n&1) || cap<3*n)return CAPACITY;
 size_t m=n/2;
 limb *qhi=work,*rhi=qhi+m,*qlo=rhi+n,*rlo=qlo+m;
 limb *next=rlo+n;
 size_t rest=cap-(size_t)(next-work);
 /* A3:A2:A1 -> qhi,rhi; then rhi:A0 -> qlo,rlo.
  * Upper part rhi is normalized remainder < B by construction. */
 int rc=bz_3n(A+m,B,m,qhi,rhi,next,rest);
 if(rc)return rc;
 /* Input for second division is A0 followed by rhi; construction
  * needs temporary 3*m limbs, which may reuse no live def-use arrays. */
 if(rest<3*m+1)return CAPACITY;
 limb *temp=next;
 bz_copy(temp,A,m);
 bz_copy(temp+m,rhi,n);
 rc=bz_3n(temp,B,m,qlo,rlo,temp+3*m,rest-3*m);
 if(rc)return rc;
 bz_copy(q,qlo,m);bz_copy(q+m,qhi,m);bz_copy(r,rlo,n);
 return OK;
}
/* The upper bound is deliberately generous and checked against overflow.
 * Existing minimum scratch (~an+bn) remains valid for the old algorithm.
 * Fast path uses no heap; callers opt in by passing the extra workspace. */
static size_t bz_round_power_two(size_t n){
 if(n<64)return 0;
 size_t x=64;
 while(x<n){if(x>SIZE_MAX/2)return 0;x*=2;}
 return x;
}
/* Exact workspace bound for the implemented call graph (sequential reuse):
 * W2(n<=32)=5n+1 (base Knuth q + scratch)
 * W3(m)=8m+2+max(W2(m), multiplication scratch(m))
 * W2(n)=3n + 3(n/2) + W3(n/2)
 *      = 17n/2+2+max(W2(n/2), multiplication scratch(n/2)).
 * Top-level uses (an+pad+1)+5n before entering W2(n).
 * This is not a guessed multiple of n; all arrays are caller-owned.
 */
static size_t bz_workspace_2n(size_t n){
 if(n<=32)return 5*n+1;
 size_t m=n/2;
 size_t w=bz_workspace_2n(m);
 size_t mul=kru_mp52_scratch_limbs(m);
 if(w<mul)w=mul;
 return 8*n+n/2+2+w;
}
size_t kru_big53_fast_div_scratch_limbs(size_t an,size_t bn){
#ifdef KRU_BZ_STRICT
 const size_t crossover=64;
#else
 const size_t crossover=1024;
#endif
 if(bn<crossover || an<bn)return 0;
#ifndef KRU_BZ_STRICT
 /* Padding to the next power of two costs extra arithmetic and can erase
  * the speedup; only use this automatically for measured winning lengths. */
 if(bn&(bn-1))return 0;
#endif
 size_t n=bz_round_power_two(bn);
 if(!n || n>SIZE_MAX/32)return 0;
 size_t pad=n-bn;
 size_t work=bz_workspace_2n(n);
 if(work>SIZE_MAX-5*n-1)return 0;
 size_t overhead=5*n+1+work;
 if(an>SIZE_MAX-overhead-pad)return 0;
 return an+pad+overhead;
}
static int kru_bz_divide(const limb*a,size_t na,const limb*b,size_t nb,
                         limb*q,size_t qcap,limb*r,limb*scratch,size_t sc){
 size_t target=kru_big53_fast_div_scratch_limbs(na,nb);
 if(!target || sc<target)return CAPACITY;
 size_t n=bz_round_power_two(nb);
 size_t pad=n-nb, asize=na+pad;
 /* Multiplying numerator and denominator by the same radix power pads
  * an arbitrary-limb divisor up to the recursive power-of-two block size.
  * This changes neither quotient nor the final unshifted remainder. */
 limb *bnorm=scratch,*anorm=bnorm+n,*chunk=anorm+asize+1;
 limb *remain=chunk+2*n,*digits=remain+n,*work=digits+n;
 size_t used=(size_t)(work-scratch);
 if(used>sc)return CAPACITY;
 unsigned sh=leading(b[nb-1]);
 bz_zero(bnorm,pad);bz_zero(anorm,pad);
 if(sh){
  limb carry=0;
  for(size_t i=0;i<nb;i++){
   limb x=b[i];bnorm[i+pad]=(x<<sh)|carry;carry=x>>(64-sh);
  }
  carry=0;
  for(size_t i=0;i<na;i++){
   limb x=a[i];anorm[i+pad]=(x<<sh)|carry;carry=x>>(64-sh);
  }
  anorm[asize]=carry;
 }else{
  bz_copy(bnorm+pad,b,nb);bz_copy(anorm+pad,a,na);anorm[asize]=0;
 }
 bz_zero(remain,n);
 size_t chunks=(asize+n)/n; /* ceil((asize+1)/n) */
 for(size_t j=chunks;j--;){
  bz_zero(chunk,2*n);
  for(size_t k=0;k<n;k++){
   size_t pos=j*n+k;
   if(pos<=asize)chunk[k]=anorm[pos];
  }
  bz_copy(chunk+n,remain,n);
  int rc=bz_2n(chunk,bnorm,n,digits,remain,work,sc-used);
  if(rc)return rc;
  for(size_t k=0;k<n;k++){
   size_t pos=j*n+k;
   if(pos<na && pos<qcap)q[pos]=digits[k];
   else if(digits[k])return BAD;
  }
 }
 if(sh){
  for(size_t i=0;i<nb;i++)r[i]=(remain[i+pad]>>sh)|
    (i+pad+1<n?remain[i+pad+1]<<(64-sh):0);
 }else bz_copy(r,remain+pad,nb);
 /* The lower pad limbs are identically zero by construction. */
 for(size_t i=0;i<pad;i++)if(remain[i])return BAD;
 return OK;
}
