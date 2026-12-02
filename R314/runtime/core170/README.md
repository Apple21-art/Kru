# core170 — small native memory and I/O foundation

Five SysV x86-64 functions, independently linkable from separate ELF text sections:

- `kru_memmove170` (overlap-safe, forward or reverse `rep movsb`)
- `kru_memzero170` (explicit native zeroing, `rep stosb`)
- `kru_memequal170` (variable-time comparison; **not** an authentication primitive)
- `kru_linux_write_all170` (handles short writes and EINTR; returns other errors)
- `kru_linux_read_some170` (zero-length reads and EOF supported; retries EINTR)

Freestanding code, no C, LLVM, libc, globals, heap or startup dependency. Writable storage is supplied by a native caller. This is **not** yet visible to `.kru` source programs: memory references, data sections and external native calls remain distinct compiler-layer work.

```
./kru runtime object core170 core170.o
python3 tests/r170/test_core170.py
```

Error semantics and prototypes are in `include/kru_core170.h`. The memory functions reject null nonempty spans and 64-bit span overflow, but they cannot detect unmapped pages. Syscalls return negative Linux errno on failure. I/O is not atomic: `write_all` can write a prefix before a later error, and nonblocking `EAGAIN` is returned to the caller. `read_some` changes `*nread` only on success. Neither function owns or closes file descriptors. The runtime is Linux x86-64 only.
