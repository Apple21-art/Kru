/* Developer originator for the freestanding x86-64 assembly ledger. */
#include "../../include/kru_kfp169.h"

typedef __int128 wide;
typedef unsigned __int128 uwide;

enum { BLOCK = 32, LIMBS = 10, EXACT_BASE = -286 };

struct format {
    unsigned fraction, bias, max_code, max_exponent;
};
static const struct format formats[] = {{3, 7, 126, 8}, {2, 15, 123, 15}};

struct range { uintptr_t lo, hi; };

static int range_of(const void *p, size_t count, size_t width, struct range *r)
{
    uintptr_t addr = (uintptr_t)p;
    if ((count && !addr) || count > (UINTPTR_MAX - addr) / width)
        return KRU_KFP_INVALID;
    r->lo = addr;
    r->hi = addr + count * width;
    return KRU_KFP_OK;
}

static int overlaps(struct range a, struct range b)
{
    return a.lo < a.hi && b.lo < b.hi && a.lo < b.hi && b.lo < a.hi;
}

size_t kru_kfp_scale_bytes(size_t count)
{
    return count / BLOCK + (count % BLOCK != 0);
}

static size_t width_at(size_t count, size_t start)
{
    size_t remaining = count - start;
    return remaining < BLOCK ? remaining : BLOCK;
}

/* The nonzero finite input becomes an integer in [2^23,2^24) and
 * an unbiased exponent. This includes binary32 subnormals. */
static unsigned normalize32(uint32_t absolute, int *exponent)
{
    unsigned e = absolute >> 23;
    if (e) {
        *exponent = (int)e - 127;
        return (absolute & 0x7fffffu) | 0x800000u;
    }
    unsigned shift = (unsigned)__builtin_clz(absolute) - 8;
    *exponent = -126 - (int)shift;
    return absolute << shift;
}

static unsigned rne(unsigned sig, unsigned shift)
{
    if (shift > 24)
        return 0;
    unsigned half = 1u << (shift - 1);
    return (sig + (half - 1) + ((sig >> shift) & 1)) >> shift;
}

static uint8_t quantize_value(uint32_t raw, int scale, const struct format *format)
{
    unsigned sign = (raw >> 24) & 128;
    unsigned absolute = raw & 0x7fffffffu;
    if (!absolute)
        return (uint8_t)sign;
    int exponent;
    unsigned sig = normalize32(absolute, &exponent);
    int e = exponent - scale + (int)format->bias;
    unsigned shift = 23 - format->fraction;
    unsigned base = 0;
    if (e <= 0)
        shift += (unsigned)(1 - e);
    else
        base = (unsigned)(e - 1) << format->fraction;
    return (uint8_t)(sign | (base + rne(sig, shift)));
}

int kru_kfp_quantize(const uint32_t *bits, size_t count, uint8_t *values,
                     size_t value_bytes, uint8_t *scales, size_t scale_bytes,
                     unsigned type)
{
    struct range input, data, exponent;
    if (type > KRU_KFP_E5M2 ||
        range_of(bits, count, 4, &input) ||
        range_of(values, value_bytes, 1, &data) ||
        range_of(scales, scale_bytes, 1, &exponent))
        return KRU_KFP_INVALID;
    if (value_bytes < count || scale_bytes < kru_kfp_scale_bytes(count))
        return KRU_KFP_CAPACITY;
    if (overlaps(input, data) || overlaps(input, exponent) || overlaps(data, exponent))
        return KRU_KFP_ALIAS;
    unsigned nonfinite = 0;
    for (size_t i = 0; i < count; ++i)
        nonfinite |= (bits[i] & 0x7fffffffu) >= 0x7f800000u;
    if (nonfinite)
        return KRU_KFP_NONFINITE;

    const struct format *format = &formats[type];
    for (size_t pos = 0, block = 0; pos < count; ++block) {
        size_t width = width_at(count, pos);
        unsigned largest = 0;
        for (size_t j = 0; j < width; ++j) {
            unsigned magnitude = bits[pos + j] & 0x7fffffffu;
            if (magnitude > largest)
                largest = magnitude;
        }
        int scale = 0;
        if (largest) {
            int e;
            unsigned sig = normalize32(largest, &e);
            /* Both max finite FP8 values have normalized significand 1.75. */
            scale = e - (int)format->max_exponent + (sig > 0xe00000u);
            if (scale < -127)
                scale = -127;
        }
        scales[block] = (uint8_t)(scale + 127);
        for (size_t j = 0; j < width; ++j)
            values[pos + j] = quantize_value(bits[pos + j], scale, format);
        pos += width;
    }
    return KRU_KFP_OK;
}

struct checked_view {
    struct range descriptor, values, scales;
    const struct format *format;
};

static int validate_view(const kru_kfp_view *v, struct checked_view *check)
{
    if (range_of(v, 1, sizeof(*v), &check->descriptor))
        return KRU_KFP_INVALID;
    if (v->format > KRU_KFP_E5M2 ||
        range_of(v->values, v->value_bytes, 1, &check->values) ||
        range_of(v->scales, v->scale_bytes, 1, &check->scales))
        return KRU_KFP_INVALID;
    if (v->value_bytes < v->count || v->scale_bytes < kru_kfp_scale_bytes(v->count))
        return KRU_KFP_CAPACITY;
    check->format = &formats[v->format];
    return KRU_KFP_OK;
}

static int overlaps_view(struct range out, const struct checked_view *check)
{
    return overlaps(out, check->descriptor) || overlaps(out, check->values) ||
           overlaps(out, check->scales);
}

/* Every finite FP8 value is an integer in units of the smallest positive
 * subnormal, 2^(-9) for E4M3FN and 2^(-16) for E5M2. */
static uint32_t magnitude8(uint8_t code, const struct format *format)
{
    unsigned fraction = format->fraction;
    unsigned exp = (code & 127) >> fraction;
    unsigned sig = code & ((1u << fraction) - 1);
    if (exp)
        return (sig | (1u << fraction)) << (exp - 1);
    return sig;
}

static int unit(const struct format *format)
{
    return 1 - (int)format->bias - (int)format->fraction;
}

static uint32_t decode32(uint8_t code, int exponent, const struct format *format)
{
    unsigned sign = (uint32_t)(code & 128) << 24;
    unsigned magnitude = magnitude8(code, format);
    if (!magnitude)
        return sign;
    int msb = 31 - __builtin_clz(magnitude);
    int e = exponent + msb;
    if (e > 127)
        return sign | 0x7f800000u;
    unsigned sig = msb <= 23 ? magnitude << (23 - msb) : magnitude >> (msb - 23);
    if (e >= -126)
        return sign | ((unsigned)(e + 127) << 23) | (sig & 0x7fffffu);
    /* The smallest decoded nonzero number is 2^-143, and every FP8
     * significand fits exactly in binary32 even at scale 2^-127. */
    return sign | (sig >> (-126 - e));
}

int kru_kfp_dequantize(const kru_kfp_view *v, uint32_t *bits, size_t capacity)
{
    struct checked_view input;
    struct range out;
    int status = validate_view(v, &input);
    if (status)
        return status;
    if (range_of(bits, capacity, 4, &out))
        return KRU_KFP_INVALID;
    if (capacity < v->count)
        return KRU_KFP_CAPACITY;
    if (overlaps_view(out, &input))
        return KRU_KFP_ALIAS;
    const struct format *format = input.format;
    for (size_t i = 0; i < kru_kfp_scale_bytes(v->count); ++i)
        if (v->scales[i] == 255)
            return KRU_KFP_NONFINITE;
    for (size_t i = 0; i < v->count; ++i)
        if ((v->values[i] & 127) > format->max_code)
            return KRU_KFP_NONFINITE;
    int base = unit(format) - 127;
    for (size_t pos = 0, block = 0; pos < v->count; ++block) {
        size_t width = width_at(v->count, pos);
        int exponent = base + v->scales[block];
        for (size_t j = 0; j < width; ++j)
            bits[pos + j] = decode32(v->values[pos + j], exponent, format);
        pos += width;
    }
    return KRU_KFP_OK;
}

#include "dot_tables.inc"

static int64_t signed8(uint8_t code, const uint32_t *table)
{
    int64_t sign = -(int64_t)(code >> 7);
    return ((int64_t)table[code & 127] ^ sign) - sign;
}

static void add_word(uint64_t *limbs, unsigned index, uint64_t value)
{
    while (value) {
        uint64_t old = limbs[index];
        limbs[index] = old + value;
        value = limbs[index] < old;
        ++index;
    }
}

/* Every product is an integer multiple of 2^-286 and has magnitude
 * below 2^286. Even SIZE_MAX terms require fewer than 640 bits.
 * Summing each sign separately avoids propagating sign extension. */
static void add_block(uint64_t *limbs, uwide magnitude, unsigned shift)
{
    unsigned word = shift >> 6, bits = shift & 63;
    uint64_t low = (uint64_t)magnitude;
    uint64_t high = (uint64_t)(magnitude >> 64);
    if (!bits) {
        add_word(limbs, word, low);
        add_word(limbs, word + 1, high);
    } else {
        add_word(limbs, word, low << bits);
        add_word(limbs, word + 1, (high << bits) | (low >> (64 - bits)));
        add_word(limbs, word + 2, high >> (64 - bits));
    }
}

static uint64_t round_binary64(uint64_t *positive, uint64_t *negative)
{
    unsigned i = LIMBS;
    do {
        if (!i)
            return 0;
        --i;
    } while (positive[i] == negative[i]);
    uint64_t sign = 0;
    if (positive[i] < negative[i]) {
        uint64_t *swap = positive;
        positive = negative;
        negative = swap;
        sign = UINT64_C(1) << 63;
    }
    unsigned borrow = 0;
    for (unsigned j = 0; j <= i; ++j) {
        uint64_t a = positive[j], b = negative[j];
        positive[j] = a - b - borrow;
        borrow = a < b || (a == b && borrow);
    }
    while (!positive[i])
        --i;
    unsigned msb = i * 64 + 63 - (unsigned)__builtin_clzll(positive[i]);
    uint64_t sig;
    if (msb <= 52) {
        sig = positive[0] << (52 - msb);
    } else {
        unsigned shift = msb - 52, word = shift >> 6, bits = shift & 63;
        sig = positive[word] >> bits;
        if (bits && word < i)
            sig |= positive[word + 1] << (64 - bits);
        unsigned guard_index = shift - 1;
        unsigned guard_word = guard_index >> 6, guard_bit = guard_index & 63;
        uint64_t below = (UINT64_C(1) << guard_bit) - 1;
        if ((positive[guard_word] >> guard_bit) & 1) {
            uint64_t sticky = positive[guard_word] & below;
            for (unsigned j = 0; j < guard_word; ++j)
                sticky |= positive[j];
            sig += (sticky != 0 || (sig & 1));
        }
    }
    /* Adding the significand carries correctly when rounding yields 2^53. */
    uint64_t exponent = (uint64_t)((int)msb + EXACT_BASE + 1022) << 52;
    return sign | (exponent + sig);
}

int kru_kfp_dot(const kru_kfp_view *a, const kru_kfp_view *b, uint64_t *result)
{
    struct checked_view av, bv;
    struct range out;
    int status = validate_view(a, &av);
    if (status)
        return status;
    status = validate_view(b, &bv);
    if (status)
        return status;
    if (a->count != b->count || range_of(result, 1, 8, &out))
        return KRU_KFP_INVALID;
    if (overlaps_view(out, &av) || overlaps_view(out, &bv))
        return KRU_KFP_ALIAS;
    uint64_t positive[LIMBS] = {0}, negative[LIMBS] = {0};
    int shift_base = unit(av.format) + unit(bv.format) - 254 - EXACT_BASE;
    const uint32_t *at = dot_magnitude[a->format], *bt = dot_magnitude[b->format];
    int both_wide = a->format == KRU_KFP_E5M2 && b->format == KRU_KFP_E5M2;
    for (size_t pos = 0, block = 0; pos < a->count; ++block) {
        unsigned ascale = a->scales[block], bscale = b->scales[block];
        if (ascale == 255 || bscale == 255)
            return KRU_KFP_NONFINITE;
        size_t width = width_at(a->count, pos);
        wide sum = 0;
        int64_t narrow = 0;
        for (size_t j = 0; j < width; ++j) {
            uint8_t ac = a->values[pos + j], bc = b->values[pos + j];
            if ((ac & 127) > av.format->max_code || (bc & 127) > bv.format->max_code)
                return KRU_KFP_NONFINITE;
            int64_t x = signed8(ac, at), y = signed8(bc, bt);
            if (both_wide)
                sum += (wide)x * y;
            else
                narrow += x * y;
        }
        if (!both_wide)
            sum = narrow;
        unsigned shift = (unsigned)shift_base + ascale + bscale;
        if (sum < 0)
            add_block(negative, (uwide)-sum, shift);
        else if (sum)
            add_block(positive, (uwide)sum, shift);
        pos += width;
    }
    *result = round_binary64(positive, negative);
    return KRU_KFP_OK;
}
