/* Development caller ledger. New bulk numerical operations are handwritten
 * ntt146.S; GCC originates this controller's pinned native assembly offline.
 * Normal reconstruction never invokes a host compiler. */
#ifndef NTT147_ROOT_CAP
#define NTT147_ROOT_CAP 512u
#endif
struct ntt146_plan {
 uint32_t p; uint64_t recip;
 uint32_t roots[25],inverse[25],normalize[25],codelet[64];
};
#include "ntt146_tables.inc"
#define NH __attribute__((visibility("hidden")))
NH extern int kru_ntt146_available(void);
extern int kru_mp52_mul_rect(const L*,size_t,const L*,size_t,L*,size_t);
NH extern void kru_ntt146_fill(const L*,size_t,uint32_t*,size_t);
NH extern void kru_ntt146_fill_bits(const L*,size_t,uint32_t*,size_t,unsigned);
NH extern void kru_ntt146_roots(uint32_t*,uint32_t*,size_t,uint32_t*,uint32_t,uint32_t,uint32_t,uint64_t);
NH extern void kru_ntt146_codelet(uint32_t*,size_t,uint32_t,const uint32_t*,int);
NH extern void kru_ntt146_point(uint32_t*,const uint32_t*,size_t,uint32_t,uint64_t);
NH extern void kru_ntt146_scale(const uint32_t*,size_t,uint32_t,uint32_t,uint32_t,uint32_t*);
NH extern void kru_ntt146_crt(const uint32_t*,const uint32_t*,L*,size_t,unsigned);
NH extern void kru_ntt146_stage(uint32_t*,size_t,size_t,const uint32_t*,const uint32_t*,uint32_t,int);
NH extern void kru_ntt147_slice(uint32_t*,uint32_t*,size_t,size_t,size_t,const uint32_t*,const uint32_t*,uint32_t);
/* Capped roots, then contiguous chunks across every butterfly group.
 * The same roots feed both forward arrays before being overwritten. */
static __attribute__((noinline,noclone)) void ntt147_stage(uint32_t*x,uint32_t*y,size_t n,size_t h,uint32_t root,const struct ntt146_plan*p,uint32_t*w,uint32_t*s){
 uint32_t seed[8];seed[0]=1;
 for(unsigned i=1;i<8;i++)seed[i]=(uint64_t)seed[i-1]*root%p->p;
 uint32_t step=(uint64_t)seed[7]*root%p->p,sh=((uint64_t)step<<32)/p->p;
 size_t chunk=h<NTT147_ROOT_CAP?h:NTT147_ROOT_CAP;
 for(size_t j=0;j<h;j+=chunk){
  kru_ntt146_roots(w,s,chunk,seed,step,sh,p->p,p->recip);
  kru_ntt147_slice(x+j,y?y+j:0,h,n/(2*h),chunk,w,s,p->p);
 }
}
static void ntt147_full_roots(uint32_t*w,uint32_t*s,size_t h,uint32_t root,const struct ntt146_plan*p){
 uint32_t seed[8];seed[0]=1;for(unsigned i=1;i<8;i++)seed[i]=(uint64_t)seed[i-1]*root%p->p;
 uint32_t step=(uint64_t)seed[7]*root%p->p;
 kru_ntt146_roots(w,s,h,seed,step,((uint64_t)step<<32)/p->p,p->p,p->recip);
}
static __attribute__((noinline,noclone)) void ntt146_prime(const L*a,size_t an,const L*b,size_t bn,size_t n,unsigned lg,unsigned bits,unsigned low,L*scratch,const struct ntt146_plan*p,uint32_t*dest){
 uint32_t*x=(uint32_t*)scratch,*y=x+n,*w=x+3*n,*s=w+(low?NTT147_ROOT_CAP:n/2);
 if(bits==16){kru_ntt146_fill(a,an,x,n);kru_ntt146_fill(b,bn,y,n);}
 else{kru_ntt146_fill_bits(a,an,x,n,bits);kru_ntt146_fill_bits(b,bn,y,n,bits);}
 for(size_t h=n/2,k=lg;h>=8;h/=2,k--){
  if(low)ntt147_stage(x,y,n,h,p->roots[k],p,w,s);
  else{ntt147_full_roots(w,s,h,p->roots[k],p);kru_ntt146_stage(x,n,h,w,s,p->p,0);kru_ntt146_stage(y,n,h,w,s,p->p,0);}
 }
 kru_ntt146_codelet(x,n,p->p,p->codelet,0);kru_ntt146_codelet(y,n,p->p,p->codelet,0);
 kru_ntt146_point(x,y,n,p->p,p->recip);
 kru_ntt146_codelet(x,n,p->p,p->codelet,1);
 for(size_t h=8,k=4;h<n;h*=2,k++){
  if(low)ntt147_stage(x,0,n,h,p->inverse[k],p,w,s);
  else{ntt147_full_roots(w,s,h,p->inverse[k],p);kru_ntt146_stage(x,n,h,w,s,p->p,1);}
 }
 uint32_t norm=p->normalize[lg];
 kru_ntt146_scale(x,n,p->p,norm,((uint64_t)norm<<32)/p->p,dest);
}
/* N is bounded to2^24, both spans nonempty, digit counts sum<=N.
 * Planner proves min(digit counts)*(2^bits-1)^2 < p1*p2. CRT is unique.
 */
static void ntt146_multiply(const L*a,size_t an,const L*b,size_t bn,L*out,L*s,size_t n,unsigned bits,unsigned low){
 unsigned lg=(unsigned)__builtin_ctzll(n);
 uint32_t*x=(uint32_t*)s,*r=x+2*n;
 ntt146_prime(a,an,b,bn,n,lg,bits,low,s,&plan_2130706433,r);
 ntt146_prime(a,an,b,bn,n,lg,bits,low,s,&plan_2113929217,x);
 kru_ntt146_crt(x,r,out,an+bn,bits);
}
/* CPU-independent planning: errors and workspace contract do not change
 * between machines. Thin or tiny cases retain direct/recursive arithmetic. */
static size_t ntt146_length(size_t an,size_t bn,unsigned*bits){
 if(an<64||bn<64||an>(1u<<22)||bn>(1u<<22)||an+bn>(1u<<22)||an+bn<2048)return 0;
 size_t best=0;unsigned chosen=0,lg=0;
 for(unsigned b=16;b<=23;b++){
  size_t da=(64*an+b-1)/b,db=(64*bn+b-1)/b,n=8;unsigned k=3;
  while(n<da+db){n*=2;k++;}
  if(n>(1u<<24))continue;
  L mask=((L)1<<b)-1;
  if((W)(da<db?da:db)*mask*mask>=(W)2130706433*2113929217)continue;
  if(!best||n<best){best=n;chosen=b;lg=k;}
 }
 if(!best||an*bn<4*best*lg)return 0;
 *bits=chosen;return best;
}
/* Unequal non-NTT products reuse balanced kernels in shorter-side blocks.
 * Only the initialized overlap is accumulated; new high limbs are written. */
static int rect148_selected(size_t an,size_t bn){
 size_t small=an<bn?an:bn,large=an<bn?bn:an;
 return small>=64 && small!=large;
}
static size_t rect148_work(size_t an,size_t bn){
 size_t small=an<bn?an:bn,need=kru_mp52_scratch_limbs(small);
 if(!need||small>SIZE_MAX/16||need>SIZE_MAX/8-2*small)return 0;
 return 2*small+need;
}
static void rect148_multiply(const L*a,size_t an,const L*b,size_t bn,L*out,L*work){
 if(an<bn){const L*t=a;a=b;b=t;size_t n=an;an=bn;bn=n;}
 L*temp=work,*next=work+2*bn;
 size_t wn=kru_mp52_scratch_limbs(bn);
 (void)kru_mp52_mul(a,b,out,bn,next,wn);
 for(size_t pos=bn;pos<an;){
  size_t h=an-pos;if(h>bn)h=bn;
  if(h==bn)(void)kru_mp52_mul(a+pos,b,temp,bn,next,wn);
  else (void)kru_mp52_mul_rect(a+pos,h,b,bn,temp,h+bn);
  L carry=0;
  for(size_t j=0;j<bn;j++){
   W t=(W)out[pos+j]+temp[j]+carry;out[pos+j]=(L)t;carry=t>>64;
  }
  for(size_t j=bn;j<bn+h;j++){
   W t=(W)temp[j]+carry;out[pos+j]=(L)t;carry=t>>64;
  }
  pos+=h;
 }
}
__attribute__((visibility("default")))
int kru_mp52_speed_isa(void){return kru_ntt146_available();}
__attribute__((visibility("default")))
size_t kru_mp52_speed_scratch_limbs(size_t an,size_t bn){
 if(!an||!bn||an>SIZE_MAX/8||bn>SIZE_MAX/8||an>SIZE_MAX/8-bn)return 0;
 unsigned bits;size_t n=ntt146_length(an,bn,&bits);if(n)return 2*n;
 return an==bn?kru_mp52_scratch_limbs(an):rect148_selected(an,bn)?rect148_work(an,bn):0;
}
__attribute__((visibility("default")))
size_t kru_mp52_lowmem_scratch_limbs(size_t an,size_t bn){
 if(!an||!bn||an>SIZE_MAX/8||bn>SIZE_MAX/8||an>SIZE_MAX/8-bn)return 0;
 unsigned bits;size_t n=ntt146_length(an,bn,&bits);if(n)return 3*n/2+NTT147_ROOT_CAP;
 return an==bn?kru_mp52_scratch_limbs(an):rect148_selected(an,bn)?rect148_work(an,bn):0;
}
/* Whole declared output capacity is protected from scratch/input aliasing.
 * Input spans may overlap each other; no output/input overlap is allowed.
 * Failure is atomic: every check precedes all data stores and AVX execution.
 */
static __attribute__((noinline,noclone)) int ntt147_profile(const L*a,size_t an,const L*b,size_t bn,L*out,size_t on,L*work,size_t wn,unsigned low){
 if(!an||!bn)return 0;
 if(an>SIZE_MAX/8||bn>SIZE_MAX/8||an>SIZE_MAX/8-bn||on>SIZE_MAX/8)return -1;
 if(on<an+bn)return -4;
 unsigned bits;size_t need=low?kru_mp52_lowmem_scratch_limbs(an,bn):kru_mp52_speed_scratch_limbs(an,bn),n=ntt146_length(an,bn,&bits);
 if(!need&&((an==bn&&an>KARA_PUBLIC)||(!n&&rect148_selected(an,bn))))return -1;
 uintptr_t as,ae,bs,be,os,oe,ss,se;
 if(!span(a,an*8,&as,&ae)||!span(b,bn*8,&bs,&be)||!span(out,on*8,&os,&oe))return -1;
 if(overlaps(os,oe,as,ae)||overlaps(os,oe,bs,be))return -2;
 if(wn<need)return -4;
 if(need){
  if(!span(work,need*8,&ss,&se))return -1;
  if(overlaps(ss,se,as,ae)||overlaps(ss,se,bs,be)||overlaps(ss,se,os,oe))return -2;
 }
#ifdef KRU_RADIX144
 if(an==bn&&an>=512&&kru_radix144(a,b,out,an))return 0;
#endif
 if(n&&kru_ntt146_available()){ntt146_multiply(a,an,b,bn,out,work,n,bits,low);return 0;}
 if(an==bn)return kru_mp52_mul(a,b,out,an,work,wn);
 if(!n&&rect148_selected(an,bn)){rect148_multiply(a,an,b,bn,out,work);return 0;}
 return kru_mp52_mul_rect(a,an,b,bn,out,on);
}

__attribute__((visibility("default")))
int kru_mp52_mul_speed(const L*a,size_t an,const L*b,size_t bn,L*o,size_t on,L*w,size_t wn){return ntt147_profile(a,an,b,bn,o,on,w,wn,0);}
__attribute__((visibility("default")))
int kru_mp52_mul_lowmem(const L*a,size_t an,const L*b,size_t bn,L*o,size_t on,L*w,size_t wn){return ntt147_profile(a,an,b,bn,o,on,w,wn,1);}
