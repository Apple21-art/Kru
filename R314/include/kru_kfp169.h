#ifndef KRU_KFP169_H
#define KRU_KFP169_H
#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

enum kru_kfp_format { KRU_KFP_E4M3FN = 0, KRU_KFP_E5M2 = 1 };
enum kru_kfp_status {
    KRU_KFP_OK = 0, KRU_KFP_INVALID = -1, KRU_KFP_ALIAS = -2,
    KRU_KFP_CAPACITY = -3, KRU_KFP_NONFINITE = -4
};

typedef struct {
    const uint8_t *values;
    size_t value_bytes;
    const uint8_t *scales;
    size_t scale_bytes;
    size_t count;
    unsigned format;
} kru_kfp_view;

/* One E8M0 scale per 32 elements, including a final partial block. */
size_t kru_kfp_scale_bytes(size_t count);

/* Encodes finite binary32 bits with current-block max scaling and
   nearest-even rounding. Writes count values and kru_kfp_scale_bytes(count)
   scales. Writable spans must be disjoint. Zero count accepts null buffers
   with zero capacities. See runtime/kfp169/README.md for the exact recipe. */
int kru_kfp_quantize(const uint32_t *bits, size_t count, uint8_t *values,
                     size_t value_bytes, uint8_t *scales, size_t scale_bytes,
                     unsigned format);

/* Decodes finite FP8 and E8M0 to binary32 bits, with signed infinity on
   binary32 overflow. Input buffers and descriptor must be readable. */
int kru_kfp_dequantize(const kru_kfp_view *input, uint32_t *bits, size_t capacity);

/* Exact sum of products of the stored values, rounded once to binary64
   nearest-even. Mixed formats are supported. Exact zero returns +0.
   Memory is caller-owned, errors preserve every output byte, and input
   views may share storage. See the README for the validated span contract. */
int kru_kfp_dot(const kru_kfp_view *a, const kru_kfp_view *b, uint64_t *result_bits);

#ifdef __cplusplus
}
#endif
#endif
