# Kru R244 — Collision-Free Native SSA-CFG and Balanced Large-Function Lowering

**Date:** November 16, 2026  
**Base:** R243 freestanding native compiler working kit  
**Platform tested:** Linux x86-64, AMD EPYC 9V74 virtual CPU  
**Status:** verified incremental correctness and capability upgrade. **Not full 32-bit internal IR or Kru 1.0.**

## Executive result

R244 fixes a real SSA memo-key aliasing defect that made explicit SSA-CFG compilation of valid large branches/loops fail at the old 16,384-record boundary. It now compiles and executes control-flow functions with more than 30,000 Machine records through the actual SSA-CFG native lowering, as well as modules with two large control-flow helpers and over 60,000 total legacy records. Existing optimized byte loops and other runtime paths continue to pass their regression gates.

The normal default builder retains the faster legacy CFG route when a program contains more than 16,383 records and branch operations. This is now a **measured compilation-cost policy**, not the former SSA correctness restriction. Developers can explicitly request the wider SSA-CFG compiler by using `--ssa-cfg` or `kru ssa-cfg-build`.

## Root-cause analysis

The R243 SSA memoization code packed a local record position, 16-bit virtual register, and internal namespace flags into one 32-bit key. The exit-definition namespace occupied **bit 30**. But shifting a local record index left by 16 also sets bit 30 beginning at local record **16,384**. Entry queries could therefore alias unrelated exit-definition queries. In a 16,513-record branch program, the graph interpreted a definition from record **16,507** as available at record **16,506**. The independent dominance validator rejected the future use, preventing miscompilation but also rejecting a valid program.

I reproduced that exact failure with the unmodified pinned R243 binary. I traced it through the dominance verifier into the SSA reaching-definition memo, confirmed the record/bit overlap, replaced the keys and tested all the relevant paths.

### Wide key layout without increasing table memory

Each existing memo entry remains **12 bytes**, with an `u64` key and `u32` SSA node ID instead of the previous three `u32` fields. This preserves the **131,072-entry / 1,572,864-byte** hash table.

| Key bits | Meaning |
|---|---|
| 0–16 | 17-bit tracked value, including memory token 65,536 |
| 17–31 | 15-bit function-local record index |
| 32 | entry-versus-exit namespace |
| 33–63 | 31-bit function epoch |

`r223_lookup` and `r229_find_exit` both construct, hash and compare the full key. Stale entries from another function epoch are reusable; same-epoch hash collisions probe to the next slot. No source register is silently conflated with the synthetic memory token. The 31-bit epoch capacity is larger than any presently supported module's function count.

Changed production files: `compiler/machine/wide223_ssa.S`, `wide229_ssa_blocks.S`, `wide228_ssa_cfg.S`, `wide179.S`. The compiler is still **freestanding GNU x86-64 assembly**. Python is used only in development tests and benchmarks.

## Native execution and verification

The new `tests/r244/test_wide_cfg.py` passed **43 independent test groups**:

- The pinned R243 release fails the original large-CFG `--ssa-cfg` case, while R244 successfully compiles, executes and round-trips it through typed Machine IR.
- 21 cases across the old boundary and up to 10,000 assignments, including branches, loops and nested branches, are compared with explicit SSA-CFG, standard native and legacy codegen. Selected cases also check SSA-Machine export and replay.
- 18 more deterministically randomized large control-flow programs pass optimized-versus-legacy execution checks.
- Two independent live helpers, together with `main`, produce **more than 60,000 total Machine records**. The native compiler and IR32 importer execute the checked result.
- Public `kru ssa-cfg-build`, debug compilation, and clean over-capacity failures are covered.

Other inherited checks passed in the final development build:

| Test | Verified outcome |
|---|---|
| R243 widened native tests | 19 groups |
| R242 IR32 import/export | Passed; 221 malformed packets rejected, 8 valid mutations accepted |
| R236/R237 SIMD | **43,829** optimized/scalar differential executions |
| Machine CFG oracle | **2,500** matched programs |
| Buffer/ownership oracle | **2,800** matched executions |
| Generated SSA/CFG lowering | 768 independent generated results plus inherited gates |
| Native SysV `f64` ABI and debug locations | 64 checks |
| Owned-parameter ABI/lifetime | 272 checks |
| Function-capacity/resource profiles | Passed inherited R238/R239 tests |
| SSA memory budget | 2 MiB strict-budget profile passed |
| R244 allocator parity | 16 byte-exact comparisons with R243 and 16 runtime comparisons with R219 |

**Historical test qualification:** `tests/r236_allocator_compat.py` requires exact debug ELF identity with R235; it fails on the untouched R243 build as well as R244. The R244-specific comparator uses the immediate R243 reference (and checks observable runtime results against the R219 reference) and passes. The old unmodified test is *not* reported as passing.

Passing differential tests is not a formal proof of all possible Kru programs.

## Compilation-time measurements

Forty interleaved measured compiler launches after five warmups per configuration, with the benchmark process pinned to the first available virtual CPU on this Linux host. Times include process launch, compile, ELF emission and output writes. This is **compile time only**; generated program runtime speed versus GCC/Clang was not measured in this R244 pass. Full samples are in `benchmarks/r244/results.json`.

| Program | R243 default | R244 balanced default | R244 explicit SSA-CFG |
|---|---:|---:|---:|
| Tiny, 25-byte source | 0.366 ms | 0.374 ms | 0.347 ms |
| 6,000-assignment branch | 7.144 ms | 6.648 ms | 11.789 ms |
| 8,000-assignment loop | 9.216 ms | 8.933 ms | 14.938 ms |
| Two live CFG helpers, >60K records | 22.284 ms | 22.588 ms | 35.741 ms |

The explicit SSA-CFG path is slower on these synthetic large-code workloads. It emits a slightly smaller native ELF on the one-helper branch/loop cases (for example **78,282 vs. 78,396 bytes** for the 6,000-assignment branch), but those savings do not justify a 1.5–1.6× compilation-time cost for the default mode. R244 therefore retains R243's inexpensive fallback for large CFGs in ordinary `kru build`. Default medians are close enough that a universal compilation-speed improvement is *not* claimed.

The native compiler executable is **103,120 bytes** on disk; the public CLI is **44,520 bytes**. The SSA memo table has exactly the same reserved byte count as before. This does not guarantee identical peak RSS on all workloads.

## Rebuild and use

```sh
sh tools/development/rebuild_r244.sh --functions 512 --ssa-kib 16384
python3 tests/r244/test_wide_cfg.py
python3 tests/r244/test_allocator_parity.py
./kru build program.kru normal.elf
./kru ssa-cfg-build program.kru wide-ssa.elf
./kru emit-ir32 program.kru program.krir32
./kru wide-build program.krir32 replay.elf
```

## What remains: R244 is not a completed 1.0

The underlying **32,767 Machine-records-per-function** limit, **65,535 total records in a legacy packet**, and **16-bit wire virtual-register IDs** remain real. The IR32 transport is able to *represent* wider fields but still narrows to legacy backend limits. This release does not implement a fully dynamic 32-bit Machine IR verifier, register allocator or ELF encoder. It also does not complete typed SSA SLP vectorization, function multiversioning, aggregate/FFI ABI, full IEEE/libm, borrow/escape analysis, the standard libraries, ARM64/GPU, or a Kru self-hosting fixed point.

A genuine arbitrary-size implementation requires replacing the internal 12-byte legacy Machine-record representation, widening all consumers simultaneously (CFG edges, PHI copies, allocator, relocations, debug), and moving remaining fixed-capacity scratch into budgeted arenas. Simply changing the 32,767 or 65,535 constants would be unsafe.

R244 establishes a correct **non-colliding SSA identifier namespace through the existing wide-CFG range** and stronger regression coverage, without imposing a new memory burden on tiny programs.
