#ifndef KRU_CRYPTOAEAD169_H
#define KRU_CRYPTOAEAD169_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

enum {
    KRU_AEAD169_OK = 0,
    KRU_AEAD169_INVALID = -1,
    KRU_AEAD169_ALIAS = -2,
    KRU_AEAD169_CAPACITY = -3,
    KRU_AEAD169_AUTH = -4,
    KRU_AEAD169_KEY_BYTES = 32,
    KRU_AEAD169_NONCE_BYTES = 12,
    KRU_AEAD169_TAG_BYTES = 16
};

#define KRU_AEAD169_MAX_TEXT_BYTES UINT64_C(274877906880)

/* RFC 8439 ChaCha20-Poly1305 with a detached 16-byte tag, Linux x86-64 SysV.
 * For each seal, supply a nonce unique under the key. Keep inputs stable
 * throughout the call. The caller supplies readable/writable mapped spans
 * of the stated lengths. Spans can be byte-aligned. A zero-length span can
 * be null. Key, nonce and tag always occupy their full fixed sizes.
 *
 * The full output capacity is checked for overflow and aliasing. The output
 * span can share the exact starting address of the text input for in-place
 * use. Otherwise it must be disjoint from the text. It must be disjoint from
 * the tag, AAD, key and nonce in either case. Seal's tag output must also
 * be disjoint from every input. Read-only spans can overlap each other.
 *
 * INVALID covers excessive text length, missing nonempty spans and address
 * wraparound. CAPACITY means the output capacity is smaller than the text.
 * ALIAS covers forbidden overlap. Open returns AUTH for tag mismatch and
 * authenticates all ciphertext and AAD before writing plaintext. Errors
 * preserve both outputs, including in-place input bytes. Success writes
 * exactly text_len bytes and preserves the capacity tail.
 */
int kru_aead169_seal(uint8_t *ciphertext, size_t ciphertext_cap,
                     uint8_t tag[KRU_AEAD169_TAG_BYTES],
                     const uint8_t *plaintext, size_t text_len,
                     const uint8_t *aad, size_t aad_len,
                     const uint8_t key[KRU_AEAD169_KEY_BYTES],
                     const uint8_t nonce[KRU_AEAD169_NONCE_BYTES]);

int kru_aead169_open(uint8_t *plaintext, size_t plaintext_cap,
                     const uint8_t tag[KRU_AEAD169_TAG_BYTES],
                     const uint8_t *ciphertext, size_t text_len,
                     const uint8_t *aad, size_t aad_len,
                     const uint8_t key[KRU_AEAD169_KEY_BYTES],
                     const uint8_t nonce[KRU_AEAD169_NONCE_BYTES]);

#ifdef __cplusplus
}
#endif
#endif
