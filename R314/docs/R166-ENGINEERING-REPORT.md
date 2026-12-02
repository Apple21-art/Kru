# Kru R166 engineering report

Private Linux x86-64 build, 11 November 2026.

## Complex arithmetic and hardware square root

The typed source, HIR, SSA, Machine IR, object and ELF paths accept
`f64_sqrt_bits(u64) -> u64`. The compiler emits SSE2 SQRTSD and honors the
caller's MXCSR controls and status flags. The raw intrinsic follows hardware
signed-zero, NaN and exception behavior. The scalar library wrapper retains
its domain and NaN policy. It replaces the seven-iteration approximation with
hardware rounding. Magnitude results can change in their last bits.

Bounded complex multiply and divide work directly with normal values whose
unbiased exponents are in [-127,128]. Their products, error terms, sums and
quotients stay in the normal range or are exact zero. They reuse Dekker
TwoProduct and recover the addition residual with magnitude-ordered
FastTwoSum. The scaled R165 path handles the remaining domain. The native
differential matched R165 across 22,003 inputs per operation, including
cancellation and exponent boundaries. The magnitude oracle observed a
maximum of two ULP across the expanded high-precision corpus. The raw
intrinsic passed 18,560 result and full-MXCSR comparisons plus 34 malformed
wire checks. See [complex evidence](evidence/r166/complex/comparison.json) and
[sqrt evidence](evidence/r166/sqrt/intrinsic.json).

| Complex workload | R165 | R166 | C11 or libm |
| --- | ---: | ---: | ---: |
| Ordinary multiply | 136.25 ns | 57.11 ns | 2.77 ns |
| Ordinary divide | 185.82 ns | 84.57 ns | 4.48 ns |
| Ordinary norm | 61.58 ns | 3.94 ns | 5.59 ns |
| Varied bounded norm | 64.49 ns | 4.67 ns | 5.16 ns |
| Wide-range norm | 120.32 ns | 24.31 ns | 5.60 ns |

Same native pair-register call observer, one AMD EPYC 9V74 logical CPU,
11 rotated samples and a duplicate R165 control. Compilation is outside the
timing. The varied workload cycles through 256 deterministic rows. C11 and
Kru expose different complex rounding and extreme-range contracts. Wide-range
multiply increased from 168.17 to 175.64 ns on the selected input, with the R165
duplicate at 174.29 ns. The generated multiply fixture grew from 11,760 to
13,479 bytes.

## Native QR

R166 packs eight independent compensated reflector columns and vectorizes
parts of column normalization. Thin Q forms its identity column directly
when the compact factor permits exact equivalence. Numerical ordering within
each reduction lane stays the same. The object grew from 3,976 to 5,064 bytes.
The fixed maximum stack stays at 576 bytes, and caller workspace and ABI stay
the same. The benchmark and 431 differential cases matched R165 outputs
exactly. Supplied compact factors, signaling NaNs, span guards, and MXCSR
have additional coverage.

| Workload | R165 | R166 | Reference LAPACK |
| --- | ---: | ---: | ---: |
| 64×32 factor | 48.07 µs | 33.78 µs | 28.74 µs |
| 128×32 factor | 108.32 µs | 75.87 µs | 57.84 µs |
| 256×160 factor | 3.639 ms | 2.273 ms | 3.035 ms |
| 256×160 thin Q | 3.492 ms | 2.156 ms | 2.948 ms |

Single-threaded reference LAPACK/BLAS 3.12.1, eight matrix shapes and 11
rotating samples. Both Kru implementations include validation and atomic
commit. LAPACK timings include the input copies its destructive API requires.
Layout packing is outside timing. Factor and thin Q improve by geometric
means of 1.48× and 1.50× for the measured shapes with at least 32 columns.
Reference LAPACK leads at several smaller shapes and on solve/apply at
128×32. The results do not cover tuned BLAS backends.
[Raw QR benchmarks](evidence/r166/qr/benchmark.json) ·
[Netlib DGEQRF](https://www.netlib.org/lapack/explore-html/d3/d69/dgeqrf_8f_source.html)

## Build and release

The authenticated scalar pack shrank by 336 bytes to 87,456 bytes. It contains
162 stencils and exposes the same 67 scalar APIs. The instrumented selective
abs call still reads 425 bytes in three preads and uses a 4 KiB RX mapping.
The Daily ZIP is 805,956 bytes, up 1,381 bytes from R165.

All 123 full regression groups and 20 native showcases passed. Fresh Daily
qualification checked 86 commands and 268 native process launches, including
repair of all 11 pinned executable images. The production archive contains
zero shell scripts. The Working Kit retains the developer test runners.

Daily SHA-256
`3b214e41717a490ba3e51077ad62641ff680643d959335902f1634eade0284a0`.
