# R160 math expansion design

The owner delegates implementation choices and asks for a very broad first-party
math ecosystem with both compact footprint and top CPU throughput. R159 is the
immutable input. This private iteration expands usable source mathematics and
native numerical algorithms, and measures a bounded BigInt optimization.

Approaches considered: relabel external libraries (does not satisfy ownership),
expand only the current division resource frontier (does not satisfy breadth), or
build a layered first-party suite with honest source/native boundaries. Selected
by the implementer under the owner's delegated authority: the layered suite.

Source layer: use existing u64 binary64 bit carriers and f64_*_bits intrinsics;
no invented float syntax. Small focused modules, explicit domains and tolerances,
actual Kru compilation and execution. Build broad scalar real/special functions,
complex/geometry/statistics helpers and exact integer combinatorics as feasible.
Do not promise correctly rounded transcendental functions without proof.

Native layer: checked, caller-owned contiguous spans and workspace; numerical
factorization/solvers, sparse operations and transforms. No external numerical
library or heap/runtime imports. Maintained C may originate a pinned first-party
assembly ledger as in R159; ordinary reconstruction uses Kru's pinned-byte tools.
These are native ABI capabilities, not falsely claimed source arrays/float types.

BigInt: test a reciprocal reuse hypothesis in recursive division without changing
public ABI or scratch requirements. Retain it only with exact arithmetic evidence
and paired timings that justify the extra code/stack. Keep rejection evidence.

Validation: independent Python/NumPy/SciPy oracles, adversarial domains and guarded
buffers, actual native ABI, old regression suites as available. Comparisons must
name workload, backend, machine, thread count and all measured losses. NAG/MKL/
Eigen/Mathlib/SymPy are unmeasured unless actually installed/executed. Mathlib
proof coverage is separate from runtime speed. No universal victory/novelty claim.

Final: new R160 working archive and evidence/report. Preserve uploaded R159 files.
