#ifndef KRU_BIGINT53_H
#define KRU_BIGINT53_H
#include <stdint.h>
#include <stddef.h>
/* Shared unsigned rectangular ABI is also exported by this native object;
   include kru_mp52.h separately for its declaration. */
#ifdef __cplusplus
extern "C" {
#endif
/* Development C ABI description only. No C compiler is needed by the
   normal Kru bigint53-object reconstruction. All buffers caller-owned.
   Signs are -1/0/+1, with zero magnitude requiring sign 0.
   Return codes: 0 success, -1 invalid span, -2 alias,
   -3 divide by zero, -4 inadequate capacity, -5 malformed value.
   Input arrays may alias each other. Outputs/scratch must not overlap.
   Invalid calls do not modify output or sign storage. */
/* Optional fast path: if the caller supplies at least this many limbs of
   scratch, division can use recursive 2n/1n arithmetic for sufficiently
   large arbitrary-width dense divisors, padded to smooth recursive blocks.
   Short quotients (an-bn < max(bn/4,min(bn/2,512))) retain minimum-
   scratch Knuth division; integer divisions round down. This policy bounds
   additional schoolbook work and preserves large-divisor recursive eligibility.
   Larger old scratch reservations remain legal. Returns 0 when the normal
   minimum-scratch Knuth path is the preferred implementation.
   No allocations occur inside either algorithm. */
size_t kru_big53_fast_div_scratch_limbs(size_t dividend_limbs,size_t divisor_limbs);
int kru_big53_udivrem(const uint64_t*,size_t,const uint64_t*,size_t,
                      uint64_t*,size_t,uint64_t*,size_t,uint64_t*,size_t);
/* Space-efficient variant: only the mathematically required quotient limbs
   must be allocated, never the full input length. When the normalized divisor
   has the same limb count as the dividend with its top bit set (quotient 0/1),
   or the dividend is smaller, NULL/zero scratch is accepted. Other cases
   require the documented scratch capacity. All memory is caller-owned. */
int kru_big53_udivrem_compact(const uint64_t*,size_t,const uint64_t*,size_t,
                      uint64_t*,size_t,uint64_t*,size_t,uint64_t*,size_t);
int kru_big53_sdivrem(const uint64_t*,size_t,int,const uint64_t*,size_t,int,
                      uint64_t*,size_t,int*,uint64_t*,size_t,int*,uint64_t*,size_t);
int kru_big53_add(const uint64_t*,size_t,int,const uint64_t*,size_t,int,
                  uint64_t*,size_t,int*);
/* Signed product of an and bn little-endian limbs. The first an+bn output
   limbs are written on success, with any extra capacity left untouched.
   Equal lengths use kru_mp52_scratch_limbs(an). Unequal lengths accept
   NULL/zero scratch and check any supplied scratch and full output span
   for overlap. A zero-length input represents zero and has sign 0. */
int kru_big53_mul(const uint64_t*,size_t,int,const uint64_t*,size_t,int,
                  uint64_t*,size_t,int*,uint64_t*,size_t);
int kru_big53_parse(const char*,size_t,uint64_t*,size_t,int*,uint64_t*,size_t);
int kru_big53_format(const uint64_t*,size_t,int,char*,size_t,size_t*,uint64_t*,size_t);
size_t kru_mp52_scratch_limbs(size_t);
#ifdef __cplusplus
}
#endif
#endif
