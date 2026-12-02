/* Kru R51 native exact limb ABI: no heap, syscalls, threads, or imported symbols.
 * For n=0 accepts null pointers. For n<=32, scratch is optional.
 * For n>32 caller MUST provide >= kru_mp51_scratch_limbs(n) uint64 limbs.
 * a and b may overlap. out and scratch may not overlap any active span.
 * -1 invalid ptr/overflow, -2 alias, -4 insufficient scratch; outputs
 * unmodified on failure. Native Linux AMD64 SysV, little-endian limbs.
 */
#ifndef KRU_MP51_H
#define KRU_MP51_H
#include <stddef.h>
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif
size_t kru_mp51_scratch_limbs(size_t n);
int kru_mp51_mul(const uint64_t *a,const uint64_t *b,uint64_t *out,size_t n,
                 uint64_t *scratch,size_t scratch_n);
#ifdef __cplusplus
}
#endif
#endif
