# Kru R197 — Assembly-native common-subexpression elimination

12 November 2026 · Experimental Linux x86-64 native backend

## Implemented

R197 adds `compiler/machine/wide197_cse.S`, a typed-Machine, definition-versioned, basic-block common-subexpression elimination pass. The pass is called *after* independent Machine input verification and R182 constant folding, and *before* existing dead-value elimination and R194–R196 frame/register allocation. All transformations are performed by Kru's assembly-native compiler; no production compilation step depends on a host C compiler, Python, LLVM, GNU assembler or linker.

R197 recognizes exact repetitions of total integer arithmetic, bitwise, rotation and comparison operations, and equivalent commutative operand order. It tracks each register's last definition as an integer record ordinal; a cached expression is reusable only if input definitions and the output definition remain unchanged. It invalidates the cache across control-flow entries and transfers, calls and function boundaries. The original record becomes a type-compatible COPY. Bounded hash collisions lose an optimization rather than correctness. Checked division/shift, memory effects and f64 operations are not subject to CSE.

## Representative measurement

80 unrolled occurrences of `sum += a+b` in a function accepting nonconstant `i32` arguments produced:

| Compiler | Generated ELF bytes | Exit behavior |
|---|---:|---|
| R196 | 2571 | 144 |
| R197 | 2334 | 144 |

That is a **9.22% generated-file-size reduction in this one synthetic fixture**. No general runtime speedup or broad corpus result is claimed.

## Not completed

This does **not** unify the existing narrow and wide pipelines. It does not add SSA block parameters, robust aggregate ABIs, ownership/reclamation, complete IEEE-754 semantics, unconstrained global register allocation, cross-block global value numbering, DWARF debug information, ISA multiversioning, ARM support, or proven QEMU cross-generation portability. These remain substantial engineering projects.

## Reproduction

Run `sh tools/development/rebuild_r197_native.sh`, with differential comparison against a separate R196 executable via `KRU_R196_REF=/path/to/R196/kru-wide180 sh tests/r197/native_block_cse.sh`. Rebuilt native executables are checksum-pinned, and the output archive includes a SHA-256 manifest. The manifest checks integrity only; it is not a provenance signature.
