/* Development-only timing peers. No part is linked into Kru production code.
 * GMP peers require 64-bit limbs with zero nail bits and one native thread.
 */
#define _POSIX_C_SOURCE 200809L
#include <stdint.h>
#include <stdlib.h>
#include <time.h>
#include <gmp.h>
_Static_assert(sizeof(mp_limb_t)==8 && GMP_NAIL_BITS==0,"u64 GMP limb required");
typedef struct { uint64_t a,b,m; } input;
typedef uint64_t (*kernel)(uint64_t,uint64_t,uint64_t);
static uint64_t nanos(void) {
    struct timespec t; clock_gettime(CLOCK_MONOTONIC_RAW,&t);
    return (uint64_t)t.tv_sec*1000000000ULL+t.tv_nsec;
}
uint64_t native_batch(kernel f,const input *cases,uint64_t n,uint64_t reps,uint64_t *checksum) {
    uint64_t sum=0,begin=nanos();
    for(uint64_t r=0;r<reps;r++)
        for(uint64_t i=0;i<n;i++) sum+=f(cases[i].a,cases[i].b,cases[i].m);
    uint64_t elapsed=nanos()-begin;*checksum=sum;return elapsed;
}
uint64_t c_wide_mulmod(uint64_t a,uint64_t b,uint64_t m) {
    return m ? (uint64_t)(((__uint128_t)a*b)%m) : 0;
}
/* Storage exists before timing. mpn_mul_1 and mpn_mod_1 allocate no mpz
 * objects. Operand stores and the full multiply/remainder are timed. */
static mp_limb_t product[2];
uint64_t gmp_mpn_mulmod(uint64_t a,uint64_t b,uint64_t m) {
    if(!m)return 0;
    mp_limb_t left=a;
    product[1]=mpn_mul_1(product,&left,1,b);
    return mpn_mod_1(product,2,m);
}
const char *peer_gmp_version(void) { return gmp_version; }

typedef struct { mpz_t a,e,m; int zero; } power_input;
typedef struct { uint64_t count; power_input *cases; mpz_t result; } power_context;
void *gmp_power_prepare(const input *cases,uint64_t n) {
    power_context *ctx=calloc(1,sizeof(*ctx));if(!ctx)return NULL;
    ctx->count=n;ctx->cases=calloc(n,sizeof(*ctx->cases));
    if(!ctx->cases){free(ctx);return NULL;}
    mpz_init2(ctx->result,128);
    for(uint64_t i=0;i<n;i++) {
        mpz_init2(ctx->cases[i].a,64);mpz_set_ui(ctx->cases[i].a,cases[i].a);
        mpz_init2(ctx->cases[i].e,64);mpz_set_ui(ctx->cases[i].e,cases[i].b);
        mpz_init2(ctx->cases[i].m,64);mpz_set_ui(ctx->cases[i].m,cases[i].m);
        ctx->cases[i].zero=!cases[i].m;
    }
    return ctx;
}
uint64_t gmp_power_at(void *ptr,uint64_t i) {
    power_context *ctx=ptr;power_input *in=&ctx->cases[i];
    if(in->zero)return 0;
    mpz_powm(ctx->result,in->a,in->e,in->m);
    return mpz_get_ui(ctx->result);
}
uint64_t gmp_power_batch(void *ptr,uint64_t reps,uint64_t *checksum) {
    power_context *ctx=ptr;uint64_t sum=0,begin=nanos();
    for(uint64_t r=0;r<reps;r++)
        for(uint64_t i=0;i<ctx->count;i++)sum+=gmp_power_at(ctx,i);
    uint64_t elapsed=nanos()-begin;*checksum=sum;return elapsed;
}
void gmp_power_free(void *ptr) {
    power_context *ctx=ptr;
    for(uint64_t i=0;i<ctx->count;i++) {
        mpz_clear(ctx->cases[i].a);mpz_clear(ctx->cases[i].e);mpz_clear(ctx->cases[i].m);
    }
    mpz_clear(ctx->result);free(ctx->cases);free(ctx);
}
