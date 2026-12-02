#define _GNU_SOURCE
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <dlfcn.h>
extern const int __gmp_bits_per_limb;
extern const char *__gmp_version;
extern unsigned long __gmpn_mul(unsigned long*,const unsigned long*,long,const unsigned long*,long);
typedef int(*Fast)(const uint64_t*,size_t,const uint64_t*,size_t,uint64_t*,size_t,uint64_t*,size_t);
typedef Fast Old;
typedef size_t(*Query)(size_t,size_t);typedef Query Oquery;
static uint64_t state;
static uint64_t rnd(void){state^=state<<13;state^=state>>7;state^=state<<17;return state;}
static uint64_t now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC_RAW,&t);return (uint64_t)t.tv_sec*1000000000+t.tv_nsec;}
int main(int argc,char**argv){
 if(argc!=7){fprintf(stderr,"candidate.so baseline.so an bn seeds trials\n");return 2;}
 if(__gmp_bits_per_limb!=64)return 3;
 void*c=dlopen(argv[1],RTLD_NOW|RTLD_LOCAL),*b=dlopen(argv[2],RTLD_NOW|RTLD_LOCAL);
 if(!c||!b){fprintf(stderr,"%s\n",dlerror());return 4;}
 Fast fast=(Fast)dlsym(c,"kru_mp52_mul_speed");Query q=(Query)dlsym(c,"kru_mp52_speed_scratch_limbs");
 Fast low=(Fast)dlsym(c,"kru_mp52_mul_lowmem");Query lq=(Query)dlsym(c,"kru_mp52_lowmem_scratch_limbs");
 Old old=(Old)dlsym(b,"kru_mp52_mul_speed");Oquery oq=(Oquery)dlsym(b,"kru_mp52_speed_scratch_limbs");
 unsigned long(*gmp)(unsigned long*,const unsigned long*,long,const unsigned long*,long)=__gmpn_mul;
 size_t an=strtoul(argv[3],0,10),bn=strtoul(argv[4],0,10);int seeds=atoi(argv[5]),trials=atoi(argv[6]);
 size_t need=q(an,bn),on=an+bn,oldneed=oq(an,bn),lowneed=lq(an,bn);
 fprintf(stderr,"GMP %s, %zux%zu, speed scratch=%zu B, old=%zu B\n",__gmp_version,an,bn,need*8,oldneed*8);
 uint64_t*a=calloc(an,8),*bb=calloc(bn,8),*gold=calloc(on,8),*o[5],*s[5];
 for(int k=0;k<5;k++){o[k]=calloc(on,8);s[k]=calloc((k==0?oldneed:k==4?lowneed:need)+1,8);if(!o[k]||!s[k])return 5;}
 puts("an,bn,seed,trial,implementation,wall_ns,batch,per_call_ns,scratch_bytes");
 for(int seed=0;seed<seeds;seed++){
  state=0x1460beef12345678ull+(uint64_t)seed*11749+an*1453+bn;
  for(size_t i=0;i<an;i++)a[i]=rnd();for(size_t i=0;i<bn;i++)bb[i]=rnd();a[an-1]|=1ull<<63;bb[bn-1]|=1ull<<63;
  if(an>=bn)gmp(gold,a,an,bb,bn);else gmp(gold,bb,bn,a,an);
  size_t batches[5];for(int k=0;k<5;k++)batches[k]=on<128?8192:on<2048?64:on<16384?4:1;
  for(int t=-2;t<trials;t++){
   int rotation=(int)(rnd()%5),direction=(rnd()&1)?1:3;
   for(int z=0;z<5;z++){
    int k=(rotation+z*direction )%5;
    size_t batch=batches[k];int rc=0;uint64_t start=now();
    for(size_t j=0;j<batch;j++){
     if(k==0)rc|=old(a,an,bb,bn,o[k],on,s[k],oldneed);
     else if(k==2){if(an>=bn)gmp(o[k],a,an,bb,bn);else gmp(o[k],bb,bn,a,an);}
     else if(k==4)rc|=low(a,an,bb,bn,o[k],on,s[k],lowneed);
     else rc|=fast(a,an,bb,bn,o[k],on,s[k],need);
    }
    uint64_t elapsed=now()-start;
    if(rc||memcmp(o[k],gold,on*8)){fprintf(stderr,"MISMATCH %d rc%d\n",k,rc);return 6;}
    if(t<0&&elapsed<20000000){
     size_t next=(size_t)(((__uint128_t)batch*20000000+elapsed-1)/elapsed);
     batches[k]=next<(1u<<24)?next:(1u<<24);
    }
    if(t>=0){
     printf("%zu,%zu,%d,%d,%d,%llu,%zu,%.6f,",an,bn,seed,t,k,(unsigned long long)elapsed,batch,(double)elapsed/batch);
     if(k==2)puts("UNKNOWN");else printf("%zu\n",(k==0?oldneed:k==4?lowneed:need)*8);
    }
   }
  }
 }
 return 0;
}
