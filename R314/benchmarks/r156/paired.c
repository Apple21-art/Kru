#define _GNU_SOURCE
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <dlfcn.h>
extern const int __gmp_bits_per_limb;
extern const char *__gmp_version;
typedef int(*Mul)(const uint64_t*,size_t,const uint64_t*,size_t,uint64_t*,size_t,uint64_t*,size_t);
typedef int(*Div)(const uint64_t*,size_t,const uint64_t*,size_t,uint64_t*,size_t,uint64_t*,size_t,uint64_t*,size_t);
typedef size_t(*Query)(size_t,size_t);
static uint64_t state;
static uint64_t rnd(void){state^=state<<13;state^=state>>7;state^=state<<17;return state;}
static uint64_t now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC_RAW,&t);return (uint64_t)t.tv_sec*1000000000+t.tv_nsec;}
int main(int argc,char**argv){
 if(argc!=9||__gmp_bits_per_limb!=64)return 2;
 void*c=dlopen(argv[1],RTLD_NOW|RTLD_LOCAL),*b=dlopen(argv[2],RTLD_NOW|RTLD_LOCAL);
 if(!c||!b){fprintf(stderr,"%s\n",dlerror());return 3;}
 int mode=atoi(argv[3]);size_t an=strtoul(argv[4],0,10),bn=strtoul(argv[5],0,10);int seeds=atoi(argv[6]),trials=atoi(argv[7]);uint64_t target=strtoul(argv[8],0,10);
 if(!bn||an<bn||mode<0||mode>2)return 4;
 Mul mf[2]={(Mul)dlsym(b,"kru_mp52_mul_speed"),(Mul)dlsym(c,"kru_mp52_mul_speed")};
 Div df[2]={(Div)dlsym(b,"kru_big53_udivrem_compact"),(Div)dlsym(c,"kru_big53_udivrem_compact")};
 Query qq[2]={(Query)dlsym(b,mode?"kru_big53_fast_div_scratch_limbs":"kru_mp52_speed_scratch_limbs"),(Query)dlsym(c,mode?"kru_big53_fast_div_scratch_limbs":"kru_mp52_speed_scratch_limbs")};
 unsigned long(*gm)(unsigned long*,const unsigned long*,long,const unsigned long*,long)=(void*)dlsym(RTLD_DEFAULT,"__gmpn_mul");
 void(*gd)(unsigned long*,unsigned long*,long,const unsigned long*,long,const unsigned long*,long)=(void*)dlsym(RTLD_DEFAULT,"__gmpn_tdiv_qr");
 if(!gm||!gd)return 5;
 size_t on=mode?an-bn+1:an+bn,need[2];
 for(int k=0;k<2;k++){if(!mf[k]||!df[k]||!qq[k])return 5;need[k]=mode?an+bn+1:qq[k](an,bn);if(mode==2&&need[k]<qq[k](an,bn))need[k]=qq[k](an,bn);}
 uint64_t*a=calloc(an,8),*bb=calloc(bn,8),*gold=calloc(on,8),*gr=calloc(bn,8),*o[4],*s[4],*r[4];if(!a||!bb||!gold||!gr)return 6;
 for(int k=0;k<4;k++){o[k]=calloc(on,8);s[k]=calloc(need[k==0?0:1]+1,8);r[k]=calloc(bn,8);if(!o[k]||!s[k]||!r[k])return 6;}
 fprintf(stderr,"GMP %s mode%d %zux%zu; old/new scratch %zu/%zu\n",__gmp_version,mode,an,bn,need[0]*8,need[1]*8);
 puts("mode,an,bn,seed,trial,implementation,wall_ns,batch,per_call_ns,scratch_bytes");
 for(int seed=0;seed<seeds;seed++){
  state=0x1480beef12345678ull+(uint64_t)seed*11749+an*1453+bn;
  for(size_t i=0;i<an;i++)a[i]=rnd();for(size_t i=0;i<bn;i++)bb[i]=rnd();a[an-1]|=1ull<<63; unsigned sh=getenv("KRU_BENCH155_SHIFT")?strtoul(getenv("KRU_BENCH155_SHIFT"),0,10):0;if(sh>63)return 8;bb[bn-1]=(bb[bn-1]>>sh)|(1ull<<(63-sh));
  if(mode)gd(gold,gr,0,a,an,bb,bn);else gm(gold,a,an,bb,bn);
  size_t batches[4]={1,1,1,1};
  for(int t=-2;t<trials;t++){
   int rotation=rnd()%4,direction=(rnd()&1)?1:3;
   for(int z=0;z<4;z++){
    int k=(rotation+direction*z)%4,j=k==0?0:1,rc=0;size_t batch=batches[k];uint64_t start=now();
    for(size_t rep=0;rep<batch;rep++){
     if(k==2){if(mode)gd(o[k],r[k],0,a,an,bb,bn);else gm(o[k],a,an,bb,bn);}
     else if(mode)rc|=df[j](a,an,bb,bn,o[k],on,r[k],bn,s[k],need[j]);
     else rc|=mf[j](a,an,bb,bn,o[k],on,s[k],need[j]);
    }
    uint64_t elapsed=now()-start;
    if(rc||memcmp(gold,o[k],on*8)||(mode&&memcmp(gr,r[k],bn*8))){fprintf(stderr,"WRONG mode%d %zux%zu implementation%d rc%d\n",mode,an,bn,k,rc);return 7;}
    if(t<0&&elapsed<target){size_t next=(size_t)(((__uint128_t)batch*target+elapsed-1)/(elapsed?elapsed:1));batches[k]=next<(1u<<24)?next:(1u<<24);}
    if(t>=0){printf("%d,%zu,%zu,%d,%d,%d,%llu,%zu,%.6f,",mode,an,bn,seed,t,k,(unsigned long long)elapsed,batch,(double)elapsed/batch);if(k==2)puts("UNKNOWN");else printf("%zu\n",need[j]*8);}
   }
  }
 }
 return 0;
}
