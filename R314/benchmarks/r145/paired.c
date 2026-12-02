#define _GNU_SOURCE
#define _POSIX_C_SOURCE 200809L
/* Independent R104 bench. GMP is oracle/comparator ONLY, never invoked by Kru.
 * Multiple operand seeds, rotated order, complete results, medians.
 */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <dlfcn.h>
/* Development-only low-level GMP ABI, verified64-bit limbs at runtime. */
typedef unsigned long mp_limb_t;
extern const int __gmp_bits_per_limb;
extern const char *__gmp_version;
extern void __gmpn_mul_n(mp_limb_t*,const mp_limb_t*,const mp_limb_t*,long);
extern void __gmpn_tdiv_qr(mp_limb_t*,mp_limb_t*,long,const mp_limb_t*,long,const mp_limb_t*,long);
#define mpn_mul_n __gmpn_mul_n
#define mpn_tdiv_qr __gmpn_tdiv_qr
#define SEEDS 5
#define TRIALS 5
static FILE *raw;
static int mul_only;
static void (*gmp_mul_ptr)(uint64_t*,const uint64_t*,const uint64_t*,long);
static void (*gmp_div_ptr)(uint64_t*,uint64_t*,long,const uint64_t*,long,const uint64_t*,long);
static uint64_t randstate=0x1d5e4adc157c4fa3ULL;
static uint64_t rnd(void){randstate^=randstate<<13;randstate^=randstate>>7;randstate^=randstate<<17;return randstate;}
static uint64_t now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC_RAW,&t);return t.tv_sec*UINT64_C(1000000000)+t.tv_nsec;}
static int cmp_ns(const void*a,const void*b){double x=*(const double*)a,y=*(const double*)b;return (x>y)-(x<y);}
typedef int(*Mul)(const uint64_t*,const uint64_t*,uint64_t*,size_t,uint64_t*,size_t);
typedef size_t(*Mscratch)(size_t);
typedef int(*Div)(const uint64_t*,size_t,const uint64_t*,size_t,uint64_t*,size_t,uint64_t*,size_t,uint64_t*,size_t);
typedef size_t(*Dscratch)(size_t,size_t);
typedef struct{void*h;Mul mul;Mscratch ms;Div div;Dscratch ds;} Lib;
static Lib openlib(const char*path){
 Lib v={0};v.h=dlopen(path,RTLD_NOW|RTLD_LOCAL);
 if(!v.h){fprintf(stderr,"dlopen: %s\n",dlerror());exit(2);}
 v.mul=(Mul)dlsym(v.h,"kru_mp52_mul");v.ms=(Mscratch)dlsym(v.h,"kru_mp52_scratch_limbs");
 v.div=(Div)dlsym(v.h,"kru_big53_udivrem_compact");v.ds=(Dscratch)dlsym(v.h,"kru_big53_fast_div_scratch_limbs");
 if(!v.mul||!v.ms||(!mul_only&&(!v.div||!v.ds))){fprintf(stderr,"missing symbols\n");exit(3);}return v;
}
static void measure_mul(Lib *libs,size_t n){
 double data[3][SEEDS*TRIALS];int count[3]={0,0,0};
 for(int seed=0;seed<SEEDS;seed++){
  uint64_t *a=calloc(n,8),*b=calloc(n,8),*g=calloc(2*n,8);
  uint64_t *out[2],*scratch[2];size_t need[2];
  for(size_t i=0;i<n;i++){a[i]=rnd();b[i]=rnd();}
  a[n-1]|=UINT64_C(1)<<63;b[n-1]|=UINT64_C(1)<<63;
  mpn_mul_n(g,a,b,n);
  for(int k=0;k<2;k++){
   need[k]=libs[k].ms(n);out[k]=calloc(2*n,8);scratch[k]=calloc(need[k]+1,8);
   if(!out[k]||!scratch[k])exit(4);
  }
  for(int trial=0;trial<TRIALS;trial++){int rotation=rand()%3,direction=(rand()&1)?1:2;for(int z=0;z<3;z++){
   int k=(rotation+direction*z)%3;size_t batch=n<64?65536:n<512?128:n<4096?8:1;uint64_t t0=now();int rc=0;
   for(size_t rep=0;rep<batch;rep++){
    if(k==2)gmp_mul_ptr(g,a,b,n);
    else rc|=libs[k].mul(a,b,out[k],n,scratch[k],need[k]);
   }
   uint64_t raw_elapsed=now()-t0;double elapsed=(double)raw_elapsed/(double)batch;
   if(rc||(k<2 && memcmp(g,out[k],n*16))){fprintf(stderr,"MUL FAILED n=%zu k=%d\n",n,k);exit(5);}
   data[k][count[k]++]=elapsed;
   fprintf(raw,"%s,%zu,%zu,%d,%d,%d,%llu,%zu,%.6f\n", "multiply",n,n,seed,trial,k,(unsigned long long)raw_elapsed,batch,elapsed);
  }}
  free(a);free(b);free(g);for(int k=0;k<2;k++){free(out[k]);free(scratch[k]);}
 }
 for(int k=0;k<3;k++)qsort(data[k],count[k],sizeof(double),cmp_ns);
 double a=data[0][count[0]/2],b=data[1][count[1]/2],g=data[2][count[2]/2];
 printf("multiply,%zu,%zu,%.0f,%.0f,%.0f,%.4f,%.4f,%d\n",n,n,a,b,g,b/a,b/g,SEEDS*TRIALS);fflush(stdout);
}
static void measure_div(Lib *libs,size_t bn){
 size_t an=bn*2,qn=bn+1;
 double data[3][SEEDS*TRIALS];int count[3]={0,0,0};
 for(int seed=0;seed<SEEDS;seed++){
  uint64_t *a=calloc(an,8),*b=calloc(bn,8),*gq=calloc(qn,8),*gr=calloc(bn,8);
  uint64_t *q[2],*r[2],*scratch[2];size_t need[2];
  for(size_t i=0;i<an;i++)a[i]=rnd();
  for(size_t i=0;i<bn;i++)b[i]=rnd();
  a[an-1]|=UINT64_C(1)<<63;b[bn-1]|=UINT64_C(1)<<63;
  mpn_tdiv_qr(gq,gr,0,a,an,b,bn);
  for(int k=0;k<2;k++){
   need[k]=an+bn+1;size_t fast=libs[k].ds(an,bn);
   if(need[k]<fast)need[k]=fast;
   q[k]=calloc(qn,8);r[k]=calloc(bn,8);scratch[k]=calloc(need[k]+1,8);
   if(!q[k]||!r[k]||!scratch[k])exit(4);
  }
  for(int trial=0;trial<TRIALS;trial++){int rotation=rand()%3,direction=(rand()&1)?1:2;for(int z=0;z<3;z++){
   int k=(rotation+direction*z)%3;uint64_t t0=now();int rc=0;
   if(k==2)gmp_div_ptr(gq,gr,0,a,an,b,bn);
   else rc=libs[k].div(a,an,b,bn,q[k],qn,r[k],bn,scratch[k],need[k]);
   uint64_t elapsed=now()-t0;
   if(rc||(k<2 && (memcmp(gq,q[k],8*qn)||memcmp(gr,r[k],8*bn)))){
    fprintf(stderr,"DIV FAILED n=%zu k=%d rc=%d\n",bn,k,rc);exit(6);
   }
   data[k][count[k]++]=elapsed;
   fprintf(raw,"%s,%zu,%zu,%d,%d,%d,%llu,%d,%.6f\n", "divide_dense_2n_n",an,bn,seed,trial,k,(unsigned long long)elapsed,1,(double)elapsed);
  }}
  free(a);free(b);free(gq);free(gr);
  for(int k=0;k<2;k++){free(q[k]);free(r[k]);free(scratch[k]);}
 }
 for(int k=0;k<3;k++)qsort(data[k],count[k],sizeof(double),cmp_ns);
 double a=data[0][count[0]/2],b=data[1][count[1]/2],g=data[2][count[2]/2];
 printf("divide_dense_2n_n,%zu,%zu,%.0f,%.0f,%.0f,%.4f,%.4f,%d\n",2*bn,bn,a,b,g,b/a,b/g,SEEDS*TRIALS);fflush(stdout);
}
int main(int argc,char**argv){
 if(sizeof(mp_limb_t)!=8 || __gmp_bits_per_limb!=64)return 10;
 fprintf(stderr,"GMP version %s;64-bit limbs\n",__gmp_version);
 if(argc!=4&&argc!=5)return fprintf(stderr,"usage: %s baseline.so candidate.so raw.csv [--mul-only]\n",argv[0]),2;
 if(argc==5){if(strcmp(argv[4],"--mul-only"))return 12;mul_only=1;}
 gmp_mul_ptr=dlsym(RTLD_DEFAULT,"__gmpn_mul_n");
 gmp_div_ptr=dlsym(RTLD_DEFAULT,"__gmpn_tdiv_qr");
 if(!gmp_mul_ptr||!gmp_div_ptr)return 13;
 srand(145);
 raw=fopen(argv[3],"w");if(!raw)return 11;
 fputs("operation,dividend_limbs,divisor_limbs,seed,trial,bank,total_ns,batch,ns\n",raw);
 Lib libs[2]={openlib(argv[1]),openlib(argv[2])};
 puts("operation,dividend_limbs,divisor_limbs,baseline_ns,candidate_ns,gmp_ns,candidate_over_baseline,candidate_over_gmp,trials");
#ifdef KRU145_HELD_OUT
 const size_t mn[]={514,778,1025,4097,8193,16385,32768,65535,65536};
#elif defined(KRU_REF_SUBSET)
 const size_t mn[]={64,256,1024,8192};
#else
 const size_t mn[]={1,2,3,4,7,8,15,16,17,31,32,33,63,64,65,127,128,129,255,256,257,511,512,513,1024,2048,4096,8191,8192,8209,10001,12001,16384};
#endif
 for(size_t i=0;i<sizeof(mn)/sizeof(mn[0]);i++)measure_mul(libs,mn[i]);
 const size_t dn[]={64,128,256,512,1024,2048,4096,8192,16384};
 if(!mul_only)for(size_t i=0;i<sizeof(dn)/sizeof(dn[0]);i++)measure_div(libs,dn[i]);
 fclose(raw);
 return 0;
}
