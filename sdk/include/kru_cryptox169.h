#ifndef KRU_CRYPTOX169_H
#define KRU_CRYPTOX169_H
#include <stddef.h>
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif

enum {
    KRU_CRYPTOX169_OK = 0, KRU_CRYPTOX169_INVALID = -1,
    KRU_CRYPTOX169_ALIAS = -2, KRU_CRYPTOX169_CAPACITY = -3,
    KRU_CRYPTOX169_LOW_ORDER = -7, KRU_CRYPTOX169_BYTES = 32
};

/* RFC 7748 X25519, raw 32-byte scalar and little-endian u-coordinate.
   The output capacity must be disjoint from each readable input span.
   Errors, including the all-zero shared result, preserve the output. */
int kru_cryptox169_x25519(uint8_t *out, size_t capacity,
                         const uint8_t scalar[32], const uint8_t peer[32]);
int kru_cryptox169_x25519_public(uint8_t *out, size_t capacity,
                                const uint8_t scalar[32]);

#ifdef __cplusplus
}
#endif
#endif
