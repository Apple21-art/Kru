# Kru core172 — native memory, narrow-width data and I/O

Freestanding Linux x86-64 assembly. **25 independently linkable SysV ABI
functions**, no C, LLVM, libc, globals, GC, runtime heap manager or extra
compiler pass. This module is optional. It is not embedded in source builds.
The `include/kru_core172.h` file is a native ABI reference only.

- Memory: anonymous writable page mappings, checked unmap and W^X-protected
  mprotect, plus a three-word bump arena with configurable power-of-two
  alignment and reset/drop.
- Views: checked slicing, `u8`, `i8`, `i16`, `u16`, `u32`, and little-endian
  `u64` reads/stores. Narrow reads widen to 32 bits; narrow writes reject
  overflow rather than silently truncating. Signed and unsigned operations
  are separate APIs; no allocation is required.
- I/O: Linux `openat`, `close`, positional `pread`, positional write-all,
  and nanosecond monotonic clock. Offsets are explicit to avoid hidden file
  cursor state; syscalls retry EINTR appropriately (except close). Writes
  report committed bytes even on a later failure.

```sh
./kru runtime object core172 core172.o
python3 tests/r172/test_core172.py
python3 tests/r172/test_front172.py
```

The tested object is 6,056 bytes, and the independent native test checks
131,544 integer ABI, range, mmap, arena, slice, file I/O and clock cases.
The object is distributed as hash-pinned R0/R2 images in `runtime/objects.tsv`.
The installed compiler has no dependency on this object unless explicitly
requested; `--gc-sections` can discard unused routines when linking with
compatible native linkers.

## Boundaries and caveats

This is **not a source-language array, pointer, string or I/O implementation**.
Kru still needs a typed pointer/memory model, correct escape/lifetime rules,
relocatable static data and native symbol binding before these functions can
be called from normal `.kru` source. Native pointers must be valid mapped
memory with matching permissions: bounds arithmetic cannot validate an
arbitrary address. Arenas are caller-owned, unsynchronized and do not zero
storage on reset. Files can change concurrently; no I/O call promises
transactional atomicity. Signed value ranges and page permission rules are
explicit in the header. Runtime object pins verify integrity against the
locally trusted manifest, not publisher authenticity.
