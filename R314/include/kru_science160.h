#ifndef KRU_SCIENCE160_H
#define KRU_SCIENCE160_H
#include <stddef.h>
#ifdef __cplusplus
extern "C" {
#endif
/* First-party binary64 native ABI, Linux x86-64/SSE2. Every array is caller
 * owned, 8-byte aligned, contiguous and row-major. No allocation or imports.
 * Status: 0 success, -1 invalid dimension/span/structure, -2 overlapping spans,
 * -3 insufficient capacity, -4 nonfinite input, -5 singular/not positive
 * definite, -6 nonfinite arithmetic. Finite subnormals are supported with the
 * default IEEE MXCSR (FTZ/DAZ off); finite underflow is not an error.
 * On ANY error numerical outputs are unchanged. Workspace may be changed.
 * Input spans may overlap each other. Every output/workspace span (the FULL
 * declared capacity) must be disjoint from every other span. FFT's data span
 * is explicitly both input and output. Output capacity tails are untouched.
 * Counts/capacities are elements, never bytes. No pointer can be checked for
 * actual mapped storage; callers supply valid memory for every declared span.
 * Dense dimensions are positive. Checked products/addresses reject overflow.
 */
enum { KRU_SCI160_OK=0, KRU_SCI160_INVALID=-1, KRU_SCI160_ALIAS=-2,
       KRU_SCI160_CAPACITY=-3, KRU_SCI160_NONFINITE=-4,
       KRU_SCI160_SINGULAR=-5, KRU_SCI160_RANGE=-6 };

/* Partial-pivoted LU: A[n*n], output LU[n*n], piv[n]. piv[k] is the row
 * swapped with k at step k. Unit L diagonal is implicit. Work n*n+n doubles.
 * A zero computed pivot is singular; no ill-conditioning threshold is used. */
int kru_sci160_lu(const double *a,size_t n,double *lu,size_t lu_cap,
                 size_t *piv,size_t piv_cap,double *work,size_t work_cap);
/* LU[n*n], piv[n], b[n], output x[n], work n. piv[k] must be in [k,n). */
int kru_sci160_lu_solve(const double *lu,const size_t *piv,size_t n,
                       const double *b,double *x,size_t x_cap,
                       double *work,size_t work_cap);
/* A must be exactly symmetric. Output lower factor with zero upper triangle.
 * A/output n*n, workspace n*n. A nonpositive computed diagonal returns -5. */
int kru_sci160_cholesky(const double *a,size_t n,double *l,size_t l_cap,
                       double *work,size_t work_cap);
/* L[n*n] lower triangle with positive diagonal, b/x[n], workspace n. */
int kru_sci160_cholesky_solve(const double *l,size_t n,const double *b,
                             double *x,size_t x_cap,double *work,size_t work_cap);
/* A[n*n], b/x[n], work n. upper/transpose/unit_diagonal are each 0 or 1.
 * Unused triangular/diagonal entries still must be finite. */
int kru_sci160_triangular_solve(const double *a,size_t n,const double *b,
                               int upper,int transpose,int unit_diagonal,
                               double *x,size_t x_cap,double *work,size_t work_cap);
/* Thomas algorithm without pivoting: dl/du[n-1], d/b/x[n], work 2*n.
 * A zero computed denominator returns -5 even if a pivoted solve could work. */
int kru_sci160_tridiagonal_solve(const double *dl,const double *d,const double *du,
                                size_t n,const double *b,double *x,size_t x_cap,
                                double *work,size_t work_cap);
/* CSR row_ptr[rows+1], column[nnz], value[nnz]. row_ptr starts at zero,
 * ends at nnz, is monotone; columns < cols. Unsorted/duplicate columns allowed.
 * matvec x[cols], y[rows], work rows. tmatvec x[rows], y[cols], work 2*cols.
 * rows/cols positive; nnz may be zero (NULL column/value then accepted). */
int kru_sci160_csr_matvec(const size_t *row_ptr,const size_t *column,
                         const double *value,size_t rows,size_t cols,size_t nnz,
                         const double *x,double *y,size_t y_cap,
                         double *work,size_t work_cap);
int kru_sci160_csr_tmatvec(const size_t *row_ptr,const size_t *column,
                          const double *value,size_t rows,size_t cols,size_t nnz,
                          const double *x,double *y,size_t y_cap,
                          double *work,size_t work_cap);
/* Radix-2 complex FFT. n is a positive power of two. Complex arrays are
 * interleaved real,imaginary doubles. twiddle capacity >=n doubles for n>=2,
 * or zero for n=1, holds exp(-2*pi*i*k/n), k=0..n/2-1. First-party generation
 * has no libm dependency. FFT data/work each 2*n doubles; inverse is 0 or 1,
 * inverse scales by 1/n. Twiddles must be generated for this n; FFT validates
 * their spans and finiteness, not their mathematical identity. */
int kru_sci160_fft_twiddles(size_t n,double *twiddle,size_t twiddle_cap);
int kru_sci160_fft(double *data,size_t n,const double *twiddle,size_t twiddle_cap,
                  int inverse,double *work,size_t work_cap);
/* Direct full linear convolution of nonempty a[an],b[bn]. Output/work each
 * an+bn-1 doubles; compensated sums, O(an*bn), no FFT length padding. */
int kru_sci160_convolve(const double *a,size_t an,const double *b,size_t bn,
                       double *out,size_t out_cap,double *work,size_t work_cap);
/* Planned real FFT full linear convolution for repeated use of a fixed kernel.
 * Both lengths are positive and fixed at planning. The sizing call returns
 * 4+2*N plan doubles, 2*N planning scratch doubles, and N execution scratch
 * doubles, where N is the least power of two >= input_count+kernel_count-1.
 * The three sizing outputs are disjoint size_t objects. The plan is opaque,
 * read-only during execution, and independent of the original kernel/scratch.
 * A plan may be reused concurrently with disjoint writable spans. Its format
 * is local to this ABI version and execution rejects a bad plan checksum (-1).
 * The checksum detects accidental corruption. FFT rounding may differ from
 * direct convolution, and nonfinite FFT arithmetic returns -6. Output size is
 * input_count+kernel_count-1. All capacities include their untouched tails. */
int kru_sci160_convolve_fft_sizes(size_t input_count,size_t kernel_count,
                                 size_t *plan_count,size_t *plan_work_count,
                                 size_t *exec_work_count);
int kru_sci160_convolve_fft_plan(const double *kernel,size_t kernel_count,
                                size_t input_count,double *plan,size_t plan_cap,
                                double *work,size_t work_cap);
int kru_sci160_convolve_fft(const double *input,size_t input_count,
                           const double *plan,size_t plan_cap,double *out,
                           size_t out_cap,double *work,size_t work_cap);
/* Compensated sum/dot, scaled norm2; output one double. Empty input -> +0. */
int kru_sci160_sum(const double *x,size_t n,double *out,size_t out_cap);
int kru_sci160_dot(const double *x,const double *y,size_t n,
                  double *out,size_t out_cap);
int kru_sci160_norm2(const double *x,size_t n,double *out,size_t out_cap);
/* Fused single-pass anchored, compensated Welford reductions. n>0, n<=2^53.
 * moments output [mean, M2, min, max]; M2 is sum((x-mean)^2).
 * covariance output [mean_x,mean_y,Cxx,Cxy,Cyy]; C are centered sums.
 * Population variance/covariance divides by n, sample by n-1 (n>1). */
int kru_sci160_moments(const double *x,size_t n,double *out,size_t out_cap);
int kru_sci160_covariance(const double *x,const double *y,size_t n,
                         double *out,size_t out_cap);
/* Merge nonempty states with explicit counts; total count <=2^53. Chan's
 * parallel formulas. Output 4/5 doubles. Inputs must be valid states produced
 * by these reductions (basic finiteness/nonnegative-moment checks included). */
int kru_sci160_moments_merge(const double *a,size_t an,const double *b,size_t bn,
                            double *out,size_t out_cap);
int kru_sci160_covariance_merge(const double *a,size_t an,const double *b,size_t bn,
                               double *out,size_t out_cap);
/* axpy: out[n]=alpha*x[n]+y[n], work n; n may be zero.
 * gemv: A[rows*cols] * x[cols] -> y[rows], work rows.
 * gemm: A[rows*inner] * B[inner*cols] -> C[rows*cols], work rows*cols.
 * gemv uses compensated dot products; gemm uses ordinary binary64 products
 * and cache-friendly row updates. No FMA or optional ISA is required. */
int kru_sci160_axpy(double alpha,const double *x,const double *y,size_t n,
                   double *out,size_t out_cap,double *work,size_t work_cap);
int kru_sci160_gemv(const double *a,size_t rows,size_t cols,const double *x,
                   double *out,size_t out_cap,double *work,size_t work_cap);
int kru_sci160_gemm(const double *a,const double *b,size_t rows,size_t inner,
                   size_t cols,double *out,size_t out_cap,double *work,size_t work_cap);
#ifdef __cplusplus
}
#endif
#endif
