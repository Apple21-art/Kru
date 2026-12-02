# R277 opt-in SSA-guided dead scalar Machine definitions

Command: `./.kru-current/kru ssa-dce-native SOURCE.kru OUTPUT.elf [--baseline]`.
This is not a direct SSA-to-Machine compiler, general DCE, or register allocator.

## Acceptance and independent proofs

1. The source-owned pair-return adapter must produce independently typed IR32;
   the strict verifier checks source provenance, types, ABI, definite assignment
   and pair capture adjacency.
2. The R274/R275/R276 native SSA32 proof constructs independent values,
   joins/PHIs and loop-carried dependencies, tracing live values from effect
   roots, returns, calls and potentially trapping instructions.
3. R277 performs an independent, **conservative whole-function source-register
   use scan**. A candidate may be omitted only if its destination virtual
   register is never referenced by any instruction in the function, including
   CALL argument ranges, return fields, implicit high-half composition and
   potential uses in branch bodies. Treating opcode immediates as possible
   register uses intentionally produces false positives instead of miscompiles.
4. Only pure scalar opcodes 2, 3, 4 and 11 are eligible. Calls, captures,
   branches, returns, division, checked shifts, fenv, buffer/ownership,
   float operations, and all unrecognized instructions stay in the output.
5. The live SSA origin scan clears any candidate with a demanded SSA value.
   The resulting byte mask is keyed by global IR32 record ordinal and lives
   until the existing emitter finishes. It does not modify validated IR32 or
   rename SSA values. Branch offset entries are saved before skipping bytes.
6. Additional persistent mask/eligibility/source-use memory is bounded by
   `2 * IR32_records + verified_total_source_vregs <= 32 MiB`, mmap'd on
   demand only for this opt-in command.

There is no speculative hoisting, expression reordering, or removal of any
potentially effectful operation. This pass deliberately leaves most dead
expression trees intact when a source register is still referenced by another
instruction that could be removed in a future proven pass.

## Discovered and fixed during R277 development

An early SSA-only elimination prototype incorrectly omitted an `if`-join
reassignment, changing its observable result from 7 to 5. The independent
whole-function source-register use gate was added, after which the full
straight-line/DAG/cyclic differential corpus passed. The unsafe prototype
is not part of this release. This is a key example of why the experimental
SSA use graph must not yet replace independent semantic validation.

## What this is not

The final ELF is still emitted by the mature IR32 x86-64 backend; PHIs are
not lowered to parallel copies in new Machine IR and there is no SSA-based
register allocation, spilling or source operand widening. The old
`ssa-pair-native` command remains byte-for-byte equivalent to its R276 mode,
with no DCE. Production `build` is unchanged, as is the legacy retirement gate.
