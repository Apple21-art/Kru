/* Kru R50 experimental native binary80 arithmetic ABI.
 * Each value is exactly 10 LE bytes: IEEE extended 80-bit, explicit integer bit.
 * The C ABI uses byte pointers to avoid 16-byte long-double padding variance.
 * Works on x86-64 x87 hardware; not portable to ARM yet. All destination
 * ranges must not overlap any input (even exact alias); failures never write.
 * Rounding: RNE with 64-bit significand (x87 PC=64), exceptions masked;
 * caller's x87 control word is restored, status flags may be updated.
 * Returns 0 success, -1 invalid span/null, -2 overlap.
 */
#ifndef KRU_F8050_H
#define KRU_F8050_H
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif
int kru_f8050_add(const uint8_t *a, const uint8_t *b, uint8_t *out);
int kru_f8050_sub(const uint8_t *a, const uint8_t *b, uint8_t *out);
int kru_f8050_mul(const uint8_t *a, const uint8_t *b, uint8_t *out);
int kru_f8050_div(const uint8_t *a, const uint8_t *b, uint8_t *out);
int kru_f8050_sqrt(const uint8_t *a, uint8_t *out);
#ifdef __cplusplus
}
#endif
#endif
