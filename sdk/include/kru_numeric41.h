/* R41 EXPERIMENTAL Kru numeric ABI. No libc calls in native implementation.
 * C declarations for ABI validation and interoperability only.
 * The Kru .kru frontend does not yet support this API directly.
 * ABI: SysV AMD64 Linux, SSE2 baseline; not Windows x64 or ARM64.
 */
#ifndef KRU_NUMERIC41_H
#define KRU_NUMERIC41_H
#include <stddef.h>
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif
/* Each view uses caller-owned f64 data. Capacity counts f64 elements.
 * All strides count f64 elements, not bytes. Negative strides unsupported.
 * Pointers must address at least capacity valid elements (trusted contract).
 * Output must be C-contiguous. In-place broadcast allowed only for
 * exactly matching, contiguous input shapes (other overlapping regions UB).
 * Do not free or unmap storage while any view may be used.
 */
typedef struct KruF64View2 {
    double *data; size_t capacity;
    size_t rows, cols, row_stride, col_stride;
} KruF64View2;
/* 0 success; -1 shape; -2 capacity/stride/overflow; -3 null.
 * Validates complete views before the first store.
 */
int kru_f64_add_broadcast2(KruF64View2 *dst, const KruF64View2 *a, const KruF64View2 *b);
/* 1-D operations; dst must have n elements. dst == a/b allowed;
 * partial overlapping ranges are forbidden. n==0 is allowed.
 */
void kru_i32_add(int32_t *dst, const int32_t *a, const int32_t *b, size_t n);
int32_t kru_i32_sum_wrap(const int32_t *a, size_t n);
void kru_f64_add(double *dst, const double *a, const double *b, size_t n);
void kru_f64_mul(double *dst, const double *a, const double *b, size_t n);
void kru_f64_axpy(double *dst, const double *a, const double *b, size_t n, double alpha);
double kru_f64_sum(const double *a, size_t n);
double kru_f64_dot(const double *a, const double *b, size_t n);
/* Linux mmap/munmap-backed buffers. Nonzero bytes required. */
void *kru_buffer_alloc(size_t bytes);
int kru_buffer_release(void *ptr, size_t bytes);
#ifdef __cplusplus
}
#endif
#endif
