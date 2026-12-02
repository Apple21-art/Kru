/* Recursive 2n/1n division with caller-owned scratch, no allocation/libc.
 * Arbitrary divisor widths are padded to a smooth recursive block.
 * A nonzero internal status triggers the traditional public fallback. */
#ifndef KRU_BZ_LEAF
#define KRU_BZ_LEAF 32u
#endif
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
static int bz_2n_inverse(const limb*,const limb*,size_t,limb*,limb*,limb*,size_t,limb);
static int bz_mul(const limb*a,const limb*b,size_t n,limb*out,limb*work,size_t workcap){
 size_t need=kru_mp52_scratch_limbs(n);
 if(n>32 && !need)return BAD;
 if(need>workcap)return CAPACITY;
 return kru_mp52_mul(a,b,out,n,work,workcap);
}
/* Divide three n-limb blocks by two n-limb blocks. Quotient <= n limbs.
 * Input A is 3*n and divisor B is 2*n; n is a positive recursive width.
 */
static int bz_3n_inverse(const limb*A,const limb*B,size_t n,limb*q,limb*r,
                 limb*work,size_t cap,limb inverse){
 /* qhat[n], rhat[n+1], product[2n], candidate[2n+1].
  * The saturated estimate product qhat*B1 dies after rh is saved.
  * The later qhat*B0 product reuses exactly that storage. */
 if(n>SIZE_MAX/8 || cap<6*n+2)return CAPACITY;
 /* A has three blocks,B two. If the high block vanishes and the
  * remaining value is below B,the exact quotient is zero. No recursive
  * estimate,product,or correction is needed. Compare actual inputs. */
 if(!trim(A+2*n,n) && bz_cmp(A,B,2*n)<0){
  bz_zero(q,n);bz_copy(r,A,2*n);return OK;
 }
 limb *qh=work,*rh=qh+n,*prod=rh+n+1,*candidate=prod+2*n;
 limb *next=candidate+2*n+1;
 size_t rest=cap-(size_t)(next-work);
 bz_zero(qh,n);bz_zero(rh,n+1);
 if(bz_cmp(A+2*n,B+n,n)<0){
  /* A2:A1 divided by B1; the upper result is strictly below B^n. */
  int rc=bz_2n_inverse(A+n,B+n,n,qh,rh,next,rest,inverse);
  if(rc)return rc;
 }else{
  for(size_t i=0;i<n;i++)qh[i]=UINT64_MAX;
  /* rh=A2:A1 - qh*B1, necessarily nonnegative. */
  int rc=bz_mul(qh,B+n,n,prod,next,rest);
  if(rc)return rc;
  bz_copy(candidate,A+n,2*n);
  if(bz_sub(candidate,prod,2*n))return BAD;
  bz_copy(rh,candidate,n+1);
  for(size_t i=n+1;i<2*n;i++)if(candidate[i])return BAD;
 }
 /* rh now owns the estimate residual; the first product is dead. */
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
static int bz_2n_inverse(const limb*A,const limb*B,size_t n,limb*q,limb*r,
                 limb*work,size_t cap,limb inverse){
 if(n<=KRU_BZ_LEAF){
  if(cap<2*n+1)return CAPACITY;
  /* Every recursive caller supplies normalized B and upper(A)<B.
   * Check those private invariants before writing. q, r, A, B and work
   * are disjoint slices of the already validated public workspace.
   * No revalidation, divisor normalization/copy, or 2n quotient buffer. */
  if(!n || !(B[n-1]>>63) || bz_cmp(A+n,B,n)>=0)return BAD;
  bz_copy(work,A,2*n);work[2*n]=0;
  if(n==1){qr155 z=divstep155(A[1],A[0],B[0],inverse);q[0]=z.q;work[0]=z.r;}
  else{
   /* Quotient width follows the actual dividend, not its padded block.
    * upper(A)<B proves the omitted extra digit is zero. Still write
    * every public/private quotient limb, including the unused suffix. */
   size_t used=trim(A,2*n),qn=used>n?used-n+1:1;
   if(qn>n)qn=n;
   bz_zero(q+qn,n-qn);
   normalized155(work,B,n,q,qn,inverse);
  }
  bz_copy(r,work,n);return OK;
 }
 if((n&1) || cap<3*n)return CAPACITY;
 size_t m=n/2;
 /* A3:A2:A1 -> qhi,rhi; then rhi:A0 -> qlo,rlo.
  * q[0:m],q[m:n],r and work are disjoint from each other and A,B.
  * Construct the high quotient in its final half and keep rhi in r.
  * The first child's workspace is dead when it returns. */
 int rc=bz_3n_inverse(A+m,B,m,q+m,r,work,cap,inverse);
 if(rc)return rc;
 /* Snapshot A0:rhi before the second child overwrites r. The initial
  * cap>=3*n guard covers this 3*m temporary. Its lifetime spans the
  * second call, so that child's scratch starts strictly after it. */
 limb *temp=work;
 bz_copy(temp,A,m);
 bz_copy(temp+m,r,n);
 return bz_3n_inverse(temp,B,m,q,r,temp+3*m,cap-3*m,inverse);
}
/* The divisor endpoint is invariant: 2n -> 3n retains B, and 3n -> 2n
 * replaces a 2n-limb B by its upper n limbs, retaining the same final limb.
 * One reciprocal therefore serves every leaf of every outer chunk. These
 * compatibility entry points also keep existing direct private probes usable;
 * ordinary optimized builds discard them when only the public entry is used. */
static limb bz_reciprocal(const limb*B,size_t n){
 limb unused;return wide_div(~B[n-1],UINT64_MAX,B[n-1],&unused);
}
static int bz_2n(const limb*A,const limb*B,size_t n,limb*q,limb*r,
                 limb*work,size_t cap){
 limb inverse=n && (B[n-1]>>63)?bz_reciprocal(B,n):0;
 return bz_2n_inverse(A,B,n,q,r,work,cap,inverse);
}
static int bz_3n(const limb*A,const limb*B,size_t n,limb*q,limb*r,
                 limb*work,size_t cap){
 limb inverse=n && (B[2*n-1]>>63)?bz_reciprocal(B,2*n):0;
 return bz_3n_inverse(A,B,n,q,r,work,cap,inverse);
}
/* The upper bound is deliberately generous and checked against overflow.
 * Existing minimum scratch (~an+bn) remains valid for the old algorithm.
 * Fast path uses no heap; callers opt in by passing the extra workspace. */
/* Select the smallest radix block >= divisor length that can be halved
 * repeatedly down to the 32-limb base case. All sizes here have the form
 * k*2^p for k<=32. Unlike rounding to a power of two, this avoids
 * doubling the live arithmetic for irregular divisor lengths.
 */
static size_t bz_round_smooth(size_t limbs){
 if(limbs<64)return 0;
 size_t power=1,best=0;
 for(;;){
  size_t k=limbs/power + ((limbs%power)!=0);
  if(k<=32){
   if(k>SIZE_MAX/power)return best;
   size_t candidate=k*power;
   if(!best || candidate<best)best=candidate;
  }
  if(power>=limbs || power>SIZE_MAX/2)break;
  power*=2;
 }
 return best;
}
/* Exact workspace bound for the implemented call graph (sequential reuse):
 * W2(n<=32)=2n+1 (mutable dividend only; divisor shared)
 * W3(m)=6m+2+max(W2(m), multiplication scratch(m))
 * W2(n)=max(W3(n/2), 3(n/2)+W3(n/2))
 *      = 9n/2+2+max(W2(n/2), multiplication scratch(n/2)).
 * q/r destinations are outside work; no private output arrays remain.
 * Top-level uses (an+pad+1)+5n before entering W2(n).
 * This is not a guessed multiple of n; all arrays are caller-owned.
 */
static size_t bz_workspace_2n(size_t n){
 if(n<=KRU_BZ_LEAF)return 2*n+1;
 size_t m=n/2;
 size_t w=bz_workspace_2n(m);
 size_t mul=kru_mp52_scratch_limbs(m);
 if(w<mul)w=mul;
 return 4*n+n/2+2+w;
}
size_t kru_big53_fast_div_scratch_limbs(size_t an,size_t bn){
#ifdef KRU_BZ_STRICT
 const size_t crossover=128;
#else
 const size_t crossover=128;
#endif
 /* Recursive full-divisor work is wasted when the quotient is short.
  * Knuth work scales with (an-bn+1)*bn instead; preserve that regime.
  * Subtraction form avoids overflowing 3*bn/2 in this public query. */
 /* Additional schoolbook fallback is bounded: gate only tightens the
  * old quarter rule when bn<2048 and quotient length<=512. Thus the
  * newly selected digit work is below 2^20 multiply-subtract limb terms. Large
  * divisors keep the earlier recursive eligibility, avoiding quadratic
  * regressions from applying the half rule without a size budget. */
 size_t gate=bn/2;
 if(gate>512)gate=512;
 if(gate<bn/4)gate=bn/4;
 if(bn<crossover || an<bn || an-bn<gate)return 0;
/* All divisor widths use the smallest valid recursively divisible block.
 * The caller explicitly opts in through the expanded scratch contract. */
 size_t n=bz_round_smooth(bn);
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
 size_t n=bz_round_smooth(nb);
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
 limb inverse=0;
 size_t chunks=(asize+n)/n; /* ceil((asize+1)/n) */
 for(size_t j=chunks;j--;){
  bz_zero(chunk,2*n);
  for(size_t k=0;k<n;k++){
   size_t pos=j*n+k;
   if(pos<=asize)chunk[k]=anorm[pos];
  }
  bz_copy(chunk+n,remain,n);
  /* A leading block with zero upper remainder admits at most a
   * one-limb quotient, because bnorm has its high bit set.
   * Avoid an otherwise full recursive 2n/n division. */
  int high_zero=1;
  for(size_t k=0;k<n;k++)if(remain[k]){high_zero=0;break;}
  if(high_zero){
   bz_zero(digits,n);
   int ge=bz_cmp(chunk,bnorm,n)>=0;
   bz_copy(remain,chunk,n);
   if(ge){if(bz_sub(remain,bnorm,n))return BAD; digits[0]=1;}
  }else{
   if(!inverse)inverse=bz_reciprocal(bnorm,n);
   int rc=bz_2n_inverse(chunk,bnorm,n,digits,remain,work,sc-used,inverse);
   if(rc)return rc;
  }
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
