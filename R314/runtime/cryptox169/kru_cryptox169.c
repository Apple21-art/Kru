/* Offline originator for the assembly ledger. RFC 7748 §5. */
#include "../../include/kru_cryptox169.h"

typedef unsigned __int128 wide;
typedef struct { uint64_t limb[5]; } field;
static const uint64_t mask = (UINT64_C(1) << 51) - 1;
static const field one = {{1,0,0,0,0}};

static uint64_t read64(const uint8_t *bytes)
{
    uint64_t word = 0;
    for (unsigned i = 0; i < 8; ++i)
        word |= (uint64_t)bytes[i] << (8 * i);
    return word;
}

static field decode(const uint8_t *bytes)
{
    return (field){{read64(bytes) & mask, (read64(bytes + 6) >> 3) & mask,
                    (read64(bytes + 12) >> 6) & mask, (read64(bytes + 19) >> 1) & mask,
                    (read64(bytes + 24) >> 12) & mask}};
}

/* Work modulo 2^255 - 19. Two bounded sweeps leave at most a
 * small excess in limb zero, which subsequent products can absorb. */
static field reduce(wide t[5])
{
    for (unsigned pass = 0; pass < 2; ++pass) {
        for (unsigned j = 0; j < 4; ++j) {
            t[j + 1] += t[j] >> 51;
            t[j] &= mask;
        }
        t[0] += 19 * (t[4] >> 51);
        t[4] &= mask;
    }
    return (field){{(uint64_t)t[0],(uint64_t)t[1],(uint64_t)t[2],
                    (uint64_t)t[3],(uint64_t)t[4]}};
}

static field add(field a, field b)
{
    wide t[5];
    for (unsigned i = 0; i < 5; ++i)
        t[i] = (wide)a.limb[i] + b.limb[i];
    return reduce(t);
}

static field subtract(field a, field b)
{
    wide t[5];
    t[0] = a.limb[0] + 2 * (mask - 18) - b.limb[0];
    for (unsigned i = 1; i < 5; ++i)
        t[i] = a.limb[i] + 2 * mask - b.limb[i];
    return reduce(t);
}

/* Share one field multiply across the ladder and inversion. */
static __attribute__((noinline)) field multiply(field a, field b)
{
    wide t[5] = {0};
    for (unsigned i = 0; i < 5; ++i)
        for (unsigned j = 0; j < 5; ++j) {
            unsigned k = i + j;
            wide product = (wide)a.limb[i] * b.limb[j];
            if (k >= 5)
                t[k - 5] += 19 * product;
            else
                t[k] += product;
        }
    return reduce(t);
}

static field square(field a)
{
    return multiply(a, a);
}

static field square_times(field a, unsigned count)
{
    for (unsigned i = 0; i < count; ++i)
        a = square(a);
    return a;
}

static field inverse(field z)
{
    field z2 = square(z);
    field z9 = multiply(square_times(z2, 2), z);
    field z11 = multiply(z9, z2);
    field z5 = multiply(square(z11), z9);            /* z^(2^5-1) */
    field z10 = multiply(square_times(z5, 5), z5);
    field z20 = multiply(square_times(z10, 10), z10);
    field z40 = multiply(square_times(z20, 20), z20);
    field z50 = multiply(square_times(z40, 10), z10);
    field z100 = multiply(square_times(z50, 50), z50);
    field z200 = multiply(square_times(z100, 100), z100);
    field z250 = multiply(square_times(z200, 50), z50);
    return multiply(square_times(z250, 5), z11);      /* z^(2^255-21) */
}

static void conditional_swap(field *a, field *b, unsigned bit)
{
    uint64_t selected = UINT64_C(0) - (uint64_t)bit;
    for (unsigned i = 0; i < 5; ++i) {
        uint64_t delta = (a->limb[i] ^ b->limb[i]) & selected;
        a->limb[i] ^= delta;
        b->limb[i] ^= delta;
    }
}

static void encode(uint8_t out[32], field a)
{
    uint64_t carry = 0;
    for (unsigned i = 0; i < 5; ++i) {
        uint64_t t = a.limb[i] + carry;
        a.limb[i] = t & mask;
        carry = t >> 51;
    }
    /* A wrapped carry requires the incoming excess in limb zero, so its
     * normalized value is at most 18 before this final addition. */
    a.limb[0] += 19 * carry;
    /* Adding 19 modulo 2^255 yields a - p exactly when it carries. */
    uint64_t reduced[5];
    carry = 19;
    for (unsigned i = 0; i < 5; ++i) {
        uint64_t t = a.limb[i] + carry;
        reduced[i] = t & mask;
        carry = t >> 51;
    }
    uint64_t selection = UINT64_C(0) - carry;
    for (unsigned i = 0; i < 5; ++i)
        a.limb[i] = (a.limb[i] & ~selection) | (reduced[i] & selection);
    uint64_t w[4] = {
        a.limb[0] | (a.limb[1] << 51),
        (a.limb[1] >> 13) | (a.limb[2] << 38),
        (a.limb[2] >> 26) | (a.limb[3] << 25),
        (a.limb[3] >> 39) | (a.limb[4] << 12),
    };
    for (unsigned i = 0; i < 32; ++i)
        out[i] = (uint8_t)(w[i / 8] >> (8 * (i % 8)));
}

static void wipe(void *memory, size_t count)
{
    volatile uint8_t *bytes = memory;
    for (size_t i = 0; i < count; ++i)
        bytes[i] = 0;
}

static void ladder(uint8_t result[32], const uint8_t scalar[32], const uint8_t peer[32])
{
    static const field a24 = {{121665,0,0,0,0}};
    struct { field x2, z2, x3, z3; } state = {one, {{0}}, decode(peer), one};
    field x1 = state.x3;
    unsigned swap = 0;
    for (int bit = 254; bit >= 0; --bit) {
        unsigned k = (scalar[bit / 8] >> (bit & 7)) & 1;
        if (bit == 254)
            k = 1;
        if (bit < 3)
            k = 0;
        conditional_swap(&state.x2, &state.x3, swap ^ k);
        conditional_swap(&state.z2, &state.z3, swap ^ k);
        swap = k;
        field a = add(state.x2, state.z2);
        field aa = square(a);
        field b = subtract(state.x2, state.z2);
        field bb = square(b);
        field e = subtract(aa, bb);
        field c = add(state.x3, state.z3);
        field d = subtract(state.x3, state.z3);
        field da = multiply(d, a);
        field cb = multiply(c, b);
        state.x3 = square(add(da, cb));
        state.z3 = multiply(x1, square(subtract(da, cb)));
        state.x2 = multiply(aa, bb);
        state.z2 = multiply(e, add(aa, multiply(e, a24)));
    }
    conditional_swap(&state.x2, &state.x3, swap);
    conditional_swap(&state.z2, &state.z3, swap);
    encode(result, multiply(state.x2, inverse(state.z2)));
    wipe(&state, sizeof(state));
}

static int exchange(uint8_t *out, size_t capacity,
                    const uint8_t scalar[32], const uint8_t peer[32])
{
    uintptr_t o = (uintptr_t)out, s = (uintptr_t)scalar, u = (uintptr_t)peer;
    if (!o || !s || !u || capacity > UINTPTR_MAX - o ||
        32 > UINTPTR_MAX - s || 32 > UINTPTR_MAX - u)
        return KRU_CRYPTOX169_INVALID;
    if (capacity < 32)
        return KRU_CRYPTOX169_CAPACITY;
    if ((o < s + 32 && s < o + capacity) || (o < u + 32 && u < o + capacity))
        return KRU_CRYPTOX169_ALIAS;
    uint8_t result[32];
    ladder(result, scalar, peer);
    unsigned nonzero = 0;
    for (unsigned i = 0; i < 32; ++i)
        nonzero |= result[i];
    if (nonzero)
        for (unsigned i = 0; i < 32; ++i)
            out[i] = result[i];
    wipe(result, sizeof(result));
    return nonzero ? KRU_CRYPTOX169_OK : KRU_CRYPTOX169_LOW_ORDER;
}

int kru_cryptox169_x25519(uint8_t *out, size_t capacity,
                         const uint8_t scalar[32], const uint8_t peer[32])
{
    return exchange(out, capacity, scalar, peer);
}

int kru_cryptox169_x25519_public(uint8_t *out, size_t capacity, const uint8_t scalar[32])
{
    static const uint8_t base[32] = {9};
    return exchange(out, capacity, scalar, base);
}
