# R109 native low-product machine-code ABI

The production implementation is **the pinned, self-contained ELF64 x86-64
relocatable object** in `libkru_lowmul109.o.hex` / `libkru_lowmul109.bundle.hex`.
No R109 C module is compiled or shipped as an active implementation. On Linux
x86-64, reconstruct the exact object without a host compiler:

    ./kru runtime object lowmul109 /tmp/lowmul109.o

The pinned object contains the R107 BigInt functionality **plus** new R109
entry points. It has no unresolved symbols or imports, is not linked to libc
or GMP, and carries no malloc or kernel syscall requirement. It is distributed
as literal bytes for R0/R2 reconstruction, not as an instruction encoder
running in a host language.

## SysV AMD64 ABI

`size_t kru109_mullo_scratch_limbs(size_t n)`

`int kru109_mullo(const uint64_t *a, const uint64_t *b, uint64_t *out,
size_t n, uint64_t *scratch, size_t cap)`

- Values are little-endian base-2^64 limbs. Exactly **n** limbs are written,
  equal to `(a*b) mod 2^(64*n)`.
- `n==0` returns 0 and touches no memory, including with null pointers.
- `a` and `b` may alias, including squaring; output may NOT overlap either.
- Caller owns output and workspace; no allocations or GC are performed.
- `cap` is the number of available 64-bit limbs in `scratch`, not bytes.
- Scratch must not overlap inputs or output; null scratch is legal only when
  `scratch_limbs(n)==0`.
- 0: success; -1: invalid pointer/size; -2: alias; -4: insufficient scratch.
- Validation errors leave output unchanged.
- The length gate is `n <= SIZE_MAX/16`. This does not guarantee that the
  corresponding huge allocation can actually be made.
- Strictly scalar baseline x86-64 instructions; no BMI2/ADX/AVX dependency.

## Algorithm

Widths <=32 use an original hand-authored triangular base-case kernel.
Intermediate sizes use a truncated divide-and-conquer low-half product with
one first-party full half-product and two recursively truncated cross products.
Widths >=1024 use truncated Toom-3, computing only the c0, c1, and low c2
terms. The module reuses first-party R107 `kru_mp52_mul` machine code; it
neither calls GMP nor includes its implementation.

## Trust boundary and limitations

The optional `lowmul109.S` is a human-auditable assembly mnemonic ledger used
only when intentionally refreezing machine bytes. It is NOT compiled on the
normal Kru build path. `rebuild-dev.sh` uses host *assembler and linker* only
for manual independent verification, never C or GCC. Developer tests use
Python `ctypes` and GMP only as external measurement oracles; these are not
production dependencies.

This is a machine-code runtime extension, **not** a Kru-source self-hosted
compiler. The inherited R97 compiler uses Bash orchestration, and historical
C source ledgers exist in the upstream tree. Neither has been converted by
R109. Arbitrary language semantics, whole-program optimization, and other
architecture targets remain unfinished.
