# R49 experimental low-precision native ABI

One first-party x86-64 ELF relocatable object, constructed from pinned machine bytes by Kru's existing R0/R2 stages. **This is not the completed `.kru` type system.**

Build (normal build requires only original machine-code stages and standard shell utilities):

```sh
./kru native-bootstrap
./kru numeric49-object build/libkru_lowp49.o
```

Optional independent development oracle: `./kru numeric49-test` (Python, NumPy, ml_dtypes, GNU C linker/assembler for comparison are not part of normal build). Source ledger: `kru_lowp49.S`; generated decode table: `fp8_tables.inc`. The pinned object and its hash are captured in `runtime/objects.tsv`. The C-compatible ABI is declared in `include/kru_lowp49.h`.

For all functions, the third argument is an element count, not bytes. Exact and partial source/output aliasing are rejected without writes; `n=0` allows null pointers. FP8 encoders use direct integer rounding; BF16 has a four-lane baseline SSE2 fast path; binary16 has guarded F16C/AVX eight-lane conversion and a tested software fallback. No allocator, threading, libc calls or syscalls occur in this module. FP8 encode uses bit-exact integer exponent/mantissa rounding; FP8 decode uses exact f32 tables. Signed and unsigned 4-bit packing use nibble little-endian order, with full validation before writes. Return codes are in the public header.

This module intentionally exposes operations as named ABI functions rather than pretending that the source compiler understands `f16`/`bf16`/FP8/i4/u4. The normal HIR → SSA → Machine IR pipeline currently accepts an `i32`-only subset; the typed native compiler integration remains a separate milestone.
