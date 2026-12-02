/* R43 EXPERIMENTAL first-party native multicore numerical ABI.
 * Linux x86-64 SysV, Intel/AMD SSE2 baseline; imported R42 SIMD/ownership API.
 * Native implementation uses clone, futex, mmap and munmap directly.
 * These functions are NOT yet callable from ordinary .kru source arrays.
 */
#ifndef KRU_NUMERIC43_H
#define KRU_NUMERIC43_H
#include "kru_numeric42.h"
#ifdef __cplusplus
extern "C" {
#endif
/* All APIs return 0 on success and -1 for invalid arguments. An unavailable
 * CPU-worker stack or clone resource falls back to equivalent serial work.
 * threads=0 uses sched_getaffinity CPU count, capped at 32. Size-aware
 * dispatch uses the serial SIMD kernel for too-small inputs.
 * Inputs and outputs must remain valid until the call returns; an exact
 * alias out==a or out==b is allowed for elementwise operations. Partial
 * overlaps, racing mutations and changes to kru_numeric42_force while a
 * multicore call is active are forbidden. Do not call from a signal handler.
 * All element sizes/counts are validated against size_t multiplication
 * overflow, not against a caller's actual addressable buffer capacity.
 */
int kru_f64_add_mt(double *out,const double *a,const double *b,size_t n,unsigned threads);
int kru_f64_mul_mt(double *out,const double *a,const double *b,size_t n,unsigned threads);
int kru_i32_add_mt(int32_t *out,const int32_t *a,const int32_t *b,size_t n,unsigned threads);
/* Reductions write the scalar only after all workers have joined.
 * Floating reductions combine partials in a deterministic worker order,
 * not the exact sequential accumulation order; final low bits can vary.
 */
int kru_f64_sum_mt(double *result,const double *a,size_t n,unsigned threads);
int kru_f64_dot_mt(double *result,const double *a,const double *b,size_t n,unsigned threads);
int kru_i32_sum_mt(int32_t *result,const int32_t *a,size_t n,unsigned threads);
#ifdef __cplusplus
}
#endif
#endif
