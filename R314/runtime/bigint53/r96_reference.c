/* R53 development ledger: owned-storage BigInt arithmetic ABI.
 * The distributable is a freestanding x86-64 ELF object pinned by R0/R2.
 * No malloc, filesystem I/O, libc or compiler driver is used by the ABI.
 * This is NOT yet a Kru source-language BigInt implementation.
 */
#include <stdint.h>
#include <stddef.h>
#include <limits.h>
#include "../math52/r96_reference.c"
typedef uint64_t limb;
typedef __uint128_t wide;
#define OK 0
#define BAD -1
#define ALIAS -2
#define ZERO_DIV -3
#define CAPACITY -4
#define MALFORMED -5
static size_t trim(const limb*x,size_t n){while(n && !x[n-1])n--;return n;}
static int region(const void *p,size_t n,size_t el,uintptr_t*lo,uintptr_t*hi){
 if(n>SIZE_MAX/el || (n && !p))return 0;
 uintptr_t l=(uintptr_t)p;
 if(n*el>UINTPTR_MAX-l)return 0;
 *lo=l;*hi=l+n*el;return 1;
}
static int hit(uintptr_t a,uintptr_t z,uintptr_t b,uintptr_t y){return a<y && b<z;}
static int ranges(const limb*a,size_t an,const limb*b,size_t bn,limb*q,size_t qn,limb*r,size_t rn,limb*s,size_t sn){
 uintptr_t al,ah,bl,bh,ql,qh,rl,rh,sl,sh;
 if(!region(a,an,8,&al,&ah)||!region(b,bn,8,&bl,&bh)||
    !region(q,qn,8,&ql,&qh)||!region(r,rn,8,&rl,&rh)||
    !region(s,sn,8,&sl,&sh))return BAD;
 if(hit(al,ah,ql,qh)||hit(bl,bh,ql,qh)||hit(al,ah,rl,rh)||hit(bl,bh,rl,rh)||
    hit(al,ah,sl,sh)||hit(bl,bh,sl,sh)||hit(ql,qh,rl,rh)||hit(ql,qh,sl,sh)||hit(rl,rh,sl,sh))return ALIAS;
 return OK;
}
static unsigned leading(limb x){return (unsigned)__builtin_clzll(x);}
static int kru_bz_divide(const limb*,size_t,const limb*,size_t,limb*,limb*,limb*,size_t);
size_t kru_big53_fast_div_scratch_limbs(size_t,size_t);
static limb wide_div(limb hi,limb lo,limb d,limb *remainder){
 limb q,r;
 __asm__ volatile("divq %[den]" : "=a"(q),"=d"(r) : "a"(lo),"d"(hi),[den]"r"(d) : "cc");
 *remainder=r;return q;
}
/* an, bn may include zero high limbs. q has capacity >= an,
 * r >= bn; scratch >= an+bn+1. Inputs may alias each other, but
 * no output or scratch region may overlap any other region.
 * On every error, output arrays remain byte-for-byte untouched.
 */
int kru_big53_udivrem(const limb*a,size_t an,const limb*b,size_t bn,
                      limb*q,size_t qcap,limb*r,size_t rcap,
                      limb*scratch,size_t scap){
 if(an>SIZE_MAX-1 || bn>SIZE_MAX-an-1)return BAD;
 size_t need=an+bn+1;
 if(qcap<an || rcap<bn || scap<need)return CAPACITY;
 int valid=ranges(a,an,b,bn,q,qcap,r,rcap,scratch,scap);
 if(valid)return valid;
 size_t na=trim(a,an),nb=trim(b,bn);
 if(!nb)return ZERO_DIV;
 for(size_t i=0;i<qcap;i++)q[i]=0;
 for(size_t i=0;i<rcap;i++)r[i]=0;
 if(na<nb){for(size_t i=0;i<na;i++)r[i]=a[i];return OK;}
 /* Any exact power-of-two divisor is a binary shift plus a mask.
  * This is linear in the dividend length, not the quadratic generic
  * normalized division. No hidden allocation and no wider ISA needed.
  * Inputs and output regions were already validated as nonoverlapping.
  */
 {
  size_t bit_limb=0,bit_offset=0;
  unsigned found=0;
  for(size_t i=0;i<nb;i++){
   limb x=b[i];
   if(!x)continue;
   if(found || (x&(x-1))) {found=2;break;}
   found=1;
   bit_limb=i;
   bit_offset=(size_t)__builtin_ctzll(x);
  }
  if(found==1){
   const size_t qlimbs=na-bit_limb;
   for(size_t i=0;i<qlimbs;i++){
    size_t k=i+bit_limb;
    limb v=a[k]>>bit_offset;
    if(bit_offset && k+1<na)v|=a[k+1]<<(64-bit_offset);
    q[i]=v;
   }
   for(size_t i=0;i<bit_limb;i++)r[i]=a[i];
   if(bit_offset)r[bit_limb]=a[bit_limb]&((UINT64_C(1)<<bit_offset)-1);
   return OK;
  }
 }
 /* A divisor may contain arbitrary nonzero high limbs while being
  * divisible by B^(64*k). Factor out those whole zero limbs before
  * generic Knuth division. Since a = high*B^(64*k) + low, the quotient
  * is high/(b/B^(64*k)) and the remainder is
  * (high % (b/B^(64*k)))*B^(64*k)+low. No extra allocation or scratch.
  * This optimizes a general family of non-power-of-two divisors.
  */
 size_t lowzero=0;
 /* Do not add an inner-loop dispatch cost to ordinary dense divisors.
  * Small divisors retain their original Knuth path unchanged. */
 if(nb>=32 && b[0]==0){
  do {lowzero++;} while(lowzero<nb && b[lowzero]==0);
 }
 if(lowzero){
  /* r and q are already initialized, all capacities/regions checked.
   * No partially written output is possible from the recursive call:
   * its preconditions are implied by the validated outer call.
   */
  for(size_t i=0;i<lowzero;i++)r[i]=a[i];
  return kru_big53_udivrem(a+lowzero,an-lowzero,
                           b+lowzero,bn-lowzero,
                           q,qcap,r+lowzero,rcap-lowzero,
                           scratch,scap);
 }
 if(nb==1){
  limb rem=0,d=b[0];
  for(size_t j=na;j--;)q[j]=wide_div(rem,a[j],d,&rem);
  r[0]=rem;return OK;
 }
 /* Use recursive divisor arithmetic only when the caller explicitly
  * provides the larger workspace. Legacy minimum-scratch callers retain
  * exactly their former Knuth path and memory contract. */
 size_t fastneed=kru_big53_fast_div_scratch_limbs(an,nb);
 if(fastneed && scap>=fastneed){
  int faststatus=kru_bz_divide(a,na,b,nb,q,r,scratch,scap);
  if(faststatus==0)return OK;
#ifdef KRU_BZ_STRICT
  return faststatus;
#endif
  for(size_t i=0;i<qcap;i++)q[i]=0;
  for(size_t i=0;i<rcap;i++)r[i]=0;
 }
 limb *v=scratch,*u=scratch+bn;
 unsigned shift=leading(b[nb-1]);
 limb carry=0;
 if(shift){
  for(size_t i=0;i<nb;i++){limb x=b[i];v[i]=(x<<shift)|carry;carry=x>>(64-shift);}
  carry=0;
  for(size_t i=0;i<na;i++){limb x=a[i];u[i]=(x<<shift)|carry;carry=x>>(64-shift);}
  u[na]=carry;
 }else{
  for(size_t i=0;i<nb;i++)v[i]=b[i];
  for(size_t i=0;i<na;i++)u[i]=a[i];
  u[na]=0;
 }
 for(size_t j=na-nb+1;j--;){
  limb hi=u[j+nb],lo=u[j+nb-1],qhat;
  wide rh;
  if(hi==v[nb-1]){qhat=UINT64_MAX;rh=(wide)lo+v[nb-1];}
  else{limb rr;qhat=wide_div(hi,lo,v[nb-1],&rr);rh=rr;}
  while(rh<((wide)1<<64) &&
        (wide)qhat*v[nb-2] > (rh<<64)+u[j+nb-2]){
   qhat--;rh+=v[nb-1];
  }
  limb mulcarry=0,borrow=0;
  for(size_t i=0;i<nb;i++){
   wide p=(wide)qhat*v[i]+mulcarry;
   mulcarry=(limb)(p>>64);
   wide delta=(limb)p;
   delta+=borrow;
   limb prev=u[j+i];
   u[j+i]=prev-(limb)delta;
   borrow=((wide)prev<delta);
  }
  wide top=(wide)mulcarry+borrow;
  limb oldtop=u[j+nb];
  u[j+nb]-=(limb)top;
  int under=((wide)oldtop<top);
  if(under){
   qhat--;
   limb addcarry=0;
   for(size_t i=0;i<nb;i++){
    wide t=(wide)u[j+i]+v[i]+addcarry;
    u[j+i]=(limb)t;addcarry=(limb)(t>>64);
   }
   u[j+nb]+=addcarry;
  }
  q[j]=qhat;
 }
 if(shift){
  for(size_t i=0;i<nb;i++)r[i]=(u[i]>>shift)|(u[i+1]<<(64-shift));
 }else for(size_t i=0;i<nb;i++)r[i]=u[i];
 return OK;
}
/* Signed magnitudes canonicalize zero to sign=0. Nonzero signs must be +/-1.
 * Truncating division: quotient toward zero, remainder has dividend sign.
 * Signs and output buffers are untouched on validation failure.
 */
int kru_big53_sdivrem(const limb*a,size_t an,int asgn,
 const limb*b,size_t bn,int bsgn,limb*q,size_t qc,int*qs,
 limb*r,size_t rc,int*rs,limb*scratch,size_t sc){
 if(!qs||!rs||qs==rs || (asgn!=-1&&asgn!=0&&asgn!=1) ||
     (bsgn!=-1&&bsgn!=0&&bsgn!=1))return MALFORMED;
 uintptr_t lo,hi,ql,qh,rl,rh;
 if(!region(qs,1,sizeof(int),&ql,&qh)||!region(rs,1,sizeof(int),&rl,&rh)||hit(ql,qh,rl,rh))return ALIAS;
 if(!region(a,an,8,&lo,&hi)||hit((uintptr_t)qs,(uintptr_t)qs+sizeof(int),lo,hi)||
    hit((uintptr_t)rs,(uintptr_t)rs+sizeof(int),lo,hi))return BAD;
 if(!region(b,bn,8,&lo,&hi))return BAD;
 if(hit((uintptr_t)qs,(uintptr_t)qs+sizeof(int),lo,hi)||
    hit((uintptr_t)rs,(uintptr_t)rs+sizeof(int),lo,hi))return BAD;
 if(trim(a,an)==0 ? asgn!=0 : asgn==0)return MALFORMED;
 if(trim(b,bn)==0 ? bsgn!=0 : bsgn==0)return MALFORMED;
 /* Don't allow sign pointers to alias any output/scratch range. */
 if(!region(q,qc,8,&lo,&hi))return BAD;
 if(hit((uintptr_t)qs,(uintptr_t)qs+sizeof(int),lo,hi)||hit((uintptr_t)rs,(uintptr_t)rs+sizeof(int),lo,hi))return ALIAS;
 if(!region(r,rc,8,&lo,&hi))return BAD;
 if(hit((uintptr_t)qs,(uintptr_t)qs+sizeof(int),lo,hi)||hit((uintptr_t)rs,(uintptr_t)rs+sizeof(int),lo,hi))return ALIAS;
 if(!region(scratch,sc,8,&lo,&hi))return BAD;
 if(hit((uintptr_t)qs,(uintptr_t)qs+sizeof(int),lo,hi)||hit((uintptr_t)rs,(uintptr_t)rs+sizeof(int),lo,hi))return ALIAS;
 int st=kru_big53_udivrem(a,an,b,bn,q,qc,r,rc,scratch,sc);
 if(st)return st;
 *qs=trim(q,qc) ? asgn*bsgn : 0;
 *rs=trim(r,rc) ? asgn : 0;
 return OK;
}
/* Signed add: same 64-bit-limb magnitude representation, variable lengths.
 * Return 0 on success; capacity errors do not modify output/sign.
 * out must have max(an,bn)+1 limbs of capacity.
 */
int kru_big53_add(const limb*a,size_t an,int asgn,const limb*b,size_t bn,int bsgn,
                  limb*out,size_t cap,int*osgn){
 if(!osgn || (asgn!=-1&&asgn!=0&&asgn!=1) ||
    (bsgn!=-1&&bsgn!=0&&bsgn!=1))return MALFORMED;
 if(an==SIZE_MAX||bn==SIZE_MAX)return BAD;
 size_t want=(an>bn?an:bn)+1;
 if(cap<want)return CAPACITY;
 uintptr_t al,ah,bl,bh,ol,oh,sgl,sgh;
 if(!region(a,an,8,&al,&ah)||!region(b,bn,8,&bl,&bh)||!region(out,cap,8,&ol,&oh)||!region(osgn,1,sizeof(int),&sgl,&sgh))return BAD;
 if(hit(al,ah,ol,oh)||hit(bl,bh,ol,oh)||hit(sgl,sgh,ol,oh)||hit(sgl,sgh,al,ah)||hit(sgl,sgh,bl,bh))return ALIAS;
 size_t na=trim(a,an),nb=trim(b,bn);
 if((na==0)!=(asgn==0)||(nb==0)!=(bsgn==0))return MALFORMED;
 for(size_t i=0;i<cap;i++)out[i]=0;
 if(!na&&!nb){*osgn=0;return OK;}
 if(asgn==bsgn){
  limb c=0;
  for(size_t i=0;i<want-1;i++){
   wide x=(wide)(i<na?a[i]:0)+(i<nb?b[i]:0)+c;
   out[i]=(limb)x;c=(limb)(x>>64);
  }
  out[want-1]=c;*osgn=asgn;return OK;
 }
 int gt=(na>nb)-(na<nb);
 if(!gt)for(size_t i=na;i--&&!gt;)gt=(a[i]>b[i])-(a[i]<b[i]);
 const limb *large=gt>=0?a:b,*small=gt>=0?b:a;
 size_t ln=gt>=0?na:nb,sn=gt>=0?nb:na;
 limb borrow=0;
 for(size_t i=0;i<ln;i++){
  wide sub=(wide)(i<sn?small[i]:0)+borrow;
  out[i]=large[i]-(limb)sub;borrow=(wide)large[i]<sub;
 }
 *osgn=gt==0?0:gt>0?asgn:bsgn;
 return OK;
}
/* Exact signed product, R52 Toom/Karatsuba dispatch; one output sign. */
int kru_big53_mul(const limb*a,size_t an,int asgn,const limb*b,size_t bn,int bsgn,
 limb*out,size_t oc,int*osgn,limb*scratch,size_t sc){
 if(!osgn||(asgn!=-1&&asgn!=0&&asgn!=1)||(bsgn!=-1&&bsgn!=0&&bsgn!=1))return MALFORMED;
 if(an!=bn || an>SIZE_MAX/2)return BAD;
 if(oc<2*an)return CAPACITY;
 if((trim(a,an)==0)!=(asgn==0)||(trim(b,bn)==0)!=(bsgn==0))return MALFORMED;
 uintptr_t lo,hi,sgl,sgh,al,ah,bl,bh,sl,sh;
 if(!region(out,oc,8,&lo,&hi)||!region(a,an,8,&al,&ah)||!region(b,bn,8,&bl,&bh)||!region(scratch,sc,8,&sl,&sh)||!region(osgn,1,sizeof(int),&sgl,&sgh))return BAD;
 if(hit(sgl,sgh,lo,hi)||hit(sgl,sgh,al,ah)||hit(sgl,sgh,bl,bh)||hit(sgl,sgh,sl,sh))return ALIAS;
 int st=kru_mp52_mul(a,b,out,an,scratch,sc);
 if(st)return st;
 *osgn=trim(out,2*an)?asgn*bsgn:0;
 return OK;
}
/* Parse a signed base-ten integer, with optional leading '-' or '+'.
 * Decimal underscores are accepted only between digits. The caller supplies
 * separate scratch (cap limbs) to guarantee transactional rejection.
 */
int kru_big53_parse(const char*text,size_t textlen,limb*out,size_t cap,
                   int*sign,limb*scratch,size_t sc){
 if(!textlen||!sign)return MALFORMED;
 uintptr_t tl,th,ol,oh,sl,sh,sgl,sgh;
 if(!region(text,textlen,1,&tl,&th)||!region(out,cap,8,&ol,&oh)||
    !region(scratch,sc,8,&sl,&sh)||!region(sign,1,sizeof(int),&sgl,&sgh))return BAD;
 if(sc<cap)return CAPACITY;
 if(hit(tl,th,ol,oh)||hit(tl,th,sl,sh)||hit(ol,oh,sl,sh))return ALIAS;
 if(hit(sgl,sgh,ol,oh)||hit(sgl,sgh,sl,sh)||hit(sgl,sgh,tl,th))return ALIAS;
 size_t i=0;
 int s=1;
 if(text[i]=='-'||text[i]=='+'){s=(text[i]=='-')?-1:1;i++;}
 if(i==textlen)return MALFORMED;
 /* Lexical validation before any scratch writes. */
 int seen=0,previous_digit=0;
 for(size_t j=i;j<textlen;j++){
  unsigned char ch=(unsigned char)text[j];
  if(ch>='0'&&ch<='9'){seen=1;previous_digit=1;}
  else if(ch=='_' && previous_digit && j+1<textlen &&
          text[j+1]>='0'&&text[j+1]<='9'){previous_digit=0;}
  else return MALFORMED;
 }
 if(!seen)return MALFORMED;
 /* Process up to 19 decimal digits per limb pass (10^19 fits u64).
  * Only traverse occupied limbs, rather than the caller's entire
  * capacity on every input digit. Validation above guarantees that
  * separators occur only between digits, including across chunks.
  */
 for(size_t j=0;j<cap;j++)scratch[j]=0;
 size_t active=0;
 while(i<textlen){
  limb chunk=0;
  limb scale=1;
  unsigned count=0;
  while(i<textlen && count<19){
   unsigned char ch=(unsigned char)text[i++];
   if(ch=='_')continue;
   chunk=chunk*10+(limb)(ch-'0');
   scale*=10;
   count++;
  }
  limb carry=chunk;
  for(size_t j=0;j<active;j++){
   wide t=(wide)scratch[j]*scale+carry;
   scratch[j]=(limb)t;
   carry=(limb)(t>>64);
  }
  if(carry){
   if(active>=cap)return CAPACITY;
   scratch[active++]=carry;
  }
  while(active && !scratch[active-1])active--;
 }
 size_t actual=active;
 for(size_t j=0;j<cap;j++)out[j]=scratch[j];
 *sign=actual?s:0;
 return OK;
}
/* Print signed-magnitude number. No dynamic allocation and no mutation of
 * out on insufficient output capacity. Scratch >= n limbs, disjoint.
 * written counts bytes without the optional terminating NUL.
 */
static limb div_decimal(limb*tmp,size_t n){
 const limb base=10000000000000000000ull;
 limb r=0;
 for(size_t i=n;i--;)tmp[i]=wide_div(r,tmp[i],base,&r);
 return r;
}
static unsigned dec_digits(limb r){unsigned d=1;while(r>=10){r/=10;d++;}return d;}
int kru_big53_format(const limb*mag,size_t n,int sign,char*out,size_t cap,
                     size_t*written,limb*scratch,size_t sc){
 if(!written || (sign!=-1&&sign!=0&&sign!=1))return MALFORMED;
 if(sc<n)return CAPACITY;
 uintptr_t ml,mh,ol,oh,sl,sh,wl,wh;
 if(!region(mag,n,8,&ml,&mh)||!region(out,cap,1,&ol,&oh)||
    !region(scratch,sc,8,&sl,&sh)||!region(written,1,sizeof(size_t),&wl,&wh))return BAD;
 if(hit(ml,mh,ol,oh)||hit(ml,mh,sl,sh)||hit(ol,oh,sl,sh))return ALIAS;
 if(hit(wl,wh,ol,oh)||hit(wl,wh,sl,sh)||hit(wl,wh,ml,mh))return ALIAS;
 size_t nn=trim(mag,n);
 if((nn==0)!=(sign==0))return MALFORMED;
 if(!nn){if(cap<1)return CAPACITY;out[0]='0';if(cap>1)out[1]=0;*written=1;return OK;}
 for(size_t i=0;i<nn;i++)scratch[i]=mag[i];
 size_t remain=nn,groups=0;
 limb last=0;
 while(remain){
  last=div_decimal(scratch,remain);groups++;
  remain=trim(scratch,remain);
 }
 if(groups>(SIZE_MAX-21)/19)return BAD;
 size_t digits=(groups-1)*19+dec_digits(last);
 if(sign<0)digits++;
 if(digits>cap)return CAPACITY;
 for(size_t i=0;i<nn;i++)scratch[i]=mag[i];
 size_t pos=digits;
 remain=nn;
 for(size_t g=0;g<groups;g++){
  limb remainder=div_decimal(scratch,remain);
  unsigned k=g==groups-1?dec_digits(remainder):19;
  for(unsigned j=0;j<k;j++){
   out[--pos]=(char)('0'+(remainder%10));
   remainder/=10;
  }
  remain=trim(scratch,remain);
 }
 if(sign<0)out[--pos]='-';
 if(cap>digits)out[digits]=0;
 *written=digits;return OK;
}

#include "r96_bz_reference.c"
