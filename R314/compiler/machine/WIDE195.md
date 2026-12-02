# Kru R195 — native physical-register location assignment

The backend remains freestanding Linux x86-64 and assembles x86 machine code
itself. This release is an **incremental native physical GPR location pass**
following the R194 lifetime-aware frame-slot coloring, not full wide HIR/SSA or
an unconstrained graph-coloring allocator.

## Exact implementation

1. The R182 typed Machine verifier, optimizer and dead-record/CFG pruning
   execute before either location pass. R194 derives source-order lifetimes
   and closes them conservatively over backward edges, or falls back to
   distinct stack locations under bounded-analysis limits.
2. `r195_choose_gprs` counts active Machine uses of each R194 physical frame
   slot. It weights uses inside backward-edge intervals 16x, using a linear
   difference-array sweep across the function, never a quadratic nested scan.
   Operand counts can be overestimated; this only changes which candidate
   slots are chosen. All known call operands are counted as well.
3. Up to three most frequently touched physical locations, with score >=8,
   are assigned to `RBX`, `R14` and `R15`. These callee-saved SysV registers
   aren't reserved by the generated memory/IO syscalls (which use `R12/R13`
   for pooled descriptors). Other stack locations are retained as spills.
4. The pass compacts the remaining frame locations, eliminating the stack
   home for promoted slots. A compile-time remapping converts the original
   R194 color to its compact frame index. Frame bytes still round up to
   16-byte alignment, including space for any saved callee registers.
5. Each function saves and restores only its allocated GPRs, with offsets
   below the spill frame and before incoming parameters are normalized.
   All `ret` emissions restore the registers without altering the result in
   `RAX`. Nested calls and recursion do not need caller-side spills.
6. All native loads/stores for 32/64-bit scalar and buffer handles use the
   resulting location, including the third-operand load into `RDX`.
   Immediate source encodings, typed Machine records and runtime ABIs are
   unchanged, so the old verifier protects the same safety boundaries.

## Files

- `compiler/machine/wide195_gpr.S`: register selection, hot-loop scoring,
  compact frame mapping and SysV callee-save code emission.
- `compiler/machine/wide179.S`: allocation phase and GPR-aware load/store
  helper integration, function prologue and return handling.
- `compiler/machine/wide189_memory.S`: GPR-aware third-operand load.
- `tests/r195/native_gpr_allocator.sh`: independent regression/differential
  suite against an unchanged R194 compiler binary.
- `tools/development/rebuild_r195_native.sh`: native compiler/CLI rebuild.

## Scope and limitations

This pass uses a **bounded three-register set**. It does not yet perform
register eviction/spill insertion, coalescing, instruction scheduling,
interference-graph coloring across different register classes, SSE/XMM
allocation, SSA phi lowering or cross-function register allocation.
Allocations are conservative at source-order loops/joins and can be less
optimal than global allocation. Native buffer allocation still has no
ownership/explicit freeing API; this change does not solve ownership.

It also does not add x86-32, Windows, ARM, DWARF or ISA multiversioning.
All newly emitted GPR instructions belong to the baseline x86-64 ISA;
a static opcode/mnemonic audit is not a substitute for QEMU or hardware
cross-generation testing.

## Reproduce

```
sh tools/development/rebuild_r195_native.sh
KRU_R194_REF=/path/to/unmodified/R194/kru-wide180 sh tests/r195/native_gpr_allocator.sh
./kru bootstrap
```

The release manifest can be regenerated for auditing with
`perl tools/development/finalize_r195_manifest.pl`. This is a development
integrity tool, not invoked by production compilation.
