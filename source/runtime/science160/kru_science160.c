/* Maintained first-party R160 developer originator. Frozen native assembly is
 * the distributable ledger; ordinary object reconstruction needs no C driver.
 */
#include "../../include/kru_science160.h"
#include <emmintrin.h>
#include <stdint.h>
#include <limits.h>

#define OK 0
#define BAD -1
#define ALIAS -2
#define CAP -3
#define NONFINITE -4
#define SINGULAR -5
#define RANGE -6
#define COUNT_LIMIT UINT64_C(9007199254740992)
typedef struct {const void *p; size_t n; unsigned write;} Span;
#define R(p,n) {p,n,0}
#define W(p,n) {p,n,1}
static int spans(const Span *s,size_t n){
    for(size_t i=0;i<n;i++){
        uintptr_t a=(uintptr_t)s[i].p;
        if(s[i].n>(size_t)PTRDIFF_MAX/8 ||
           (s[i].n && (!a || (a&7))) || s[i].n*8>UINTPTR_MAX-a)return BAD;
    }
    for(size_t i=0;i<n;i++)for(size_t j=0;j<i;j++){
        uintptr_t a=(uintptr_t)s[i].p,b=(uintptr_t)s[j].p;
        if((s[i].write||s[j].write) && s[i].n && s[j].n &&
           a<b+s[j].n*8 && b<a+s[i].n*8)return ALIAS;
    }
    return OK;
}
static int mulsize(size_t a,size_t b,size_t *z){
    if(!a||!b||a>(size_t)PTRDIFF_MAX/8/b)return 0;
    *z=a*b;return 1;
}
static int finite(double x){
    union{double f;uint64_t u;}v={x};
    return (v.u&UINT64_C(0x7ff0000000000000))!=UINT64_C(0x7ff0000000000000);
}
static double absv(double x){return x<0?-x:x;}
static double root(double x){double z;__asm__("sqrtsd %1,%0":"=x"(z):"x"(x));return z;}
static int allfinite(const double *x,size_t n){
    for(size_t i=0;i<n;i++)if(!finite(x[i]))return 0;
    return 1;
}
static void copy(double *d,const double *s,size_t n){for(size_t i=0;i<n;i++)d[i]=s[i];}
static void add(double x,double *s,double *c){
    double t=*s+x;
    if(absv(*s)>=absv(x))*c+=(*s-t)+x;
    else *c+=(x-t)+*s;
    *s=t;
}
static double dot(const double *a,const double *b,size_t n,size_t stride){
    double s=0,c=0;
    for(size_t i=0;i<n;i++)add(a[i]*b[i*stride],&s,&c);
    return s+c;
}
static int commit(double *out,const double *work,size_t n){
    if(!allfinite(work,n))return RANGE;
    copy(out,work,n);return OK;
}
static int vecwork(const double *a,size_t an,const double *b,size_t bn,
                   double *out,size_t oc,size_t need,double *w,size_t wc){
    if(oc<need||wc<need)return CAP;
    Span s[]={R(a,an),R(b,bn),W(out,oc),W(w,wc)};
    int e=spans(s,4);if(e)return e;
    if(!allfinite(a,an)||!allfinite(b,bn))return NONFINITE;
    return OK;
}

int kru_sci160_lu(const double *a,size_t n,double *lu,size_t lc,
                 size_t *piv,size_t pc,double *w,size_t wc){
    size_t nn;if(!mulsize(n,n,&nn)||nn>(size_t)PTRDIFF_MAX/8-n)return BAD;
    if(lc<nn||pc<n||wc<nn+n)return CAP;
    Span s[]={R(a,nn),W(lu,lc),W(piv,pc),W(w,wc)};
    int e=spans(s,4);if(e)return e;
    if(!allfinite(a,nn))return NONFINITE;
    copy(w,a,nn);
    for(size_t k=0;k<n;k++){
        size_t p=k;
        for(size_t i=k+1;i<n;i++)if(absv(w[i*n+k])>absv(w[p*n+k]))p=i;
        if(!finite(w[p*n+k]))return RANGE;
        if(w[p*n+k]==0)return SINGULAR;
        w[nn+k]=(double)p;
        if(p!=k)for(size_t j=0;j<n;j++){
            double t=w[k*n+j];w[k*n+j]=w[p*n+j];w[p*n+j]=t;
        }
        for(size_t i=k+1;i<n;i++){
            double v=w[i*n+k]/w[k*n+k];
            if(!finite(v))return RANGE;
            w[i*n+k]=v;
            for(size_t j=k+1;j<n;j++)w[i*n+j]-=v*w[k*n+j];
        }
    }
    if(!allfinite(w,nn))return RANGE;
    copy(lu,w,nn);for(size_t i=0;i<n;i++)piv[i]=(size_t)w[nn+i];
    return OK;
}

/* In-place private triangular substitution; validated callers own work. */
static int triangular(const double *a,size_t n,int upper,int trans,int unit,double *w){
    int forward=(upper==trans);
    for(size_t step=0;step<n;step++){
        size_t i=forward?step:n-1-step;
        double v=w[i];
        if(forward)for(size_t j=0;j<i;j++)v-=(trans?a[j*n+i]:a[i*n+j])*w[j];
        else for(size_t j=i+1;j<n;j++)v-=(trans?a[j*n+i]:a[i*n+j])*w[j];
        if(!unit)v/=a[i*n+i];
        if(!finite(v))return RANGE;
        w[i]=v;
    }
    return OK;
}
int kru_sci160_lu_solve(const double *lu,const size_t *piv,size_t n,
                       const double *b,double *x,size_t xc,double *w,size_t wc){
    size_t nn;if(!mulsize(n,n,&nn))return BAD;
    if(xc<n||wc<n)return CAP;
    Span s[]={R(lu,nn),R(piv,n),R(b,n),W(x,xc),W(w,wc)};
    int e=spans(s,5);if(e)return e;
    if(!allfinite(lu,nn)||!allfinite(b,n))return NONFINITE;
    for(size_t i=0;i<n;i++){
        if(piv[i]<i||piv[i]>=n)return BAD;
        if(lu[i*n+i]==0)return SINGULAR;
    }
    copy(w,b,n);
    for(size_t i=0;i<n;i++){double t=w[i];w[i]=w[piv[i]];w[piv[i]]=t;}
    e=triangular(lu,n,0,0,1,w);if(e)return e;
    e=triangular(lu,n,1,0,0,w);if(e)return e;
    return commit(x,w,n);
}
int kru_sci160_cholesky(const double *a,size_t n,double *l,size_t lc,double *w,size_t wc){
    size_t nn;if(!mulsize(n,n,&nn))return BAD;
    int e=vecwork(a,nn,0,0,l,lc,nn,w,wc);if(e)return e;
    for(size_t i=0;i<n;i++)for(size_t j=0;j<i;j++)if(a[i*n+j]!=a[j*n+i])return BAD;
    for(size_t i=0;i<n;i++){
        for(size_t j=0;j<=i;j++){
            double v=a[i*n+j];
            for(size_t k=0;k<j;k++)v-=w[i*n+k]*w[j*n+k];
            if(!finite(v))return RANGE;
            if(i==j){if(v<=0)return SINGULAR;v=root(v);}
            else v/=w[j*n+j];
            if(!finite(v))return RANGE;
            w[i*n+j]=v;
        }
        for(size_t j=i+1;j<n;j++)w[i*n+j]=0;
    }
    return commit(l,w,nn);
}
int kru_sci160_cholesky_solve(const double *l,size_t n,const double *b,
                             double *x,size_t xc,double *w,size_t wc){
    size_t nn;if(!mulsize(n,n,&nn))return BAD;
    int e=vecwork(l,nn,b,n,x,xc,n,w,wc);if(e)return e;
    for(size_t i=0;i<n;i++)if(l[i*n+i]<=0)return SINGULAR;
    copy(w,b,n);
    e=triangular(l,n,0,0,0,w);if(e)return e;
    e=triangular(l,n,0,1,0,w);if(e)return e;
    return commit(x,w,n);
}
int kru_sci160_triangular_solve(const double *a,size_t n,const double *b,
                               int upper,int trans,int unit,double *x,size_t xc,double *w,size_t wc){
    size_t nn;
    if(!mulsize(n,n,&nn)||(unsigned)upper>1||(unsigned)trans>1||(unsigned)unit>1)return BAD;
    int e=vecwork(a,nn,b,n,x,xc,n,w,wc);if(e)return e;
    if(!unit)for(size_t i=0;i<n;i++)if(a[i*n+i]==0)return SINGULAR;
    copy(w,b,n);e=triangular(a,n,upper,trans,unit,w);if(e)return e;
    return commit(x,w,n);
}
int kru_sci160_tridiagonal_solve(const double *dl,const double *d,const double *du,
                                size_t n,const double *b,double *x,size_t xc,double *w,size_t wc){
    size_t twice;if(!mulsize(n,2,&twice))return BAD;
    if(xc<n||wc<twice)return CAP;
    Span s[]={R(dl,n-1),R(d,n),R(du,n-1),R(b,n),W(x,xc),W(w,wc)};
    int e=spans(s,6);if(e)return e;
    if(!allfinite(dl,n-1)||!allfinite(d,n)||!allfinite(du,n-1)||!allfinite(b,n))return NONFINITE;
    double den=d[0];if(den==0)return SINGULAR;
    for(size_t i=0;i<n;i++){
        if(i)den=d[i]-dl[i-1]*w[i-1];
        if(!finite(den))return RANGE;
        if(den==0)return SINGULAR;
        w[i]=i+1<n?du[i]/den:0;
        w[n+i]=(b[i]-(i?dl[i-1]*w[n+i-1]:0))/den;
        if(!finite(w[i])||!finite(w[n+i]))return RANGE;
    }
    for(size_t i=n-1;i--;)w[n+i]-=w[i]*w[n+i+1];
    return commit(x,w+n,n);
}

static int csr(const size_t *rp,const size_t *ci,const double *v,size_t rows,size_t cols,
               size_t nz,const double *x,double *y,size_t yc,double *w,size_t wc,int trans){
    if(!rows||!cols||rows>=(size_t)PTRDIFF_MAX/8||cols>(size_t)PTRDIFF_MAX/16)return BAD;
    size_t need=trans?cols:rows,workneed=trans?2*cols:rows;
    if(yc<need||wc<workneed)return CAP;
    Span s[]={R(rp,rows+1),R(ci,nz),R(v,nz),R(x,trans?rows:cols),W(y,yc),W(w,wc)};
    int e=spans(s,6);if(e)return e;
    if(rp[0]!=0||rp[rows]!=nz)return BAD;
    for(size_t i=0;i<rows;i++)if(rp[i]>rp[i+1]||rp[i+1]>nz)return BAD;
    for(size_t i=0;i<nz;i++)if(ci[i]>=cols)return BAD;
    if(!allfinite(v,nz)||!allfinite(x,trans?rows:cols))return NONFINITE;
    if(trans){
        for(size_t j=0;j<2*cols;j++)w[j]=0;
        for(size_t i=0;i<rows;i++)for(size_t k=rp[i];k<rp[i+1];k++)add(v[k]*x[i],w+ci[k],w+cols+ci[k]);
        for(size_t j=0;j<cols;j++)w[j]+=w[cols+j];
    }else{
        for(size_t i=0;i<rows;i++){
            double sum=0,c=0;
            for(size_t k=rp[i];k<rp[i+1];k++)add(v[k]*x[ci[k]],&sum,&c);
            w[i]=sum+c;
        }
    }
    return commit(y,w,need);
}
int kru_sci160_csr_matvec(const size_t *rp,const size_t *ci,const double *v,size_t r,size_t c,
                         size_t nz,const double *x,double *y,size_t yc,double *w,size_t wc){
    return csr(rp,ci,v,r,c,nz,x,y,yc,w,wc,0);
}
int kru_sci160_csr_tmatvec(const size_t *rp,const size_t *ci,const double *v,size_t r,size_t c,
                          size_t nz,const double *x,double *y,size_t yc,double *w,size_t wc){
    return csr(rp,ci,v,r,c,nz,x,y,yc,w,wc,1);
}

static int fftsize(size_t n){return n && !(n&(n-1)) && n<=(size_t)PTRDIFF_MAX/16;}
/* Taylor polynomials on [0,pi/2], truncated after x^21 and x^20 respectively.
 * Reflection avoids phase-recurrence error. No external tables or libm. */
static void sincos_half(double x,double *s,double *c){
    double z=x*x;
    *s=x*(1+z*(-1.0/6+z*(1.0/120+z*(-1.0/5040+z*(1.0/362880+
        z*(-1.0/39916800+z*(1.0/6227020800+z*(-1.0/1307674368000+
        z*(1.0/355687428096000+z*(-1.0/121645100408832000+z/51090942171709440000.0))))))))));
    *c=1+z*(-1.0/2+z*(1.0/24+z*(-1.0/720+z*(1.0/40320+
        z*(-1.0/3628800+z*(1.0/479001600+z*(-1.0/87178291200+
        z*(1.0/20922789888000+z*(-1.0/6402373705728000+z/2432902008176640000.0)))))))));
}
int kru_sci160_fft_twiddles(size_t n,double *t,size_t tc){
    if(!fftsize(n))return BAD;
    size_t need=n==1?0:n;if(tc<need)return CAP;
    Span sp[]={W(t,tc)};int e=spans(sp,1);if(e)return e;
    const double pi=3.14159265358979323846264338327950288;
    for(size_t k=0;k<n/2;k++){
        double x=(2*pi)*((double)k/(double)n),s,c;
        int reflect=k>n/4;
        if(reflect)x=pi-x;
        sincos_half(x,&s,&c);
        t[2*k]=reflect?-c:c;t[2*k+1]=-s;
    }
    return OK;
}
int kru_sci160_fft(double *data,size_t n,const double *t,size_t tc,int inv,double *w,size_t wc){
    if(!fftsize(n)||(unsigned)inv>1)return BAD;
    size_t need=2*n,tn=n==1?0:n;
    if(tc<tn||wc<need)return CAP;
    Span sp[]={W(data,need),R(t,tc),W(w,wc)};int e=spans(sp,3);if(e)return e;
    if(!allfinite(data,need)||!allfinite(t,tn))return NONFINITE;
    copy(w,data,need);
    for(size_t i=1,j=0;i<n;i++){
        size_t bit=n>>1;for(;j&bit;bit>>=1)j^=bit;j^=bit;
        if(i<j){double r=w[2*i],im=w[2*i+1];w[2*i]=w[2*j];w[2*i+1]=w[2*j+1];w[2*j]=r;w[2*j+1]=im;}
    }
    for(size_t len=2;len<=n;len*=2){
        size_t half=len/2,step=n/len;
        for(size_t base=0;base<n;base+=len)for(size_t j=0;j<half;j++){
            size_t a=2*(base+j),b=2*(base+j+half),k=2*j*step;
            double tr=t[k],ti=inv?-t[k+1]:t[k+1];
            double vr=w[b]*tr-w[b+1]*ti,vi=w[b]*ti+w[b+1]*tr;
            double ur=w[a],ui=w[a+1];
            w[a]=ur+vr;w[a+1]=ui+vi;w[b]=ur-vr;w[b+1]=ui-vi;
        }
        if(len==n)break;
    }
    if(inv)for(size_t i=0;i<need;i++)w[i]/=(double)n;
    return commit(data,w,need);
}
int kru_sci160_convolve(const double *a,size_t an,const double *b,size_t bn,
                       double *out,size_t oc,double *w,size_t wc){
    if(!an||!bn||an>(size_t)PTRDIFF_MAX/8||bn>(size_t)PTRDIFF_MAX/8-an+1)return BAD;
    size_t need=an+bn-1;
    int e=vecwork(a,an,b,bn,out,oc,need,w,wc);if(e)return e;
    for(size_t k=0;k<need;k++){
        double s=0,c=0;size_t start=k>=bn?k-bn+1:0,end=k<an?k:an-1;
        for(size_t i=start;i<=end;i++)add(a[i]*b[k-i],&s,&c);
        w[k]=s+c;
    }
    return commit(out,w,need);
}

/* The packed real FFT pairs adjacent samples as one complex value. Forward
 * DIF and inverse DIT keep both spectra in bit-reversed order, eliminating
 * separate permutation passes. The plan stores N roots and N filter doubles. */
enum { FFT_PLAN_HEADER=4 };
#define FFT_PLAN_MAGIC UINT64_C(0x4b52553136374631)

static size_t convolve_fft_size(size_t an,size_t bn){
    const size_t max_n=((size_t)PTRDIFF_MAX/8-FFT_PLAN_HEADER)/2;
    if(!an || !bn || an>max_n || bn>max_n-an+1)return 0;
    size_t need=an+bn-1,n=1;
    while(n<need)n*=2;
    return n<=max_n?n:0;
}

int kru_sci160_convolve_fft_sizes(size_t an,size_t bn,size_t *pc,size_t *wc,size_t *ec){
    size_t n=convolve_fft_size(an,bn);
    if(!n)return BAD;
    Span sp[]={W(pc,1),W(wc,1),W(ec,1)};
    int e=spans(sp,3);if(e)return e;
    *pc=FFT_PLAN_HEADER+2*n;
    *wc=2*n;
    *ec=n;
    return OK;
}

static uint64_t double_bits(double x){
    union {double f;uint64_t u;} v={.f=x};
    return v.u;
}

static double bits_double(uint64_t x){
    union {double f;uint64_t u;} v={.u=x};
    return v.f;
}

static uint64_t fft_plan_checksum(const double *payload,size_t count,size_t an,size_t bn){
    /* FNV-1a mixing over binary64 words. Two independent lanes hide the
     * multiply latency. A single-bit change cannot preserve the checksum. */
    const uint64_t prime=UINT64_C(1099511628211);
    uint64_t even=(FFT_PLAN_MAGIC^an)*prime,odd=(~FFT_PLAN_MAGIC^bn)*prime;
    for(size_t i=0;i<count;i+=2){
        even=(even^double_bits(payload[i]))*prime;
        odd=(odd^double_bits(payload[i+1]))*prime;
    }
    return even^odd;
}

static inline __m128d fft_conjugate(__m128d x){
    return _mm_xor_pd(x,_mm_set_pd(-0.0,0.0));
}

static inline __m128d fft_mul_i(__m128d x){
    return _mm_xor_pd(_mm_shuffle_pd(x,x,1),_mm_set_pd(0.0,-0.0));
}

static inline __m128d fft_complex_mul(__m128d x,__m128d y){
    __m128d real=_mm_mul_pd(x,_mm_unpacklo_pd(y,y));
    __m128d imag=_mm_mul_pd(fft_mul_i(x),_mm_unpackhi_pd(y,y));
    return _mm_add_pd(real,imag);
}

static inline void fft_packed_stage(double *w,size_t n,size_t len,const double *t,int inverse){
    size_t half=len/2,step=n/len;
    for(size_t base=0;base<n/2;base+=len){
        for(size_t j=0;j<half;j++){
            double *a=w+2*(base+j),*b=a+2*half;
            __m128d x=_mm_loadu_pd(a),y=_mm_loadu_pd(b);
            __m128d tw=_mm_loadu_pd(t+2*j*step);
            if(inverse)y=fft_complex_mul(y,fft_conjugate(tw));
            __m128d sum=_mm_add_pd(x,y),diff=_mm_sub_pd(x,y);
            if(!inverse)diff=fft_complex_mul(diff,tw);
            _mm_storeu_pd(a,sum);
            _mm_storeu_pd(b,diff);
        }
    }
}

static void fft_packed_forward(double *w,size_t n,const double *t){
    for(size_t len=n/2;len>=2;len/=2)fft_packed_stage(w,n,len,t,0);
}

static void fft_packed_inverse(double *w,size_t n,const double *t){
    for(size_t len=2;len<=n/2;len*=2)fft_packed_stage(w,n,len,t,1);
    __m128d scale=_mm_set1_pd(2.0/(double)n);
    for(size_t i=0;i<n;i+=2)_mm_storeu_pd(w+i,_mm_mul_pd(_mm_loadu_pd(w+i),scale));
}

static void fft_load_signal(double *w,size_t n,const double *signal,size_t count){
    copy(w,signal,count);
    for(size_t i=count;i<n;i++)w[i]=0;
}

/* For a pair k and M-k (M=N/2), the two output bins follow from the sum
 * and difference of the packed bin and its conjugate mirror. Applying the
 * conjugate rotation reconstructs packed bins for the inverse transform. */
static inline void fft_real_pair(__m128d *x,__m128d *y,__m128d tw,int inverse){
    __m128d other=fft_conjugate(*y),half=_mm_set1_pd(0.5);
    __m128d sum=_mm_mul_pd(_mm_add_pd(*x,other),half);
    __m128d diff=_mm_mul_pd(_mm_sub_pd(*x,other),half);
    __m128d rotation=fft_mul_i(fft_conjugate(tw));
    if(!inverse)rotation=fft_conjugate(rotation);
    __m128d term=fft_complex_mul(diff,rotation);
    *x=_mm_add_pd(sum,term);
    *y=fft_conjugate(_mm_sub_pd(sum,term));
}

static void fft_real_spectrum(double *w,size_t n,const double *t,const double *filter){
    double even=w[0],odd=w[1];
    double dc=even+odd,nyquist=even-odd;
    if(filter){
        dc*=filter[0];
        nyquist*=filter[1];
        w[0]=(dc+nyquist)*0.5;
        w[1]=(dc-nyquist)*0.5;
    }else{
        w[0]=dc;
        w[1]=nyquist;
    }
    if(n==2)return;

    /* The quarter-frequency bin reverses to index 1. Its rotation is exact. */
    __m128d q=_mm_loadu_pd(w+2);
    q=filter?fft_complex_mul(q,fft_conjugate(_mm_loadu_pd(filter+2))):fft_conjugate(q);
    _mm_storeu_pd(w+2,q);

    size_t m=n/2,reversed=0;
    for(size_t k=1;k<m/2;k++){
        size_t bit=m/2;
        while(reversed&bit){reversed^=bit;bit>>=1;}
        reversed^=bit;
        /* Negating k preserves its least significant set bit and toggles
         * those above it. In reversed order those become low bits. */
        size_t high=(size_t)1<<(63-__builtin_clzl(reversed));
        size_t a=2*reversed,b=2*(reversed^(high-1));
        __m128d x=_mm_loadu_pd(w+a),y=_mm_loadu_pd(w+b),tw=_mm_loadu_pd(t+2*k);
        fft_real_pair(&x,&y,tw,0);
        if(filter){
            x=fft_complex_mul(x,_mm_loadu_pd(filter+a));
            y=fft_complex_mul(y,_mm_loadu_pd(filter+b));
            fft_real_pair(&x,&y,tw,1);
        }
        _mm_storeu_pd(w+a,x);
        _mm_storeu_pd(w+b,y);
    }
}

int kru_sci160_convolve_fft_plan(const double *kernel,size_t bn,size_t an,
                                double *plan,size_t pc,double *w,size_t wc){
    size_t n=convolve_fft_size(an,bn);
    if(!n)return BAD;
    if(pc<FFT_PLAN_HEADER+2*n||wc<2*n)return CAP;
    Span sp[]={R(kernel,bn),W(plan,pc),W(w,wc)};
    int e=spans(sp,3);if(e)return e;
    if(!allfinite(kernel,bn))return NONFINITE;

    double *filter=w+n;
    if(n==1){
        w[0]=0;
        filter[0]=kernel[0];
    }else{
        e=kru_sci160_fft_twiddles(n,w,n);
        if(e)return e;
        fft_load_signal(filter,n,kernel,bn);
        fft_packed_forward(filter,n,w);
        fft_real_spectrum(filter,n,w,0);
        if(!allfinite(filter,n))return RANGE;
    }
    uint64_t seal=fft_plan_checksum(w,2*n,an,bn);
    copy(plan+FFT_PLAN_HEADER,w,2*n);
    plan[0]=bits_double(FFT_PLAN_MAGIC^bn);
    plan[1]=bits_double(an);
    plan[2]=bits_double(bn);
    plan[3]=bits_double(seal);
    return OK;
}

int kru_sci160_convolve_fft(const double *input,size_t an,const double *plan,size_t pc,
                           double *out,size_t oc,double *w,size_t wc){
    if(!an || an>(size_t)PTRDIFF_MAX/8)return BAD;
    if(pc<FFT_PLAN_HEADER)return CAP;
    Span sp[]={R(input,an),R(plan,pc),W(out,oc),W(w,wc)};
    int e=spans(sp,4);if(e)return e;
    size_t bn=double_bits(plan[2]);
    if(double_bits(plan[0])!=(FFT_PLAN_MAGIC^bn)||double_bits(plan[1])!=an)return BAD;
    size_t n=convolve_fft_size(an,bn);
    if(!n)return BAD;
    size_t need=an+bn-1;
    if(pc<FFT_PLAN_HEADER+2*n||oc<need||wc<n)return CAP;
    const double *t=plan+FFT_PLAN_HEADER,*filter=t+n;
    if(double_bits(plan[3])!=fft_plan_checksum(t,2*n,an,bn))return BAD;
    if(!allfinite(input,an))return NONFINITE;

    if(n==1){
        w[0]=input[0]*filter[0];
    }else{
        fft_load_signal(w,n,input,an);
        fft_packed_forward(w,n,t);
        fft_real_spectrum(w,n,t,filter);
        fft_packed_inverse(w,n,t);
    }
    if(!allfinite(w,n))return RANGE;
    copy(out,w,need);
    return OK;
}

static int reduction(const double *x,const double *y,size_t n,double *o,size_t oc,int kind){
    if(oc<1)return CAP;
    Span sp[]={R(x,n),R(y,kind==1?n:0),W(o,oc)};
    int e=spans(sp,3);if(e)return e;
    if(!allfinite(x,n)||(kind==1&&!allfinite(y,n)))return NONFINITE;
    double sum=0,c=0,result;
    if(kind==2){
        double scale=0,ssq=1;
        for(size_t i=0;i<n;i++){
            double v=absv(x[i]);if(v==0)continue;
            if(scale<v){double r=scale/v;ssq=1+ssq*r*r;scale=v;}
            else {double r=v/scale;ssq+=r*r;}
        }
        result=scale*root(ssq);
    }else{
        for(size_t i=0;i<n;i++)add(kind?x[i]*y[i]:x[i],&sum,&c);
        result=sum+c;
    }
    if(!finite(result))return RANGE;
    *o=result;return OK;
}
int kru_sci160_sum(const double *x,size_t n,double *o,size_t oc){return reduction(x,0,n,o,oc,0);}
int kru_sci160_dot(const double *x,const double *y,size_t n,double *o,size_t oc){return reduction(x,y,n,o,oc,1);}
int kru_sci160_norm2(const double *x,size_t n,double *o,size_t oc){return reduction(x,0,n,o,oc,2);}

/* Anchor means at the first sample so a large common offset is subtracted
 * exactly where Sterbenz's lemma applies. Compensate the mean increments and
 * all centered moments. No input-sized temporary or second pass is required. */
static int moments(const double *x,const double *y,size_t n,double *o,size_t oc,int covariance){
    if(!n||n>COUNT_LIMIT)return BAD;
    size_t need=covariance?5:4;if(oc<need)return CAP;
    Span sp[]={R(x,n),R(y,covariance?n:0),W(o,oc)};
    int e=spans(sp,3);if(e)return e;
    if(!allfinite(x,n)||(covariance&&!allfinite(y,n)))return NONFINITE;
    double ax=x[0],ay=covariance?y[0]:0,mx=0,my=0,mcx=0,mcy=0;
    double xx=0,xy=0,yy=0,cxx=0,cxy=0,cyy=0,lo=x[0],hi=x[0];
    for(size_t i=0;i<n;i++){
        double vx=x[i]-ax,dx=vx-(mx+mcx),count=(double)(i+1);
        add(dx/count,&mx,&mcx);
        double postx=vx-(mx+mcx);
        add(dx*postx,&xx,&cxx);
        if(x[i]<lo)lo=x[i];
        if(x[i]>hi)hi=x[i];
        if(covariance){
            double vy=y[i]-ay,dy=vy-(my+mcy);
            add(dy/count,&my,&mcy);
            double posty=vy-(my+mcy);
            add(dx*posty,&xy,&cxy);add(dy*posty,&yy,&cyy);
        }
    }
    double result[5];result[0]=ax+(mx+mcx);
    if(covariance){result[1]=ay+(my+mcy);result[2]=xx+cxx;result[3]=xy+cxy;result[4]=yy+cyy;}
    else{result[1]=xx+cxx;result[2]=lo;result[3]=hi;}
    return commit(o,result,need);
}
int kru_sci160_moments(const double *x,size_t n,double *o,size_t oc){return moments(x,0,n,o,oc,0);}
int kru_sci160_covariance(const double *x,const double *y,size_t n,double *o,size_t oc){return moments(x,y,n,o,oc,1);}
static int merge(const double *a,size_t an,const double *b,size_t bn,double *o,size_t oc,int covariance){
    if(!an||!bn||an>COUNT_LIMIT||bn>COUNT_LIMIT-an)return BAD;
    size_t need=covariance?5:4;if(oc<need)return CAP;
    Span sp[]={R(a,need),R(b,need),W(o,oc)};int e=spans(sp,3);if(e)return e;
    if(!allfinite(a,need)||!allfinite(b,need))return NONFINITE;
    if(covariance){if(a[2]<0||a[4]<0||b[2]<0||b[4]<0)return BAD;}
    else if(a[1]<0||b[1]<0||a[2]>a[0]||a[0]>a[3]||b[2]>b[0]||b[0]>b[3])return BAD;
    double ratio=(double)bn/(double)(an+bn),weight=(double)an*ratio;
    double dx=b[0]-a[0],r[5];r[0]=a[0]+dx*ratio;
    if(covariance){
        double dy=b[1]-a[1];r[1]=a[1]+dy*ratio;
        r[2]=a[2]+b[2]+dx*(dx*weight);
        r[3]=a[3]+b[3]+dx*(dy*weight);
        r[4]=a[4]+b[4]+dy*(dy*weight);
    }else{
        r[1]=a[1]+b[1]+dx*(dx*weight);r[2]=a[2]<b[2]?a[2]:b[2];r[3]=a[3]>b[3]?a[3]:b[3];
    }
    return commit(o,r,need);
}
int kru_sci160_moments_merge(const double *a,size_t an,const double *b,size_t bn,double *o,size_t oc){return merge(a,an,b,bn,o,oc,0);}
int kru_sci160_covariance_merge(const double *a,size_t an,const double *b,size_t bn,double *o,size_t oc){return merge(a,an,b,bn,o,oc,1);}
int kru_sci160_axpy(double alpha,const double *x,const double *y,size_t n,
                   double *o,size_t oc,double *w,size_t wc){
    int e=vecwork(x,n,y,n,o,oc,n,w,wc);if(e)return e;
    if(!finite(alpha))return NONFINITE;
    for(size_t i=0;i<n;i++)w[i]=alpha*x[i]+y[i];
    return commit(o,w,n);
}
int kru_sci160_gemv(const double *a,size_t rows,size_t cols,const double *x,
                   double *o,size_t oc,double *w,size_t wc){
    size_t nn;if(!mulsize(rows,cols,&nn))return BAD;
    int e=vecwork(a,nn,x,cols,o,oc,rows,w,wc);if(e)return e;
    for(size_t i=0;i<rows;i++)w[i]=dot(a+i*cols,x,cols,1);
    return commit(o,w,rows);
}
int kru_sci160_gemm(const double *a,const double *b,size_t rows,size_t inner,size_t cols,
                   double *o,size_t oc,double *w,size_t wc){
    size_t an,bn,need;
    if(!mulsize(rows,inner,&an)||!mulsize(inner,cols,&bn)||!mulsize(rows,cols,&need))return BAD;
    int e=vecwork(a,an,b,bn,o,oc,need,w,wc);if(e)return e;
    for(size_t i=0;i<need;i++)w[i]=0;
    for(size_t i=0;i<rows;i++)for(size_t k=0;k<inner;k++){
        double v=a[i*inner+k];
        for(size_t j=0;j<cols;j++)w[i*cols+j]+=v*b[k*cols+j];
    }
    return commit(o,w,need);
}
