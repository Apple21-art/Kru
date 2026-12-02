# Kru R160 Math Expansion Implementation Plan

> **For agentic workers:** Execute independent domains with isolated ownership;
> integrate and review the whole result before delivery.

**Goal:** Expand first-party Kru mathematics in working source and native code,
with independent correctness evidence and measured performance.
**Architecture:** Layered source-bit math modules, a small native scientific
runtime, and an independently measured BigInt candidate. Existing R159 remains
the baseline; runtime registries and packaging belong to the integrator.
**Tech Stack:** Kru, x86-64 assembly, developer Python/GCC, NumPy/SciPy oracles.
**Spec:** docs/superpowers/specs/2026-11-07-math-expansion-design.md

## Global Constraints

- Linux x86-64 SysV; RXXX private development builds.
- Runtime has no numerical-library dependency; normal build has no host compiler.
- Existing binary64 source representation is u64 bits, not a first-class float.
- Preserve R159 public ABIs and caller workspace promises.
- Numerical limits and unmeasured competitors must be explicit.

## Review Focus

- Exceptional/nonfinite/subnormal values and domain boundaries.
- Address/size overflow, aliasing, exact workspace and error atomicity.
- Ill-conditioned/singular inputs and convergence limits.
- Compiler capacity when source modules are combined.
- Benchmarks comparing equivalent work with all measured losses visible.

### Task 1: Source real and special mathematics
Files: stdlib/math/real160/, tests/r160/test_real.py, docs/math160-real.md.
Consumes: f64_add_bits/sub_bits/mul_bits/div_bits on u64 and existing integer ops.
Produces: explicit fully qualified pure Kru functions; per-module compilation
and independent numerical oracle tests, bounded-domain documented accuracy.
- [x] Write oracle-driven failing source tests; observe missing modules fail.
- [x] Implement and test real/special functions in focused modules.
- [x] Record exact domain/accuracy/edge behavior and compiler capacity evidence.

### Task 2: Native scientific algorithms
Files: include/kru_science160.h, runtime/science160/, tests/r160/test_science.py.
Consumes: caller-owned raw binary64 arrays with checked capacities.
Produces: self-contained checked ABI for dense solves/factorization, sparse
operations and transforms; source ledger, native tests, no runtime imports.
- [x] Write failing tests for numerical results, validation and buffer guards.
- [x] Implement independent algorithms with precise workspace/status contracts.
- [x] Verify against NumPy/SciPy and build native assembly ledger.

### Task 3: BigInt reciprocal experiment
Files: runtime/bigint53/bz_div.c and optional kru_bigint53.c; tests/r160/bigint_*;
benchmarks/r160/bigint/ and evidence/r160/bigint/.
Consumes: R159 exact checked BigInt ABI. Produces: tested accepted candidate or
explicit rejected hypothesis with retained evidence and unchanged production.
- [x] Baseline and exact regression for repeated normalized top-word estimates.
- [x] Implement bounded reciprocal reuse with existing fallback semantics.
- [x] Run exact oracles and paired matrix, decide from evidence.

### Task 4: Source exact math, integration, competition evidence and delivery
Files: stdlib/math/discrete160/, tests/r160/test_discrete.py,
tools/development/package160.py, docs/R160*, KRU.md, runtime/objects.tsv.
Consumes all accepted task outputs; registry writes serialized by integrator.
Produces native reconstruction, API catalog/competitor coverage, regression
logs, fresh-extraction archive with SHA manifest.
- [x] Failing source exact-math tests, implement and pass Python exact oracle.
- [x] Run combined source tests and native reconstruction checks.
- [x] Measure equivalent native workloads with versioned backend metadata.
- [x] Whole-project tests; independently review new code and repair findings.
- [ ] Package, fresh-extraction smoke test, save working archive and report.
  (Final archive qualification is recorded outside the frozen source tree.)
