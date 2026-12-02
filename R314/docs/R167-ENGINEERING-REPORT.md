# Kru R167 engineering report

Private Linux x86-64 build, 11 November 2026. The competition atlas studies
math libraries and compiler designs, including their capabilities, real use
cases, Kru's coverage and the conditions for a matched comparison. R167 builds on R166’s native
square-root intrinsic, bounded complex arithmetic and wider QR kernels.
[Mathematics research](evidence/r167/competitor-math.md) ·
[Compiler research](evidence/r167/competitor-compilers.md)

## Reuse a QR factorization across many right-hand sides

`kru_sci164_qr_apply_many` applies Q or Qᵀ to a row-major panel.
`kru_sci164_qr_solve_many` solves full-column-rank least squares for each
panel column. Both take existing compact Householder factors. Independent
SSE2 lanes share each reflector load while retaining the R166 operation order.
The triangular solve packs independent right-hand sides. The complete output
commits together. Scratch is caller-owned and scales with the panel at
`m*nrhs` doubles. The assembly keeps a maximum fixed stack of 576 bytes.
[Native ABI](../include/kru_science164.h) ·
[Reference least-squares routines](https://netlib.org/lapack/lug/node27.html)

| Reused factor, at least four right-hand sides | Geometric mean speedup over repeated R166 calls |
| --- | ---: |
| Apply Q | 5.55× |
| Apply Qᵀ | 5.63× |
| Solve | 5.91× |

R167 led single-threaded reference LAPACK 3.12.1 in all 48 tested
operation/shape pairs with at least four right-hand sides. R167 led the
separate SciPy OpenBLAS 0.3.30 LAPACK build in 10 of 48 pairs. OpenBLAS led
every measured case with at least 128 rows and R167 used 1.53× its geometric mean
runtime across the batch comparison. Both peers used the same precomputed
compact factors, and the native batches exclude matrix layout packing.
The new paths matched R166 bit-for-bit on 720 input panels. There were 149
error and atomicity cases, 359 ABI and MXCSR observations, and 90 guard-page
operations. The four original QR entry points matched R166 in 431 differential
cases. See [QR evidence and methodology](evidence/r167/qr/README.md).

## Reuse a real FFT convolution plan

`kru_sci160_convolve_fft_sizes`, `kru_sci160_convolve_fft_plan`, and
`kru_sci160_convolve_fft` size, prepare and apply a fixed-kernel full linear
convolution. The plan caches twiddles and a real-kernel spectrum. Two real
samples share each complex element, so the implementation uses a length N/2
complex transform inside each real transform of length N. N is the smallest
power of two covering the full output. Plan, preparation scratch and execution
scratch occupy `4+2*N`, `2*N` and `N` doubles. The caller can share a
read-only plan across calls with disjoint writable spans. The plan checksum
detects accidental corruption. The direct compensated convolution remains
available for workloads that need its arithmetic order.
[Native ABI](../include/kru_science160.h) ·
[FFTW planning](https://www.fftw.org/fftw3_doc/Complex-One_002dDimensional-DFTs.html) ·
[SciPy FFT convolution](https://docs.scipy.org/doc/scipy/reference/generated/scipy.signal.fftconvolve.html)

For repeated 4,096×4,096 convolution, median execution took 93.6 µs in R167,
33.6 ms in R166 direct convolution, 270.7 µs in the prepared R166 complex
FFT composition, and 43.6 µs in FFTW 3.3.10. Setup at this shape took 122.8 µs
for R167 and 44.2 µs for the warm FFTW creation, kernel transform and teardown
measurement. Across nine measured shapes, median paired speedup was
1.97–351.21× against R166 direct and 2.64–3.01× against the prepared R166
complex composition. FFTW led repeated execution by 1.45–2.91×. Maximum
observed scaled error was 6.78e−16. Production contains a freestanding object
and its pinned witnesses. Its development freezer uses GCC to originate the
SSE2 assembly ledger. The Daily installation supplies no host compiler or FFTW
dependency. [Signal evidence](evidence/r167/signal/README.md)

## Exact word-sized Montgomery powering

Subtractive REDC selects a quotient whose low product word matches the
input product, then corrects a single high-word borrow with a mask.
Left-to-right powering starts from the leading set bit. For exponents with
at least 48 set bits, consecutive 111 windows reuse one precomputed odd
power. This is variable-time exact u64 arithmetic. GMP's documented
sliding-window use motivated testing exponent density and separating the
same-call setup costs. Even moduli split into an odd part and a power of two.
The power-of-two residue uses word wrapping and exponent reduction. The
Chinese remainder combination uses one inverse and stays within the original
modulus. [GMP modular powering](https://gmplib.org/manual/Modular-Powering-Algorithm)

| Full-width modular power | R166 | R167 | Preconverted GMP mpz_powm |
| --- | ---: | ---: | ---: |
| Odd modulus, random exponent | 797 ns | 532 ns | 538 ns |
| Odd modulus, two set bits | 593 ns | 372 ns | 458 ns |
| Odd modulus, dense exponent | 998 ns | 489 ns | 585 ns |
| Even modulus, random exponent | 2,178 ns | 507 ns | 830 ns |

Both Kru source versions were compiled by the same compiler. Native loops
rotated method order and included a duplicate R167 control. GMP's input
conversion and object allocation were outside timing. Random odd-modulus powering was within roughly one percent of GMP in this
run. General modular multiply still trails the native C and GMP peers.
The exact number contract passed 79,100 checks including 600 exponent
density checks, 3,087 CRT boundary checks and six compiled mutants. See
[raw timings](evidence/r167/number/comparison.json) and
[integer contract](evidence/r167/number/contract.json).

## Inspect one compiler function at a time

Go exposes function-filtered SSA diagnostics. Kru's developer
`tools/development/inspect_machine.py` now accepts a native Machine IR export
and reports indexed functions, opcodes, calls, local branch edges, reachability
and virtual-register liveness. Machine IR supplies indices and carries no
source names. Five inspector tests cover real emitted IR and malformed packets.
The inspector processed all 20 showcase exports. The research also identified
a reproducible inlining pressure limit: a nearby source variant crosses the
existing 254-register Machine budget after inlining. The compiler rejects
that variant. [Go SSA notes](https://go.dev/src/cmd/compile/internal/ssa/README) ·
[Inspector documentation](evidence/r167/compiler/README.md) ·
[Inlining diagnostic](evidence/r167/compiler/inlining-budget.md)

## Native release

The authenticated math pack contains 163 stencils and 67 scalar APIs. Its
90,944-byte payload is 3,488 bytes larger than R166, including the new
powering path. The selected abs path still reads three ranges totaling
425 bytes. The Daily ZIP is 813,832 bytes, 7,876 bytes larger than R166.
Both new runtime objects reconstruct and link through the native Daily
driver with PATH=/nonexistent. The freestanding fixtures execute both APIs
successfully. [Native ABI smoke](evidence/r167/native-abi-smoke.json)

Fresh Daily qualification passed 86 commands and observed 268 native process
launches. Recovery verified all 11 missing-image rebuilds. The archive contains
zero shell scripts. Developer test runners remain in the Working Kit. All 123
maintained groups passed before the final CRT change. R160, R161, R164, R165,
the no-host gate and all 20 showcases passed again on the final sources.
[Full regression](evidence/r167/full-regression-before-crt.log) ·
[Final rerun](evidence/r167/final-math-regression.log)

Daily SHA-256
`182658a363973bee9f76b757d76e5f518869cf5b9fd96d98304742743066dc35`.
