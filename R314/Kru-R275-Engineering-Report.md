# Kru R275 — Native acyclic CFG/PHI proof for paired returns

**Date:** 2026-11-17 / verified 2026-11-18 UTC  
**Status:** Native, rebuildable, regression-tested **development increment**. Not Kru v1.  
**Base:** R274 assembly-native multi-result SSA32 proof and generation publisher.

## Summary

R274 established independent native SSA32 identities, typed dependencies, and backward liveness for straight-line two-result source programs, but rejected all branches. R275 adds an opt-in **acyclic** control-flow SSA proof. The proof constructs PHI values when reaching definitions differ at a join and records every incoming predecessor-edge value independently. It verifies PHI edges again from the predecessor's outgoing state before demand-driven backwards liveness. The existing verified IR32 emitter still generates the executable; this is not SSA-to-Machine code generation or a new register allocator.

No C, LLVM or Python is present in the production compiler, optimizer or emitter. The new pass is GNU x86-64 assembly. Shell and binutils build the compiler; Python scripts are test/report utilities only.

## Implementation

- `compiler/machine/wide275_cfg_ssa.S` — bounded, one-`mmap`-per-function CFG SSA arena, branch predecessor counts, topological traversal, independently numbered scalar definitions, per-vreg PHI IDs, incoming edge records `{predecessor, SSA value}`, an independent type/reachability check for **all** PHIs (including dead ones), and worklist liveness tracing through PHI and instruction definitions. Releases the mapped arena after each function.
- `compiler/machine/wide274_pair_ssa.S` — preserves its existing straight-line algorithm and dispatches branch-bearing, source-proven IR32 packets to the R275 proof after the typed IR32 verifier.
- `compiler/machine/wide179.S` — includes new assembly unit; ordinary direct and legacy SSA modes retain their existing route.
- `compiler/native_driver/driver75.S` — R275 version string.
- `tools/development/rebuild_r275.sh` — retains cooperative writer locking, stages isolated matched CLI/backend pins, validates a real PHI/branch smoke test against direct IR32 output, confirms a cyclic loop rejects, and publishes via a single same-filesystem generation-pointer rename.
- `tools/development/verify_tree.py` — recognizes migrated versioned root launchers, verifies canonical links, release-local SHA-256 of both executables, raw backend SHA pin and the full symlink inventory instead of treating `.kru-current`-based root launchers as mutable regular executables.
- `tests/r275/` — differential, negative, release switching, and retained straight-line suites.

### Model and limits

The source parser still has **16-bit operand IDs**. SSA identities created by the new proof are native 32-bit integers, but this does not enlarge the parser's input ID space. Per-function CFG analysis is bounded to **65,536 records**, at most **262,144 record × vreg map cells**, **16 incoming edges per join**, and at most **1,048,576 allocated PHI edges**. The private allocation has a worst-case calculated mapping below approximately **29 MiB per function**, and is unmapped between functions; physical RSS depends on touched pages and source shape. Larger DAGs may fail closed even if the direct emitter can compile them. The original R274 straight-line path retains its separate scaling behavior.

All cyclic CFGs (loops), unreachable disconnected regions, unsupported ownership/FFI/buffer/syscall operations, an unproved type, or a budget overrun are rejected by `ssa-pair-native` without publishing an executable. Recursive calls between functions can compile if the individual function CFGs are acyclic and the existing ABI verifier accepts them; this is **not** support for CFG loop PHIs or general recursive interprocedural optimization. Calls remain effect roots regardless of how many return values are used. This release does not perform dead-code elimination.

## Verification (all on local x86-64 Linux)

| Check | Outcome |
|---|---|
| R275 acyclic CFG/PHI differential suite | **712 checks passed**; direct IR32 and SSA-produced ELFs byte-identical for accepted inputs |
| Retained R274 straight-line pair suite | **628 checks passed** with obsolete R274 branch/recursion rejection cases removed |
| R271 source pair-return suite | **2,255 checks passed** |
| R270 IR32 pair-return suite | **1,291 checks passed** |
| Inherited R242–R271 test scripts | **35/35 passed** against R275 root launchers (after final SSA changes) |
| R275 versioned publication | **34 checks passed**, including fail-before-pointer, fail-after-pointer, writer locking, profile switch, retained old generation and offline clone migration |
| Cross-generation writer locks | **84 rebuild entrypoints** protected against cooperating concurrent writers |
| Malformed raw IR32 | 3,200 packets in inherited R253 suite; no observed crash or timeout |
| Real PHI and branch at build time | Correct result 16; output equals direct IR32 bytes |
| Loop rejection at build time | Rejected; no partial ELF |

Two older test files intentionally cannot be reused verbatim as R275 acceptance criteria: `tests/r274/test_native_pair_ssa.py` asserts that branching and recursive source are invalid (both deliberately extended in R275); `tests/r273/test_rebuild_transaction.py` assumes the retired R273 root-image/version publishing contract. The new R275 suite and publisher test supersede those assertions; historical files remain in the kit for R273/R274 reproduction.

### Compiler latency (illustrative, not a benchmark of emitted program speed)

15 shuffled warm runs per mode on the supplied Linux container, including CLI process startup, writing a new output ELF each time:

| Sequential if/else joins | Direct IR32 median | Experimental CFG SSA median |
|---|---:|---:|
| 1 | 1.089 ms | 1.074 ms |
| 10 | 0.944 ms | 0.899 ms |
| 50 | 0.827 ms | 1.438 ms |

Small latency differences are within environment noise. The 50-join case shows the expected extra analysis cost. A more extensive 150-join dense-state case exceeded this opt-in proof's current resource constraints and was safely rejected, rather than emitted. The two accepted paths emit identical ELF bytes by design, so no generated-code speedup is claimed.

## Publication integrity

The R275 builder assembles a candidate backend and CLI **without editing the installed source SHA pin**, tests the matched binary pair before and from inside its versioned generation, checks the PHI smoke fixture, and switches `.kru-current` with one atomic same-filesystem symlink rename. Retained generations permit old readers to continue using their own executable pair. Historical root launcher conversion requires offline exclusivity. Source and libraries outside the binary pair are not transactionally versioned; manifests remain **unsigned**, do not provide provenance authentication, and do not guarantee crash/power-loss durability.

The extracted kit's `./kru verify` understands versioned root symlinks. It validates all regular manifest entries, source/native pins, selected generation image/pin, and link inventory. `SHA256SUMS` excludes symlinks (covered by `R275_SYMLINKS.json`).

## Use

```sh
sh tools/development/rebuild_r275.sh
./.kru-current/kru --version
./.kru-current/kru ssa-pair-native input.kru output.elf
./.kru-current/kru verify
python3 tests/r275/test_native_pair_cfg_ssa.py
```

## Still blocking Kru v1 / legacy retirement

1. End-to-end 32-bit source operand IDs, generalized source HIR/SSA graph and serialization.
2. Cyclic SSA (loop PHIs/fixed-point liveness), multi-result general CFG Machine lowering, optimization, effects and alias proofs.
3. General register allocation and spills, all aggregate/FFI ABIs, ownership/reclamation, complete floating-point behavior and verified DWARF.
4. Automatic scalar/SSE/AVX cost-model dispatch, vectorization/unrolling, broader architecture support, cross-generation QEMU validation.
5. Self-hosted native compiler/bootstrap and comprehensive compatibility/performance parity sufficient to remove the mature legacy backend.

**The R274/R273 mature compiler and traditional `wide-native` remain intact. The legacy retirement gate is blocked.**
