/* Kru R44 experimental Linux x86-64 numerical ABI, SysV AMD64.
 * First-party native object; no host language runtime is required to execute.
 * These are native ABI exports, NOT yet accessible from normal .kru source.
 */
#ifndef KRU_NUMERIC44_H
#define KRU_NUMERIC44_H
#include "kru_numeric43.h"
#ifdef __cplusplus
extern "C" {
#endif
/* R44 makes all six R43 checked entry points fail closed (-1) when a byte
 * span wraps uintptr_t; elementwise output may exactly equal an input but
 * must not partially overlap either input. a and b may overlap each other.
 * No data is written before a rejection. The caller must still guarantee the
 * promised buffers are mapped, addressable and not concurrently modified.
 */
/* Checked 2D zero-copy views; positive strides, one or equal dimensions,
 * contiguous output. Dense matching-shape views use the R44 threaded SIMD
 * path; other positive strides/broadcasts use checked scalar traversal.
 * The thread cap is 0=automatic, else 1..UINT_MAX (clamped by affinity).
 * Return 0 success, -1 bad shapes, -2 invalid extent, stride, overlap,
 * pointer wrap or kernel rejection, -3 missing descriptor.
 * Sparse overlapping views are conservatively rejected even when the set
 * of actually accessed elements would be disjoint. Exact same-storage
 * in-place is accepted only with identical full dense layout.
 * No negative stride, generalized N-D, dtype conversions or copy-on-overlap.
 */
int kru_f64_add_broadcast2_mt(KruF64View2 *out,
                             const KruF64View2 *a,
                             const KruF64View2 *b,
                             unsigned threads);
int kru_f64_mul_broadcast2_mt(KruF64View2 *out,
                             const KruF64View2 *a,
                             const KruF64View2 *b,
                             unsigned threads);
#ifdef __cplusplus
}
#endif
#endif
