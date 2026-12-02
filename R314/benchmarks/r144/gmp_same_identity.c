/* Development-only stronger comparator: GMP primitives use the SAME identity.
 * Not linked into Kru. n>=2 near-radix inputs with valid disjoint output only.
 * mpn_neg returns the carry/borrow (1 iff its original input was nonzero).
 */
#include <stdint.h>
#include <stddef.h>
#include <string.h>
extern unsigned long __gmpn_submul_1(unsigned long*,const unsigned long*,long,unsigned long);
typedef unsigned long Limb;
extern Limb __gmpn_mul_1(Limb*,const Limb*,long,Limb);
extern Limb __gmpn_neg(Limb*,const Limb*,long);
extern Limb __gmpn_lshift(Limb*,const Limb*,long,unsigned);
extern Limb __gmpn_sub_1(Limb*,const Limb*,long,Limb);
size_t kru_mp52_scratch_limbs(size_t n){(void)n;return 0;}
int kru_mp52_mul(const uint64_t*a,const uint64_t*b,uint64_t*out,size_t n,uint64_t*s,size_t sc){
 (void)s;(void)sc;if(n<2)return -1;
 const uint64_t*near=a;const uint64_t*other=b;uint64_t c=0-a[0];size_t i=1;
 if(c)for(;i<n&&near[i]==UINT64_MAX;i++){}
 if(!c||i!=n){near=b;other=a;c=0-b[0];i=1;if(c)for(;i<n&&near[i]==UINT64_MAX;i++){}if(!c||i!=n)return -1;}
 Limb high=0,borrow;
 if(c==1)borrow=__gmpn_neg((Limb*)out,(const Limb*)other,(long)n);
 else{
#ifdef GMP_SUBMUL
  memset(out,0,n*sizeof(*out));
  high=__gmpn_submul_1((Limb*)out,(const Limb*)other,(long)n,c);
  borrow=0;
#else
  if((c&(c-1))==0)high=__gmpn_lshift((Limb*)out,(const Limb*)other,(long)n,(unsigned)__builtin_ctzll(c));
  else high=__gmpn_mul_1((Limb*)out,(const Limb*)other,(long)n,c);
  borrow=__gmpn_neg((Limb*)out,(const Limb*)out,(long)n);
#endif
 }
 return __gmpn_sub_1((Limb*)(out+n),(const Limb*)other,(long)n,high+borrow)?-1:0;
}
