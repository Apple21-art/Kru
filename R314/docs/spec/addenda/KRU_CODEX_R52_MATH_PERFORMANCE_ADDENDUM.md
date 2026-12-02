# Kru Codex proposed R52 performance addendum — implementation status

This is a **proposed extension and implementation record**, not a replacement
for the normative Revised 6 Codex.

## Implemented native ABI

`kru_mp52_mul` performs unsigned, equal-width arbitrary-limb integer
multiplication, returning a complete unsigned `2*n`-limb product. Its public
contract checks pointer spans and rejects incompatible overlapping buffers
without modifying output. It takes caller-owned scratch memory sized by
`kru_mp52_scratch_limbs` and performs no internal allocation.

The algorithm is size-specialized: schoolbook, Karatsuba, and Toom-3. All limb
arithmetic is exact modulo base 2^64 with checked/interpolated carries, and
multiplication returns the entire product rather than silently truncating it.
Division by 2 and 3 in interpolation is exact and does not involve floating
point, retaining deterministic output across compliant x86-64 targets.

## Not implemented

Direct `.kru` syntax for `BigInt`, signed-magnitude or two's-complement
arbitrary-width signed operations, general multiword division, modular power,
Toom-4/Toom-6/FFT multiplication, higher-precision transcendentals,
correct-rounding `BigFloat`, and source-level HIR/SSA/Machine integration.
The remaining work is substantial and cannot be inferred from this native ABI.

## Expected future `kru::num` integration

Provide first-party `BigUint`/`BigInt` operations through explicit ownership and
allocator-aware APIs; generated callers should query exact scratch requirements,
reuse workspace between related operations, avoid intermediate allocations,
maintain strict alias checking, and return errors rather than corrupting memory.
Runtime algorithms should be selected by reproducible tuning per target family,
not assume one set of cutovers beats GMP universally.
