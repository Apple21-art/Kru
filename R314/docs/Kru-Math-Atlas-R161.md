# Kru Mathematics Atlas R161

Private engineering direction, 8 November 2026. This is the scope of a large
mathematics ecosystem, with current implementation separated from targets.
R161 makes the R160 source library composable; it does not establish superiority
over every competing library. Its 153-function all-67-API program executes through
both direct and native-linked paths. Mathematical kernels/contracts remain R160
identical; numerical results below retain their original R160 scope.

## What winning means

A useful result has four properties at once: a declared mathematical contract,
an independently checked implementation, an honest resource bound, and measured
performance for an identified workload on identified hardware. API count alone
cannot establish any of them. A scalar approximation cannot replace a verified
interval result. A Python wrapper comparison cannot establish kernel speed.

Use a Pareto frontier: throughput/latency, numerical error or proof strength,
caller scratch, code/data size, startup and physical CPU coverage. Preserve
specialized small routines for small jobs and dispatch larger jobs to different
algorithms. A maximum-speed profile may use more storage; a bounded-workspace
profile must report the resulting algorithm and speed tradeoff.

The library should remain modular: a program using integer sqrt must not carry
an FFT planner, symbolic algebra engine or 1600 numerical routines. Conversely,
a scientific application should be able to compose all those domains without
hitting compiler-sized tables. R161 removes the old 511-record program barrier
through function-local analysis. Current wire bounds are 65,535 global records,
256 functions and 511 records per function, with separate local vreg bounds.
This enables the complete tested source API composition; it is not unbounded
project storage, source arrays, or safe native-library integration.

## The competitors and the actual contest

| Reference | What to learn and test | Kru state after this iteration | Required next evidence |
| --- | --- | --- | --- |
| GMP | Exact limb arithmetic; size/shape-dependent multiplication and division | Existing first-party schoolbook/Karatsuba/Toom/NTT and recursive division; broad prior losses retained. R160 reciprocal candidate rejected after measured null result. | Direct mpn calls, same valid inputs, full output checks; irregular/unequal/square/reused-divisor cases; separate minimum/fast workspace and scalar/ADX profiles. |
| Reference BLAS / LAPACK | Standard vector/matrix operations and stable factorizations | Existing dispatched strided binary64 matrix product; new baseline checked LU, Cholesky and triangular/tridiagonal solves. | Blocked factorization, pivot and residual tests, condition/error estimates, multiple RHS; compare to the installed vendor backend, not reference Fortran alone. |
| OpenBLAS / BLIS / oneMKL | Packing, register tiles, architecture selection and threading | Existing SSE2/AVX/AVX512 matrix dispatch; new science runtime stays baseline SSE2 and is not a replacement for that tuned product kernel. | Matched-layout/precision/thread benchmarks, physical AMD/Intel machines, cache/NUMA studies. MKL remains unmeasured. |
| NumPy | Array semantics, strides, broadcasting, reductions and dispatch | Native view/broadcast families already exist; R160 adds selected native reductions and source scalar math. Source arrays are unfinished. | Source arrays/spans, fused expressions, overlap behavior, dtype/promotion rules, direct backend versus end-to-end comparisons. |
| SciPy | Coherent solvers, sparse matrices, transforms and scientific algorithms | New small dense solvers, CSR products, radix-2 FFT, direct convolution and streaming moments/covariance. Large domain gaps remain. | QR/SVD/eigensolvers, sparse solvers, integration/optimization/ODE/interpolation with convergence and error reporting. |
| Eigen | Expression evaluation, alias safety and small fixed matrices | Scalar source functions and existing matrix ABI; no expression-template or compiler-fusion equivalent. | Typed shapes, compile-time dimensions, affine fusion and explicit alias contracts; compare generated code and application workloads. |
| Mathlib / Lean | Kernel-checked definitions and theorems | Bounded development SMT lemmas and exact tests; no Lean theorem library or end-to-end proof of Kru semantics. | Formal numerical semantics, algorithm refinements and proof artifacts checked by a trusted kernel; track proof coverage separately from speed. |
| NAG | Broad numerical coverage with documented failure/convergence behavior | New status-based native subset, far short of its published 1600+ numerical/statistical algorithms. | Chapter-level coverage and independent hard cases, error estimates and convergence/status contracts; licensed direct benchmarks remain absent. |
| SymPy | Exact expression algebra, assumptions, simplification and symbolic solvers | Exact integer source helpers; no general symbolic expression system. | Canonical polynomial/rational forms, assumptions, expression DAGs, modular algorithms and independent symbolic identities. |
| MPFR | Arbitrary-precision floating point and correct rounding | Fixed binary64 approximations plus exact multiword integers; no arbitrary-precision real API. | Directed rounding, guard precision, hard-to-round cases and validated limb-to-real conversion; actual MPFR oracle. |
| FLINT / Arb | Fast exact algebra and rigorous ball arithmetic | Exact integer groundwork; no certified interval/ball layer. | Polynomial kernels, modular reconstruction, certified enclosures and precision-adaptive algorithms. |
| FFTW / pocketfft | Transform decompositions, vector kernels and planning | First-party radix-2 complex FFT with caller-owned twiddles/workspace. | Radices3/5/7, Bluestein/Rader, real transforms, batched/multidimensional plans and direct native measurements. |
| SuiteSparse / PETSc | Sparse factorizations, preconditioners and scalable iteration | Checked CSR multiply/transposed multiply only. | CSR/CSC/BSR conversion, symbolic/numeric phases, Krylov methods, preconditioning and realistic sparse matrices. |

The rows deliberately compare different kinds of systems. Mathlib's theorem
coverage, SymPy's symbolic answers and a BLAS kernel's throughput cannot share a
single meaningful speed score.

## Domain map for the full ecosystem

The following table is a work inventory, not a set of empty exported functions.
“New” refers to implemented R160 code, with limits in its ABI/source guides.

| Domain | Implemented core | Expansion ladder |
| --- | --- | --- |
| Machine integers | Existing checked/wrapping/saturating helpers and bit operations; new GCD/LCM/isqrt/modular arithmetic | Wide scalar operations, specialized modular reduction, checked result types, portable 32-bit targets. |
| Exact combinatorics / number theory | New bounded factorial/Fibonacci/binomial/permutations/Catalan, u64 primality and small trial-division functions | Prime sieves, modular contexts, Montgomery/Barrett, CRT, factorial products, Pollard/ECM; preserve timing contracts. |
| Big integers | Existing signed storage/decimal codecs and tuned limb arithmetic | Reused-divisor contexts, shallow recursion chosen from scratch, faster unbalanced shapes, threshold tuning and large-scale streaming. |
| Real elementary functions | New explicit binary64-bit scalar functions | Correctly rounded all-domain exp/log/trig, full argument reduction, SIMD kernels and separate accuracy profiles. |
| Complex / geometry | Existing scalar/matrix groundwork | Native source complex values, vectors/quaternions, robust division/norms, transforms and explicit geometric conventions. |
| Dense linear algebra | Existing matrix product; new selected native factors/solves | Blocked LU/Cholesky, Householder QR, SVD, Schur/eigen, rank decisions and refinement. |
| Sparse linear algebra | New CSR matvec and transpose matvec | CSC/BSR, reorderings, ILU/IC, CG/MINRES/GMRES/BiCGSTAB, sparse direct solvers. |
| Transforms / signal | New radix-2 complex FFT and direct convolution | Mixed-radix, real/ND transforms, FIR/IIR, resampling, windows, wavelets and FFT convolution crossover. |
| Statistics / probability | New stable native moments/covariance and merges; selected source probability approximations | Distribution CDF/inverses/tails, quantiles, robust estimators, regression and reproducible random sampling. |
| Optimization / roots | Not a general implemented subsystem | Bracketed roots first, scalar bounded optimization, trust regions, least squares, constrained/global optimization. |
| Integration / ODE / PDE | Not a general implemented subsystem | Adaptive Gauss–Kronrod and error reports; explicit/implicit ODE with events; method-of-lines and sparse PDE operators. |
| Interpolation / fitting | Selected scalar source helpers | Monotone cubic splines, B-splines, barycentric interpolation, scattered data and rank-aware fitting. |
| Special functions | Selected new bounded approximations | Gamma/beta/incomplete functions, Bessel/Airy/elliptic/hypergeometric, tail asymptotics and rigorous region selection. |
| Polynomial / symbolic algebra | Not a symbolic engine | Dense/sparse polynomials, exact division/GCD, multipoint evaluation, resultants, Groebner bases and algebraic numbers. |
| Arbitrary precision / verified numerics | Existing exact integer substrate; bounded SMT lemmas | Precision contexts, interval/ball propagation, certified roots/linear solves, MPFR/Arb differential oracles. |
| Automatic differentiation | Not implemented | Forward dual numbers, reverse tapes with explicit arenas, sparse Jacobians and Hessian-vector products. |
| Discrete optimization / graphs | Not implemented | Graph primitives, flows/matching, integer programming and reproducible combinatorial search. |
| Formal mathematics | Not a theorem library | Trusted semantics and small proved modules first; imported proof formats are not automatically trusted. |

## Algorithm and CPU workbench

For each algorithm family keep a simple, independent reference, a compact
baseline, and optimized variants behind the same contract. Select by shape,
precision, alignment, reuse count and workspace. Detect ISA and OS register-state
support before dispatch; retain the baseline when detection or assumptions fail.
Do not assume the widest register wins on every processor or small input.

For dense matrix multiplication: separate packing from the register kernel;
measure packing amortization, row/column strides, tails and cache conflicts. Share
B panels across multiple rows. Fuse only when the specified evaluation order
allows it. Build blocked factorization above reliable matrix updates; do not
substitute unblocked scalar code for a claim of LAPACK-level scalability.

For reductions: cancellation and overflow are different failure modes. Use
compensation for sums/dots, scaling for norms and stable mergeable states for
moments. Parallel reduction must specify reproducibility and how merge order
changes answers. Measure streaming bandwidth separately from arithmetic rate.

For exact arithmetic: optimize carry chains and basecases before tuning recursive
crossovers. Evaluate reuse of normalization/reciprocals against additional live
registers, stack and instructions. R160's rejected reciprocal experiment is a
concrete example: a dramatic instruction-count reduction did not establish a
throughput improvement across the declared division matrix.

For transcendentals: fit reduced-domain polynomials/rationals against a
high-precision oracle, then bound range-reduction and evaluation error. Include
subnormals, signed zeros, infinities, NaNs, discontinuities and hard rounding
boundaries. An observed test maximum is an observed maximum, not a proof of a
uniform error bound. Never label a bounded-domain trig kernel as all-domain sin.

For FFT: separate twiddle generation and plan creation from execution. Record
plan reuse and include cold execution in a distinct experiment. Radix-2 is a
basecase, not a substitute for arbitrary-size transform support. Verify the
forward transform independently; round-trip tests alone can preserve paired
sign/scaling errors.

For sparse algorithms: keep structure and numeric phases distinct. Include
empty rows, unsorted/duplicate columns, highly skewed row lengths and bad
conditioning. Use real graph/engineering matrices; uniform synthetic density
alone misses the memory access costs driving actual workloads.

## Research candidates under the Kru-Forge name

These are hypotheses, not published discoveries. The ordinary Newton sqrt,
Miller–Rabin, LU, Cholesky, Welford/Chan and Cooley–Tukey algorithms in this build
are established methods and are not claimed as Kru inventions.

1. Workspace-adaptive recursive division: choose how many recursive levels fit
   a caller budget instead of one all-fast versus all-schoolbook switch. Derive
   an exact maximum scratch recurrence, prove live-slice separation, test every
   budget boundary and compare identical public work allowances.
2. Compiler-aware math fusion: fuse affine source expressions using alias/range
   facts while charging a cost for register pressure and spills. Compare actual
   emitted code, memory passes and legal evaluation contracts with Eigen/NumPy
   workloads. No fast-math reassociation in the strict profile.
3. Accuracy-adaptive numerical kernels: use a cheap error/condition screen to
   select compact, compensated or higher-precision work, with explicit status
   when accuracy cannot be certified. Count screening cost and failure cases.
4. Reuse-driven dispatch: select normalization, packing or planning only when
   predicted reuse amortizes it; take a bounded explicit reuse hint rather than
   hidden global caches that break memory budgets or determinism.

A candidate becomes a Kru-Forge research result only after a literature check,
clear novelty claim, full method/limitations, reproducible baselines, independent
review and evidence strong enough for the claim. Private RXXX experiments remain
private and failed experiments remain visible to prevent repeating them.

## The next implementation order

1. Build on the now-tested function-local composition: useful source floats,
   arrays/spans, aggregate values and ordinary library interfaces, then wider or
   segmented project storage beyond the current wire bounds. Preserve native
   first-party compilation and explicit resource-exhaustion checks. Resolve native
   object section semantics before claiming complete science160 integration.
2. Harden the new numerical core: error/condition estimates and stable QR;
   source-safe wrappers around the new native array API. The current binary64
   bits and unsafe native pointers are explicitly transitional interfaces.
3. Extend a complete scientific slice: arrays + CSR + CG/GMRES + preconditioner,
   or arrays + arbitrary-size FFT + filtering, with applications and benchmarks.
4. Build precision and verified numerics: scalar correct-rounding and ball
   arithmetic grounded in the existing exact limb substrate.
5. Expand chapter by chapter across the remaining domain map. A chapter is done
   when a user can solve real problems with documented accuracy and failures,
   not when names have been added to an index.

Out-of-core GB→TB work needs bounded slabs/windows, explicit IO, deterministic
mergeable results and fixed scratch independent of total length. Track bytes
read/written and residency, not only arithmetic time. R160 does not demonstrate
1TiB execution, a second ISA, i586 performance or a self-hosted compiler.

## Acceptance record for every claimed advance

Record exact revisions, compiler/runtime hashes, CPU/OS/ISA and thread counts;
input families/seeds; build flags; packing/planning/allocation boundaries; result
and residual checks; code/data/scratch/stack sizes; raw timings and A/A controls.
Retain every declared case, including losses, failed candidates and timeout/error
statuses. State confidence method and physical replication separately. Avoid
pooling old-release timings into new evidence.

A fair direct-kernel comparison and a fair user-facing end-to-end comparison are
both valuable. Label each. Preserve strong competitor algorithms and normal
tuning options; excluding them only creates a narrow result with a narrow claim.

## Primary references checked for this iteration

- [GMP multiplication algorithm ladder](https://gmplib.org/manual/Multiplication-Algorithms)
  and [Karatsuba discussion](https://gmplib.org/manual/Karatsuba-Multiplication).
- [Netlib BLAS](https://netlib.org/blas/) and
  [LAPACK Cholesky implementation](https://netlib.org/lapack/explore-html/d2/d09/group__potrf_ga84e90859b02139934b166e579dd211d4.html).
- [NumPy SIMD and dispatch](https://numpy.org/doc/stable/reference/simd/index.html)
  and [SciPy public API](https://docs.scipy.org/doc/scipy/reference/).
- [Eigen evaluation and aliasing](https://libeigen.gitlab.io/eigen/docs-master/TopicLazyEvaluation.html).
- [Mathlib mathematical overview](https://leanprover-community.github.io/mathlib-overview)
  and [documentation](https://leanprover-community.github.io/documentation.html).
- [NAG Library scope](https://nag.com/nag-library/) and
  [chapter inventory](https://support.nag.com/numeric/nl/nagdoc_26.1/nagdoc_fl26.1/pdf/frontmatter/manconts.pdf).
- [SymPy documentation](https://docs.sympy.org/latest/index.html) and
  [64-bit primality witness reference](https://github.com/sympy/sympy/blob/master/sympy/ntheory/primetest.py).
- [MPFR](https://www.mpfr.org/) and [algorithm references](https://www.mpfr.org/algo.html).
- [FLINT ball arithmetic](https://flintlib.org/doc/using.html).
- [FFTW planning](https://www.fftw.org/fftw3_doc/Introduction.html) and
  [saved plans](https://www.fftw.org/fftw3_doc/Words-of-Wisdom_002dSaving-Plans.html).
- [BLIS framework paper](https://www.cs.utexas.edu/users/flame/pubs/flawn66.pdf).

These references guide engineering and comparator selection. No third-party
numerical implementation was linked into the delivered Kru runtime.
