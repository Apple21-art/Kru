#ifndef KRU_CRYPTO169_H
#define KRU_CRYPTO169_H
#include <stddef.h>
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif

/* Linux x86-64, SysV ABI. Sizes and capacities count bytes. Caller supplies
 * mapped readable inputs and writable contexts/outputs for their declared
 * spans. Null is accepted for empty data and zero-length outputs only. The
 * functions check null, unsigned address wrap, length limits and overlap.
 * Output/context spans include their full capacities and must be disjoint
 * from all other spans in the call. Read-only spans may overlap. Context
 * storage is 8-byte aligned. Bytes beyond a result or context are unchanged.
 * Validation failures leave outputs and valid contexts unchanged.
 */
enum {
    KRU_CRYPTO169_OK = 0,
    KRU_CRYPTO169_INVALID = -1,
    KRU_CRYPTO169_ALIAS = -2,
    KRU_CRYPTO169_CAPACITY = -3,
    KRU_CRYPTO169_STATE = -4,
    KRU_CRYPTO169_LENGTH = -5,
    KRU_CRYPTO169_OS = -6,
    KRU_CRYPTO169_AUTH = -7
};

#define KRU_CRYPTO169_SHA256_DIGEST_BYTES 32u
#define KRU_CRYPTO169_SHA256_CTX_BYTES 120u
#define KRU_CRYPTO169_HKDF_SHA256_MAX_BYTES 8160u

typedef struct { uint64_t opaque[15]; } kru_crypto169_sha256_context;

/* Init starts or resets a context. Update accepts at most 2^61-1 total bytes.
 * Final writes a 32-byte digest and clears the context. Clear can discard a
 * live or inactive context. Init is required before each new stream. Keep
 * context storage private to a single caller and use it only through this API.
 */
int kru_crypto169_sha256_init(void *ctx, size_t ctx_cap);
int kru_crypto169_sha256_update(void *ctx, size_t ctx_cap, const void *data, size_t len);
int kru_crypto169_sha256_final(void *ctx, size_t ctx_cap, void *out, size_t out_cap);
int kru_crypto169_sha256_clear(void *ctx, size_t ctx_cap);
int kru_crypto169_sha256(const void *data, size_t len, void *out, size_t out_cap);

#define KRU_CRYPTO169_SHA512_DIGEST_BYTES 64u
#define KRU_CRYPTO169_SHA512_CTX_BYTES 216u
typedef struct { uint64_t opaque[27]; } kru_crypto169_sha512_context;

/* Same lifecycle as SHA-256. SHA-512 accepts up to 2^125-1 total bytes,
 * tracks a 128-bit byte count, and writes a 64-byte digest. */
int kru_crypto169_sha512_init(void *ctx, size_t ctx_cap);
int kru_crypto169_sha512_update(void *ctx, size_t ctx_cap, const void *data, size_t len);
int kru_crypto169_sha512_final(void *ctx, size_t ctx_cap, void *out, size_t out_cap);
int kru_crypto169_sha512_clear(void *ctx, size_t ctx_cap);
int kru_crypto169_sha512(const void *data, size_t len, void *out, size_t out_cap);

/* Full 32-byte HMAC tag. The key may contain up to 2^61-1 bytes and the
 * message up to 2^61-1-64. Verify compares all 32 bytes and returns AUTH on
 * a mismatch. Tag truncation requires a separate protocol-specific API.
 */
int kru_crypto169_hmac_sha256(const void *key, size_t key_len, const void *data, size_t len,
    void *out, size_t out_cap);
int kru_crypto169_hmac_sha256_verify(const void *key, size_t key_len, const void *data, size_t len,
    const void *tag, size_t tag_len);

/* RFC 5869. Empty salt uses the standard zero salt. Extract writes 32 bytes.
 * Expand requires at least 32 PRK bytes, info length <= 2^61-1-97 and
 * out_len <= 8160. Combined applies extract then expand. out_len=0 is valid.
 */
int kru_crypto169_hkdf_sha256_extract(const void *salt, size_t salt_len,
    const void *ikm, size_t ikm_len, void *prk, size_t prk_cap);
int kru_crypto169_hkdf_sha256_expand(const void *prk, size_t prk_len,
    const void *info, size_t info_len, void *out, size_t out_len, size_t out_cap);
int kru_crypto169_hkdf_sha256(const void *salt, size_t salt_len, const void *ikm, size_t ikm_len,
    const void *info, size_t info_len, void *out, size_t out_len, size_t out_cap);

/* Fills out_len bytes using the Linux getrandom syscall with flags=0. Can
 * block during kernel RNG initialization. Retries EINTR and short reads.
 * An OS error returns OS and wipes the prefix received by successful calls.
 * Capacity tails are unchanged. Zero length returns without a syscall.
 */
int kru_crypto169_getrandom(void *out, size_t out_len, size_t out_cap);

#ifdef __cplusplus
}
#endif
#endif
