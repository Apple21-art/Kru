# Kru R196 — value-level register reuse and live-interval interference gate

12 November 2026 · assembly-native Linux x86-64 experimental release

## Completed engineering change

R196 refines the R195 physical register allocator to recognize **individual virtual values** rather than promote entire lifetime-recycled stack colors as one atomic location. The R194 stack coloring and R195 register preferences remain the compatibility seed. Distinct virtuals with proven non-intersecting conservative live intervals may subsequently share RBX, R14, or R15. This is implemented in x86-64 assembler in `wide196_global_gpr.S`, not an external compiler library. The emitted executable does not depend on the compiler, Python, C, LLVM, host assembler or linker at production compile time.

The pass works only with intervals R194 has closed over backward control-flow edges. It tests the interval of a candidate against every previously assigned virtual value in that same register. When R194 declines analysis (non-convergence or bounded resource gate), extra per-value promotion is disabled. The pass is capped at 96 additional weighted candidate attempts per function. Unpromoted values remain in the original R194 frame colors, compacted to actual spill locations; existing callee-save prologue/epilogue remains unchanged.

## Measured comparison

On the 120-update/two-hot-phase fixture in `tests/r196/native_value_reuse.sh`:

| Compiler | Generated ELF bytes | Behavior |
|---|---:|---|
| Untouched R195 | 7,348 | same exit and output |
| R196 | 7,100 | same exit and output |

Change: 248 bytes / 3.38% smaller *in that specific fixture*. On R195's earlier 85-repetition four-parameter arithmetic fixture, R196 preserves the 5,193-byte output size exactly. This is not a comprehensive speed benchmark; no runtime-speed claim is made.

## Verified gates

- R196 value-reuse suite: 329 checks against an untouched R195 binary, including 160 deterministic multi-function/branch/loop differential programs and checked out-of-bounds exit 101.
- R195 native GPR suite: 211 assertions and historical reference comparisons.
- R194 native stack lifetime suite: 71 assertions.
- R193 64-bit buffer and raw Machine suites; R192 pooled descriptors; R191 slices; R190 bulk memory I/O.
- R182 native optimizer regression suite, R184 automatic fallback, R185 native multi-function, baseline x86-64 ISA mnemonic scan.

Additional end-to-end release and clean-extraction gates are listed in the top-level README and included rebuild script; passing the individual gates above does not imply conformance of the unfinished language.

## Critical unfinished architecture

This is **not** Kru 1.0. A generalized unified typed HIR/SSA pipeline, phi/block parameter lowering, unconstrained global register allocation with spill insertion, proper aggregate and FFI ABIs, ownership and reclamation, complete floating-point semantics, source-wide interprocedural optimization, symbol/debug information, ISA multiversioning and alternate CPU targets remain unfinished. QEMU CPU-model testing and actual terabyte-scale memory execution have **not** been verified in this release. The SHA-256 manifest is an integrity check, not a cryptographic provenance signature.
