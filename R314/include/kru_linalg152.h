#ifndef KRU_LINALG152_H
#define KRU_LINALG152_H
#include <stdint.h>
#include <stddef.h>
#ifdef __cplusplus
extern "C" {
#endif
/* Linux x86-64 SysV binary64 native ABI, not a Kru source-language type.
 * Elements at base[origin+i*row_stride+j*col_stride]. Base is the lowest
 * address of the declared allocation; capacity/origin/strides use elements.
 * Readable descriptors and mapped, live buffers are caller obligations.
 * Inputs may overlap each other; their accessed bounding intervals must be
 * disjoint from output. Sparse bounding intervals are conservatively checked.
 * Output must be injective. Empty views may use NULL only with capacity0.
 * dims<=INT64_MAX,capacity<=INT64_MAX/8; all extents/address spans checked.
 * No concurrent buffer/descriptor mutation. CPU ISA must be homogeneous in
 * a process; CPU discovery is cached, caller XCR0 is checked on each use.
 */
typedef struct kru_la_f64_view {
 double *base;
 uint64_t capacity,origin,rows,cols;
 int64_t row_stride,col_stride;
} kru_la_f64_view;
enum { KRU_LA_ORDERED=0, KRU_LA_ALLOW_FMA=1, KRU_LA_BASELINE=2 };
enum { KRU_LA_OK=0, KRU_LA_SHAPE=-1, KRU_LA_EXTENT=-2,
 KRU_LA_DESCRIPTOR=-3, KRU_LA_ENVIRONMENT=-4, KRU_LA_WORKSPACE=-5 };
/* C=A*B; alpha1,beta0 only. Start each result at +0; ascending inner index.
 * ORDERED uses separate binary64 multiply/add, no reassociation. ALLOW_FMA
 * permits single-rounding contraction; results may differ from ORDERED.
 * BASELINE can be ORed with ALLOW_FMA and forces SSE2 ordered evaluation.
 * Require round-nearest-even, gradual underflow, all FP exceptions masked.
 * Sticky FP flags may change; controls and callee-save registers preserved.
 * NaN payload selection is not a portable language promise.
 * No heap or OS calls. Optional workspace: NULL/0, or >=scratch() bytes.
 * Only first scratch() bytes may be modified; no overlap with data bounding
 * intervals or descriptors. All status errors leave output/workspace intact.
 * AVX with optional FMA3,and AVX512F,are gated accelerators. SSE2 supports
 * all accepted layouts,including a2x8 register tile for contiguous columns.
 */
size_t kru_la_f64_matmul_scratch(void);
int kru_la_f64_matmul(const kru_la_f64_view *out,
 const kru_la_f64_view *a,const kru_la_f64_view *b,
 void *workspace,size_t workspace_bytes,unsigned flags);
#ifdef __cplusplus
}
#endif
#endif
