/* Native benchmark harness only. FFTW and libc are developer dependencies. */
#define _GNU_SOURCE
#include "../../include/kru_science160.h"
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

/* The FFTW 3 ABI used below is also available on hosts with only the runtime .so. */
typedef double fftw_complex[2];
typedef struct fftw_plan_s *fftw_plan;
extern const char fftw_version[];
extern void *fftw_malloc(size_t bytes);
extern void fftw_free(void *buffer);
extern fftw_plan fftw_plan_dft_r2c_1d(int n, double *input, fftw_complex *output, unsigned flags);
extern fftw_plan fftw_plan_dft_c2r_1d(int n, fftw_complex *input, double *output, unsigned flags);
extern void fftw_execute(const fftw_plan plan);
extern void fftw_destroy_plan(fftw_plan plan);
#define FFTW_ESTIMATE (1U << 6)

int r166_convolve(const double *,size_t,const double *,size_t,double *,size_t,double *,size_t);
int r166_fft_twiddles(size_t,double *,size_t);
int r166_fft(double *,size_t,const double *,size_t,int,double *,size_t);

struct Shape {
    size_t an,bn,n,out_count,plan_count,plan_work_count,work_count;
    double *a,*b,*out,*ref,*plan,*plan_work,*work;
    double *direct_work,*complex_t,*complex_b,*complex_a,*complex_work;
    double *fftw_time;
    fftw_complex *fftw_freq,*fftw_kernel;
    fftw_plan forward,inverse;
};

enum Method {
    R167_APPLY,R166_DIRECT,R166_COMPLEX,FFTW_APPLY,R167_AA,
    R167_PLAN,R166_PLAN,FFTW_PLAN,COUNT
};

static const char *names[COUNT]={
    "r167_apply","r166_direct","r166_complex_apply","fftw_apply","r167_apply_aa",
    "r167_plan","r166_complex_plan","fftw_plan_and_destroy"
};

static void die(const char *what){
    fprintf(stderr,"signal benchmark: %s\n",what);
    exit(1);
}

static void checked(int status,const char *what){
    if(status){
        fprintf(stderr,"signal benchmark: %s returned %d\n",what,status);
        exit(1);
    }
}

static double *allocate(size_t count){
    double *data=calloc(count,sizeof(double));
    if(!data)die("allocation failed");
    return data;
}

static void fill(double *data,size_t count,uint64_t *seed){
    for(size_t i=0;i<count;i++){
        *seed^=*seed>>12;
        *seed^=*seed<<25;
        *seed^=*seed>>27;
        uint64_t sample=*seed*UINT64_C(2685821657736338717);
        data[i]=(double)(sample>>11)*0x1.0p-52-1.0;
    }
}

static void padded_complex(double *out,const double *input,size_t count,size_t n){
    for(size_t i=0;i<count;i++){
        out[2*i]=input[i];
        out[2*i+1]=0;
    }
    memset(out+2*count,0,2*(n-count)*sizeof(double));
}

static void complex_plan(struct Shape *s){
    checked(r166_fft_twiddles(s->n,s->complex_t,s->n),"R166 complex roots");
    padded_complex(s->complex_b,s->b,s->bn,s->n);
    checked(r166_fft(s->complex_b,s->n,s->complex_t,s->n,0,s->complex_work,2*s->n),"R166 complex kernel");
}

static void complex_apply(struct Shape *s){
    padded_complex(s->complex_a,s->a,s->an,s->n);
    checked(r166_fft(s->complex_a,s->n,s->complex_t,s->n,0,s->complex_work,2*s->n),"R166 complex forward");
    for(size_t i=0;i<2*s->n;i+=2){
        double ar=s->complex_a[i],ai=s->complex_a[i+1];
        double br=s->complex_b[i],bi=s->complex_b[i+1];
        s->complex_a[i]=ar*br-ai*bi;
        s->complex_a[i+1]=ar*bi+ai*br;
    }
    checked(r166_fft(s->complex_a,s->n,s->complex_t,s->n,1,s->complex_work,2*s->n),"R166 complex inverse");
    for(size_t i=0;i<s->out_count;i++)s->out[i]=s->complex_a[2*i];
}

static void fftw_prepare(struct Shape *s,fftw_plan *forward,fftw_plan *inverse){
    *forward=fftw_plan_dft_r2c_1d((int)s->n,s->fftw_time,s->fftw_freq,FFTW_ESTIMATE);
    *inverse=fftw_plan_dft_c2r_1d((int)s->n,s->fftw_freq,s->fftw_time,FFTW_ESTIMATE);
    if(!*forward||!*inverse)die("FFTW could not make a plan");
    memcpy(s->fftw_time,s->b,s->bn*sizeof(double));
    memset(s->fftw_time+s->bn,0,(s->n-s->bn)*sizeof(double));
    fftw_execute(*forward);
    memcpy(s->fftw_kernel,s->fftw_freq,(s->n/2+1)*sizeof(fftw_complex));
}

static void fftw_apply(struct Shape *s){
    for(size_t i=0;i<s->an;i++)if(!isfinite(s->a[i]))die("FFTW nonfinite input");
    memcpy(s->fftw_time,s->a,s->an*sizeof(double));
    memset(s->fftw_time+s->an,0,(s->n-s->an)*sizeof(double));
    fftw_execute(s->forward);
    for(size_t i=0;i<=s->n/2;i++){
        double ar=s->fftw_freq[i][0],ai=s->fftw_freq[i][1];
        double br=s->fftw_kernel[i][0],bi=s->fftw_kernel[i][1];
        s->fftw_freq[i][0]=ar*br-ai*bi;
        s->fftw_freq[i][1]=ar*bi+ai*br;
    }
    fftw_execute(s->inverse);
    const double scale=1.0/(double)s->n;
    for(size_t i=0;i<s->n;i++){
        s->fftw_time[i]*=scale;
        if(!isfinite(s->fftw_time[i]))die("FFTW nonfinite output");
    }
    memcpy(s->out,s->fftw_time,s->out_count*sizeof(double));
}

static void call(struct Shape *s,enum Method method){
    switch(method){
    case R167_APPLY:
    case R167_AA:
        checked(kru_sci160_convolve_fft(s->a,s->an,s->plan,s->plan_count,s->out,s->out_count,
                                      s->work,s->work_count),"R167 apply");
        break;
    case R166_DIRECT:
        checked(r166_convolve(s->a,s->an,s->b,s->bn,s->out,s->out_count,s->direct_work,s->out_count),"R166 direct");
        break;
    case R166_COMPLEX:
        complex_apply(s);
        break;
    case FFTW_APPLY:
        fftw_apply(s);
        break;
    case R167_PLAN:
        checked(kru_sci160_convolve_fft_plan(s->b,s->bn,s->an,s->plan,s->plan_count,
                                           s->plan_work,s->plan_work_count),"R167 plan");
        break;
    case R166_PLAN:
        complex_plan(s);
        break;
    case FFTW_PLAN: {
        fftw_plan forward,inverse;
        fftw_prepare(s,&forward,&inverse);
        fftw_destroy_plan(inverse);
        fftw_destroy_plan(forward);
        break;
    }
    default:
        die("unknown method");
    }
}

static uint64_t now(void){
    struct timespec ts;
    if(clock_gettime(CLOCK_MONOTONIC_RAW,&ts))die("monotonic clock unavailable");
    return (uint64_t)ts.tv_sec*UINT64_C(1000000000)+(uint64_t)ts.tv_nsec;
}

static uint64_t elapsed(struct Shape *s,enum Method method,size_t reps){
    uint64_t start=now();
    for(size_t i=0;i<reps;i++)call(s,method);
    return now()-start;
}

static size_t calibrate(struct Shape *s,enum Method method){
    const uint64_t target=7000000;
    size_t reps=1;
    for(;;){
        uint64_t duration=elapsed(s,method,reps);
        if(duration>=target)return reps;
        size_t next=(size_t)(reps*target/(duration?duration:1));
        if(next>8*reps)next=8*reps;
        reps=next>reps?next:reps+1;
    }
}

static struct Shape init(size_t an,size_t bn,uint64_t seed){
    struct Shape s={.an=an,.bn=bn,.out_count=an+bn-1};
    checked(kru_sci160_convolve_fft_sizes(an,bn,&s.plan_count,&s.plan_work_count,&s.work_count),"R167 sizes");
    s.n=s.work_count;
    s.a=allocate(an);
    s.b=allocate(bn);
    s.out=allocate(s.out_count);
    s.ref=allocate(s.out_count);
    s.plan=allocate(s.plan_count);
    s.plan_work=allocate(s.plan_work_count);
    s.work=allocate(s.work_count);
    s.direct_work=allocate(s.out_count);
    s.complex_t=allocate(s.n);
    s.complex_b=allocate(2*s.n);
    s.complex_a=allocate(2*s.n);
    s.complex_work=allocate(2*s.n);
    s.fftw_time=fftw_malloc(s.n*sizeof(double));
    s.fftw_freq=fftw_malloc((s.n/2+1)*sizeof(fftw_complex));
    s.fftw_kernel=fftw_malloc((s.n/2+1)*sizeof(fftw_complex));
    if(!s.fftw_time||!s.fftw_freq||!s.fftw_kernel)die("FFTW allocation failed");
    fill(s.a,an,&seed);
    fill(s.b,bn,&seed);
    call(&s,R167_PLAN);
    call(&s,R166_PLAN);
    fftw_prepare(&s,&s.forward,&s.inverse);
    call(&s,R166_DIRECT);
    memcpy(s.ref,s.out,s.out_count*sizeof(double));
    return s;
}

static void destroy(struct Shape *s){
    fftw_destroy_plan(s->inverse);
    fftw_destroy_plan(s->forward);
    fftw_free(s->fftw_kernel);
    fftw_free(s->fftw_freq);
    fftw_free(s->fftw_time);
    free(s->complex_work);
    free(s->complex_a);
    free(s->complex_b);
    free(s->complex_t);
    free(s->direct_work);
    free(s->work);
    free(s->plan_work);
    free(s->plan);
    free(s->ref);
    free(s->out);
    free(s->b);
    free(s->a);
}

static void validate(struct Shape *s,enum Method method,uint64_t seed){
    call(s,method);
    double err=0,scale=0;
    for(size_t i=0;i<s->out_count;i++){
        double delta=fabs(s->out[i]-s->ref[i]);
        double reference=fabs(s->ref[i]);
        if(delta>err)err=delta;
        if(reference>scale)scale=reference;
    }
    if(scale==0||err>2e-13*scale)die("full convolution disagrees with compensated direct baseline");
    printf("{\"kind\":\"accuracy\",\"an\":%zu,\"bn\":%zu,\"n\":%zu,\"seed\":%llu,\"method\":\"%s\",\"max_scaled_error\":%.12g}\n",
           s->an,s->bn,s->n,(unsigned long long)seed,names[method],err/scale);
}

int main(void){
    static const size_t shapes[][2]={{16,16},{64,64},{256,256},{1024,1024},{4096,4096},
                                     {4096,64},{16384,17},{8192,513},{1500,901}};
    static const uint64_t seeds[]={16701,16702,16703};
    printf("{\"kind\":\"peer\",\"fftw_version\":\"%s\"}\n",fftw_version);
    for(size_t i=0;i<sizeof(shapes)/sizeof(shapes[0]);i++){
        for(size_t j=0;j<sizeof(seeds)/sizeof(seeds[0]);j++){
            struct Shape s=init(shapes[i][0],shapes[i][1],seeds[j]);
            validate(&s,R167_APPLY,seeds[j]);
            validate(&s,R166_COMPLEX,seeds[j]);
            validate(&s,FFTW_APPLY,seeds[j]);
            size_t reps[COUNT];
            for(enum Method m=0;m<COUNT;m++)reps[m]=calibrate(&s,m);
            for(size_t trial=0;trial<3;trial++){
                for(size_t k=0;k<COUNT;k++){
                    enum Method m=(enum Method)((i+j+trial+((trial&1)?COUNT-1-k:k))%COUNT);
                    uint64_t ns=elapsed(&s,m,reps[m]);
                    printf("{\"kind\":\"timing\",\"an\":%zu,\"bn\":%zu,\"n\":%zu,\"seed\":%llu,\"trial\":%zu,\"order\":%zu,\"method\":\"%s\",\"repetitions\":%zu,\"elapsed_ns\":%llu}\n",
                           s.an,s.bn,s.n,(unsigned long long)seeds[j],trial,k,names[m],reps[m],(unsigned long long)ns);
                }
            }
            destroy(&s);
        }
    }
    return 0;
}
