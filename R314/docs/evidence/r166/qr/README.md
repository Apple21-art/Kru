# Native QR in R166

R166 groups adjacent columns into tiles of eight, four and two for factor and
thin-Q updates. A scalar tail handles the final odd column and the apply and
solve vector operations. Each lane retains the increasing-row Kahan recurrence
and separately rounded multiplication and subtraction. Factorization takes the
maximum of pairs of finite absolute values, computes normalized squares and
reflector tails two rows at a time, and accumulates squares in the same scalar
row order.

In reverse thin-Q formation, column k is still the identity column when
reflector k is applied. Its dot is exactly 1 for finite compact factors. The
kernel writes 1−tau at its head and +0−v·tau in its tail, retaining signed-zero
behavior. The finite scan inspects eight logical elements per iteration using
SSE2 integer exponent masks, then checks pairs and a scalar tail. Packed
operations use bounded logical spans. Public validation, caller workspace
requirements, atomic output commits and MXCSR preservation follow the existing
ABI.

## Object audit and numerical checks

GNU as and strip reproduce the frozen object and bundle. The object has four
exports, zero undefined symbols, zero writable static storage, 3,818 text
bytes and 56 read-only data bytes. Its 5,064 total bytes are 1,088 more than
R165. It uses x86-64 integer and SSE2 instructions with a 568-byte fixed frame
and a maximum 576 bytes below entry rsp including the leaf helper return
address. The frozen object SHA-256 is
`ccc38cb61ab5f5c53a7c912beb252f42859467b29c8dd5341c3d27db1e273545`.
[Object audit](qr-audit.json)

| Observer | Result |
|---|---|
| Original contract | 211 error and atomicity checks, 18 input and capacity-tail checks, 3 permitted read-only overlaps, 8 guard-page operations and 1,750 ABI/MXCSR observations. [Contract](qr-contract.json) |
| Original numerical checks | 39 matrices and 4 high-precision extreme cases. Maximum scaled residual 4.28e-15 and maximum orthogonality error 3.22e-15 in the ordinary numerical checks. [Reference](qr-reference.json) |
| R165 differential | 431 matrices with identical statuses and output bytes for factor, solve, both apply orientations and thin-Q, including signed zeros, subnormals and range errors. 24 guard-page operations, 78 capacity and alias checks, 960 ABI/MXCSR observations and 6 high-precision cases. [Extended](extended.json) |
| Supplied compact factors | 36 byte-exact thin-Q cases against R165 and 50 signaling-NaN scan and output-atomicity checks. [Compact](compact.json) |
| Original independent review | 73 validation probes, 19 numerical matrices, 7 arithmetic atomicity probes and 30 nonfinite logical-slot probes, with no unresolved findings. [Independent results](independent/results.json) |

The compact observer rejected separate negative controls that replaced the
direct thin-Q tail calculation with zero and masked out one lane of the
eight-element finite scan.

## Native timings

The same native observer rotates R165, R166, a duplicate R166 measurement and
single-threaded reference LAPACK/BLAS 3.12.1. It ran on one pinned AMD EPYC 9V74
CPU, with 11 samples of 260 calls for each shape and operation. LAPACK
destructive-input copies and Kru validation and commits are timed. Layout
packing is outside the timed loop. Full samples, object and library hashes
and A/A measurements are recorded in [benchmark.json](benchmark.json).

| Shape | Factor speedup vs R165 | Thin-Q speedup vs R165 | Factor time / LAPACK | Thin-Q time / LAPACK | Solve time / LAPACK | Apply Qᵀ time / LAPACK | Apply Q time / LAPACK |
|---|---:|---:|---:|---:|---:|---:|---:|
| 8×4 | 1.02× | 1.01× | 0.93× | 0.85× | 0.75× | 0.72× | 0.78× |
| 17×9 | 1.23× | 1.28× | 1.11× | 1.10× | 1.23× | 1.14× | 1.12× |
| 32×16 | 1.18× | 1.46× | 1.46× | 1.12× | 1.74× | 1.65× | 1.65× |
| 64×32 | 1.42× | 1.43× | 1.18× | 1.06× | 2.80× | 2.43× | 2.64× |
| 65×33 | 1.41× | 1.44× | 1.17× | 1.10× | 0.42× | 0.35× | 0.35× |
| 128×32 | 1.43× | 1.49× | 1.31× | 1.07× | 3.14× | 3.13× | 2.89× |
| 129×65 | 1.53× | 1.51× | 1.01× | 0.95× | 0.47× | 0.38× | 0.38× |
| 256×160 | 1.60× | 1.62× | 0.75× | 0.73× | 0.47× | 0.34× | 0.35× |

Across n ≥ 32 the geometric means were 1.48× for factor and 1.50× for thin-Q
against R165. The same-code A/A median ratios ranged from 0.89× to 1.16×.
Small timing differences are within the observed run variability. The large
256×160 case crosses the reference LAPACK factor and thin-Q blocking crossover
of 128. [LAPACK profile](lapack-profile.json)

The gain check requires at least 1.15× for both geometric means at n ≥ 32.
The unchanged R165 object failed when measured against itself.
[Negative control](gain-negative-control.json)

From the R166 root, using an immutable R165 release beside it:

```sh
python3 tools/development/build_science164.py
python3 tests/r164/qr_validate.py --evidence docs/evidence/r166/qr
python3 tests/r166/qr_compact.py --baseline ../Kru-R165/runtime/science164/libkru_science164.o.hex
taskset -c 2 python3 tests/r166/qr_benchmark.py \
  --baseline ../Kru-R165/runtime/science164/libkru_science164.o.hex \
  --iterations 260 --samples 11 --verify-gain --output docs/evidence/r166/qr/benchmark.json
```
