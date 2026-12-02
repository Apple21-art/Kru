# Kru R160 — mathematics expansion

Private developer iteration,8 November2026. Start here for what is implemented,
what was measured, reproduction and remaining gaps. R160 adds88 public operations:
67 written in Kru source (47 real/20 exact), plus21 first-party native scientific
operations. Helpers are excluded. These are operations, not88 distinct research
algorithms. There is no universal competitor victory or Kru-Forge novelty claim.

## What is usable now

| Layer | Additions | Interface |
| --- | --- | --- |
| Pure Kru real math | classification,adjacent values,rounding,scaling,small conversions,sqrt/hypot,exp/log,powers,bounded trig,hyperbolic,error/normal approximations,interpolation | `std::math::real160::<module>`; explicit u64 binary64 encodings |
| Pure Kru exact math | full-width modular arithmetic/inverse,GCD/LCM,integer sqrt,combinatorics,u64 primality,small factor functions | `std::math::disc160::<module>`; u64 integer values |
| Native science | LU/Cholesky and solves,triangular/tridiagonal solves,CSR products,radix-2 FFT,convolution,stable reductions/statistics and merges,AXPY/GEMV/GEMM | `include/kru_science160.h`; caller-owned contiguous arrays/workspace |
| Existing standard function | `std::math::u64::isqrt` now uses integer Newton iteration | Same existing API,exact answer |

The source operations execute through Kru's first-party native compiler, without
an external numerical library,host C compiler,libm,Python or interpreter at run
time. First-class source f64 syntax and arrays remain unfinished. The new native
science code has a maintained developer C originator and first-party assembly
ledger; pinned native reconstruction requires no host compiler. That layer is
not falsely described as `.kru` source or source-safe arrays.

The science object is17,504B, with13,535B text,208B read-only constants, no writable
data/BSS and no undefined imports. It needs no heap/OS calls. The current Kru
native linker's16,384B per-input cap excludes that complete object; native ABI
execution tests use GNUld. All five compiler-stage pins remain R159-identical;
CLI label/pins change toR160 with unchanged14,712B/13,816B driver sizes. BigInt's
source,assembly,images and public ABI remain R159-identical.

## Measured performance

Actual Intel Xeon Platinum8573C. Retained raw results,method/limits and A/A controls
are in `evidence/r160/`. R159 historical measurements used a different host and
are not pooled into these results.

Integer sqrt's direct compiled-Kru ABI comparison versus R159's binary search
shows large improvements across four declared input domains. See
`evidence/r160/isqrt/comparison.json` for the final observed medians,A/A and exact
source/ELF hashes. This is an internal R159 comparison,not a GMP result or an
all-CPU claim. Both results are checked against Python's exact integer sqrt.

| Native science workload | Sizes | Kru/competitor time; lower is better |
| --- | --- | --- |
| Cholesky,matched checked direct ABI | n4,16,64,128 | 0.660,1.066,1.645,2.920 |
| FFT,Python end-to-end | n16,256,4096 | 0.611,1.155,1.954 |

Cholesky uses the actual SciPy LAPACK with matched validation/copy/commit wrapping;
FFT uses NumPy pocketfft with preallocated output. FFT is not a direct kernel
comparison. Single-threaded,three seeds xthree trials,5ms calibrated batches;
small-case overhead/noise is material. All losses remain visible. See the native
science guide for equivalent-work boundaries. MKL,Eigen,NAG,Mathlib,MPFR and other
unexecuted competitors are not recorded as beaten.

A recursive BigInt reciprocal experiment eliminated many hardware-divide calls
but failed its throughput/cost gate. Across266 prespecified cases,all-division
candidate/R159 geomean was1.00189,recursive cases1.00387. It cost64B object and16B
per recursive frame. The candidate was rejected; production BigInt is restored
byte-for-byte. The candidate and every loss remain under `benchmarks/r160/bigint/`
and `evidence/r160/bigint/`,with replay commands in the BigInt guide.

## Numerical contracts and review

Real functions use explicit default-IEEE binary64 bit carriers. Trig is bounded
to abs(x)<=1,000,000; general power is deliberately limited; small conversions
cover[-2^53,2^53]. erf/erfc/normal-CDF have an absolute2e-7 test tolerance,not a
tail-relative guarantee. Large integer powers can accumulate error. Observed
accuracy/test tolerances are not formal correct-rounding guarantees.

Independent review found and drove fixes for subnormal scalbn double rounding
and large-argument sinh/cosh errors. Scaling now reserves exponent headroom for
one significant subnormal rounding; compact exp accumulates its reduced-domain
series with compensation. All numerical findings were resolved in retained
review evidence. A subsequent integration test caught a source-composition
capacity regression in power; an exact bounded-exponent conversion removes the
unneeded imported conversion closure. The actual assertion-bearing power source
is retested,not just a module with an empty main.

Native routines validate dimensions/spans,full declared-capacity aliases,finite
inputs and capacities. Numerical outputs stay unchanged on every status error;
workspace may change. Callers supply mapped/live typed memory and the documented
FP environment. Conditioning,error estimates,arbitrary-size FFTs,high-accuracy
special-function tails and a proof library remain separate unfinished work.

## Reproduce

```sh
./kru --version
./kru fast-build examples/showcase/18_real_math.kru ./real-demo
./real-demo
./kru fast-build examples/showcase/19_discrete_math.kru ./exact-demo
./exact-demo
./kru runtime object science160 ./science160.o
bash tests/r160/run.sh
./kru test --full
./kru test --runtime
```

Source builds/native reconstruction require Bash/coreutils and Linux x86-64.
Validation scripts are developer tooling: Python3 with NumPy/SciPy;
see `requirements/development-r160.txt` for tested Python versions. the inherited
full/runtime test groups also include development compilers/oracles, and some
require Z3/Clang/QEMU. They are not numerical runtime dependencies. Separate
`--dev` checks include the new modular SMT lemmas and exact GCC13.3/binutils
originator reproduction. Full developer environment/tool recovery and actual
completed/interrupted gates are recorded in the engineering report and logs.
Do not infer a full-suite pass solely from individual numerical passes.

```sh
python3 tests/r160/test_real.py --cases 48 --modes fast-build build
python3 -m unittest tests.r160.test_discrete tests.r160.test_compact_accuracy -v
python3 tests/r160/prove_discrete.py
python3 tests/r160/check_native.py
python3 tools/development/rebuild_stages.py
```

## Navigation and next work

- Real API/domains/tolerances: `docs/math160-real.md`.
- Exact integer API/sentinels/performance limits: `docs/math160-discrete.md`.
- Native science ABI/resources/benchmarks: `docs/math160-science.md`.
- Rejected BigInt investigation: `docs/math160-bigint.md`.
- Broad competitor/domain/research map: `docs/Kru-Math-Atlas-R160.md`.
- Fresh independent review: `evidence/r160/review/FINAL-REVIEW.md`.

The next major prerequisite is composable compiler capacity plus ordinary source
floats,spans/arrays and safe native-library integration. Current limits remain
511 global IR records,64 functions,32-byte qualified names and12 source arguments.
Loading the entire mathematics library in one source unit is not yet supported.
R160 does not close the R6 Codex blockers or demonstrate1TiB processing,i586/ARM
performance,self-hosting,DDC,a second ISA,certified all-domain transcendental
rounding or a Mathlib-scale proof corpus. The Atlas prioritizes those gaps.
