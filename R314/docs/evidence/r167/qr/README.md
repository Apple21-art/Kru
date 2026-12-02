# Reusing a Householder QR factor across right-hand sides

`kru_sci164_qr_apply_many` applies Q or Qᵀ from the left to a contiguous
row-major m × nrhs panel. `kru_sci164_qr_solve_many` solves m ≥ n least squares
with a full-column-rank n-column factor and returns an n × nrhs panel. Both
accept the compact factor and tau returned by the existing factor routine.
Each call takes m × nrhs doubles of caller-owned scratch and commits all
output columns together. [Public ABI](../../../../include/kru_science164.h)

LAPACK DORMQR applies the stored product of elementary reflectors to a
matrix. DTRTRS solves a triangular system for multiple right-hand sides after
checking for exact singularity. The overdetermined QR branch of DGELS factors
A, applies Qᵀ with DORMQR and solves the resulting triangular system with
DTRTRS. This is the sequence used by Kru after the caller has factored A.
[Netlib DORMQR](https://www.netlib.org/lapack/explore-html/d7/d50/group__unmqr_ga768bd221f959be1b3d15bd177bb5c1b3.html)
· [Netlib DTRTRS](https://netlib.org/lapack/explore-html/d4/dc1/group__trtrs_gab0b6a7438a7eb98fe2ab28e6c4d84b21.html)
· [Netlib DGELS](https://netlib.org/lapack/explore-html/d8/d83/group__gels_gaa65298f8ef218a625e40d0da3c95803c.html)

The reflector loops process adjacent panel columns in SSE2 tiles of eight,
four and two, followed by a scalar odd column. Triangular back substitution
walks R rows in reverse and processes the panel with the same tile widths.
Each lane retains the vector routine's increasing-index Kahan summation and
separate binary64 multiply, subtract and divide. The factor and input panels
are scanned once, and the existing span checks cover the full declared
workspace and output capacities. Arithmetic, singularity or validation
errors leave every output column unchanged. The interface requires positive
nrhs, 8-byte alignment, full-column rank for solve and the same MXCSR
configuration as the vector routines.

## Verification

| Observer | Result |
|---|---|
| Panel comparison against the released R166 object | 720 byte-exact panels for both apply directions and solve, with widths 1 through 25 and finite signed-zero and subnormal inputs. [Contract](contract.json) |
| Panel failure and buffer checks | 149 errors with whole-panel atomicity, 90 guarded operations, 359 register and MXCSR observations, 6 capacity-tail checks and 3 allowed read-only overlaps. [Contract](contract.json) |
| Packed triangular division negative control | The panel observer rejected an object in which the packed division was replaced by multiplication. [Negative control](negative-control.json) |
| Four original operations | 431 status and byte comparisons against R166, 24 guard-page operations, 78 capacity and alias checks, 960 ABI observations and six high-precision cases. [Differential](legacy/extended.json) |
| Original validators | 211 atomicity cases, 1,750 ABI observations, 39 numerical matrices and four high-precision extreme cases. [Contract](legacy/qr-contract.json) · [Numerics](legacy/qr-reference.json) |
| Source and object audit | Byte-identical GNU as and strip rebuild, six exports, no undefined symbols or writable static storage, baseline x86-64 and SSE2 instructions, 568-byte fixed frame and 576-byte maximum including internal call. [Audit](object-audit.json) |

The frozen ELF object is 6,312 bytes, 1,248 bytes more than R166. Its SHA-256 is
`95a6877b7d9671312d0de4eb442cb27c25a087cbb9b69f19e0c7be863736389f`.

## Timings on AMD EPYC 9V74

A native C observer prepacked equivalent layouts and passed the same Kru
factors to all methods. It rotated R166 repeated vector calls, R167 panel
calls, a second R167 measurement and the chosen LAPACK implementation.
The timing includes validation and commits for Kru and a destructive RHS
copy for LAPACK. Factorization and layout conversion occur before timing.
Each operation and shape used 11 samples of 130 calls on CPU 2 with one
library thread. The two apply directions and the solve are measured
separately. Full samples and exact library identities are available in the
benchmark reports.

On the 16 shapes with nrhs ≥ 4, R167 was 5.55× faster for apply Q, 5.63× for
apply Qᵀ and 5.91× for solve than repeated R166 calls, using geometric means.
Its median runtime was lower than reference LAPACK/BLAS 3.12.1 in all 48
operation and shape pairs in that subset, with a geometric mean runtime
ratio of 0.59×. Across all 19 shapes the largest per-element scaled
difference was 3.55e−15. Reference LAPACK remained faster for all three
operations at 64 × 32 with one RHS and 17 × 9 with three RHS. The
same-code A/A median ratios ranged from 0.93× to 1.33× across all 57
operation and shape pairs. [Reference LAPACK benchmark](benchmark.json)

The second run used SciPy's LP64 OpenBLAS 0.3.30 with its dispatched SkylakeX
kernel. On the same 16 shapes with nrhs ≥ 4, the R167 median was lower in
10 of 48 pairs and its geometric mean runtime ratio was 1.53×.
OpenBLAS was faster in all measured cases with m ≥ 128. R167 remained
faster for all three operations at 8 × 4 × 4, 17 × 9 × 8 and 65 × 33 × 8,
and for apply Q at 32 × 16 × 8. The largest per-element scaled difference
was 2.89e−15, and A/A ratios ranged from 0.87× to 1.13×.
[OpenBLAS benchmark](openblas-benchmark.json)

| Shape (m × n × nrhs) | R167 / reference LAPACK, Q / Qᵀ / solve | R167 / OpenBLAS, Q / Qᵀ / solve |
|---|---|---|
| 8 × 4 × 4 | 0.62× / 0.61× / 0.56× | 0.43× / 0.42× / 0.42× |
| 17 × 9 × 8 | 0.65× / 0.66× / 0.55× | 0.58× / 0.59× / 0.59× |
| 65 × 33 × 8 | 0.33× / 0.29× / 0.37× | 0.77× / 0.76× / 0.73× |
| 128 × 32 × 64 | 0.79× / 0.81× / 0.79× | 2.57× / 2.50× / 2.42× |
| 256 × 160 × 32 | 0.53× / 0.51× / 0.59× | 3.83× / 3.84× / 4.00× |

These timings describe one host, two builds of LAPACK and the listed
layouts and shapes. The production runtime uses baseline SSE2. The batch
API covers contiguous row-major left application and full-column-rank
least squares from a caller-supplied compact factorization.

## Reproduce

From the R167 root with the released R166 source tree alongside it:

```sh
r166_qr=../Kru-R166/runtime/science164/libkru_science164.o.hex
python3 tools/development/build_science164.py
python3 tests/r164/qr_validate.py
python3 tests/r167/qr_many.py --baseline "$r166_qr"
taskset -c 2 python3 tests/r167/qr_many_benchmark.py --baseline "$r166_qr" \
  --iterations 130 --samples 11 --verify-gain --output reference-qr.json
taskset -c 2 python3 tests/r167/qr_many_benchmark.py --baseline "$r166_qr" \
  --scipy-openblas /path/to/scipy.libs/libscipy_openblas-6cdc3b4a.so \
  --iterations 130 --samples 11 --verify-gain --output openblas-qr.json
```

The peer comparison uses `abs(kru - lapack) / max(1, abs(lapack))` at each
output element. The gain check requires at least a 1.35× geometric mean
speedup over repeated R166 for each operation on shapes with nrhs ≥ 4.
