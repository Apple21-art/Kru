# Native scientific mathematics R160

21 first-party numerical operations in a checked binary64 native ABI. The frozen
object is17,504B:13,535B text,208B read-only constants, no writable data/BSS and no
undefined imports. Caller-owned arrays/workspace, no heap or OS calls, baseline
Linux x86-64 SysV/SSE2. This is a native ABI, not source-language array/f64 syntax.

The authoritative signatures and all capacity/status rules are in
`include/kru_science160.h`. The maintained developer C originator produces the
first-party assembly ledger and pinned object/bundle; it does not link NumPy,
SciPy, BLAS/LAPACK, libc or libm into the numerical runtime. Normal reconstruction
uses `./kru runtime object science160 OUTPUT.o`, independently through R0 and R2.
Developer origination/verification uses GCC13.3 and binutils; headers are provided
for ABI callers. R161 raises the native linker's per-object byte cap to 32 MiB,
but this object also uses SHF_MERGE constants and an allocated GNU property NOTE
outside the linker's accepted section profile. Complete-object ABI demonstrations
still use GNU ld. `evidence/r161/science-link-probe.json` records atomic native
rejection. Source-safe integration remains unfinished.

## Operation map

| Group | Operations | Mathematical/workspace contract |
| --- | --- | --- |
| Dense factors | lu,cholesky | Partial-pivoted LU with row-swap pivots; exactly symmetric SPD Cholesky. Work n*n+n /n*n doubles. Unblocked algorithms intended as a compact baseline. |
| Dense solves | lu_solve,cholesky_solve,triangular_solve,tridiagonal_solve | Single RHS. Triangular flags support upper/lower,transpose,unit diagonal. Thomas tridiagonal algorithm has no pivoting and may report singular even when a pivoted solve would succeed. Work n/n/n/2n. |
| Sparse | csr_matvec,csr_tmatvec | Checked CSR structure, duplicates/unsorted columns allowed; empty rows and zero nnz supported. Work rows /2*cols. |
| Transforms | fft_twiddles,fft | First-party complex interleaved radix-2 FFT, positive power-of-two length; inverse scales by1/n. Twiddles n doubles (zero at n=1); FFT work2n doubles. No arbitrary-size or real/ND planner. |
| Signal | convolve | Direct full linear convolution, compensated sums, O(an*bn), output/work an+bn-1 doubles. |
| Reductions | sum,dot,norm2 | Compensated sum/dot; scaled Euclidean norm avoiding unnecessary squared overflow. Empty result +0; one-double output. |
| Statistics | moments,covariance,moments_merge,covariance_merge | Anchored compensated Welford/Chan-style states with explicit counts<=2^53. Moments [mean,M2,min,max]; covariance [mean_x,mean_y,Cxx,Cxy,Cyy]. Sample/population normalization remains explicit to caller. |
| Vector/matrix | axpy,gemv,gemm | Contiguous row-major checked operations. gemv compensated; gemm simple cache-friendly row updates. Use existing linalg152 for the separately tuned strided/SIMD matrix product. |

## Safety and numerical behavior

All typed spans must be mapped/live,8-byte aligned and large enough. Every output
and workspace's **full declared capacity** must be disjoint from all other spans;
input-input overlap is allowed. FFT data is explicitly in-place. Output tails
are untouched. Validation checks dimensions/products/addresses, capacities,
aliasing and nonfinite inputs. All errors preserve numerical outputs; workspace
may change. This unsafe ABI cannot authenticate mapped-memory ownership.

Statuses:0 success; -1 invalid dimension/span/structure; -2 alias; -3 capacity;
-4 nonfinite input; -5 singular/nonpositive factor; -6 nonfinite arithmetic.
Finite underflow is not an error. Default IEEE round-to-nearest, gradual underflow
and masked exceptions are required caller controls. No hidden FP-environment
changes or allocation. Large/ill-conditioned systems do not get a forward-error
or condition-number guarantee. Singular checks use computed zero pivots, not an
arbitrary conditioning threshold. Covariance merge inputs must be valid states,
not merely finite arbitrary five-vectors.

Independent tests compare factorization/solutions, CSR, FFT and convolution with
NumPy/SciPy, assess backward residuals on Hilbert/extreme-scale systems, test
merge behavior, preserve canaries and reject capacities, full-tail aliases,
NULL/misaligned/wrapped spans, NaNs/infinities and arithmetic overflow.42 exact
protected-page calls cover21 exports at both allocation boundaries. The identical
test suite runs on the developer originator and reconstructed frozen native code.
Review adds independent span checks and numerical cases; no end-to-end proof is
claimed.

## Measured comparisons, including losses

Actual Xeon Platinum8573C, single thread; NumPy2.3.5/SciPy1.17.0 and OpenBLAS0.3.30.
Three input seeds,three trials,5ms calibrated batches. Ratios are Kru/peer time;
less than1 means faster. These are descriptive measurements on one host, with
A/A and raw trials retained, not confidence-qualified universal wins.

| Workload | Sizes | Kru/peer ratios |
| --- | --- | --- |
| Cholesky direct native ABI | n=4,16,64,128 | 0.660,1.066,1.645,2.920 |
| FFT Python end-to-end | n=16,256,4096 | 0.611,1.155,1.954 |

Cholesky's comparator calls the actual installed SciPy LAPACK through a matched
checked wrapper (span/alias/finite/symmetry checks,copy,zero upper,commit).
Different wrapping/workspace contracts matter: this is not unrestricted bare
LAPACK. FFT includes the Python/ctypes call, status check and native reset/copies;
NumPy uses pocketfft with preallocated output. It is explicitly not a direct FFT
kernel speed comparison. Small-case overhead is material. Broad vendor-kernel
superiority is unproven and larger shapes here favor the established libraries.

Reproduce: `bash tests/r160/run.sh`; numerical originator only:
`python3 tests/r160/test_science.py`. Explicit developer freeze:
`python3 runtime/science160/development_freeze.py` (does not change registry).
Benchmarks: `taskset -c 0 python3 tests/r160/science_benchmark.py --output DIR`.
