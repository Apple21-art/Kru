# Kru Revised 6 Codex — R51 Math Performance Addendum (non-normative proposal)

The original Revised 6 Codex is preserved unchanged. This addition records **implemented native behavior** separately from **proposed language semantics**.

## Implemented R51 native behavior

- Exact unsigned multiprecision multiplication on 64-bit little-endian limbs.
- Full `2*n`-limb results; operands may alias each other, but neither output nor scratch may overlap active inputs or each other.
- Size-dependent schoolbook and recursive Karatsuba; the internal threshold was benchmarked on the available AMD EPYC VM.
- Explicit caller-owned scratch, capacity and pointer-range checks, no hidden allocation or linker dependency.
- Deterministic bit patterns independent of CPU SIMD instruction availability.

## Proposed standard library and syntax — NOT IMPLEMENTED

- `BigUint` and sign-magnitude `BigInt` own/borrow limb buffers via Kru's actual ownership and allocator model.
- `BigUint.mul_into(a,b,out,scratch)` for explicit reuse; a convenience `a*b` may allocate through a visible allocator context when specified.
- `BigFloat<P>` with explicit precision, correct rounding and tracked temporaries; binary128 implemented as a proper arithmetic format, not a cast through `f64`.
- `Decimal`, `Rational`, `Complex`, interval and matrix arithmetic with well-defined exceptional values, scalar/packed conversions, and reproducible reductions.
- Multialgorithm multiplication (Toom-3/4/FFT for huge operands), division with normalized multi-limb divisors, modular arithmetic, exponentiation and first-party transcendental functions.

## Acceptance gates

- Exact full-width products for random, patterned, maximum limb values at odd/even widths.
- Pairwise evidence against Python big integers and GMP across cache tiers and multi-machine CPU families.
- No partial mutations on invalid memory spans, illegal aliases or undersized scratch.
- Explicit allocation instrumentation across user-facing operations; no hidden leaks.
- Compiler-generated `.kru` use through typed HIR / SSA / Machine IR—not an inaccessible external library ABI.
