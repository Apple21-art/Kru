/* Benchmark ONLY. SciPy LAPACK is a comparator, never a Kru dependency. */
#include "../../include/kru_science160.h"
#include <stdint.h>
#include <limits.h>
extern void scipy_dpotrf_(const char *,const int *,double *,const int *,int *);
static int isfinite64(double x){
    union{double f;uint64_t u;}v={x};
    return (v.u&UINT64_C(0x7ff0000000000000))!=UINT64_C(0x7ff0000000000000);
}
/* Same successful-call checks, workspace copy, output commit and zero-upper
 * convention as Kru. LAPACK is invoked with upper-F/row-major lower storage. */
static int peer_cholesky(const double *a,size_t n,double *out,size_t oc,double *work,size_t wc){
    if(!n||n>INT_MAX||n>(size_t)PTRDIFF_MAX/8/n)return -1;
    size_t nn=n*n;if(oc<nn||wc<nn)return -3;
    const void *p[]={a,out,work};size_t count[]={nn,oc,wc};
    for(unsigned i=0;i<3;i++){
        uintptr_t lo=(uintptr_t)p[i];
        if(count[i]>(size_t)PTRDIFF_MAX/8||!lo||(lo&7)||count[i]*8>UINTPTR_MAX-lo)return -1;
    }
    for(unsigned i=0;i<3;i++)for(unsigned j=0;j<i;j++){
        uintptr_t lo=(uintptr_t)p[i],other=(uintptr_t)p[j];
        if(lo<other+count[j]*8&&other<lo+count[i]*8)return -2;
    }
    for(size_t i=0;i<nn;i++)if(!isfinite64(a[i]))return -4;
    for(size_t i=0;i<n;i++)for(size_t j=0;j<i;j++)if(a[i*n+j]!=a[j*n+i])return -1;
    for(size_t i=0;i<nn;i++)work[i]=a[i];
    int size=(int)n,info;const char upper='U';
    scipy_dpotrf_(&upper,&size,work,&size,&info);
    if(info)return info>0?-5:-1;
    for(size_t i=0;i<n;i++)for(size_t j=i+1;j<n;j++)work[i*n+j]=0;
    for(size_t i=0;i<nn;i++)if(!isfinite64(work[i]))return -6;
    for(size_t i=0;i<nn;i++)out[i]=work[i];
    return 0;
}
int science_bench_cholesky_batch(int peer,const double *a,size_t n,double *out,
                               double *work,size_t repetitions){
    size_t nn=n*n;
    for(size_t i=0;i<repetitions;i++){
        int e=peer?peer_cholesky(a,n,out,nn,work,nn):kru_sci160_cholesky(a,n,out,nn,work,nn);
        if(e)return e;
    }
    return 0;
}
