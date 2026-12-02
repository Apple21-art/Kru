/* R52 development reference. Native release is an x86-64 freestanding ELF
 * reconstructed by Kru's R0/R2 stages. No runtime libc/heap/syscalls.
 * Little-endian base 2^64 limbs, equal-length unsigned operands.
 */
#include <stdint.h>
#include <stddef.h>
#include <stdint.h>
typedef uint64_t L;
typedef __uint128_t W;
#define KARA_LEAF 16u
#define KARA_PUBLIC 32u
#ifndef TOOM_START
#define TOOM_START 512u
#endif
#ifndef TOOM4_START
#ifdef KRU_MP52_SUM_PROFILE
#define TOOM4_START SIZE_MAX
#else
#define TOOM4_START 4096u
#endif
#endif

#ifdef KRU_RADIX144
/* Development-only declaration for the handwritten native shape reducer. */
__attribute__((visibility("hidden"))) extern int kru_radix144(const L*,const L*,L*,size_t);
#endif
static void zeros(L *p,size_t n){for(size_t i=0;i<n;i++)p[i]=0;}
/* Development builds may call the shared first-party assembly kernel.
 * The portable reference uses the same first-row initialization independently.
 * Neither path is compiled or linked by the normal Kru toolchain. */
#ifdef KRU_NATIVE_BASE140
__attribute__((visibility("hidden")))
extern void kru_base140(const L*,const L*,L*,size_t);
static void base(const L*a,const L*b,L*o,size_t n){kru_base140(a,b,o,n);}
#else
static void base(const L *a,const L*b,L*o,size_t n){
 if(!n)return;
 L carry=0;
 for(size_t j=0;j<n;j++){
  W x=(W)a[0]*b[j]+carry;
  o[j]=(L)x;carry=(L)(x>>64);
 }
 o[n]=carry;
 for(size_t i=1;i<n;i++){
  carry=0;
  for(size_t j=0;j<n;j++){
   W x=(W)a[i]*b[j]+o[i+j]+carry;
   o[i+j]=(L)x;carry=(L)(x>>64);
  }
  o[i+n]=carry;
 }
}
#endif
static void add_halves(const L *lo,size_t ln,const L *hi,size_t hn,L*out){
 W carry=0;
 for(size_t i=0;i<hn;i++){
  W s=(W)hi[i]+(i<ln?lo[i]:0)+carry;
  out[i]=(L)s;carry=s>>64;
 }
 out[hn]=(L)carry;
}
static void sub_from(L *v,size_t len,const L *x,size_t xn){
 L borrow=0;size_t j=0;
 for(;j<xn;j++){
  L a=v[j],b=x[j],d=a-b-borrow;
  borrow=(a<b)|((a==b)&borrow);v[j]=d;
 }
 for(;borrow&&j<len;j++){
  L a=v[j];v[j]=a-1;borrow=(a==0);
 }
}
static void add_into(L*out,size_t capacity,const L*x,size_t n){
 W carry=0;size_t j=0;
 for(;j<n&&j<capacity;j++){
  W v=(W)out[j]+x[j]+carry;
  out[j]=(L)v;carry=v>>64;
 }
 for(;carry&&j<capacity;j++){
  W v=(W)out[j]+carry;out[j]=(L)v;carry=v>>64;
 }
}
static void karatsuba(const L*,const L*,L*,size_t,L*);
static void karatsuba_sum(const L*a,const L*b,L*o,size_t n,L*s){
 if(n<=KARA_LEAF){base(a,b,o,n);return;}
 size_t lo=n/2,hi=n-lo,q=hi+1;
 karatsuba_sum(a,b,o,lo,s);
 karatsuba_sum(a+lo,b+lo,o+2*lo,hi,s);
 L *sa=s,*sb=sa+q,*mid=sb+q,*next=mid+2*q;
 add_halves(a,lo,a+lo,hi,sa);
 add_halves(b,lo,b+lo,hi,sb);
 karatsuba_sum(sa,sb,mid,q,next);
 sub_from(mid,2*q,o,2*lo);
 sub_from(mid,2*q,o+2*lo,2*hi);
 add_into(o+lo,2*n-lo,mid,2*q);
}
/* Signed-difference Karatsuba: products are n/2 limbs, not n/2+1. */
static int cmp_split(const L*lo,size_t ln,const L*hi,size_t hn){
 for(size_t i=hn;i--;){L x=hi[i],y=i<ln?lo[i]:0;
 if(x!=y)return x>y?1:-1;}
 return 0;
}
static void difference(const L*lo,size_t ln,const L*hi,size_t hn,L*out,int sign){
 L borrow=0;
 for(size_t i=0;i<hn;i++){
  L a=sign>=0?hi[i]:(i<ln?lo[i]:0);
  L b=sign>=0?(i<ln?lo[i]:0):hi[i];
  L t=a-b;L x=t-borrow;out[i]=x;borrow=(a<b)||(t<borrow);
 }
}
static void karatsuba_diff(const L*a,const L*b,L*o,size_t n,L*s){
 if(n<=KARA_LEAF){base(a,b,o,n);return;}
 size_t lo=n/2,hi=n-lo,q=hi,prod=2*q,cap=prod+1;
 L *da=s,*db=da+q,*mid=db+q,*next=mid+cap;
 int sa=cmp_split(a,lo,a+lo,hi), sb=cmp_split(b,lo,b+lo,hi);
 difference(a,lo,a+lo,hi,da,sa);
 difference(b,lo,b+lo,hi,db,sb);
 karatsuba_diff(a,b,o,lo,next);
 karatsuba_diff(a+lo,b+lo,o+2*lo,hi,next);
 karatsuba_diff(da,db,mid,q,next);
 mid[prod]=0;
 if(sa*sb>0){
   /* cross = z0+z2 - diffprod; negate in fixed-width two's complement. */
   L carry=1;
   for(size_t i=0;i<cap;i++){
    L v=~mid[i],w=v+carry;mid[i]=w;carry=carry&&(w==0);
   }
 }
 add_into(mid,cap,o,2*lo);
 add_into(mid,cap,o+2*lo,2*hi);
 add_into(o+lo,2*n-lo,mid,cap);
}
static void karatsuba(const L*a,const L*b,L*out,size_t n,L*scratch){
 if(n>256 || n<=KARA_LEAF) karatsuba_sum(a,b,out,n,scratch);
 else karatsuba_diff(a,b,out,n,scratch);
}
static void cp_chunk(const L*src,size_t n,size_t start,L*dst,size_t k,size_t e){
 for(size_t i=0;i<e;i++)dst[i]=(i<k&&start+i<n)?src[start+i]:0;
}
static void point(L*dst,const L*a0,const L*a1,const L*a2,size_t e,unsigned x){
 W carry=0;unsigned xx=x*x;
 for(size_t i=0;i<e;i++){
  W v=(W)a0[i]+(W)x*a1[i]+(W)xx*a2[i]+carry;
  dst[i]=(L)v;carry=v>>64;
 }
}
/* dst -= scale*src, with guaranteed nonnegative value. */
static void sub_scaled(L*dst,const L*src,size_t len,unsigned scale){
 W carry=0;
 for(size_t i=0;i<len;i++){
  W cur=(W)src[i]*scale+carry;
  L lo=(L)cur, old=dst[i];
  dst[i]=old-lo;
  carry=(cur>>64)+(old<lo);
 }
}
/* Exact Toom interpolation, avoiding general 128-bit division. */
/* Exact division by a small constant. All callers establish divisibility.
 * Strip powers of two, then invert the odd factor modulo 2^64 and
 * propagate the exact carry. No hardware division in the hot limb loop.
 */
static void divide_small(L*dst,size_t len,unsigned divisor){
 if(divisor==1)return;
 unsigned bits=(unsigned)__builtin_ctz(divisor);
 if(bits){
  L carry=0;
  for(size_t i=len;i--;){
   L v=dst[i];
   dst[i]=(v>>bits)|(carry<<(64-bits));
   carry=v & (((L)1<<bits)-1);
  }
 }
 L odd=divisor>>bits;
 if(odd==1)return;
 L inverse=odd;
 for(unsigned t=0;t<6;t++)inverse*=2-odd*inverse;
 L carry=0;
 for(size_t i=0;i<len;i++){
  L quotient=(dst[i]-carry)*inverse;
  W sum=(W)quotient*odd+carry;
  dst[i]=quotient;carry=(L)(sum>>64);
 }
}
static int point_minus(L*dst,const L*a0,const L*a1,const L*a2,size_t e){
 W carry=0;
 for(size_t i=0;i<e;i++){
  W v=(W)a0[i]+a2[i]+carry;
  dst[i]=(L)v;carry=v>>64;
 }
 int neg=0;
 for(size_t i=e;i--;){
  if(dst[i]!=a1[i]){neg=dst[i]<a1[i];break;}
 }
 if(neg){
  for(size_t i=0;i<e;i++)dst[i]=a1[i];
  /* Need original a0+a2, so subtract individually from a1. */
  sub_scaled(dst,a0,e,1);sub_scaled(dst,a2,e,1);
 }else sub_scaled(dst,a1,e,1);
 return neg;
}
static void add_full(L*dst,const L*src,size_t n){
 W carry=0;
 for(size_t i=0;i<n;i++){
  W v=(W)dst[i]+src[i]+carry;
  dst[i]=(L)v;carry=v>>64;
 }
}
static void copy_full(L*dst,const L*src,size_t n){for(size_t i=0;i<n;i++)dst[i]=src[i];}
#ifdef KRU_NATIVE_EVAL145
__attribute__((visibility("hidden")))
extern int kru_eval3_145(const L*,size_t,size_t,L*,int);
#else
/* Independent portable development oracle. Bounds fit signed 128 bits.
 * The production evaluator is handwritten eval145.S, not compiled here. */
static int kru_eval3_145(const L*a,size_t n,size_t k,L*out,int point){
 __int128 carry=0;
 for(size_t j=0;j<k;j++){
  L x0=a[j],x1=a[k+j],x2=2*k+j<n?a[2*k+j]:0;
  __int128 v=(__int128)x0+(__int128)point*x1+
             (__int128)(point*point)*x2+carry;
  out[j]=(L)v;carry=v>>64;
 }
 out[k]=(L)carry;out[k+1]=carry<0?UINT64_MAX:0;
 int neg=carry<0;
 if(neg){L c=1;for(size_t j=0;j<k+2;j++){
  L v=~out[j],w=v+c;out[j]=w;c=c&&(w==0);
 }}
 return neg;
}
#endif
static void multiply_reference(const L*,const L*,L*,size_t,L*);
static void toom3(const L*a,const L*b,L*out,size_t n,L*s){
 const size_t k=(n+2)/3,e=k+2,p=2*e;
 L *v0=s,*v1=v0+p,*v2=v1+p,*vm=v2+p,*v4=vm+p;
 L *ea=v4+p,*eb=ea+e,*work=eb+e,*even=ea;
 /* Two evaluated inputs live at a time. After the fifth product they die,
  * and their combined extent becomes the 2e-limb interpolation temporary. */
 cp_chunk(a,n,0,ea,k,e);cp_chunk(b,n,0,eb,k,e);
 multiply_reference(ea,eb,v0,e,work);
 kru_eval3_145(a,n,k,ea,1);kru_eval3_145(b,n,k,eb,1);
 multiply_reference(ea,eb,v1,e,work);
 kru_eval3_145(a,n,k,ea,2);kru_eval3_145(b,n,k,eb,2);
 multiply_reference(ea,eb,v2,e,work);
 int sign=kru_eval3_145(a,n,k,ea,-1)^kru_eval3_145(b,n,k,eb,-1);
 multiply_reference(ea,eb,vm,e,work);
 cp_chunk(a,n,2*k,ea,k,e);cp_chunk(b,n,2*k,eb,k,e);
 multiply_reference(ea,eb,v4,e,work);
 /* even=(v(1)+v(-1))/2, odd=(v(1)-v(-1))/2. */
 copy_full(even,v1,p);
 if(sign){sub_scaled(even,vm,p,1);add_full(v1,vm,p);}
 else{add_full(even,vm,p);sub_scaled(v1,vm,p,1);}
 divide_small(even,p,2);divide_small(v1,p,2);
 /* c2=even-c0-c4; c3=(v2-c0-16*c4)/2-odd-2*c2 all /3. */
 sub_scaled(even,v0,p,1);sub_scaled(even,v4,p,1);
 sub_scaled(v2,v0,p,1);sub_scaled(v2,v4,p,16);divide_small(v2,p,2);
 sub_scaled(v2,v1,p,1);sub_scaled(v2,even,p,2);divide_small(v2,p,3);
 sub_scaled(v1,v2,p,1);
 zeros(out,2*n);
 L *v[5]={v0,v1,even,v2,v4};
 for(size_t i=0;i<5;i++){
  size_t start=i*k;
  if(start<2*n)add_into(out+start,2*n-start,v[i],p);
 }
}
static void multiply_reference(const L*,const L*,L*,size_t,L*);
/* R103 experimental: original Toom-4 using forward differences.
 * Positive evaluation points 0..6 avoid signed-magnitude point products.
 * Each Newton difference is nonnegative for a polynomial with nonnegative
 * coefficients. Convert Newton's falling-factorial basis to powers with
 * exact small-constant arithmetic; a final sign-safe subtraction yields
 * ordinary nonnegative polynomial coefficients. No heap or external code.
 */
static void eval4(const L *a,size_t n,size_t k,unsigned x,L *out,size_t e){
 zeros(out,e);
 for(size_t chunk=4;chunk--;){
  W carry=0;
  for(size_t j=0;j<e;j++){
   size_t off=chunk*k+j;
   L v=(j<k && off<n)?a[off]:0;
   W t=(W)out[j]*x+v+carry;
   out[j]=(L)t;carry=t>>64;
  }
 }
}
static void sub_n(L *p,const L *q,size_t n){
 L borrow=0;
 for(size_t j=0;j<n;j++){
  L a=p[j],b=q[j],v=a-b;
  p[j]=v-borrow;borrow=(a<b)||(v<borrow);
 }
}
static void add_scaled_n(L *p,const L *q,size_t n,unsigned scale){
 W carry=0;
 for(size_t j=0;j<n;j++){
  W t=(W)q[j]*scale+p[j]+carry;
  p[j]=(L)t;carry=t>>64;
 }
}
/* R104 research: signed-point Toom-4. Seven products at 0, 1, -1,
 * 2, -2, 3, infinity; integral interpolation uses the original bounded
 * two's-complement limb algebra. No hidden allocation or external math. */
static void signed_sub(L *dst,const L *a,const L *b,size_t n){
 L borrow=0;
 for(size_t i=0;i<n;i++){
  L aa=a[i],bb=b[i],v=aa-bb;
  dst[i]=v-borrow;borrow=(aa<bb)||(v<borrow);
 }
}
static void signed_divsmall(L *dst,size_t n,unsigned k){
 unsigned sh=(unsigned)__builtin_ctz(k);
 if(sh){
  L upper=(dst[n-1]>>63)?UINT64_MAX:0;
  for(size_t i=n;i--;){
   L x=dst[i];dst[i]=(x>>sh)|(upper<<(64-sh));upper=x;
  }
 }
 unsigned odd=k>>sh;
 if(odd>1){
  L inv=odd;
  for(unsigned j=0;j<6;j++)inv*=2-odd*inv;
  L carry=0;
  for(size_t i=0;i<n;i++){
   L q=(dst[i]-carry)*inv;
   W t=(W)q*odd+carry;
   dst[i]=q;carry=(L)(t>>64);
  }
 }
}
static int abs_cmp(const L *a,const L *b,size_t n){
 for(size_t i=n;i--;){if(a[i]!=b[i])return a[i]>b[i]?1:-1;}
 return 0;
}
static int eval4pm(const L *a,size_t n,size_t k,unsigned x,int neg,
                   L *out,size_t e,L *tmp1,L *tmp2){
 unsigned xx=x*x,xxx=xx*x;
 if(!neg){
  W carry=0;
  for(size_t j=0;j<e;j++){
   L a0=j<k&&j<n?a[j]:0;
   L a1=j<k&&k+j<n?a[k+j]:0;
   L a2=j<k&&2*k+j<n?a[2*k+j]:0;
   L a3=j<k&&3*k+j<n?a[3*k+j]:0;
   W v=(W)a0+(W)x*a1+(W)xx*a2+(W)xxx*a3+carry;
   out[j]=(L)v;carry=v>>64;
  }
  return 0;
 }
 W ce=0,co=0;
 for(size_t j=0;j<e;j++){
  L a0=j<k&&j<n?a[j]:0;
  L a1=j<k&&k+j<n?a[k+j]:0;
  L a2=j<k&&2*k+j<n?a[2*k+j]:0;
  L a3=j<k&&3*k+j<n?a[3*k+j]:0;
  W even=(W)a0+(W)xx*a2+ce;
  W odd=(W)x*a1+(W)xxx*a3+co;
  tmp1[j]=(L)even;ce=even>>64;
  tmp2[j]=(L)odd;co=odd>>64;
 }
 int cmp=abs_cmp(tmp1,tmp2,e);
 if(cmp>=0){signed_sub(out,tmp1,tmp2,e);return 0;}
 signed_sub(out,tmp2,tmp1,e);return 1;
}
static void twos_negate(L *p,size_t n){
 L carry=1;
 for(size_t i=0;i<n;i++){
  L v=~p[i],r=v+carry;
  p[i]=r;carry=carry&&(r==0);
 }
}
static void mul4(const L*a,const L*b,L*out,size_t n,L*s){
 const size_t k=(n+3)/4,e=k+2,p=2*e+2;
 L *v0=s,*v1=v0+p,*vm1=v1+p,*v2=vm1+p,*vm2=v2+p,*v3=vm2+p,*v6=v3+p;
 L *ea=v6+p,*eb=ea+e,*tmp1=eb+e,*tmp2=tmp1+e;
 L *work=tmp2+e;
 /* Evaluation buffers are dead when interpolation begins. Recursive work
  * may also be overwritten then; capacity is the maximum phase extent. */
 L *e1=ea,*o1=e1+p,*e2=o1+p,*o2=e2+p;
 L *results[7]={v0,v1,vm1,v2,vm2,v3,v6};
 const int x[7]={0,1,-1,2,-2,3,0};
 for(int i=0;i<7;i++){
  int signa=0,signb=0;
  if(i==6){
   cp_chunk(a,n,3*k,ea,k,e);
   cp_chunk(b,n,3*k,eb,k,e);
  }else{
   int neg=x[i]<0;unsigned xp=(unsigned)(neg?-x[i]:x[i]);
   signa=eval4pm(a,n,k,xp,neg,ea,e,tmp1,tmp2);
   signb=eval4pm(b,n,k,xp,neg,eb,e,tmp1,tmp2);
  }
  multiply_reference(ea,eb,results[i],e,work);
  zeros(results[i]+2*e,p-2*e);
  if(signa^signb)twos_negate(results[i],p);
 }
 /* E1 = (P(1)+P(-1))/2 - c0-c6 = c2+c4 */
 copy_full(e1,v1,p);add_full(e1,vm1,p);signed_divsmall(e1,p,2);
 sub_scaled(e1,v0,p,1);sub_scaled(e1,v6,p,1);
 /* O1 = (P(1)-P(-1))/2 = c1+c3+c5 */
 signed_sub(o1,v1,vm1,p);signed_divsmall(o1,p,2);
 /* E2 = (P(2)+P(-2))/2 - c0-64c6 = 4c2+16c4 */
 copy_full(e2,v2,p);add_full(e2,vm2,p);signed_divsmall(e2,p,2);
 sub_scaled(e2,v0,p,1);sub_scaled(e2,v6,p,64);
 /* O2 = (P(2)-P(-2))/4 = c1+4c3+16c5 */
 signed_sub(o2,v2,vm2,p);signed_divsmall(o2,p,4);
 /* c4 = (E2/4-E1)/3; c2 = E1-c4 */
 signed_divsmall(e2,p,4);sub_scaled(e2,e1,p,1);signed_divsmall(e2,p,3);
 sub_scaled(e1,e2,p,1);
 /* O3 = (P(3)-c0-9c2-81c4-729c6)/3
  * = c1+9c3+81c5 */
 sub_scaled(v3,v0,p,1);sub_scaled(v3,e1,p,9);
 sub_scaled(v3,e2,p,81);sub_scaled(v3,v6,p,729);
 signed_divsmall(v3,p,3);
 /* F=(O2-O1)/3 = c3+5c5; G=(O3-O1)/8 = c3+10c5 */
 sub_scaled(o2,o1,p,1);signed_divsmall(o2,p,3);
 sub_scaled(v3,o1,p,1);signed_divsmall(v3,p,8);
 /* c5=(G-F)/5, c3=F-5c5, c1=O1-c3-c5 */
 sub_scaled(v3,o2,p,1);signed_divsmall(v3,p,5);
 sub_scaled(o2,v3,p,5);
 sub_scaled(o1,o2,p,1);sub_scaled(o1,v3,p,1);
 zeros(out,2*n);
 L *c[7]={v0,o1,e1,o2,e2,v3,v6};
 for(size_t i=0;i<7;i++){
  size_t start=i*k;
  if(start<2*n){size_t len=2*n-start;
   add_into(out+start,len,c[i],len<p?len:p);
  }
 }
}
static void multiply_reference(const L*a,const L*b,L*o,size_t n,L*s){
 if(n<TOOM_START)karatsuba_sum(a,b,o,n,s);
 else if(n<TOOM4_START)toom3(a,b,o,n,s);
 else mul4(a,b,o,n,s);
}
static void multiply(const L*a,const L*b,L*o,size_t n,L*s){
#ifdef KRU_MP52_SUM_PROFILE
 /* Preserve the standalone math52 algorithm/scratch profile; bigint53
  * keeps its established difference-Karatsuba/Toom4 selection. */
 multiply_reference(a,b,o,n,s);
#else
 if(n<=256)karatsuba(a,b,o,n,s);
 else multiply_reference(a,b,o,n,s);
#endif
}
/* Exact recursive temporary limb count. Recursive products execute sequentially
 * and therefore reuse their workspace. None of the sizes here can grow after
 * n is constrained to SIZE_MAX/16 by the public entry point. */
static size_t needed_work(size_t n){
 /* Track absolute live extents down the sequential recursion. Interpolation
  * can reuse child workspace after its return, so record its peak without
  * retaining a recursive query frame or adding incompatible phase extents. */
 size_t offset=0,peak=0;
 while(n>KARA_LEAF){
  if(n<TOOM_START){size_t q=n-n/2+1;offset+=4*q;n=q;}
  else if(n<TOOM4_START){size_t e=(n+2)/3+2;offset+=12*e;n=e;}
  else{
   size_t e=(n+3)/4+2,p=2*e+2,interpolation=offset+11*p;
   if(peak<interpolation)peak=interpolation;
   offset+=7*p+4*e;n=e;
  }
 }
 return offset>peak?offset:peak;
}
static int span(const void*p,size_t size,uintptr_t*lo,uintptr_t*hi){
 uintptr_t v=(uintptr_t)p;
 if(!p||size>UINTPTR_MAX-v)return 0;
 *lo=v;*hi=v+size;return 1;
}
static int overlaps(uintptr_t a,uintptr_t ae,uintptr_t b,uintptr_t be){return a<be&&b<ae;}
__attribute__((visibility("default")))
size_t kru_mp52_scratch_limbs(size_t n){
 if(n<=KARA_PUBLIC)return 0;
 if(n>SIZE_MAX/16)return 0;
 /* 16n is an upper bound for the evaluated split/pointwise/interpolation
  * tree. Explicitly check before invoking the recursion. */
 if(n>(SIZE_MAX/16-16))return 0;
 size_t need=needed_work(n);
 /* A limb count can fit while its byte span cannot. Reject before mul's
  * span/overlap validation multiplies this count by sizeof(L). */
 return need>SIZE_MAX/sizeof(L)?0:need;
}
__attribute__((visibility("default")))
int kru_mp52_mul(const L*a,const L*b,L*out,size_t n,L*scratch,size_t scratch_n){
 if(!n)return 0;
 size_t need=kru_mp52_scratch_limbs(n);
 if(n>SIZE_MAX/16||(!need&&n>KARA_PUBLIC))return -1;
 uintptr_t as,ae,bs,be,os,oe,ss,se;
 if(!span(a,n*8,&as,&ae)||!span(b,n*8,&bs,&be)||!span(out,n*16,&os,&oe))return -1;
 if(overlaps(os,oe,as,ae)||overlaps(os,oe,bs,be))return -2;
 if(need){
  if(scratch_n<need)return -4;
  if(!span(scratch,need*8,&ss,&se))return -1;
  if(overlaps(ss,se,as,ae)||overlaps(ss,se,bs,be)||overlaps(ss,se,os,oe))return -2;
 }
 /* The existing small path precedes every large-input predicate check. */
 if(__builtin_expect(n<=KARA_PUBLIC,1)){base(a,b,out,n);return 0;}
#ifdef KRU_RADIX144
 /* Preserve every existing error/scratch check before the native reducer. */
 if(n>=512 && kru_radix144(a,b,out,n))return 0;
#endif
 multiply(a,b,out,n,scratch);
 return 0;
}

#ifdef KRU_NTT146
#include "ntt146.c"
#endif
