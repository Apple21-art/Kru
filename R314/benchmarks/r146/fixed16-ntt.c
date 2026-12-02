/* Development caller ledger. New bulk numerical operations are handwritten
 * ntt146.S; GCC originates this controller's pinned native assembly offline.
 * Normal reconstruction never invokes a host compiler. */
struct ntt146_plan {
 uint32_t p; uint64_t recip;
 uint32_t roots[25],inverse[25],normalize[25],codelet[64];
};
#include "ntt146_tables.inc"
#define NH __attribute__((visibility("hidden")))
NH extern int kru_ntt146_available(void);
NH extern void kru_ntt146_fill(const L*,size_t,uint32_t*,size_t);
NH extern void kru_ntt146_roots(uint32_t*,uint32_t*,size_t,const uint32_t*,uint32_t,uint32_t,uint32_t,uint64_t);
NH extern void kru_ntt146_stage(uint32_t*,size_t,size_t,const uint32_t*,const uint32_t*,uint32_t,int);
NH extern void kru_ntt146_codelet(uint32_t*,size_t,uint32_t,const uint32_t*,int);
NH extern void kru_ntt146_point(uint32_t*,const uint32_t*,size_t,uint32_t,uint64_t);
NH extern void kru_ntt146_scale(const uint32_t*,size_t,uint32_t,uint32_t,uint32_t,uint32_t*);
NH extern void kru_ntt146_crt(const uint32_t*,const uint32_t*,L*,size_t);
static void ntt146_roots(uint32_t*w,uint32_t*s,size_t h,uint32_t root,const struct ntt146_plan*p){
 uint32_t seed[8];seed[0]=1;
 for(unsigned i=1;i<8;i++)seed[i]=(uint64_t)seed[i-1]*root%p->p;
 uint32_t step=(uint64_t)seed[7]*root%p->p;
 kru_ntt146_roots(w,s,h,seed,step,((uint64_t)step<<32)/p->p,p->p,p->recip);
}
static void ntt146_prime(const L*a,size_t an,const L*b,size_t bn,size_t n,unsigned lg,L*scratch,const struct ntt146_plan*p,uint32_t*dest){
 uint32_t*x=(uint32_t*)scratch,*y=x+n,*w=x+3*n,*s=w+n/2;
 kru_ntt146_fill(a,an,x,n);kru_ntt146_fill(b,bn,y,n);
 for(size_t h=n/2,k=lg;h>=8;h/=2,k--){
  ntt146_roots(w,s,h,p->roots[k],p);
  kru_ntt146_stage(x,n,h,w,s,p->p,0);kru_ntt146_stage(y,n,h,w,s,p->p,0);
 }
 kru_ntt146_codelet(x,n,p->p,p->codelet,0);kru_ntt146_codelet(y,n,p->p,p->codelet,0);
 kru_ntt146_point(x,y,n,p->p,p->recip);
 kru_ntt146_codelet(x,n,p->p,p->codelet,1);
 for(size_t h=8,k=4;h<n;h*=2,k++){
  ntt146_roots(w,s,h,p->inverse[k],p);kru_ntt146_stage(x,n,h,w,s,p->p,1);
 }
 uint32_t norm=p->normalize[lg];
 kru_ntt146_scale(x,n,p->p,norm,((uint64_t)norm<<32)/p->p,dest);
}
/* N is bounded to2^24, both spans nonempty, 4*(an+bn)<=N.
 * Coefficients <4*min(an,bn)*65535^2 < p1*p2. CRT is unique as an integer.
 */
static void ntt146_multiply(const L*a,size_t an,const L*b,size_t bn,L*out,L*s,size_t n){
 unsigned lg=(unsigned)__builtin_ctzll(n);
 uint32_t*x=(uint32_t*)s,*r=x+2*n;
 ntt146_prime(a,an,b,bn,n,lg,s,&plan_469762049,r);
 ntt146_prime(a,an,b,bn,n,lg,s,&plan_754974721,x);
 kru_ntt146_crt(x,r,out,an+bn);
}
/* CPU-independent planning: errors and workspace contract do not change
 * between machines. Thin or tiny cases retain direct/recursive arithmetic. */
static size_t ntt146_length(size_t an,size_t bn){
 if(an<64||bn<64||an>(1u<<22)||bn>(1u<<22)||an+bn>(1u<<22)||an+bn<2048)return 0;
 size_t n=8;unsigned lg=3;while(n<4*(an+bn)){n*=2;lg++;}
 return an*bn>=4*n*lg?n:0;
}
__attribute__((visibility("default")))
int kru_mp52_speed_isa(void){return kru_ntt146_available();}
__attribute__((visibility("default")))
size_t kru_mp52_speed_scratch_limbs(size_t an,size_t bn){
 if(!an||!bn||an>SIZE_MAX/8||bn>SIZE_MAX/8||an>SIZE_MAX/8-bn)return 0;
 size_t n=ntt146_length(an,bn);if(n)return 2*n;
 return an==bn?kru_mp52_scratch_limbs(an):0;
}
/* Whole declared output capacity is protected from scratch/input aliasing.
 * Input spans may overlap each other; no output/input overlap is allowed.
 * Failure is atomic: every check precedes all data stores and AVX execution.
 */
__attribute__((visibility("default")))
int kru_mp52_mul_speed(const L*a,size_t an,const L*b,size_t bn,L*out,size_t on,L*work,size_t wn){
 if(!an||!bn)return 0;
 if(an>SIZE_MAX/8||bn>SIZE_MAX/8||an>SIZE_MAX/8-bn||on>SIZE_MAX/8)return -1;
 if(on<an+bn)return -4;
 size_t need=kru_mp52_speed_scratch_limbs(an,bn),n=ntt146_length(an,bn);
 if(an==bn&&an>KARA_PUBLIC&&!need)return -1;
 uintptr_t as,ae,bs,be,os,oe,ss,se;
 if(!span(a,an*8,&as,&ae)||!span(b,bn*8,&bs,&be)||!span(out,on*8,&os,&oe))return -1;
 if(overlaps(os,oe,as,ae)||overlaps(os,oe,bs,be))return -2;
 if(wn<need)return -4;
 if(need){
  if(!span(work,need*8,&ss,&se))return -1;
  if(overlaps(ss,se,as,ae)||overlaps(ss,se,bs,be)||overlaps(ss,se,os,oe))return -2;
 }
 if(n&&kru_ntt146_available()){ntt146_multiply(a,an,b,bn,out,work,n);return 0;}
 if(an==bn)return kru_mp52_mul(a,b,out,an,work,wn);
 /* Scalar rectangular fallback: full first row initializes its span, each
  * following row reads initialized limbs and writes its new high limb. */
 L carry=0;
 for(size_t j=0;j<bn;j++){W v=(W)a[0]*b[j]+carry;out[j]=(L)v;carry=v>>64;}
 out[bn]=carry;
 for(size_t i=1;i<an;i++){
  carry=0;
  for(size_t j=0;j<bn;j++){W v=(W)a[i]*b[j]+out[i+j]+carry;out[i+j]=(L)v;carry=v>>64;}
  out[i+bn]=carry;
 }
 return 0;
}
