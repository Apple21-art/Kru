# Kru R160 engineering report

8 November 2026 · private developer build · based on the uploaded R159 archives.

R160 adds **88 public operations**: 47 pure-Kru real operations,20 pure-Kru exact
integer operations,and21 first-party native scientific operations. Twelve source
helpers are excluded. This count is an API inventory,not88 novel algorithms.
The existing standard u64 integer-square-root API also becomes faster.

## What changed

| Component | Implemented work | Important boundary |
| --- | --- | --- |
| `stdlib/math/real160` | Binary64 bit operations,rounding/scaling,roots,exp/log,powers,bounded trig,hyperbolic/special approximations and interpolation | Explicit u64 IEEE encodings; first-class source floats remain unfinished. |
| `stdlib/math/disc160` | Full-width modular arithmetic/inverse,GCD/LCM/isqrt,combinatorics,deterministic u64 primality and small trial-division functions | Sentinel-based compact APIs; variable time; factor routines are not a high-performance semiprime engine. |
| Standard `u64::isqrt` | Monotone integer Newton iteration with a leading-bit seed | Same exact public answer over all u64 inputs. |
| `runtime/science160` | Dense factors/solves,CSR products,radix-2 FFT/convolution,stable reductions/statistics/merges and vector/matrix kernels | Checked native ABI with caller-owned memory; developer C originator and frozen first-party assembly,not source-array syntax. |
| Tooling/delivery | Registry reconstruction,compatibility alias,19 showcases,regression group,API guides and competitor Atlas | Private build,no public deployment or unmeasured universal victory. |

The new source modules occupy 34,727 source bytes. The frozen scientific object
is17,504B:13,535B text,208B read-only constants,no writable data/BSS and no imports.
Source text and object size are not process RSS or total installed footprint.
All five compiler-stage images remain byte-identical to R159. The CLI's two
version labels and associated pins change toR160; compact/image-only sizes stay
14,712B/13,816B. BigInt production source,assembly,images and public header remain
R159-identical; the registry adds the scientific family as a separate row.

## Measured integer-square-root improvement

Direct calls to actual compiled Kru machine code on Xeon Platinum8573C. Both
versions use identical seeded inputs and checked checksums. The old code is
R159's preserved binary-search source; the new code is the standard Kru API.
Compilation,allocation and Python exact oracle work are outside kernel timing.
The developer C driver only measures calls to Kru code.

| Input family | R159 ns/call | R160 ns/call | Old/new speedup | A/A ratio |
| --- | ---: | ---: | ---: | ---: |
| small | 127.49 | 13.32 | 9.57x | 0.731 |
| u32 | 236.34 | 15.97 | 14.79x | 0.998 |
| u64 | 370.83 | 23.87 | 15.54x | 1.015 |
| squares | 367.33 | 20.57 | 17.86x | 1.004 |

Nine rotated trials per declared family,1,024 inputs and100 repetitions per batch;
single-host descriptive medians,not a confidence-qualified all-CPU claim.
The small-case A/A0.731 exposes substantial timing variability; preserve that
control rather than treating every decimal as established precision. The other
three controls are close to1. The illustrative compiled ELF grows780 to808B
(+28B).8,210 old/new native results were independently checked in the benchmark;
the standard API's separate exact test covers8,387 values. Additional source
integer tests use Python arbitrary-precision arithmetic.

## Comparisons that retain losses

The scientific benchmark uses one thread,three seeds xthree trials and5ms target
batches on the same Xeon8573C. NumPy2.3.5/SciPy1.17.0,OpenBLAS0.3.30. Ratios are
Kru/peer time; below1 is faster. Raw,A/A,backend,build and CPU metadata are kept.

| Comparison | Declared sizes | Ratios |
| --- | --- | --- |
| Cholesky,checked direct native ABI | n4,16,64,128 | 0.660,1.066,1.645,2.920 |
| FFT,Python end-to-end | n16,256,4096 | 0.611,1.155,1.954 |

Cholesky calls actual SciPy LAPACK through matched successful-call validation,
copy/zero-upper/commit wrappers. It is not unrestricted bare LAPACK. FFT includes
Python/ctypes and reset/copy overhead,while NumPy uses preallocated output; it is
not a direct FFT kernel result. Larger declared shapes favor the established
libraries. MKL,Eigen,NAG,Mathlib,MPFR and other unexecuted competitors remain
unmeasured. Existing linalg152 remains the separately tuned matrix-product API.

A BigInt reciprocal-reuse candidate reduced one hardware-divide count517 to1,
but the complete266-case paired matrix did not justify acceptance: candidate/R159
all-division geomean1.00189,recursive geomean1.00387,for64B extra object and16B
extra recursive frame. It was rejected and production restored byte-for-byte.
Exact native/strict arithmetic checks,all timings and failed candidate sources
remain available. Instruction counts alone did not establish a speed gain.

## Validation actually completed

- `./kru test --full`: **119 groups PASS**,including no-host reconstruction and
  **19 native showcase programs**.
- `./kru test --runtime`: **22 groups PASS**,including the new scientific family.
- Final R160 real smoke:1,690 cases through1,410 actual fast/build invocations;
  all47 public real operations exercised. The earlier larger3,890-case run is
  retained with its exact earlier-source scope. No old results are pooled.
- Current discrete/accuracy tests: exact Python integer oracles,8,387 standard
  sqrt values,review-discovered hyperbolic cases and20,006 seeded inputs per
  selected accuracy family. The exact bounded exponent conversion checks all
  **2,098 possible exponent values** used by the power reduction.
- Native science:13 maintained test methods on originator and reconstructed code;
  **42 protected-page calls** cover21 exports at both allocation edges. Tests
  include exact capacities,full-span aliases,nonfinite/range rejection,output
  atomicity,tail canaries,independent NumPy/SciPy answers and backward residuals.
- Fresh independent review:150,380 exact scalbn results,100,000 hypot calls and
 100,000 calls each across nine composed families;60 additional matrix solves
  and five independent span probes. Its report identifies scope/limits.
- Ten bounded modular arithmetic lemmas are UNSAT in Z3. They are not a whole
  language/compiler/ISA proof or a Mathlib-equivalent theorem corpus.
- GNU/LLVM decoders agree on **3,325 instruction boundaries and13,535 text bytes**
  in the science object. This checks byte/boundary decoding,not arithmetic intent.
- Independent C-originator/assembly/image reproduction agrees byte-for-byte;
  all five existing compiler ledgers reproduce their pinned stage images.

Archive CRC/SHA manifests and fresh-extraction checks are recorded separately in
`R160-Qualification.json`/the Qualification packet so their exact archive hashes
are not circularly embedded in the archives they certify.

## Findings resolved during validation

Independent review caught subnormal scalbn double rounding and large sinh/cosh
errors. The fixes reserve exponent headroom and compensate the reduced-domain
exponential sum,respectively; original failing cases and green retests remain.
The resulting power closure then exceeded the bounded SSA capacity in a real
assertion-bearing caller. An exact bounded exponent conversion removes the
unnecessary imported helper closure;actual power checks pass again.

Integration found a missing `science160-object` compatibility spelling used by
no-host tests;the alias is now checked against registry reconstruction. A
nonsemantic C comment-line change had invalidated source metadata while leaving
the object identical;regeneration repairs the metadata and confirms object SHA
`887522badd92954b02c49280b8365574b25fdb587122512ea6d191d7c8d0a649`.

The initial inherited-suite attempts also exposed missing/broken development
comparators: a truncated local LLVM library,a missing GNU time executable,and
missing Z3/ml_dtypes imports. Genuine development packages restored these;
no comparator was faked or silently removed. Failure logs remain under
`evidence/r160/integration`. Python validation dependencies are pinned in
`requirements/development-r160.txt`;developer binaries/dependencies are excluded
from delivery. The new SMT/originator checks are in the explicit --dev profile.

## Reproduction and remaining work

Start with KRU.md,then the three API guides and `docs/Kru-Math-Atlas-R160.md`.
Normal source builds and pinned native reconstruction need Bash/coreutils and
Linux x86-64,not a host numerical toolchain. Developer validation needs the
pinned Python packages,GCC13.3/binutils2.42,Clang/LLVM18,GNU time,and QEMU where
CPU-model compatibility is exercised. Source compilation remains first-party.

Strict numerical domains and observed tolerances matter: trig is bounded to
abs(x)<=1e6,general power is restricted,conversions are small-domain,and erf/CDF
approximations have an absolute2e-7 acceptance tolerance. Correct rounding,
accurate tiny tails and uniform full-i64 power error bounds are not established.

The compiler still limits a source unit to511 global IR records,64 functions,
32-byte qualified names and12 source arguments. Whole-library composition,
ordinary source floats/arrays and safe native scientific wrappers are unfinished.
The17,504B native object exceeds the native linker's16,384B per-input cap;ABI
execution tests use GNUld. Broad QR/SVD/eigen/sparse solvers,arbitrary-size FFTs,
optimization/integration/ODE/PDE,symbolic algebra,arbitrary-precision/ball reals,
formal mathematics,second-ISA performance,self-hosting and1TiB execution remain
explicit Atlas work. No new Codex blocker is marked verified by this release.
