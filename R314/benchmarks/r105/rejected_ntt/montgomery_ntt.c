/* Original Kru R105 research: exact two-prime Montgomery NTT multiplier.
 * Caller owns all memory, no libc, no heap, no platform-specific SIMD.
 * Reference GMP only in the test harness, not this translation unit.
 * Input: n little-endian 64-bit limbs each, output: 2*n limbs.
 */
#include <stdint.h>
#include <stddef.h>
#include <stdint.h>
#include <limits.h>
#ifdef KRU_NTT_DEBUG
#include <stdio.h>
#endif
#define P1 UINT32_C(2013265921)
#define P2 UINT32_C(1811939329)
#define ROOT1 31u
#define ROOT2 13u
static uint32_t powmod(uint32_t a,uint32_t e,uint32_t p){
 uint64_t x=1,b=a;
 while(e){if(e&1)x=x*b%p;b=b*b%p;e>>=1;}
 return (uint32_t)x;
}
static uint32_t modinv32(uint32_t p){
 uint32_t v=p;
 for(int i=0;i<5;i++)v*=2u-p*v;
 return 0u-v;
}
typedef struct{uint32_t p,inv,r2,one;} Mod;
static Mod make_mod(uint32_t p){
 uint64_t r=(UINT64_C(1)<<32)%p;
 Mod m={p,modinv32(p),(uint32_t)(r*r%p),(uint32_t)r};return m;
}
static inline uint32_t mulm(uint32_t a,uint32_t b,const Mod*m){
 uint64_t t=(uint64_t)a*b;
 uint32_t q=(uint32_t)t*m->inv;
 uint64_t v=(t+(uint64_t)q*m->p)>>32;
 return (uint32_t)(v>=m->p?v-m->p:v);
}
static void bitreverse(uint32_t*a,size_t n){
 for(size_t i=1,j=0;i<n;i++){
  size_t bit=n>>1;
  for(;j&bit;bit>>=1)j^=bit;
  j^=bit;
  if(i<j){uint32_t x=a[i];a[i]=a[j];a[j]=x;}
 }
}
static void transform(uint32_t*a,const uint32_t*tw,size_t n,const Mod*m){
 bitreverse(a,n);
 for(size_t len=2;len<=n;len*=2){
  size_t half=len>>1,step=n/len;
  for(size_t base=0;base<n;base+=len){
   for(size_t j=0;j<half;j++){
    uint32_t u=a[base+j],v=mulm(a[base+j+half],tw[j*step],m);
    uint32_t plus=u+v;
    if(plus>=m->p)plus-=m->p;
    uint32_t minus=u>=v?u-v:u+m->p-v;
    a[base+j]=plus;
    a[base+j+half]=minus;
   }
  }
 }
}
static void setup_tw(uint32_t*tw,size_t n,uint32_t g,const Mod*m){
 uint32_t root=powmod(g,(m->p-1)/(uint32_t)n,m->p);
 uint32_t w=mulm(root,m->r2,m);
 tw[0]=m->one;
 for(size_t i=1;i<n/2;i++)tw[i]=mulm(tw[i-1],w,m);
}
static void map_digits(uint32_t*dst,size_t N,const uint64_t*x,size_t n,const Mod*m){
 for(size_t i=0;i<N;i++)dst[i]=0;
 for(size_t i=0;i<n;i++){
  uint64_t v=x[i];
  for(unsigned d=0;d<4;d++)dst[4*i+d]=mulm((uint32_t)(v&65535u),m->r2,m),v>>=16;
 }
}
static void convolution(uint32_t*fa,uint32_t*fb,uint32_t*tw,size_t N,
                        const uint64_t*a,const uint64_t*b,size_t n,
                        uint32_t g,const Mod*m){
 map_digits(fa,N,a,n,m);map_digits(fb,N,b,n,m);
 setup_tw(tw,N,g,m);
 transform(fa,tw,N,m);transform(fb,tw,N,m);
 for(size_t i=0;i<N;i++)fa[i]=mulm(fa[i],fb[i],m);
 transform(fa,tw,N,m);
 uint32_t scaled=powmod((uint32_t)N,m->p-2,m->p);
 for(size_t i=0;i<N;i++){
  size_t k=i?N-i:0;
  fb[i]=mulm(fa[k],scaled,m);
 }
}
size_t kru_r105_ntt_scratch_limbs(size_t n){
 if(!n||n>SIZE_MAX/32||n>(1u<<22))return 0;
 size_t N=1;
 while(N<8*n-1)N*=2;
 if(N>(1u<<26))return 0;
 /* fa[N], fb[N], first[N], tw[N/2] : 3.5*N u32 */
 return 7*N/4;
}
int kru_r105_ntt_mul(const uint64_t*a,const uint64_t*b,uint64_t*out,size_t n,
                     uint64_t*workspace,size_t cap){
 size_t want=kru_r105_ntt_scratch_limbs(n);
 if(!want||cap<want||!a||!b||!out||!workspace)return -1;
 size_t N=4*want/7;
 uintptr_t ap=(uintptr_t)a,bp=(uintptr_t)b,op=(uintptr_t)out,wp=(uintptr_t)workspace;
 size_t in=n*8,ou=2*in,ws=want*8;
 if(ap>UINTPTR_MAX-in||bp>UINTPTR_MAX-in||op>UINTPTR_MAX-ou||wp>UINTPTR_MAX-ws)return -1;
 #define HIT(a,as,b,bs) ((a)<(b)+(bs)&&(b)<(a)+(as))
 if(HIT(ap,in,op,ou)||HIT(bp,in,op,ou)||HIT(wp,ws,ap,in)||HIT(wp,ws,bp,in)||HIT(wp,ws,op,ou))return -2;
 uint32_t*fa=(uint32_t*)workspace,*fb=fa+N,*first=fb+N,*tw=first+N;
 Mod m1=make_mod(P1),m2=make_mod(P2);
 convolution(fa,fb,tw,N,a,b,n,ROOT1,&m1);
 for(size_t i=0;i<N;i++)first[i]=fb[i];
 convolution(fa,fb,tw,N,a,b,n,ROOT2,&m2);
 uint32_t invp=powmod(P1%P2,P2-2,P2);
 uint64_t carry=0;
 for(size_t i=0;i<8*n;i++){
  uint32_t r1=first[i],r2=fb[i];
  uint32_t a_mod_p2 = r1<P2?r1:r1-P2;
  uint32_t diff=r2>=a_mod_p2?r2-a_mod_p2:r2+P2-a_mod_p2;
  uint64_t t=(uint64_t)diff*invp%P2;
  uint64_t coeff=r1+(uint64_t)P1*t;
  #ifdef KRU_NTT_DEBUG
  if(n==1) fprintf(stderr,"i=%zu r1=%u r2=%u diff=%u coeff=%llu carry=%llu\n",i,r1,r2,diff,(unsigned long long)coeff,(unsigned long long)carry);
  #endif
  uint64_t sum=coeff+carry;
  unsigned shift=(unsigned)(16*(i&3));
  if(!(i&3))out[i>>2]=0;
  out[i>>2] |= (sum&65535u)<<shift;
  carry=sum>>16;
 }
 return carry? -3:0;
}
