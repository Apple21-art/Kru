# Kru R276 — Native cyclic CFG SSA32 / loop-PHI verification

**Date:** 2026-11-18 · **Status:** Rebuildable, regression-tested experimental milestone. **Not Kru v1.**

## Executive summary

R275's opt-in `ssa-pair-native` verification could analyze straight-line programs and forward-only CFG joins, but rejected all cycles. R276 adds an assembly-native **loop-capable SSA proof** for two-scalar-result source programs. It accepts bounded `for`/`while` backedges, nested loops, loop-carried scalar state, conditional returns, I/O, and paired-return calls inside loops. The existing typed IR32 verifier still authorizes the input and the mature IR32 code generator still emits the final ELF. R276 is **not** a new SSA-to-Machine backend, a production-path switchover, or a new register allocator.

The prior R274 straight-line proof and R275 acyclic proof remain separate, unchanged entry points. The adapter selects the R276 verifier only if a source-proven IR32 CFG contains a backward jump/branch. A directed cycle necessarily contains such a branch, because IR32's other control edges move forward. The source command remains `./.kru-current/kru ssa-pair-native source.kru output.elf`.

## Changes made to the actual native compiler

- **`compiler/machine/wide276_loop_ssa.S`** — independent verifier in GNU x86-64 assembly. It allocates a bounded private arena per function, counts exact predecessor edges, and preassigns typed PHI identities to join slots. Distinct predecessor/out-state maps allow a loop header to be analyzed before its backedge is traversed. It dispatches each record once with stable SSA identities, then traces live dependencies backward through PHIs and their loop-carried operands. A visited/live bit cuts recursive dependency walks.
- **`compiler/machine/wide274_pair_ssa.S`** — forwards branch-bearing source-proven IR32 to a selector; forward-only graphs remain with the R275 acyclic verifier. The R274 straight-line path is unchanged.
- **`compiler/machine/wide179.S`** — includes the new assembly unit. `compiler/native_driver/driver75.S` identifies R276.
- **`tools/development/rebuild_r276.sh`** — retains isolated backend pin, cooperative flock, immutable generation directory and atomic selected-generation symlink switch. Adds positive **cyclic** source smoke test against the direct IR32 emitter, including a smoke compilation from inside the staged release image. Root migration remains offline-only.
- **`tests/r276/`** — new independent execution-oracle and differential loop suite; refreshed DAG acceptance and publication suites. All 85 historical rebuild entrypoints participate in one lock protocol.
- **`tools/development/verify_tree.py`** — uses the R276 symlink inventory and validates selected generation image hashes and the backend SHA pin, in addition to the archive's regular-file checks.

### Proof boundaries

```
source Kru (16-bit operand IDs)
  -> source-owned two-field adapter / 32-bit IR32 packet
  -> independent typed IR32 / ABI / definite-assignment verifier
  -> opt-in SSA32 verification:
       no branches -> R274 straight-line
       forward-only CFG -> R275 acyclic PHI
       backward branch -> R276 stable loop PHI + live backedge proof
  -> mature verified IR32 x86-64 ELF emitter (not a new SSA emitter)
```

Every typed slot at a join is given a *potential* PHI identity so backedges can resolve without an iterative allocation race. **Live PHIs** are verified against every predecessor's completed outgoing SSA state; undefined or mistyped incoming IDs fail closed. Potential dead/uninitialized PHIs do not grant source definite-assignment rights. The existing IR32 verifier provides the full independent definite-assignment check before R276 is invoked. Calls and potentially trapping operations are effect roots, not silently eliminated.

The analysis remains bounded: `records/function <= 65,536`, `records × vregs <= 262,144`, no more than 16 incoming CFG edges per join, 32-bit SSA identities, no unbounded recursive worklist. The worst computed private `mmap` reservation is **28,639,590 bytes (about 27.31 MiB)** per function under those bounds, and it is unmapped before advancing to the next function. This is reserved virtual mapping; actual committed RSS depends on touched pages. The source parser is still limited by its 16-bit operand representation.

The proof deliberately leaves the original IR32 unmodified. For accepted inputs, the direct and experimental modes must therefore produce **byte-identical ELFs**. This is a correctness result, not an optimization of emitted code. The released implementation does not use C, Python, LLVM, or a virtual machine as part of native compilation. Python is used only in test/report tools.

## Verification

| Test | Observed result |
|---|---|
| R276 loop-PHI independent/differential suite | **1,296 checks passed** (including 184 successful cases, 4 negative cases) |
| R276 retained acyclic CFG/PHI suite | **710 checks passed** |
| R275 retained R274 straight-line suite | **628 checks passed** |
| R276 versioned generation publication | **34 checks passed** (rebuild failure injections, lock contention, retained generations, offline migration) |
| R273 cross-generation writer lock | **85 rebuild entrypoints** protected |
| R242–R271 inherited regression scripts | **35/35 passed**, including 3,200 malformed IR32 packets with no observed crashes/timeouts in inherited fuzz suite |
| Native loop smoke / conditional join smoke | Compiled and executed with expected results, byte-identical to direct IR32 |

Two crashes found during development were fixed before release. Both were accidental **64-bit reads of adjacent 32-bit fields**: one PHI-index computation and one allocation-limit computation with a stale per-function ordinal. The latter was exposed by a multi-function test with paired calls from a loop. The fixes use explicit 32-bit loads before pointer-width arithmetic. No undefined/unsupported program is treated as a successful compiled output by the new negative tests.

### Compiler latency (illustrative warm-container results)

28 randomized warm CLI invocations per mode and fixture, including process startup and creation of a new output ELF:

| Fixture | Direct `wide-native` median | R276 `ssa-pair-native` median |
|---|---:|---:|
| Simple counted loop | 0.777 ms | 0.802 ms |
| Nested loops | 0.641 ms | 0.748 ms |
| Pair-return call in a loop | 0.664 ms | 0.651 ms |

These are short, noisy microbenchmarks on one Linux x86-64 host. They neither establish general performance parity nor support a claim that R276 improves execution speed. Extra PHI construction and liveness verification are real costs in larger graphs. See `Kru-R276-Benchmark-Results.json` for per-fixture sample counts and 95th percentiles.

## Rebuild and publication

```sh
sh tools/development/rebuild_r276.sh
./.kru-current/kru --version
./.kru-current/kru ssa-pair-native input.kru output.elf
./kru verify
python3 tests/r276/test_native_loop_ssa.py
python3 tests/r276/test_retained_dag.py
python3 tests/r276/test_generation_publisher.py
```

The rebuild shell stages a matched native backend/CLI pair without editing the installed hash pin, tests both binaries, then selects a complete generation with a same-filesystem symlink rename. Existing running readers retain their image. The launcher migration itself remains explicitly offline-only, and source and libraries are not transactionally versioned. Manifests are **unsigned**; they confirm local consistency, not independent provenance/authenticity or power-loss durability.

## Outstanding v1 and retirement blockers

1. Native source operand IDs beyond 16 bits, general source HIR/SSA and serialization with truly general multi-result aggregate values.
2. Direct SSA-to-Machine lowering across arbitrary CFGs and effects, canonical PHI elimination, spilling/general register allocation and robust optimization pipelines.
3. Complete aggregate/FFI ABI classification and returns, ownership/alias/reclamation, full IEEE floating-point semantics and verified DWARF.
4. Cost-modeled SIMD auto-vectorization, unrolling and runtime CPU multiversioning, cross-generation QEMU validation, eventual other-architecture backends.
5. Native self-hosted bootstrap and comprehensive production compatibility, performance and security evidence.

**The mature compiler and legacy production build path are deliberately retained. Kru v1 is not completed by R276.**

## Final clean-extraction release check

The first distributable candidate passed: fresh extraction, complete local
manifest audit (**5,190 regular files**), symlink target audit (**184 links**),
**93 native pin/inventory references**, candidate compiler and CLI native
rebuild with the same generation hashes, and all 1,296 R276 cyclic, 710
retained R275 DAG, and 628 retained straight-line checks. The final archive
was rebuilt after incorporating this evidence and subjected to the same
verification process. These results establish local reproducibility on the
listed x86-64 Linux host, not a cryptographic signature or cross-platform proof.
