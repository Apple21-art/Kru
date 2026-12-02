#ifndef KRU_CORE172_H
#define KRU_CORE172_H
/* Kru R172 optional freestanding Linux x86-64 SysV native ABI.
 * NO libc dependency in the object. A C header is supplied only to document
 * and independently test the calling contract, not as a runtime requirement.
 * All return 0 on success or a negative Linux errno. Outputs remain unchanged
 * on synchronous argument rejection, except *written on partial I/O errors.
 * Calling with invalid / unmapped user pointers still risks SIGSEGV: a native
 * syscall cannot validate arbitrary host memory addresses in advance.
 */
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif

typedef struct kru_arena172 {
    void *base;
    uint64_t capacity;
    uint64_t used;
} kru_arena172;

int64_t kru_mem_map172(uint64_t bytes, void **result);
int64_t kru_mem_unmap172(void *base, uint64_t bytes);
/* PROT_* is a Linux bitmask 0..7; writable+executable requests reject -EINVAL. */
int64_t kru_mem_protect172(void *base, uint64_t bytes, int prot);

int64_t kru_arena_init172(kru_arena172 *arena, uint64_t bytes);
/* Alignment must be a power of two in [1,4096]. Arena is NOT thread-safe.
 * Returned bytes are valid until reset/drop, and are not cleared on reset. */
int64_t kru_arena_take172(kru_arena172 *arena, uint64_t bytes,
                         uint64_t alignment, void **result);
int64_t kru_arena_reset172(kru_arena172 *arena);
int64_t kru_arena_drop172(kru_arena172 *arena);

int64_t kru_slice172(const void *base, uint64_t len, uint64_t offset,
                    uint64_t count, void **result);
int64_t kru_u8_load172(const void *base,uint64_t len,uint64_t offset,uint32_t *result);
int64_t kru_u8_store172(void *base,uint64_t len,uint64_t offset,uint32_t value);
int64_t kru_i8_load172(const void *base,uint64_t len,uint64_t offset,int32_t *result);
int64_t kru_i8_store172(void *base,uint64_t len,uint64_t offset,int32_t value);
int64_t kru_i16_load172(const void *base,uint64_t len,uint64_t offset,int32_t *result);
int64_t kru_i16_store172(void *base,uint64_t len,uint64_t offset,int32_t value);
int64_t kru_u16_load172(const void *base,uint64_t len,uint64_t offset,uint32_t *result);
int64_t kru_u16_store172(void *base,uint64_t len,uint64_t offset,uint32_t value);
int64_t kru_u32_load172(const void *base,uint64_t len,uint64_t offset,uint32_t *result);
int64_t kru_u32_store172(void *base,uint64_t len,uint64_t offset,uint32_t value);
int64_t kru_le64_load172(const void *base,uint64_t len,uint64_t offset,uint64_t *result);
int64_t kru_le64_store172(void *base,uint64_t len,uint64_t offset,uint64_t value);

/* openat(AT_FDCWD, path,flags,mode), explicit caller-provided Linux flags.
 * Path must be NUL-terminated and accessible; *fd unchanged on failure. */
int64_t kru_file_open172(const char *path, int flags, int mode, int *fd);
/* Do NOT retry close after EINTR: the Linux fd may already be reusable. */
int64_t kru_file_close172(int fd);
/* One positional read (up to MAX_RW_COUNT) with EINTR retry. */
int64_t kru_file_pread172(int fd,void *buffer,uint64_t capacity,
                         uint64_t offset,uint64_t *nread);
/* Loops for all data; partial bytes written are reported even on error.
 * EAGAIN is returned without spinning; no thread-safety guarantee for the fd. */
int64_t kru_file_pwrite_all172(int fd,const void *buffer,uint64_t count,
                              uint64_t offset,uint64_t *nwritten);
/* Monotonic elapsed nanosecond counter; epoch is implementation-specific. */
int64_t kru_clock_mono_ns172(uint64_t *nanoseconds);

#ifdef __cplusplus
}
#endif
#endif
