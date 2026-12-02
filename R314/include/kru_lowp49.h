/* R49 experimental native low-precision ABI; not yet Kru language types.
 * All functions are SysV x86-64, Linux x86-64; no libc or heap required.
 * src and dst must not overlap; on failure output bytes are untouched.
 * Return 0 success, -1 pointer/length error, -2 alias overlap,
 * -3 an i4/u4 element out of range. For n=0, null pointers are permitted.
 * n is number of elements (not bytes). The caller owns both buffers.
 */
#ifndef KRU_LOWP49_H
#define KRU_LOWP49_H
#include <stddef.h>
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif
int kru_lp49_f32_to_f16(const float*, uint16_t*, size_t);
int kru_lp49_f16_to_f32(const uint16_t*, float*, size_t);
int kru_lp49_f32_to_bf16(const float*, uint16_t*, size_t);
int kru_lp49_bf16_to_f32(const uint16_t*, float*, size_t);
int kru_lp49_f32_to_e4m3fn(const float*, uint8_t*, size_t);
int kru_lp49_e4m3fn_to_f32(const uint8_t*, float*, size_t);
int kru_lp49_f32_to_e5m2(const float*, uint8_t*, size_t);
int kru_lp49_e5m2_to_f32(const uint8_t*, float*, size_t);
int kru_lp49_pack_i4(const int8_t*, uint8_t*, size_t);
int kru_lp49_unpack_i4(const uint8_t*, int8_t*, size_t);
int kru_lp49_pack_u4(const uint8_t*, uint8_t*, size_t);
int kru_lp49_unpack_u4(const uint8_t*, uint8_t*, size_t);
#ifdef __cplusplus
}
#endif
#endif
