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

static void zeros(L *p,size_t n){for(size_t i=0;i<n;i++)p[i]=0;}
static void base(const L *a,const L*b,L*o,size_t n){
 zeros(o,2*n);
 for(size_t i=0;i<n;i++){
  W carry=0;
  for(size_t j=0;j<n;j++){
   W x=(W)a[i]*b[j]+o[i+j]+carry;
   o[i+j]=(L)x;carry=x>>64;
  }
  o[i+n]=(L)carry;
 }
}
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
static void karatsuba(const L*a,const L*b,L*o,size_t n,L*s){
 if(n<=KARA_LEAF){base(a,b,o,n);return;}
 size_t lo=n/2,hi=n-lo,q=hi+1;
 karatsuba(a,b,o,lo,s);
 karatsuba(a+lo,b+lo,o+2*lo,hi,s);
 L *sa=s,*sb=sa+q,*mid=sb+q,*next=mid+2*q;
 add_halves(a,lo,a+lo,hi,sa);
 add_halves(b,lo,b+lo,hi,sb);
 karatsuba(sa,sb,mid,q,next);
 sub_from(mid,2*q,o,2*lo);
 sub_from(mid,2*q,o+2*lo,2*hi);
 add_into(o+lo,2*n-lo,mid,2*q);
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
static void divide_small(L*dst,size_t len,unsigned divisor){
 L r=0;
 for(size_t i=len;i--;) {
  W v=((W)r<<64)|dst[i];
  dst[i]=(L)(v/divisor);r=(L)(v%divisor);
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
static void multiply(const L*,const L*,L*,size_t,L*);
static void toom3(const L*a,const L*b,L*out,size_t n,L*s){
 const size_t k=(n+2)/3,e=k+2,p=2*e;
 L *a0=s,*a1=a0+e,*a2=a1+e;
 L *b0=a2+e,*b1=b0+e,*b2=b1+e;
 L *at1=b2+e,*at2=at1+e,*atm=at2+e;
 L *bt1=atm+e,*bt2=bt1+e,*btm=bt2+e;
 L *v0=btm+e,*v1=v0+p,*v2=v1+p,*vm=v2+p,*v4=vm+p;
 L *even=v4+p,*work=even+p;
 cp_chunk(a,n,0,a0,k,e);cp_chunk(a,n,k,a1,k,e);cp_chunk(a,n,2*k,a2,k,e);
 cp_chunk(b,n,0,b0,k,e);cp_chunk(b,n,k,b1,k,e);cp_chunk(b,n,2*k,b2,k,e);
 point(at1,a0,a1,a2,e,1);point(bt1,b0,b1,b2,e,1);
 point(at2,a0,a1,a2,e,2);point(bt2,b0,b1,b2,e,2);
 int sign=point_minus(atm,a0,a1,a2,e)^point_minus(btm,b0,b1,b2,e);
 multiply(a0,b0,v0,e,work);
 multiply(at1,bt1,v1,e,work);
 multiply(at2,bt2,v2,e,work);
 multiply(atm,btm,vm,e,work);
 multiply(a2,b2,v4,e,work);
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
static void multiply(const L*a,const L*b,L*o,size_t n,L*s){
 if(n<TOOM_START)karatsuba(a,b,o,n,s);
 else toom3(a,b,o,n,s);
}
/* Exact recursive temporary limb count. Recursive products execute sequentially
 * and therefore reuse their workspace. None of the sizes here can grow after
 * n is constrained to SIZE_MAX/16 by the public entry point. */
static size_t needed_work(size_t n){
 if(n<=KARA_LEAF)return 0;
 if(n<TOOM_START){
  size_t q=n-n/2+1;
  return 4*q+needed_work(q);
 }
 size_t e=(n+2)/3+2;
 return 24*e+needed_work(e);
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
 return needed_work(n);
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
 if(n<=KARA_PUBLIC)base(a,b,out,n);
 else multiply(a,b,out,n,scratch);
 return 0;
}
