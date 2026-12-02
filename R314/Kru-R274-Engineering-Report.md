# Kru R274 — Native SSA32 pair proof and atomic generation publication

**Date:** 2026-11-17  
**Status:** Built and independently regression-tested **incremental development release**; **not Kru v1**.  
**Starting point:** R273 full native working kit + cross-generation cooperative rebuild lock patch.  
**Production implementation:** GNU x86-64 assembly; shell + GNU binutils only for rebuilding. Python is used to run development regression tests and produce archive manifests; no Python, C or LLVM compiler backend is used.

## Executive summary

R273 safely serialized cooperative rebuilders, but its `ssa-wide-native` source compiler could not represent two independent values returned by one call. R274 introduces an **experimental, opt-in native SSA32 proof layer** for straight-line paired-return source programs, while preserving the existing verified direct IR32 emitter and ordinary strict SSA path.

R274 also introduces **generation-based publication**: a self-contained compiler/CLI executable pair is staged and tested before one same-filesystem symbolic-link rename switches `.kru-current` to that generation. **This does not atomically replace the two legacy root executables**, and root migration remains offline-only.

## Architecture

```text
Kru source
   | lexer / parser / source lowering (existing; 16-bit input operand IDs)
   v
checked typed IR32 record stream
   | existing IR32 structural/typed/ABI/definite-assignment verification
   v
R274 native SSA32 pair proof  [ONLY --ssa-pair]
   | distinct 32-bit SSA ID per verified definition
   | typed slot -> value map; use -> definition edges; value provenance
   | paired CALL -> CAPTURE_PAIR relation, two independent output definitions
   | effect-root preservation and backward liveness worklist
   | fail closed for CFG joins, PHIs, ownership/FFI, unsupported forms
   v
existing IR32 Machine/native ELF emitter  [NOT rewritten in R274]
   v
ELF executable
```

### Changes in assembly

* `compiler/machine/wide274_pair_ssa.S` — new bounded `mmap`-allocated value/edge arenas and straight-line SSA proof. Values have real 32-bit native identities; this does **not** imply the front-end accepts >65,535 source operand identifiers.
* `compiler/machine/wide179.S` — routes `--ssa-pair` source programs through the verified IR32 importer and new proof, without changing regular `--ssa-wide` behavior.
* `compiler/machine/wide246_native_ir32.S` — runs the SSA pair proof **after** the existing typed IR32 verifier, before native emission.
* `compiler/native_driver/commands165.S` / `driver75.S` — `kru ssa-pair-native source.kru output.elf` and R274 identification.

In the experimental path, **both fields remain separate SSA definitions**. Uses have typed definition/provenance edges, live values are traced backward from observable roots (returns, effects and possibly trapping operations), and ignored fields never justify removing a potentially effectful call. This is a proof pass; it **does not yet perform general SSA optimization, PHI construction, register allocation or SSA-to-Machine transformation**. The resulting IR32 packet is emitted by the already existing native backend, and regression tests require output identity with its direct mode.

### Examples

```
./.kru-current/kru --version
./.kru-current/kru ssa-pair-native program.kru program.elf
./program.elf
```

For the legacy installed root CLI, `./kru ssa-pair-native ...` works in this development kit, but after future generation-only updates the canonical versioned launcher is `./.kru-current/kru`. The existing `ssa-wide-native` command retains its stricter acceptance contract and continues rejecting paired returns.

## Publication and recovery

```
sh tools/development/rebuild_r274.sh
./.kru-current/kru ssa-pair-native program.kru program.elf
```

The R274 script takes the shared per-tree `flock` (compatible with the 82 previously guarded rebuild entrypoints); rebuilds the native backend and CLI with a **private, temporary backend pin**; executes scalar and paired-return smoke tests; copies both executables into `.kru-releases/<generation>/`; verifies the pair **inside its new generation**, with a matching `backend.sha256` and `RELEASE.SHA256SUMS`; then switches `.kru-current` by a single symlink rename. Existing released binaries are never rewritten by the normal R274 flow.

The default workflow **does not change** the root `./kru`, `./kru-wide180` or the installed root SHA pin. Applications should launch `./.kru-current/kru` for complete-generation selection. The one-time `--migrate-root` transition installs root symlink launchers and stores the previous files under `.kru-before-r274/`; it is **not atomic** and requires exclusive offline control. Historical rebuild scripts refuse to publish after that migration; no old builder is permitted to publish into migrated root launchers. An old generation persists while a new one is published; do not delete generations still in use.

A symlink rename is atomic for readers resolving `.kru-current`, but **does not provide power-failure durability**, filesystem-independent atomicity, or a transactional snapshot of independently mutable source/library files. Executables are paired; shared mutable source files are not versioned by this release. The tree manifest is **unsigned**, so it confirms local consistency rather than publisher authenticity.

Fault injection:

* `KRU_R274_FAIL_BEFORE_POINTER=1 sh tools/development/rebuild_r274.sh` returns 77 and retains the old pointer.
* `KRU_R274_FAIL_AFTER_POINTER=1 sh tools/development/rebuild_r274.sh` returns 78 with a complete new generation selected.
* A contending writer fails with exit 75 without publishing.

## Verification summary

| Suite | Observed result |
| --- | --- |
| New `tests/r274/test_native_pair_ssa.py` | 634 checks passed; new opt-in mode, output comparisons, positive/negative, side-effect and liveness cases |
| New `tests/r274/test_generation_publisher.py` | 34 checks passed; stable old/new generations, writer lock, failure injections, offline migration |
| R273 rebuild rollback + cross-generation locking | passed; 83 locked entrypoints including R274 |
| R242–R271 inherited regression scripts | 35/35 scripts passed across two runs |
| R249 strict SSA parity | 67 groups passed |
| R270 direct IR32 pair | 1,291 checks passed |
| R271 source-level pair | 2,255 checks passed |
| R272 adapter | 605 checks passed |
| R253 malformed IR32 corpus | 3,200 tested, no observed crashes or timeouts |
| 10,000 straight-line assignments | built and executed with expected exit; not a representative workload |

The inherited suite was run in two batches after a long first batch hit the execution limit. Completed tests were counted only after independent passing outcomes; the second batch covered the remaining 13 scripts. No QEMU execution on distinct Intel/AMD generations was performed. No broad performance claim is justified by these correctness checks.

## What remains blocked (v1 readiness)

1. Replace source 16-bit operand IDs with end-to-end 32-bit values, including IR serialization and general source HIR/SSA lowering.
2. Multi-result SSA across general control-flow graphs: per-edge PHIs, dominance, effect ordering, recursion/loops, independent liveness and Machine lowering.
3. General register allocation + spills, all aggregate/FFI return ABIs, ownership/reclamation, fully specified FP semantics, verified DWARF.
4. Correct CPU feature and OS-state-aware dispatch with scalar/SSE/AVX variants, optimization cost models, automatic vectorization/unrolling, and QEMU/cross-generation validation.
5. Native self-hosting/bootstrap plus compatibility/performance proof sufficiently complete to retire the legacy backend.

**Legacy retirement gate intentionally remains blocked.** Do not remove the legacy compiler or describe the new SSA path as full parity until those proofs exist.
