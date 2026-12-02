#ifndef KRU_SCIENCE164_H
#define KRU_SCIENCE164_H
#include <stddef.h>
#ifdef __cplusplus
extern "C" {
#endif
/* Native Linux x86-64 SSE2 binary64, handwritten first-party assembly.
 * m>=n>0; contiguous row-major arrays; 8-byte aligned pointers. Counts and
 * capacities are doubles. Caller supplies mapped memory for declared spans.
 * Status: 0 success, -1 dimension/span/overflow/environment, -2 alias,
 * -3 capacity, -4 nonfinite input, -5 exact zero R diagonal (solve only),
 * -6 nonfinite arithmetic. Every numerical output is atomic on every error;
 * workspace may change. Capacity tails are unchanged. All FULL declared
 * output/workspace spans must be disjoint from every other span. Read-only
 * inputs may overlap each other. Pointer/address and count products checked.
 * All operations conservatively require m*n+n <= SIZE_MAX/8, even when
 * their own workspace need is smaller. Pointers must denote mapped memory;
 * these checks do not query the process memory map or validate provenance.
 * Requires IEEE round-to-nearest, masked exceptions, FTZ/DAZ off. Entire MXCSR
 * (including incoming sticky flags), stack and callee-saved registers preserved.
 * No allocation, imports, syscalls, optional ISA, or dynamic stack storage.
 * Underflow is supported and is not an error; conditioning and subnormal
 * quantization limit accuracy. Finite inputs can return -6 when a norm or
 * unscaled update/dot/back-substitution overflows, even if a mathematically
 * equivalent rearrangement could have remained finite.
 */
enum { KRU_SCI164_OK=0, KRU_SCI164_INVALID=-1, KRU_SCI164_ALIAS=-2,
 KRU_SCI164_CAPACITY=-3, KRU_SCI164_NONFINITE=-4,
 KRU_SCI164_SINGULAR=-5, KRU_SCI164_RANGE=-6 };
/* Unpivoted Householder QR. A/qr m*n doubles, tau n; workspace m*n+n.
 * Upper qr is R, strict lower qr stores reflector tails; each implicit leading
 * reflector entry is 1. Q=H0 H1 ... H(n-1), Hk=I-tau[k]*v[k]*v[k]^T.
 * beta=-copysign(scaled_norm,alpha) for each nonzero column segment; all-zero
 * segments have tau=0 and preserve their diagonal signed zero. Scaled column
 * normalization avoids squaring input magnitudes or forming beta-alpha.
 * Rank deficiency is accepted. This is not a rank-revealing factorization.
 */
int kru_sci164_qr_factor(const double *a,size_t m,size_t n,
 double *qr,size_t qr_cap,double *tau,size_t tau_cap,
 double *work,size_t work_cap);
/* Full-column-rank least squares from a factor above. qr m*n, tau n, b m,
 * x n, workspace m. Computes Q^T b then back substitution. Only an EXACT zero
 * R diagonal returns -5; no tolerance or condition/rank estimate is used.
 * Supplied compact factors must have the mathematical form above; structural
 * provenance is caller responsibility (spans and all values are checked).
 */
int kru_sci164_qr_solve(const double *qr,const double *tau,size_t m,size_t n,
 const double *b,double *x,size_t x_cap,double *work,size_t work_cap);
/* Apply full m-by-m Q (transpose=0) or Q^T (transpose=1) to b[m].
 * out/work m doubles. All other transpose values return -1.
 */
int kru_sci164_qr_apply(const double *qr,const double *tau,size_t m,size_t n,
 const double *b,int transpose,double *out,size_t out_cap,
 double *work,size_t work_cap);
/* Apply Q (transpose=0) or Q^T (transpose=1) from the left to a contiguous
 * row-major m-by-nrhs panel b. out and work each need m*nrhs doubles.
 * nrhs must be positive and m*nrhs must fit in SIZE_MAX/8. Each output
 * column follows the same floating-point operations as qr_apply.
 */
int kru_sci164_qr_apply_many(const double *qr,const double *tau,size_t m,size_t n,
 const double *b,size_t nrhs,int transpose,double *out,size_t out_cap,
 double *work,size_t work_cap);
/* Solve a full-column-rank least-squares problem for every column of the
 * contiguous row-major m-by-nrhs panel b. x is row-major n-by-nrhs and needs
 * n*nrhs doubles; work needs m*nrhs. nrhs and m*nrhs obey the qr_apply_many
 * bounds. The same factor, exact-zero diagonal and per-column arithmetic
 * rules as qr_solve apply. Output columns are committed together after the
 * entire panel succeeds.
 */
int kru_sci164_qr_solve_many(const double *qr,const double *tau,size_t m,size_t n,
 const double *b,size_t nrhs,double *x,size_t x_cap,double *work,size_t work_cap);
/* Form first n columns of Q; q/work m*n doubles. */
int kru_sci164_qr_thin_q(const double *qr,const double *tau,size_t m,size_t n,
 double *q,size_t q_cap,double *work,size_t work_cap);
#ifdef __cplusplus
}
#endif
#endif
