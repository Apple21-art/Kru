/* Kru R50 experimental first-party multiprecision integer limb ABI.
 * All operations use little-endian uint64_t limbs, Linux x86-64 SysV ABI.
 * Caller owns storage; library allocates no memory or threads and makes no
 * system calls. No general .kru source type exists yet.
 * For n>0, a and b may alias one another, but out may alias neither.
 * All source/destination pointer arithmetic is checked before any mutation.
 * n=0: add/sub/mul return 0 with null pointers accepted.
 * Returns add carry (0/1), sub borrow (0/1), mul success (0),
 * div_word success (0); negative codes: -1 bad pointer/span/count,
 * -2 forbidden overlap, -3 divide by zero.
 * A failure leaves output buffers unmodified.
 */
#ifndef KRU_MP50_H
#define KRU_MP50_H
#include <stddef.h>
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif
int kru_mp50_add(const uint64_t *a, const uint64_t *b,
                 uint64_t *out, size_t n);
int kru_mp50_sub(const uint64_t *a, const uint64_t *b,
                 uint64_t *out, size_t n);
/* Exact 2*n-limb product; out must hold at least 2*n uint64_t values. */
int kru_mp50_mul(const uint64_t *a, const uint64_t *b,
                 uint64_t *out, size_t n);
/* quotient is n limbs, remainder is one uint64_t; rem must be nonnull for n>0.
 * n=0 accepts a null rem and returns success with no writes.
 */
int kru_mp50_div_word(const uint64_t *a, uint64_t *quotient,
                      size_t n, uint64_t divisor, uint64_t *rem);
#ifdef __cplusplus
}
#endif
#endif
