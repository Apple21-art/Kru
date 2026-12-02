# Kru mathematics coverage atlas — R164

10 November 2026. This is an implementation map and research agenda. Published
projects' official manuals define their capabilities; Kru's files define Kru's
capabilities. A shared domain does not imply equal coverage, speed or assurance.
The engineering report contains the actual timed comparisons, including losses.

| Reference | What users turn to it for | Kru's present overlap | Important missing work |
| --- | --- | --- | --- |
| [BLAS](https://www.netlib.org/blas/) | Vector, matrix-vector and matrix-matrix primitives | Native dot, sum, norm, axpy, GEMV and GEMM | More types/transposes/strides, blocked SIMD kernels, threading, cache/bandwidth-sized shape grids |
| [LAPACK](https://netlib.org/lapack/explore-html/topics.html) | Dense systems, factorizations, least squares, eigenvalues and SVD | LU, Cholesky, triangular/tridiagonal solves; R164 unpivoted QR, solve, Q application, thin Q | Pivoted/rank-revealing QR, SVD/eigenproblems, multiple RHS, condition/error estimates, complex matrices, blocked algorithms |
| [NumPy](https://numpy.org/doc/stable/user/absolute_beginners.html) | Homogeneous N-dimensional arrays, views, broadcasting and vectorized operations | Scalar source math and contiguous-buffer native kernels | Dtype/shape/stride/view model, broadcasting iteration, fused expressions, alias/lifetime rules and source-array integration |
| [SciPy](https://docs.scipy.org/doc/scipy/tutorial/) | Integration, optimization, signal/sparse processing, interpolation, statistics and more | Selected dense solves, CSR matvec, radix-2 FFT, direct convolution and basic moments | Quadrature, ODE/PDE integration, optimization, distributions, special functions, interpolation and sparse solver families |
| [Eigen](https://eigen.tuxfamily.org/dox/group__TopicLinearAlgebraDecompositions.html) | Typed vector/matrix expressions and decompositions in C++ | Native dense-buffer operations and small source values | Fixed-size matrices/vectors, expression fusion, stride/layout abstractions, geometry/quaternions, compile-time dimensions, SIMD specialization |
| [GMP](https://gmplib.org/manual/Algorithms) | Arbitrary-precision integers/rationals and tuned limbs | Existing bigint/multiprecision objects; R164 exact full-u64 modular multiply/power | Large-limb multiply/divide crossover tuning, broader high-level integer/rational APIs and adaptive algorithms |
| [MPFR](https://www.mpfr.org/mpfr-current/mpfr.html) | Arbitrary-precision floating point with specified rounding | Fixed-format/multiprecision kernels and binary64 bit-carrier elementary math | MPFR-compatible arbitrary precision, rounding modes, rigorous transcendental bounds and correct-rounding proofs |
| [FLINT](https://flintlib.org/doc/) | Exact polynomials, finite fields, number theory and ball arithmetic | Small exact integer/combinatorial/number-theoretic source functions | Polynomial representations/algorithms, finite fields, rational matrices, algebraic numbers, interval/ball arithmetic |
| [FFTW](https://www.fftw.org/fftw3_doc/Introduction.html) | Planned real/complex transforms across lengths and dimensions | Caller-buffer radix-2 FFT and twiddles | Mixed radix, Bluestein, real/multidimensional transforms, reusable plans/codelets and layout support |
| [SymPy](https://www.sympy.org/en/features.html) | Symbolic algebra, calculus, expressions and exact solving | Numeric/exact arithmetic building blocks | Expression DAGs, canonicalization, polynomial/rational simplification, symbolic calculus and equation solving |
| [Mathlib](https://leanprover-community.github.io/mathlib-overview.html) | Machine-checked mathematics in Lean | Executable tests, oracles and limited developer proofs | Formal language semantics and a proof-checking pipeline; numerical tests do not provide theorem guarantees |
| [NAG](https://nag.com/nag-library/) | Broad supported numerical/statistical algorithms | Selected algebra, FFT/convolution, reductions and basic statistics | Most optimization, integration, fitting, special-function, distribution and PDE breadth; licensed peer measurements and support evidence |

NumPy broadcasting can avoid unnecessary input copies. Python call overhead is
a different boundary from a native NumPy kernel. LAPACK distinguishes full-rank
QR/LQ least squares from rank-deficient and SVD-based drivers. R164 implements
the narrower full-column-rank case. NAG advertises more than 1,600 algorithms;
four QR exports do not establish equivalent breadth.

[OpenBLAS](https://www.openmathlib.org/OpenBLAS/),
[BLIS](https://www.cs.utexas.edu/~flame/laff/alaff/chapter12-BLAS.html) and
[oneMKL](https://www.intel.com/content/www/us/en/docs/onemkl/developer-reference-c/2026-0/overview.html)
matter as tuned native baselines. Sparse comparisons should also include
[PETSc's solver/preconditioner/backend map](https://petsc.org/release/overview/linear_solve_table/)
and SuiteSparse for matching structures/problems. This release's small native
reference-LAPACK observer does not qualify performance against all those backends.

## Actual additions

| Interface | Implementation | R164 addition | Boundary |
| --- | --- | --- | --- |
| Scalar compiler intrinsic | First-party assembly compiler | `mul_hi_u64(a,b)` | Exact unsigned high 64 product bits; exact u64 operands/result |
| Modular arithmetic | `disc160/mod.kru`, `nt164/*` | Two-word remainder and Montgomery power replace overflow doubling | Full u64 domain; zero-modulus sentinel; variable time |
| Factor search | `disc160/factor.kru`, `nt164/rho.kru` | `bounded(n,seed,budget)` | Certified prime divisor or explicit failure; budget counts polynomial evaluations |
| Complex | `stdlib/math/cx164.kru` | 17 public construction/predicate/arithmetic/norm operations | Two u64 binary64 bit fields; finite arithmetic profile |
| QR | `runtime/science164/kru_science164.S` | Four public native routines | Real binary64, row-major, m>=n>0, caller buffers/workspace; unpivoted |
| Demand pack | `compiler/pack164/loader.S` | Upper proof beside selected group anchor | Authenticated private copy of static dependency closure, RW-to-RX, no executable file map |

The source inventory contains 84 modules and 224 textual function declarations,
including compatibility wrappers and internal helpers. These are not 224
independent public mathematical algorithms. Fifteen runtime object packages are
registered, also with overlapping evolution/history. The scalar pack exposes 67
public APIs and contains 162 compiled stencils including internal dependencies.
Complex and QR use their own source/native interfaces.

## Engineering priorities

1. Improve generated loop/register code and expose reusable modular contexts.
   This helps complex arithmetic, number theory and future arrays together.
   Keep setup costs explicit in one-shot and amortized measurements.
2. Add a native source array/view ABI with checked shapes/strides and caller
   workspace. Then implement expression fusion and tiled kernels; measure tiny
   calls as well as cache/bandwidth-sized batches.
3. Add pivoted QR and condition estimates before broader SVD/eigenvalue work.
   Require residual, orthogonality, rank, protected-span and atomic-error tests.
4. Extend FFT lengths and sparse solvers without constructing dense temporaries.
   Track peak storage and plan/setup costs separately from execution.
5. Add special functions, distributions, quadrature, interpolation and optimization
   with named domains, failure/status rules and high-precision independent oracles.
6. Grow exact algebra and formal proofs with their own representations and
   semantics. Renaming numerical tests cannot supply symbolic or theorem systems.

These are opportunities, not unimplemented APIs. Retain same-input native
comparisons, setup costs, every preselected workload, losses and A/A controls.
A small selected workload win does not prove superiority over a whole library.

## Research-to-code trail

The remainder implementation uses established normalized radix-2^32 quotient
correction: Knuth Algorithm D / Warren's divlu. It is not a newly invented method.
[Montgomery's original paper](https://doi.org/10.1090/S0025-5718-1985-0777282-X)
explains division-free modular products; [GMP's manual](https://gmplib.org/manual/Modular-Powering-Algorithm)
already documents REDC and sliding windows. Kru currently uses binary Montgomery
powering. [Brent's factorization paper](https://maths-people.anu.edu.au/brent/pub/pub051.html)
motivates batched GCD/cycle work; Kru's bounded trajectory exposes failure rather
than assuming every budget finds a factor. LAPACK's
[reflector routine](https://www.netlib.org/lapack/explore-html/d8/d0d/group__larfg_gadc154fac2a92ae4c7405169a9d1f5ae9.html)
and [least-squares guide](https://netlib.org/lapack/lug/node27.html) inform QR storage,
sign and rank contracts. Complex arithmetic uses scaled products and Dekker
compensation. No Kru-Forge novelty or publication claim is made.

Native ecosystems already support selective linkage and OS demand paging; FFTW
documents selective inclusion of transform machinery. R164 supplies a measured,
tiny authenticated selected-code format for this compiler. It does not establish
that competitors must load every installed library byte at startup.
