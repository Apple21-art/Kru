#ifndef KRU_CORE170_H
#define KRU_CORE170_H
/* Native-only x86-64 SysV ABI. Linux-specific I/O functions.
 * No dependency on libc is introduced into the object or normal Kru compiler.
 * Pointer validity and mapped memory remain caller responsibilities. */
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif
int64_t kru_memmove170(void *dest,const void *source,uint64_t size);
int64_t kru_memzero170(void *dest,uint64_t size);
/* 0 equal, 1 different, -22 invalid. NOT constant time. */
int64_t kru_memequal170(const void *a,const void *b,uint64_t size);
/* Return 0 on complete success or negative Linux errno.
 * write_all may commit a prefix of bytes before returning an error. */
int64_t kru_linux_write_all170(int fd,const void *src,uint64_t size);
/* Returns 0 on success, -errno on failure; *nread updated only on success. */
int64_t kru_linux_read_some170(int fd,void *dst,uint64_t capacity,uint64_t *nread);
#ifdef __cplusplus
}
#endif
#endif
