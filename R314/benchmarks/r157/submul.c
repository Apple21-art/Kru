#define _POSIX_C_SOURCE 200809L
#include <stdint.h>
#include <stdlib.h>
#include <stdio.h>
#include <string.h>
#include <time.h>
typedef uint64_t U;
typedef int (*Fn)(U*,const U*,size_t,U);
extern int kru_submul148_baseline(U*,const U*,size_t,U);
extern int kru_submul157_adx(U*,const U*,size_t,U);
extern U __gmpn_submul_1(U*,const U*,long,U);
static int gmp(U*u,const U*v,size_t n,U q){U c=__gmpn_submul_1(u,v,n,q),x=u[n];u[n]=x-c;return x<c;}
static uint64_t ns(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return (uint64_t)t.tv_sec*1000000000+t.tv_nsec;}
static U next(U*s){*s^=*s<<13;*s^=*s>>7;*s^=*s<<17;return *s;}
static uint64_t batch(Fn f,U*u,U*v,size_t n,U q,size_t reps){uint64_t t=ns();for(size_t k=0;k<reps;k++) f(u,v,n,q);return ns()-t;}
int main(void){size_t sizes[]={1,2,4,8,16,17,31,32,64,128,256,512,1024,4096};Fn f[]={kru_submul148_baseline,kru_submul157_adx,gmp};
 puts("limbs,trial,implementation,reps,wall_ns");
 for(size_t z=0;z<sizeof(sizes)/sizeof(*sizes);z++){size_t n=sizes[z];U s=157+n,q=0xfedcba9876543210ULL;
 U*v=malloc(n*8),*init=malloc((n+1)*8),*ref=malloc((n+1)*8),*u=malloc((n+1)*8);if(!v||!init||!ref||!u)return 2;
 for(size_t i=0;i<n;i++)v[i]=next(&s);for(size_t i=0;i<=n;i++)init[i]=next(&s);
 size_t reps=128;for(;;){memcpy(u,init,(n+1)*8);uint64_t t=batch(f[0],u,v,n,q,reps);if(t>=12000000)break;reps*=2;}
 for(int trial=0;trial<7;trial++){memcpy(ref,init,(n+1)*8);batch(f[0],ref,v,n,q,reps);
 for(int k=0;k<3;k++){int j=(k+trial)%3;memcpy(u,init,(n+1)*8);uint64_t t=batch(f[j],u,v,n,q,reps);if(memcmp(u,ref,(n+1)*8))return 3;printf("%zu,%d,%d,%zu,%llu\n",n,trial,j,reps,(unsigned long long)t);}}
 free(v);free(init);free(ref);free(u);}
 return 0;}
