# Kru Mathematical Foundation — R50 experimental Codex addendum

**Authority:** Original `KRU_CODEX_1_0_CANDIDATE_REVISED_6.txt` remains unchanged. This document is an extension proposal, not evidence of language-level implementation or an amendment to normative existing semantics.

## Design contract

A diverse Kru math ecosystem must support exact integers, fixed-precision and arbitrary-precision floating point, decimals, rationals, complex numbers, matrices/tensors, and robust numerics without forcing users to find external dependencies. That does **not** mean silently allocating or silently losing precision.

Proposed standard namespaces:

- `kru::num`: primitive checked/wrapping/saturating arithmetic, `u256`/`i256`, `BigUint`/`BigInt`, explicit representation conversions, parsing and formatting.
- `kru::math`: float elementary functions, transcendental functions, numerical constants, rounding environments, intervals, special functions.
- `kru::math::exact`: normalized rationals, full-precision division, integer powers and number theory.
- `kru::math::precise`: binary128, arbitrary `BigFloat`, explicit precision/rounding contexts and reproducible reduction primitives.
- `kru::math::tensor`: contiguous and strided typed arrays, broadcasting, reduction, mixed-precision kernels and explicit accumulation types.

**No implicit lossy promotions:** `f8e4m3fn`, `f8e5m2`, `f16`, `bf16`, `f32`, `f64`, `f80`, `f128`, `f256` each have distinct type IDs. Low-precision storage and compute formats must be distinguished. Runtime casts specify rounding and overflow policy. No default `fast-math` reassociation.

**Memory:** caller-managed arenas or ownership checked containers are mandatory for variable precision; the native limb engine never allocates. High-level ergonomic API will be able to infer a standard arena **only where the language explicitly documents allocation behavior**. Borrowed inputs and mutable outputs must carry provenance, lengths and non-overlap guarantees. Panic/return paths release owned allocations.

**Portable floating behavior:** binary80 is a target-specific x87 format; x86-64 source lowering must gate it separately from software portable implementations. Binary128 requires 113-bit precision and correctly rounded operations, not an `f64` wrapper. Arbitrary-precision `BigFloat` needs independent rounding modes, explicit exponent range and accuracy tests against MPFR, including subnormals and special values.

**Packed formats:** `i4`/`u4` storage remains nibble-packed with explicit read/modify/write access. R49 FP8 policies and exhaustive decodes remain valid. No generalized `fp8` scalar type.

## Implemented in the R50 native object (not language syntax)

All integer arrays are little-endian `uint64` limbs with *explicit caller-provided storage*:

| Native ABI | Semantics | Result/error |
|---|---|---|
| `kru_mp50_add(a,b,out,n)` | exact n-limb sum modulo 2^(64n) | 0/1 carry; -1 bad span, -2 alias |
| `kru_mp50_sub(a,b,out,n)` | exact n-limb difference modulo 2^(64n) | 0/1 borrow; -1/-2 |
| `kru_mp50_mul(a,b,out,n)` | exact product from two n-limb unsigned values into 2n limbs | 0; -1/-2 |
| `kru_mp50_div_word(a,quotient,n,d,rem)` | exact unsigned division by one 64-bit word | 0; -1/-2/-3 zero divisor |
| `kru_f8050_add/sub/mul/div(a,b,out)` | x87 native 80-bit arithmetic on 10-byte binary80 values | 0; -1/-2 |
| `kru_f8050_sqrt(a,out)` | x87 square root | 0; -1/-2 |

Failures are detected before output mutation; invalid counts and pointer-wrap ranges rejected. For n=0, integer calls never dereference buffers. `add/sub` return carry/borrow separately so a future high-level `BigUint` can grow its allocation on overflow. `f80` temporarily sets x87 precision to 64 significand bits with round-to-nearest/ties-even and masked exceptions, restores the caller's control word, and may update hardware FP status flags. Internal heap allocations, syscalls and thread creation: none.

**Limitations:** `mul` is O(n²) schoolbook multiplication and loses badly to GMP at large sizes. There is no general multiword division, signed-magnitude BigInt, fixed-point decimal, transcendental function, binary128, BigFloat, Rational, Complex, factorial, BLAS, source `u256`, or direct `.kru` imports of these functions. These are future engineering requirements, not passing features.

## Architecture/acceptance sequence

1. **Bring scalar type IDs into normal `.kru` syntax and the unified HIR → SSA → Machine IR.** Solve widths, classes, declarations, casts, typed memory operations and ABI so math functions are callable without manually constructing C ABI buffers.
2. **Implement built-in `u256/i256` and `BigUint/BigInt`:** signed compare, shifts, negation, full-width divide/rem, normalization, parse/format, constant-time variants where necessary, Karatsuba/Toom thresholds and zero-allocation fast paths for small operands.
3. **Implement software binary128 and a correctly rounded BigFloat:** use precision/exponent context, nearest-even and directed rounding. Exhaustive rounding-class oracle versus MPFR; no libc or MPFR runtime dependency.
4. **Implement Decimal128/BigDecimal, rational/complex/interval math:** precise semantics, transparent rounding and allocation, explicit overflow and divide-by-zero handling.
5. **High-throughput tensors and scalar math:** vectorize and fuse where legal, preserve deterministic reduction option, optimize cache/NUMA/thread scheduling; compare to GMP, MPFR, GCC, NumPy, oneDNN and BLIS with equal semantics and core budgets.
6. **Safety and portability:** full alias and bounds proofs, unwind cleanup, ASan/UBSan/Valgrind development checks, exhaustive small-width and random big-width differential tests, Intel/AMD/ARM behavioral matrix and a full system leak campaign.

Proposed examples, **NOT yet accepted Kru source**:

```rust
let exact: BigUint = BigUint::pow(2, 1000000);
let decimal: Decimal128 = Decimal128::parse("0.10000000000000000001")?;
let pi: BigFloat<4096> = math::precise::pi(round: nearest_even);
let weights: Tensor<f8e4m3fn, 2> = ...;
let result: Tensor<f32,2> = math::tensor::matmul(weights, activations,
                                      accumulate: f32);
```

## References / rationale

GMP's `mpn_add_n`, `mpn_addmul_1`, `mpn_mul_basecase` and subquadratic multiplication thresholds guide integer internals. MPFR's target-precision rounding contract guides future BigFloat. The R49 FP8 specification remains a distinct addendum. None is a hidden runtime dependency of normal Kru builds.
