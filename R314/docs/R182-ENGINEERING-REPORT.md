# Kru R182 — native automatic wide-Machine optimization

**Release date:** 12 November 2026  
**Target:** Linux x86-64-v1; original x86-64 baseline including SSE2  
**Baseline:** R181 CPU-Adaptive Working Kit  
**Status:** new native wide optimizer verified for the supported scalar/Machine subset; **not** whole-language automatic target multiversioning.

## What actually changed

R181 had a separate `wide-build` source frontend that directly generated typed
16-bit-register Machine IR. That path emitted unoptimized stack-based arithmetic
while standard `build` and `fast-build` ran the mature narrow HIR/SSA optimizer.
R182 introduces **automatic assembly-native optimization on every successful
`wide-build`** of source or a `KRMAC178` Machine packet. No external language or
compiler is invoked, and no special optimization flag is required.

The new production code is contained in three assembly files:
`compiler/machine/wide182_verify.S`, `wide182_opt.S`, and `wide182_prune.S`.
They are included in `wide179.S` and rebuilt as the pinned `kru-wide180`
executable. That public filename is retained for compatibility; its SHA-256
pin and the parent CLI's native executable pins were refreshed.

### Optimization pipeline

1. **Validate BEFORE transforming.** The original, fully typed wide packet is
   checked for shape, IDs, call signatures and must-definite-assignment with
   *all* original IDs mapped to dense slots. This was necessary: an early
   dead-value-elimination prototype incorrectly let an unassigned, unmapped
   return register alias a valid slot. The `unassigned_ret.S` rejection is a
   permanent regression gate. No partial output is published on rejection.
2. **Typed local constant propagation.** Independently tracked 16-bit register
   IDs carry exact full-width known values. Incoming branch targets and all
   terminators/calls invalidate local facts. Integer add/subtract/multiply,
   bitwise operations, signed and unsigned comparisons, zero-extended 32-bit
   expressions, safe signed/unsigned divisions and remainders, checked shifts
   with legal counts, and 32/64-bit rotates have supported folds. A known
   64-bit result that cannot be encoded as a valid compact constant is kept
   as an operation; its fact may still inform subsequent expressions.
3. **Safe algebraic identities.** `x+0`, `x-0`, `x*0/1/2`, `x-x`, `x^x` and
   reflexive integer comparisons reduce without changing observable traps.
   `x*2` becomes `x+x` where legal. There is no speculative floating-point
   reassociation, reorder or contraction.
4. **CFG reachability.** The pass changes proven-constant BRZ instructions
   into unconditional jumps without renumbering records, then visits the
   resulting CFG. Truly unreachable instructions may be omitted, even when
   they would have trapped if executed.
5. **Trap-aware dead-value elimination.** A reverse per-function use-count
   pass prunes only nontrapping integer calculations with no surviving uses.
   It retains *reachable* checked division/shift and calls even if their
   return values are unused. Staging arguments are counted as live uses.
   Existing record positions and branch relocation targets remain stable.
6. **Compact emission.** Only live instructions are assigned physical stack
   slots and emitted. The whole-function verifier still sees the complete
   original IR before this optimization. The generated ELF remains a static
   PIE, with RX code and non-executable stack.

### A genuine backend bug fixed

In the R179/R180 wide backend, `gen_shift_check` emitted an unsigned comparison
but returned before emitting the conditional branch to the checked-operation
trap. A shift count of 32 on a 32-bit value was therefore silently masked
and executed rather than trapping. R182 emits the `JAE` and relocation to
trap exit 101. Both 32-bit invalid-shift fixtures now return status 101.
This is a correction to existing machine-code semantics, not an optimization
that weakens checks.

## Verification performed

- **267** R182 focused source, branch/size, integer, IR and trap checks,
  including **240** deterministically generated scalar programs compared to
  both a POSIX shell arithmetic oracle and the unchanged standard compiler.
- A valid 255-live-dynamic-value / 509-register-identity fixture still
  compiles and executes (no constants available to erase). A deliberately
  unassigned return register is rejected with no output file.
- A divide-by-zero result that is never read **still traps with exit 101**;
  a provably unreachable divide by zero can be omitted and a program returns
  its expected status 42.
- Division by zero, `INT_MIN / -1`, invalid shifts and full-width division
  are included in the dedicated and inherited wide-Machine fixtures.
- **17** inherited R180 source/wide checks and **120** R180 scalar source
  oracle comparisons passed, as did R181's assembly-native CPU-adaptive
  dispatch/fallback kernel test.
- Older compiler regressions: R174's **965** optimizer checks, R175's
  **2,560** fold/replay checks and R169.1's **33** source regression checks
  passed. The R164 backend-capacity test passed.
- The ordinary `build` and `fast-build` outputs were byte-identical to each
  other; a selected standard-build fixture was also byte-identical to R181.
- `native-bootstrap` and all **five** independent compiler-stage assembly
  ledgers reproduced their pinned images byte-for-byte. The baseline x86-64
  instruction mnemonic scan passed for the CLI and native wide compiler.

These are finite tests and static checks, not formal proof that all programs,
trap paths or x86-64 CPUs are correctly supported. QEMU was unavailable in
the release environment; the earlier `tests/r180/qemu_cpu_matrix.sh` remains
for independent emulation on old Intel/AMD CPU models.

## Footprint and paired measurements

Compiler payloads:

| Artifact | R181 | R182 | Change |
|---|---:|---:|---:|
| `kru-wide180` ELF file | 17,184 B | 21,280 B | +4,096 B (ELF file alignment) |
| Native code/data text (from `size`) | 11,908 B | 14,817 B | +2,909 B |
| `kru-wide180` BSS reservation | 14,835,808 B | 15,689,856 B | +854,048 B (mostly *virtual*, not ELF bytes) |
| Ordinary fused compiler | unchanged | unchanged | 0 B |

The three optimization phases reuse scratch buffers sequentially; this
eliminates about 640 KiB of duplicate BSS reservations versus the unshared
first candidate. It is **not** yet a compact per-function data structure and
large-register-number sparse programs can still touch scratch-map pages.

Measured native-ELF output sizes from matched R181 and R182 inputs:

| Workload | R181 | R182 | Observation |
|---|---:|---:|---|
| Constant arithmetic | 393 B | 322 B | Same exit result, ~18% fewer bytes |
| Dynamic loop | 651 B | 638 B | Same exit result, ~2% fewer bytes |
| 301 distinct registers, constant chain | 7,222 B | 322 B | Entire known computation reduces to one result |
| 255 genuinely live dynamic values | 9,467 B | 9,467 B | Remains fully executed and allocated |

On the sandbox AMD EPYC 9V74 CPU, 8 alternating paired batches of 25 compiler
processes each gave exploratory mean compile/publication measurements around
1.1 ms for tiny constant code and 1.0–1.1 ms for the dynamic loop. The
optimizer sometimes costs approximately 5–7% extra wall time on small
unoptimizable workloads; the sample does **not** prove a general compile-time
speedup. See `docs/evidence/r182/raw.tsv` for the actual paired values,
`binaries.tsv` for hashes and ELF sizes, and `environment.txt` for compiler
identities and experimental limitations. Generated runtime performance was
not rigorously benchmarked; smaller code is not automatically faster.

## CPU support and remaining architectural gaps

Generated scalar code remains x86-64-v1 compatible by design; the existing
`core181` native optional object supports scalar/SSE2/AVX2/AVX-512 tiered
runtime dispatch with CPUID + OS state gates. **R182 does not automatically
clone arbitrary `.kru` functions by ISA, link the optional object, auto-vectorize
source arrays or choose numerical kernels by measured CPU crossover.** Those
features must be implemented and verified against actual supported source
array/pointer types and a universal optimizing SSA representation.

In particular, `wide-build` still handles the documented R180 single-function
scalar source subset. Ordinary `build`/`fast-build` still use byte-sized IDs
and the existing optimizer. They are not silently routed to the incomplete
wide parser. Full compiler migration, multi-function source support, general
struct/pointer/array ABI, source-callable I/O, memory SSA, GPU/ARM targets,
profile-guided kernel choice and general multiversion dispatch are unfinished.

The next high-value milestones are: a native full-language HIR→wide SSA/Machine
lowering (no Python bridge), independent verification of optimization
transfers, compact fact/index tables, and finally target-agnostic
middle-end cost models with x86-64 baseline + optional per-CPU variants.

## Licensing and integrity

No third-party source or binary kernel was introduced. GNU `as` and `ld` are
used only for one-time development/release image origin; normal source builds
run only pinned first-party native executables. The SHA256SUMS manifest and
binary pins check local consistency, not publisher authenticity (unsigned).
