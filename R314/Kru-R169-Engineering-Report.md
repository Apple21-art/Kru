# Kru R169

R169 repairs two valid-source compiler rejections, improves scalar diagnostics and authenticates selected standard-library modules. It extends the floating-point library, adds four native runtime objects and gives the math pack a stable named interface. This release covers the changes and verification below. Several language, numerics and cryptography features from the review remain open.

## Compiler and integrity

| Review item | R169 result |
| --- | --- |
| A1. Multiply after an `else` join | Fixed. Local multiply reuse stops at every block entry. An independently reconstructed repro and 24 signed, unsigned and commuted controls compile and run. |
| A2–A3. Diagnostics | Preserved the mixed `+` and `-` fix. Return, assignment, scalar call type and arity, undefined names, shifts and `&` now identify their cause at the relevant source token. The new tests check nine diagnostics in each of two paths. |
| A4. Register and record ceilings | Partial. The 84-assignment probe builds. At 85 the SSA stage names its 254 Machine virtual-register ceiling. At 127 the frontend reports its limit and line 129. The SSA diagnostic still needs a source map, and the per-function limits remain. |
| A5–A7. Mixed-length multiply, numeric usage and banner | Earlier fixes retained. The full-width bigint entry accepts unequal limb counts, and the numeric CLI has usage text and the current version. |
| A8. Stack overflow | Open. Native non-tail recursion can still reach the process stack limit. |
| C1–C2. Pack IDs and export catalog | Fixed. `FUNCTIONS.tsv` enumerates 76 public math exports. Name selectors survive catalog renumbering. Numeric selectors require `CATALOG-ID:ID` and a matching root. The catalog has 201 authenticated stencils, including private dependencies and provider checks. |
| C3. Möbius encoding | The existing `math160-discrete.md` documents μ(n) + 1 for positive `n`, giving 0, 1 and 2. Zero input has the separate 0 sentinel. |
| C4. Standard-library integrity | The resolver authenticates each selected module's exact copied bytes. It leaves unused modules out of the selection. `KRU_DEV_STDLIB=1` enables editable standard-library development. |
| C5. Metadata and witness files | Normal builds authenticate the compiler images and witnesses on the selected route. `native165.pins` and `fused74.part0.hex` participate in explicit bootstrap or recovery workflows. Cache hits and alternate stage routes can leave release files unread. |
| C6. Aggregate literals | Direct struct-literal call arguments and nested structs remain open. Checked casts inside functions returning a two-register struct now lower correctly, including when the cast result is unused. |

The compact image-only driver drops unreachable runtime dispatch and inventory data. It is 28,696 bytes, down from 32,344 in the R168 kit. The authenticated `abs` closure still uses three `pread` calls requesting 425 bytes and a 4 KiB executable arena. The Daily archive includes the new objects and larger math pack. Production contains zero shell scripts.

The same-host rebuild benchmark includes process launch and atomic publication. Each emitted ELF ran successfully after timing. The build-cache reset leaves OS page caches in play. The R169 source import path is slower in these workloads and still compiles resolved source through the normal frontend.

| `fast-build` workload | R168 hot | R169 hot | R168 empty build cache | R169 empty build cache |
| --- | ---: | ---: | ---: | ---: |
| Plain source | 2.84 ms | 2.88 ms | 2.74 ms | 2.92 ms |
| Selected square-root import | 3.99 ms | 6.07 ms | 4.02 ms | 6.49 ms |
| All 67 prior public calls | 62.99 ms | 80.43 ms | 63.86 ms | 82.51 ms |

## Floating point

All entries in this table use binary64 bit carriers. Error figures are observed maxima on deterministic samples with high-precision mpmath references.

| Operation | R169 result | Observed maximum |
| --- | --- | --- |
| B1, B4. `sin`, `cos`, `tan` | Finite inputs now span the binary64 range. The short reduction remains in use through 1,000,000 radians. Larger inputs use six adjacent words from a 1,216-bit fixed-point constant. The full-range corpus contains 15,730 comparisons per operation per compiler path. | 2, 2, 4 ULP |
| B2. `sinh`, `cosh` | R168 accuracy improvements retained and retested in R169. | 2, 1 ULP |
| B3. `pow_full` | Handles signed bases with integral exponents, infinity, signed zero, NaN, overflow and subnormals. The bounded `pow` API remains available for existing callers. The corpus contains 20,684 high-precision cases and 4,365 exact cases per path. | 1 ULP |
| B5. `erf`, `erfc` | Piecewise rational approximations with split exponentiation. Tests include tiny `erf` results and the subnormal `erfc` tail. Each function has 21,244 comparisons per compiler path. | 1, 2 ULP |
| `atan`, `atan2`, `asin`, `acos`, `cbrt`, `asinh`, `acosh`, `atanh` | Added across the pure Kru library and named pack. Each operation has a high-precision corpus and a bit-exact special-case table. | 1–3 ULP across the sampled operations |

The `erf` and `erfc` rational coefficients are adapted from [SunSoft fdlibm](https://android.googlesource.com/platform/external/fdlibm/+/refs/heads/main/s_erf.c). The source retains its license notice. Test scripts and machine-readable evidence are under `tests/r169` and `docs/evidence/r169`.

## Native crypto and KFP

| Runtime object | API | Verification |
| --- | --- | --- |
| `crypto169` | Streaming and one-shot SHA-256 and SHA-512, HMAC-SHA256 generation and verification, HKDF-SHA256, Linux random bytes | NIST and RFC vectors, Python differential checks, guarded spans and injected syscall faults |
| `cryptoaead169` | Detached ChaCha20-Poly1305 seal and open with in-place support | RFC 8439 vectors, 515 differential checks and 132 tamper cases |
| `cryptox169` | X25519 public-key derivation and shared secret | RFC 7748 vectors and 1,000-iteration sequence, 512 differential cases, low-order and noncanonical inputs |
| `kfp169` | E4M3FN and E5M2 quantize/dequantize with one E8M0 scale per 32 elements, exact mixed-format dot | 12,672 quantized elements, 16,752 decoded elements and 526 exact dot comparisons |

Reconstruct an object with `./kru runtime object NAME OUTPUT.o`. The SysV ABI headers are under `include/`. The Working Kit contains assembly-only link examples in `tests/r169/native_crypto.S` and `tests/r169/native_kfp.S`. Crypto verification covers correctness, failure behavior and interoperability. Independent security and side-channel audits remain open. The crypto standards are [FIPS 180-4](https://csrc.nist.gov/pubs/fips/180-4/upd1/final), [RFC 5869](https://www.rfc-editor.org/rfc/rfc5869), [RFC 8439](https://www.rfc-editor.org/rfc/rfc8439) and [RFC 7748](https://www.rfc-editor.org/rfc/rfc7748).

KFP stores 4,096 elements in 4,224 bytes of payload compared with 16,384 bytes for binary32, excluding descriptors. In the synthetic varying-range test, block-normalized RMSE fell from 76.72% with one tensor-wide E4M3 scale to 2.33% with KFP. Nonzero inputs rounded to zero fell from 2,463 to zero. Global relative RMSE was about 2.25% in both. The table-driven exact dot took 1.98–2.08 ns/element on the measured CPU, about 1.25–1.29× faster than the shift-decoding exact implementation. These measurements cover the specified CPU kernel and synthetic data. Training convergence and GPU throughput remain unmeasured.

## Review items still open

| Area | Remaining work |
| --- | --- |
| Language | First-class arrays, slices, pointers, allocation and general I/O. First-class floats, small scalar types and remaining syntax. The native byte-buffer APIs are currently called through the object ABI. |
| Integers and number theory | Wide source integers, overflow flags, general integer logs and roots, modular algorithms, exposed factor lists, sieves and combinatorics. |
| Floating point | Additional roots and exponentials, remainder/splitting and FMA, paired and pi-scaled trig, gamma/Bessel/Lambert W, text conversion, public wider/interval formats and training kernels. |
| Complex, bigint and other types | Complex transcendental and polar APIs, bigint gcd/modpow/inversion and related operations, rational/fixed-point/decimal APIs. |
| Linear algebra and general numerics | Eigenvalues, SVD and the remaining solver, polynomial, integration, optimization, statistics and random-distribution APIs. LU, Cholesky, triangular solves, FFT and several reductions already exist in the native `science160` ABI. |
| Cryptography | SHA-3, BLAKE2, AES, Ed25519 and Argon2. Standalone ChaCha20/Poly1305 interfaces and a language-level constant-time contract remain open. |
