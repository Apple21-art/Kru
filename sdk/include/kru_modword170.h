#ifndef KRU_MODWORD170_H
#define KRU_MODWORD170_H
/* Optional native ABI declaration for development callers; not a Kru source
 * frontend feature. All modword calls are freestanding x86-64 SysV functions.
 * 0 success; -22 invalid argument; output left unchanged on checked failure.
 * These APIs are variable-time and are NOT cryptographic primitives. */
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif
int kru_u64_mulmod170(uint64_t a,uint64_t b,uint64_t m,uint64_t *out);
int kru_u64_powmod170(uint64_t a,uint64_t exponent,uint64_t m,uint64_t *out);
/* add/sub require a < m, b < m, m != 0. */
int kru_u64_addmod_reduced170(uint64_t a,uint64_t b,uint64_t m,uint64_t *out);
int kru_u64_submod_reduced170(uint64_t a,uint64_t b,uint64_t m,uint64_t *out);
/* q and r must be nonoverlapping, writable 8-byte regions. */
int kru_u64_divrem170(uint64_t numerator,uint64_t divisor,uint64_t *q,uint64_t *r);
uint64_t kru_u64_gcd170(uint64_t a,uint64_t b);
uint64_t kru_u64_isqrt170(uint64_t n);
/* R171 additions, same independently authenticated optional native object. */
int kru_u64_mulwide171(uint64_t a,uint64_t b,uint64_t *lo,uint64_t *hi);
/* Deterministic over all unsigned 64-bit values; variable-time, not secret safe. */
uint64_t kru_u64_isprime171(uint64_t n);
#ifdef __cplusplus
}
#endif
#endif
