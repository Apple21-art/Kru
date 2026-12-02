#define _GNU_SOURCE
#include <stdint.h>
#include <stddef.h>
#include <time.h>
typedef struct {double *p;uint64_t cap,org,m,n;int64_t rs,cs;} view;
typedef int(*native)(const view*,const view*,const view*,void*,size_t,unsigned);
typedef void(*blas)(int,int,int,int64_t,int64_t,int64_t,double,const double*,int64_t,const double*,int64_t,double,double*,int64_t);
static uint64_t now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC_RAW,&t);return (uint64_t)t.tv_sec*1000000000+t.tv_nsec;}
uint64_t batch(native fn,view*c,view*a,view*b,void*w,size_t z,unsigned f,uint64_t reps){uint64_t t=now();for(uint64_t r=0;r<reps;r++)if(fn(c,a,b,w,z,f))return 0;return now()-t;}
uint64_t batch_blas(blas fn,view*c,view*a,view*b,uint64_t reps){uint64_t t=now();for(uint64_t r=0;r<reps;r++)fn(101,111,111,c->m,c->n,a->n,1,a->p,a->rs,b->p,b->rs,0,c->p,c->rs);return now()-t;}
/* Independent compiler baseline: sequential K per output, vectorizable J.
 * Read-only A/B may alias; output is disjoint under the accepted contract. */
int reference(view*c,view*a,view*b,void*w,size_t z,unsigned f){
 double *restrict out=c->p+c->org;const double*ap=a->p+a->org,*bp=b->p+b->org;
 for(uint64_t i=0;i<c->m;i++){
  for(uint64_t j=0;j<c->n;j++)out[i*c->rs+j*c->cs]=0;
  for(uint64_t k=0;k<a->n;k++)for(uint64_t j=0;j<c->n;j++)out[i*c->rs+j*c->cs]+=ap[i*a->rs+k*a->cs]*bp[k*b->rs+j*b->cs];
 }return 0;
}
