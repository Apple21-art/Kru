/* Kru R52 experimental multiplication API, unsigned little-endian 64-bit limbs.
 * All scratch memory is caller owned; neither function allocates or performs I/O.
 * 0 success, -1 invalid span/count, -2 invalid writable overlap,
 * -4 insufficient scratch (all failures leave output unchanged).
 * The input operands may alias each other but not output or scratch.
 * n==0 allows null pointers. Valid on x86-64 SysV / Linux.
 */
#ifndef KRU_MP52_H
#define KRU_MP52_H
#include <stdint.h>
#include <stddef.h>
#ifdef __cplusplus
extern "C" {
#endif
/* R145 reuses Toom phase buffers and lowers the queried scratch reservation.
 * Supply at least the query's returned count; larger legacy buffers still work.
 * Validation precedes stores. R144's R-c specialization remains at n>=512,
 * and still requires validated workspace. This is a variable-time API. */
size_t kru_mp52_scratch_limbs(size_t n);
int kru_mp52_mul(const uint64_t*,const uint64_t*,uint64_t*,size_t,uint64_t*,size_t);
/* R143 rectangular BASECASE API, O(an*bn), O(1) auxiliary workspace.
 * For nonempty inputs writes an+bn limbs; capacity tail remains untouched.
 * Either count zero succeeds without any memory access or output write.
 * Entire declared output capacity must be disjoint from both input spans.
 * -1 invalid/null/overflowing count/span, -2 overlap, -4 capacity too small.
 * Errors leave output unchanged. Caller must provide valid mapped storage.
 * No scratch/heap; use the existing accelerated mul for large balanced inputs.
 */
int kru_mp52_mul_rect(const uint64_t*a,size_t an,const uint64_t*b,size_t bn,
                     uint64_t*out,size_t out_capacity);
/* R146 explicit SPEED profile, variable-time. AVX2+OS-YMM dispatch for useful
 * sizes/shapes, compact balanced or rectangular scalar fallback otherwise.
 * Query is CPU-independent. Supply exactly the queried active scratch count
 * or more; zero query can also mean unrepresentable counts. For nonempty
 * input, output capacity must cover an+bn and its entire declared span must
 * be disjoint from inputs and active scratch. Errors leave data unchanged.
 * Either empty input succeeds without access. Inputs may alias each other.
 * Caller owns mapped storage. See docs/R148-PLAN.md for bounds/costs.
 * R148 uses shorter-side blocks for non-NTT unequal shapes. These private
 * speed/lowmem queries may now be nonzero where R147 used no workspace;
 * re-query the matching runtime object. Compact/rect APIs are unchanged.
 * Existing compact API above keeps its R145 scratch contract.
 */
size_t kru_mp52_speed_scratch_limbs(size_t an,size_t bn);
int kru_mp52_mul_speed(const uint64_t*a,size_t an,const uint64_t*b,size_t bn,
                      uint64_t*out,size_t out_capacity,
                      uint64_t*scratch,size_t scratch_capacity);
int kru_mp52_speed_isa(void); /* 1 AVX2+OS state enabled, otherwise0 */
/* R147 explicit lower-memory profile. Same validation/error/alias contract as
 * mul_speed. Uses a fixed512-root tile instead of full-size root tables.
 * Query and multiply must use matching profiles; existing larger buffers work.
 * Trades some runtime for a smaller reservation on shapes with unchanged N.
 */
size_t kru_mp52_lowmem_scratch_limbs(size_t an,size_t bn);
int kru_mp52_mul_lowmem(const uint64_t*,size_t,const uint64_t*,size_t,
                       uint64_t*,size_t,uint64_t*,size_t);
#ifdef __cplusplus
}
#endif
#endif
