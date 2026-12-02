/* Development-only reuse of the exact R140 timing/oracle interface. */
#define main inherited_main
#include "../r142/paired_gmp.c"
#undef main
extern mp_limb_t __gmpn_mul(mp_limb_t*,const mp_limb_t*,long,const mp_limb_t*,long);
typedef int (*Rect)(const uint64_t*,size_t,const uint64_t*,size_t,uint64_t*,size_t);
static Rect rect;
static mp_limb_t (*gm)(mp_limb_t*,const mp_limb_t*,long,const mp_limb_t*,long);
int main(int argc,char**argv){
 if(argc!=4||sizeof(mp_limb_t)!=8||__gmp_bits_per_limb!=64)return 2;
 mul_only=1;Lib l[2]={openlib(argv[1]),openlib(argv[2])};gm=dlsym(RTLD_DEFAULT,"__gmpn_mul");rect=(Rect)dlsym(l[1].h,"kru_mp52_mul_rect");if(!gm||!rect)return 3;
 FILE*f=fopen(argv[3],"w");if(!f)return 4;
 fputs("an,bn,padded_api_n,seed,trial,bank,batch,total_ns,ns,scratch_limbs,exact\n",f);
 const size_t ns[]={4,16,33,64,128,257,512,1024};
 for(size_t z=0;z<sizeof(ns)/sizeof(ns[0]);z++)for(int shape=0;shape<6;shape++){
  size_t n=ns[z],bn=shape==0?1:shape==1?2:shape==2?3:shape==3?n/4:shape==4?n/2:n;
  for(int seed=0;seed<5;seed++){
   uint64_t *a=calloc(n,8),*b=calloc(n,8),*g=calloc(2*n,8),*o[2],*s[2];size_t sc[2];
   if(!a||!b||!g)return 5;
   for(size_t j=0;j<n;j++)a[j]=rnd();
   for(size_t j=0;j<bn;j++)b[j]=rnd();
   a[n-1]|=UINT64_C(1)<<63;b[bn-1]|=UINT64_C(1)<<63;gm(g,a,n,b,bn);
   for(int k=0;k<2;k++){sc[k]=l[k].ms(n);o[k]=calloc(2*n+2,8);s[k]=calloc(sc[k]+1,8);if(!o[k]||!s[k])return 6;}
   for(size_t j=0;j<2*n+2;j++)o[1][j]=UINT64_C(0xabad1234d00d9876);
   for(int t=0;t<5;t++)for(int slot=0;slot<3;slot++){
    int k=(seed+t+slot)%3,rc=0;size_t batch=n<32?131072:n<128?1024:n<512?256:16;uint64_t start=now();
    for(size_t j=0;j<batch;j++){if(k==2)gm(g,a,n,b,bn);else if(k==0)rc|=l[0].mul(a,b,o[0],n,s[0],sc[0]);else rc|=rect(a,n,b,bn,o[1],n+bn);}
    uint64_t elapsed=now()-start;
    if(rc||(k<2&&memcmp(g,o[k],(k==0?2*n:n+bn)*8))){fprintf(stderr,"wrong product %zu %zu bank%d\n",n,bn,k);return 7;}
    if(k==1)for(size_t j=n+bn;j<2*n+2;j++)if(o[1][j]!=UINT64_C(0xabad1234d00d9876))return 8;
    fprintf(f,"%zu,%zu,%zu,%d,%d,%d,%zu,%llu,%.6f,%lld,1\n",n,bn,n,seed,t,k,batch,(unsigned long long)elapsed,(double)elapsed/batch,k==2?-1LL:k==1?0LL:(long long)sc[0]);
   }
   free(a);free(b);free(g);for(int k=0;k<2;k++){free(o[k]);free(s[k]);}
  }
 }
 fclose(f);return 0;
}
