# Kru Codex — R49 Low-Precision Numeric Extension (Draft)

**Base:** `KRU_CODEX_1_0_CANDIDATE_REVISED_6.txt` (unchanged and authoritative for existing language semantics).
**Status:** Proposed extension and partially implemented native representation ABI, **not** a 1.0 language conformance claim. Existing 1.0 blocker requirements remain mandatory. This proposal does not silently change the Revised 6 language semantics.

## Proposed names, layouts and meanings

| Proposed scalar name | Bits | Format | Storage bytes for one addressable scalar | Packed array rule |
| --- | ---: | --- | ---: | --- |
| `f16` | 16 | IEEE 754 binary16 (1/5/10) | 2 | Little-endian u16 bits |
| `bf16` | 16 | bfloat16 (1/8/7) | 2 | Little-endian u16 bits |
| `f8e4m3fn` | 8 | OCP E4M3FN, 1/4/3, bias 7, no infinity | 1 | Byte |
| `f8e5m2` | 8 | OCP E5M2, 1/5/2, bias 15, IEEE-style infinity | 1 | Byte |
| `i4` | 4 | Signed two's complement, [-8,7] | **To decide**: standalone addressability | Packed low nibble first |
| `u4` | 4 | Unsigned, [0,15] | **To decide** | Packed low nibble first |

`fp8` **is not a scalar type**: E4M3FN and E5M2 have different encoding and overflow rules. `int4` is an informal reference to `i4`; its packed storage semantics are explicit and not a claim that individual nibbles are addressable references.

## Conversions (this R49 native object implements only the functions below)

- `f32 → f16`, `f32 → bf16`: round to nearest, ties to even; `f16` finite overflow to signed infinity, signed zero preserved. On NaN, the output remains NaN and its quiet bit is set; exact NaN payload identity across types is not promised.
- `f32 → f8e4m3fn`: nearest-even rounding; finite overflow and signed infinities **saturate** at ±448 under R49's specified conversion operation. NaNs become canonical signed NaN. The SAT policy is an explicit cast policy, not an assertion that all OCP FP8 hardware must saturate.
- `f32 → f8e5m2`: nearest-even; overflow maps to signed infinity; NaNs become canonical signed NaN; zero retains sign.
- All four decode into `f32` exactly for finite source values; signaling NaNs may be quieted. No FP8 arithmetic implementation is claimed: decoding, operating at an explicitly chosen compute precision, and re-encoding is not identical to native FP8 arithmetic if rounding boundaries differ.
- `pack_i4`, `pack_u4` require each *input byte* to contain a value in range. Two nibbles per output byte, low nibble first. An odd final element leaves the upper nibble zero. `unpack_i4` sign-extends nibbles; `unpack_u4` zero-extends. All input is validated before pack output is modified, so range errors preserve the destination.
- The native ABI rejects partially or wholly overlapping source/destination buffers for conversions and packing; no implicit allocations, staging, or hidden copies. A zero-element operation accepts null pointers. The source-language borrow/alias checker remains unimplemented.

## Proposed future source semantics (not implemented in R49)

- Numeric casts must be explicit, including rounding/overflow policy where ambiguous. `f32`, `f64`, `f16`, `bf16` and both FP8 formats remain distinct scalar types. No implicit promotion that silently discards bits.
- Floating arithmetic and reductions require documented accumulation types (often `f32` for low precision), rounding points, NaN semantics and reproducibility policy. Automatic fast-math reassociation remains prohibited without an opt-in.
- General `i4`/`u4` values and references require an explicit decision on addressable scalar layout versus packed-container-only values. Until resolved, native R49 claims **packing APIs only**, not standalone source types.
- A future typed `Tensor<T,N>`/slice API should carry rank, shape, byte strides, lifetime/ownership/provenance, safe bounds, and optional low-precision block scales. It must not silently imply that FP8 storage yields faster arithmetic on CPUs lacking suitable execution hardware.

## 1.0 acceptance gates for these extensions

1. Source lexer, type resolver, HIR, SSA, Machine IR, ABI, and diagnostics accept correctly typed cases, reject invalid casts and preserve declared width without hidden i32 masquerading.
2. Round-trip known vectors, exhaustive small-format decodes and differential rounding tests pass on both Intel and AMD CPUs, including platforms without F16C/AVX/AVX-512.
3. Full pipeline array/slice ownership, aliasing, panic safety, and memory SSA tests pass; C-compatible external ABI and packed layout are declared explicitly.
4. Performance corpus contains tiny / cache-resident / 64 MiB / multi-GiB cases; compare GCC and NumPy/ml_dtypes on the same machine with precise workload semantics.
5. Tested cross-machine bit behavior (including NaNs, signed zero, subnormals, nearest-even ties) is deterministic under the declared mode; real data workloads provide measurable bandwidth/latency benefits.

**R49 status:** Only the native conversion/storage ABI and its oracle are present. Source types, float arithmetic IR, ownership, general arrays, and all other Revised 6 blockers remain incomplete.
