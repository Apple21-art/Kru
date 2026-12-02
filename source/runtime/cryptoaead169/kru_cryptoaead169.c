/* First-party development ledger for RFC 8439 ChaCha20-Poly1305.
 * Normal Kru builds reconstruct the object originated from the assembly
 * ledger. This C source is only used for offline development origination.
 */

#include "kru_cryptoaead169.h"

_Static_assert(SIZE_MAX == UINT64_MAX, "64-bit size_t required");
_Static_assert(UINTPTR_MAX == UINT64_MAX, "64-bit addresses required");

struct span {
    uintptr_t start;
    uintptr_t end;
};

static int make_span(struct span *span, const void *base, size_t len)
{
    uintptr_t start = (uintptr_t)base;
    if ((len != 0 && start == 0) || len > UINTPTR_MAX - start)
        return 0;
    span->start = start;
    span->end = start + len;
    return 1;
}

static int overlaps(struct span a, struct span b)
{
    return a.start < a.end && b.start < b.end &&
           a.start < b.end && b.start < a.end;
}

static __attribute__((noinline)) int validate(
    const uint8_t *out, size_t out_cap, const uint8_t *tag,
    const uint8_t *text, size_t text_len, const uint8_t *aad, size_t aad_len,
    const uint8_t *key, const uint8_t *nonce, int sealing)
{
    struct span dst, auth, msg, extra, secret, iv;
    if (text_len > KRU_AEAD169_MAX_TEXT_BYTES ||
        !make_span(&dst, out, out_cap) ||
        !make_span(&auth, tag, KRU_AEAD169_TAG_BYTES) ||
        !make_span(&msg, text, text_len) ||
        !make_span(&extra, aad, aad_len) ||
        !make_span(&secret, key, KRU_AEAD169_KEY_BYTES) ||
        !make_span(&iv, nonce, KRU_AEAD169_NONCE_BYTES))
        return KRU_AEAD169_INVALID;
    if (out_cap < text_len)
        return KRU_AEAD169_CAPACITY;
    if ((out != text && overlaps(dst, msg)) || overlaps(dst, auth) ||
        overlaps(dst, extra) || overlaps(dst, secret) || overlaps(dst, iv))
        return KRU_AEAD169_ALIAS;
    if (sealing && (overlaps(auth, msg) || overlaps(auth, extra) ||
                    overlaps(auth, secret) || overlaps(auth, iv)))
        return KRU_AEAD169_ALIAS;
    return KRU_AEAD169_OK;
}

static uint32_t load32(const uint8_t *bytes)
{
    return (uint32_t)bytes[0] | ((uint32_t)bytes[1] << 8) |
           ((uint32_t)bytes[2] << 16) | ((uint32_t)bytes[3] << 24);
}

static uint64_t load64(const uint8_t *bytes)
{
    return load32(bytes) | ((uint64_t)load32(bytes + 4) << 32);
}

static void store32(uint8_t *bytes, uint32_t word)
{
    bytes[0] = (uint8_t)word;
    bytes[1] = (uint8_t)(word >> 8);
    bytes[2] = (uint8_t)(word >> 16);
    bytes[3] = (uint8_t)(word >> 24);
}

static void store64(uint8_t *bytes, uint64_t word)
{
    store32(bytes, (uint32_t)word);
    store32(bytes + 4, (uint32_t)(word >> 32));
}

static void erase(void *data, size_t len)
{
    volatile uint8_t *bytes = data;
    for (size_t i = 0; i < len; ++i)
        bytes[i] = 0;
}

static uint32_t rotl32(uint32_t word, unsigned count)
{
    return (word << count) | (word >> (32 - count));
}

static inline void quarter_round(uint32_t x[16], unsigned a, unsigned b,
                                 unsigned c, unsigned d)
{
    x[a] += x[b];
    x[d] = rotl32(x[d] ^ x[a], 16);
    x[c] += x[d];
    x[b] = rotl32(x[b] ^ x[c], 12);
    x[a] += x[b];
    x[d] = rotl32(x[d] ^ x[a], 8);
    x[c] += x[d];
    x[b] = rotl32(x[b] ^ x[c], 7);
}

static void chacha_block(uint8_t out[64], const uint8_t key[32],
                         const uint8_t nonce[12], uint32_t counter)
{
    uint32_t initial[16], x[16];
    initial[0] = UINT32_C(0x61707865);
    initial[1] = UINT32_C(0x3320646e);
    initial[2] = UINT32_C(0x79622d32);
    initial[3] = UINT32_C(0x6b206574);
    for (unsigned i = 0; i < 8; ++i)
        initial[4 + i] = load32(key + 4 * i);
    initial[12] = counter;
    for (unsigned i = 0; i < 3; ++i)
        initial[13 + i] = load32(nonce + 4 * i);
    for (unsigned i = 0; i < 16; ++i)
        x[i] = initial[i];

    for (unsigned round = 0; round < 10; ++round) {
        quarter_round(x, 0, 4, 8, 12);
        quarter_round(x, 1, 5, 9, 13);
        quarter_round(x, 2, 6, 10, 14);
        quarter_round(x, 3, 7, 11, 15);
        quarter_round(x, 0, 5, 10, 15);
        quarter_round(x, 1, 6, 11, 12);
        quarter_round(x, 2, 7, 8, 13);
        quarter_round(x, 3, 4, 9, 14);
    }

    for (unsigned i = 0; i < 16; ++i)
        store32(out + 4 * i, x[i] + initial[i]);
    erase(x, sizeof x);
    erase(initial, sizeof initial);
}

static void chacha_xor(uint8_t *out, const uint8_t *in, size_t len,
                       const uint8_t key[32], const uint8_t nonce[12])
{
    uint8_t block[64];
    uint32_t counter = 1;
    while (len != 0) {
        chacha_block(block, key, nonce, counter);
        size_t take = len < sizeof block ? len : sizeof block;
        for (size_t i = 0; i < take; ++i)
            out[i] = in[i] ^ block[i];
        out += take;
        in += take;
        len -= take;
        if (len != 0)
            ++counter;
    }
    erase(block, sizeof block);
}

#define LIMB_BITS 26
#define LIMB_BASE (UINT32_C(1) << LIMB_BITS)
#define LIMB_MASK (LIMB_BASE - 1)

struct poly1305 {
    uint32_t r[5];
    uint32_t r_times5[4];
    uint32_t h[5];
    uint32_t pad[4];
};

static void poly_init(struct poly1305 *state, const uint8_t one_time_key[32])
{
    /* Decode the RFC clamp mask in five radix-2^26 limbs. */
    state->r[0] = load32(one_time_key) & LIMB_MASK;
    state->r[1] = (load32(one_time_key + 3) >> 2) & UINT32_C(0x3ffff03);
    state->r[2] = (load32(one_time_key + 6) >> 4) & UINT32_C(0x3ffc0ff);
    state->r[3] = (load32(one_time_key + 9) >> 6) & UINT32_C(0x3f03fff);
    state->r[4] = (load32(one_time_key + 12) >> 8) & UINT32_C(0x000fffff);
    for (unsigned i = 0; i < 4; ++i) {
        state->r_times5[i] = 5 * state->r[i + 1];
        state->pad[i] = load32(one_time_key + 16 + 4 * i);
    }
    for (unsigned i = 0; i < 5; ++i)
        state->h[i] = 0;
}

static void poly_block(struct poly1305 *state, const uint8_t block[16])
{
    uint64_t h0 = state->h[0] + (load32(block) & LIMB_MASK);
    uint64_t h1 = state->h[1] + ((load32(block + 3) >> 2) & LIMB_MASK);
    uint64_t h2 = state->h[2] + ((load32(block + 6) >> 4) & LIMB_MASK);
    uint64_t h3 = state->h[3] + ((load32(block + 9) >> 6) & LIMB_MASK);
    /* Every AEAD block includes 16 message bytes, hence the 2^128 term. */
    uint64_t h4 = state->h[4] + (load32(block + 12) >> 8) + (UINT32_C(1) << 24);
    uint64_t r0 = state->r[0], r1 = state->r[1], r2 = state->r[2];
    uint64_t r3 = state->r[3], r4 = state->r[4];
    uint64_t r1x5 = state->r_times5[0], r2x5 = state->r_times5[1];
    uint64_t r3x5 = state->r_times5[2], r4x5 = state->r_times5[3];

    /* Fold terms of degree >= 5 using (2^26)^5 == 5 mod (2^130 - 5).
     * Input limbs after block addition fit 27 bits. Even the folded
     * products fit 56 bits, so each five-term sum fits in uint64_t.
     */
    uint64_t d0 = h0*r0 + h1*r4x5 + h2*r3x5 + h3*r2x5 + h4*r1x5;
    uint64_t d1 = h0*r1 + h1*r0   + h2*r4x5 + h3*r3x5 + h4*r2x5;
    uint64_t d2 = h0*r2 + h1*r1   + h2*r0   + h3*r4x5 + h4*r3x5;
    uint64_t d3 = h0*r3 + h1*r2   + h2*r1   + h3*r0   + h4*r4x5;
    uint64_t d4 = h0*r4 + h1*r3   + h2*r2   + h3*r1   + h4*r0;
    d1 += d0 >> LIMB_BITS;
    d2 += d1 >> LIMB_BITS;
    d3 += d2 >> LIMB_BITS;
    d4 += d3 >> LIMB_BITS;
    uint64_t low = (d0 & LIMB_MASK) + 5 * (d4 >> LIMB_BITS);
    state->h[0] = (uint32_t)(low & LIMB_MASK);
    state->h[1] = (uint32_t)((d1 & LIMB_MASK) + (low >> LIMB_BITS));
    state->h[2] = (uint32_t)(d2 & LIMB_MASK);
    state->h[3] = (uint32_t)(d3 & LIMB_MASK);
    state->h[4] = (uint32_t)(d4 & LIMB_MASK);
}

static void poly_segment(struct poly1305 *state, const uint8_t *data, size_t len)
{
    while (len >= 16) {
        poly_block(state, data);
        data += 16;
        len -= 16;
    }
    if (len != 0) {
        uint8_t padded[16] = {0};
        for (size_t i = 0; i < len; ++i)
            padded[i] = data[i];
        poly_block(state, padded);
        erase(padded, sizeof padded);
    }
}

static void poly_finish(uint8_t tag[16], const struct poly1305 *state)
{
    uint32_t h1 = state->h[1];
    uint32_t h2 = state->h[2] + (h1 >> LIMB_BITS);
    uint32_t h3 = state->h[3] + (h2 >> LIMB_BITS);
    uint32_t h4 = state->h[4] + (h3 >> LIMB_BITS);
    uint32_t h0 = state->h[0] + 5 * (h4 >> LIMB_BITS);
    h1 = (h1 & LIMB_MASK) + (h0 >> LIMB_BITS);
    h0 &= LIMB_MASK;
    h2 &= LIMB_MASK;
    h3 &= LIMB_MASK;
    h4 &= LIMB_MASK;

    /* Subtract p and select the subtraction only when it did not borrow. */
    uint32_t g0 = h0 + 5;
    uint32_t g1 = h1 + (g0 >> LIMB_BITS);
    uint32_t g2 = h2 + (g1 >> LIMB_BITS);
    uint32_t g3 = h3 + (g2 >> LIMB_BITS);
    uint32_t g4 = h4 + (g3 >> LIMB_BITS) - LIMB_BASE;
    uint32_t select = (g4 >> 31) - 1;
    h0 = (h0 & ~select) | (g0 & LIMB_MASK & select);
    h1 = (h1 & ~select) | (g1 & LIMB_MASK & select);
    h2 = (h2 & ~select) | (g2 & LIMB_MASK & select);
    h3 = (h3 & ~select) | (g3 & LIMB_MASK & select);
    h4 = (h4 & ~select) | (g4 & select);

    uint32_t w0 = h0 | (h1 << 26);
    uint32_t w1 = (h1 >> 6) | (h2 << 20);
    uint32_t w2 = (h2 >> 12) | (h3 << 14);
    uint32_t w3 = (h3 >> 18) | (h4 << 8);
    uint64_t sum = (uint64_t)w0 + state->pad[0];
    store32(tag, (uint32_t)sum);
    sum = (uint64_t)w1 + state->pad[1] + (sum >> 32);
    store32(tag + 4, (uint32_t)sum);
    sum = (uint64_t)w2 + state->pad[2] + (sum >> 32);
    store32(tag + 8, (uint32_t)sum);
    sum = (uint64_t)w3 + state->pad[3] + (sum >> 32);
    store32(tag + 12, (uint32_t)sum);
}

static void authenticate(uint8_t tag[16], const uint8_t *ciphertext, size_t text_len,
                         const uint8_t *aad, size_t aad_len,
                         const uint8_t key[32], const uint8_t nonce[12])
{
    struct poly1305 state;
    uint8_t first[64], lengths[16];
    chacha_block(first, key, nonce, 0);
    poly_init(&state, first);
    erase(first, sizeof first);
    poly_segment(&state, aad, aad_len);
    poly_segment(&state, ciphertext, text_len);
    store64(lengths, aad_len);
    store64(lengths + 8, text_len);
    poly_block(&state, lengths);
    poly_finish(tag, &state);
    erase(&state, sizeof state);
}

static __attribute__((noinline)) unsigned tag_difference(
    const uint8_t a[16], const uint8_t b[16])
{
    uint64_t difference = (load64(a) ^ load64(b)) |
                          (load64(a + 8) ^ load64(b + 8));
    /* Keep the combined value opaque so the compiler cannot turn the two
     * halves into comparisons with different return paths. */
    __asm__ volatile ("" : "+r"(difference));
    return difference != 0;
}

int kru_aead169_seal(uint8_t *ciphertext, size_t ciphertext_cap, uint8_t tag[16],
                     const uint8_t *plaintext, size_t text_len,
                     const uint8_t *aad, size_t aad_len,
                     const uint8_t key[32], const uint8_t nonce[12])
{
    int status = validate(ciphertext, ciphertext_cap, tag, plaintext, text_len,
                          aad, aad_len, key, nonce, 1);
    if (status != KRU_AEAD169_OK)
        return status;
    chacha_xor(ciphertext, plaintext, text_len, key, nonce);
    authenticate(tag, ciphertext, text_len, aad, aad_len, key, nonce);
    return KRU_AEAD169_OK;
}

int kru_aead169_open(uint8_t *plaintext, size_t plaintext_cap, const uint8_t tag[16],
                     const uint8_t *ciphertext, size_t text_len,
                     const uint8_t *aad, size_t aad_len,
                     const uint8_t key[32], const uint8_t nonce[12])
{
    int status = validate(plaintext, plaintext_cap, tag, ciphertext, text_len,
                          aad, aad_len, key, nonce, 0);
    if (status != KRU_AEAD169_OK)
        return status;
    uint8_t expected[16];
    authenticate(expected, ciphertext, text_len, aad, aad_len, key, nonce);
    unsigned mismatch = tag_difference(expected, tag);
    erase(expected, sizeof expected);
    if (mismatch)
        return KRU_AEAD169_AUTH;
    chacha_xor(plaintext, ciphertext, text_len, key, nonce);
    return KRU_AEAD169_OK;
}
