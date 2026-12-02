# modword170 — minimal exact 64-bit arithmetic kernels

Freestanding x86-64 assembly; no dependencies on libc, C, LLVM, heap or CPU extensions. The ABI is documented in `include/kru_modword170.h`. There are nine public routines in R171 (seven R170 APIs plus two R171 additions): `mulmod`, `powmod`, reduced-residue `addmod` and `submod`, `divrem`, `gcd` and `isqrt`.

`mulmod` uses hardware `mulq` for an exact 128-bit product and `divq` for the remainder. Where the product's high word is not below the modulus, it first reduces that high word. This prevents the x86 quotient-overflow fault from using `divq` on an unrestricted full-width product. The new `powmod` uses this reduction in a variable-time binary ladder and is **not intended to replace R167's measured Montgomery/CRT implementations** without fair benchmarks. Reduced-residue operations validate `a,b < m`; all pointer-return routines validate non-null output and checked pointer span arithmetic. `divrem` rejects overlapping result regions before writing. Invalid calls return -22 and leave outputs unchanged when the invalidity is detectable without dereferencing an unmapped pointer.

Native delivery:

```
./kru runtime object modword170 modword.o
```

The runtime command validates the pinned image and reconstructs the relocatable object through Kru's native R0/R2 routes. A development-only independent assembler can reproduce the exact object:

```
as --64 -o /tmp/modword170.o runtime/modword170/modword170.S
python3 tests/r170/test_modword170.py
```

`tests/r170/test_modword170.py` compares with Python arbitrary-precision arithmetic on 103,753 deterministic boundary/random assertions. Performance is **not** characterized by those tests. All division, GCD, modular powering and checked argument behavior may be input-dependent in timing.

## R171 additions

- `kru_u64_mulwide171(a,b,&lo,&hi)` returns the complete 128-bit product
  with checked, disjoint output ranges; the high/low pair can serve a
  multiprecision limb core without dynamic allocation.
- `kru_u64_isprime171(n)` returns exactly 0 or 1. Its seven deterministic
  Miller–Rabin witnesses cover **all unsigned 64-bit inputs**, including the
  edge case where a witness is divisible by a small prime. Modular powering
  and multiplication reuse the existing exact routines rather than
  embedding another reducer. The witness set is the Sinclair 64-bit set
  described by Forišek and Jančina (2015, Theorem 3):
  https://ceur-ws.org/Vol-1326/020-Forisek.pdf
  It is input-dependent and NOT a cryptographic primality API.

The compiled relocatable object grew from **1,448 to 2,352 bytes** (+904 bytes)
for these functions plus a 56-byte fixed witness table. The ordinary source
compiler does not load this object unless explicitly requested. The
`tests/r171/regression.py` suite checks exact wide products, primality,
invalid outputs, source optimizer capacity, and hash-pinned reconstruction.
