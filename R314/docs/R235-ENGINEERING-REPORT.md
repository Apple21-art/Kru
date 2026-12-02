# Kru R235 — Native cost-model and compatibility qualification

**Date:** 2026-11-16  
**Input:** Kru R234 Native Working Kit (original archive preserved as base; native source edited)  
**Output:** Assembly-native Linux x86-64 compiler, pinned CLI, tests, replayable benchmarks, and SHA-256 inventory  
**Status:** Verified *incremental compiler upgrade*. **Not a complete Kru 1.0.**

## Executive summary

R235 implements two narrowly proven native compiler profitability decisions and
broadens reproducible qualification across SSA, ABI, ownership, register
allocation and target ISA. It does not introduce LLVM/C/Python into the
production compiler, alter the typed Machine wire protocol or increase the
runtime ISA beyond baseline x86-64 (SSE2). Host GNU assembler/linker, shell,
and Python are development/test tools only.

The R235 default is still conservative: transformations that are not safely
recognized remain on verified scalar codegen; `--scalar-loops` is the
optimization differential oracle; `--aggressive-loops` preserves throughput-
first scalar cloning rather than the frame-sensitive budget.

## 1. Native optimization changes

### A. Excluding SIMD prefixes that can never execute

R234 emits a guarded SSE2 prefix for recognized byte-buffer fill, copy and sum
loops, even when a loop bound is provably 0..31. Its own runtime gate requires
at least **32** remaining iterations and a nonnegative start, so that prefix
is unreachable for such a constant bound. R235 records unique signed `i32`
Machine `CONST` definitions and skips this useless code when the bound has
**one** definition with a literal in the inclusive interval [0,31]. All
other cases, including formals, multiple definitions, dynamic bounds, CFG/PHI
joins and bounds of at least 32, retain the original vector path.

This does not elide the buffer loop or any side effects. It **only declines an
optional fast path** and leaves its checked scalar loop intact. The existing
SSA verification, loop independence/alias checks, fault and partial-effect
ordering, and 64-accepted-vector-candidate cap remain in force.

To avoid degrading compilation of small functions, fewer than eight backedges
use a bounded direct record scan per proven candidate. Large multi-loop
functions lazily build a single dense 65,536-byte tri-state definition table and
reuse it across candidates (O(records + 65,536) initialization rather than
O(records × candidates) repeated scans). This table is virtual `.bss` storage,
not an allocation or dependency of the generated ELF.

### B. Spill-frame-informed scalar unrolling

R234's actual-byte bounds (256 bytes per clone, up to 32 accepted clones per
function) and safe rejection/continue behavior are retained. R235 changes the
balanced **total duplicated-byte budget**, based on the already finalized
physical frame allocation:

| Frame spill slots | Total clone byte budget |
|---|---:|
| 0–15 | 3072 |
| 16–63 | 1536 |
| 64 or more | 768 |

This is a heuristic based on the *whole function's spill-frame demand*, not a
true per-loop register-pressure cost model, virtual register interference
proof, or CPU-specific performance oracle. It reduces i-cache/code-size growth
in functions that already have substantial register pressure. Higher speed is
**not** guaranteed. `--aggressive-loops` bypasses this frame budget. Independent
`--no-unroll`, `--no-vector` and `--scalar-loops` flags are preserved.

## 2. Paired release benchmarks

CPU: AMD EPYC 9V74 virtual CPU. Each sample spawns a native process; wall time
**includes process creation, exit and harness overhead**. One allowed CPU is
selected for affinity; each pair alternates its measurement order. Benchmarks
used 40 measured runs and 5 warmups per program. Compiler wall-time medians
were collected from 20 measured paired invocations after 5 warmups. Results
vary at this millisecond scale, and **must not be read as durable speedups**.

| Workload | R234 generated ELF | R235 generated ELF | R234 runtime median | R235 runtime median |
|---|---:|---:|---:|---:|
| 16-iteration constant fill + sum | 1,263 B | **891 B (−29.5%)** | 1.918 ms | 1.883 ms |
| 64-iteration constant fill + sum | 1,263 B | 1,263 B | 1.811 ms | 1.790 ms |
| Dynamic byte fill + sum | 1,321 B | 1,321 B | 1.868 ms | 1.861 ms |
| 24 arithmetic loops with held-live values | 9,070 B | **7,460 B (−17.8%)** | 1.908 ms | 1.930 ms |

These show **code-size improvements, not a proven runtime win**. For the
high-pressure fixture, counting the `shl $0x4` arithmetic-body witness in
native disassembly yields 43 for R234 versus 33 for R235. The two 64/dynamic
buffer workloads preserve their generated ELF byte-for-byte. `--scalar-loops`
and the included unchanged R234 reference also matched outputs and exit codes
on the new test inputs. Full paired samples, code generators, and compilation
measurements are in `benchmarks/r235/results.json` and `measure.py`.

## 3. Compiler footprint

| Metric | R234 | R235 |
|---|---:|---:|
| Native backend file | 94,928 B | 94,928 B |
| Native CLI file | 44,288 B | 44,384 B |
| Combined executable files | 139,216 B | 139,312 B |
| Backend `.text` bytes | 85,364 | 85,767 |
| Backend `.bss` virtual reservation | 20,884,960 B | 20,950,512 B |
| Peak RSS, sampled 16-iteration compilation | 768 KiB | 768 KiB |
| Peak RSS, sampled 24-loop pressure compilation | 2,304 KiB | 2,304 KiB |

`.bss` is a virtual zero-initialized reservation, not resident RAM. These RSS
measurements are **samples**, not a worst-case upper bound for all input sizes.

## 4. Verification and reproducibility

Rebuild (with GNU `as`/`ld`) and rerun the standard release suite:

```sh
sh tools/development/rebuild_r235_native.sh
# Extended suite, significantly more time-intensive:
R235_DEEP=1 sh tools/development/rebuild_r235_native.sh
sha256sum -c SHA256SUMS
python3 tools/development/verify_tree.py
```

The final release inventory has **4,814 SHA-256 entries** and passes the
local tree/pin verifier (94 additional native pin/inventory references). The
manifest is **not signed**; validate its archive digest through a trusted
channel if supply-chain authentication is required.

The following gates completed successfully in this development environment:

- Baseline x86-64 ISA checks of both compiled native tools, no new AVX use;
  regenerated public native driver pin matched the rebuilt backend.
- Native vector, scalar unroll and branch tests inherited from R230.
- R231 deterministic suite: 72 generated programs, **864 paired executions**.
- R232 mixed optimizer: **579 paired executions** (version-aware cost witness).
- R233 capacity: **454 differential executions**; literal SIMD: **164**.
- R234 code budget: **120** generated executions; optimization modes:
  **1,320** generated executions over 264 inputs.
- R235 new cost test: **44 input vectors** across R234 reference, balanced,
  scalar and aggressive paths as applicable, including boundaries
  0, 1, 31, 32, 33 and 255, mutable CFG-bound joins, replayed typed Machine
  packets, pin identity, and high-spill cloned-body shrinkage.
- Native SSA scaling verified up to **1,800** source values.
- R205 mixed SysV integer/XMM/stack/f64 and DWARF formal verification:
  **64 checks**.
- R217 native owned parameters, lifetime cleanup and invalid-move rejection:
  **272 checks**.
- R220 Linux console and typed IR gate: **52 checks**.
- **Independently completed long-running R220 allocator differential:**
  **480 checks and 96 generated ELF comparisons**, with the documented
  `KRU_R222_STACK_PROBES=1 KRU_R229_COMPARE_LEGACY=1` compatibility settings.
  A strict, unconfigured byte comparison against R219 differs because the
  newer compiler has changed its default codegen; that is not an allocator
  execution failure.
- **Independently completed R228 deep oracles:** 2,500 raw Machine CFG
  programs, 2,800 ownership/view executions and 768 generated CFG-lowering
  results, with rejection gates.

The inherited R232/R233 version-aware tests were extended to recognize R235's
balanced clone policy rather than expecting the older unlimited one. No
semantic assertions were relaxed.

### CPU generation qualification

`tests/r235_cpu_matrix.py` adds a repeatable QEMU user-mode test across
`qemu64`, `Nehalem`, `SandyBridge`, `Haswell` and `EPYC` profiles for buffer,
integer and f64 programs, comparing output, exit status and stderr to native
execution. **QEMU is not installed on this host. The QEMU matrix was SKIPPED,
not passed.** The ISA disassembly and native baseline tests did pass. Actual
cross-generation emulation/execution and ARM64/Windows/macOS backends are not
established by R235.

## 5. Changes and non-goals

Native production code changes:
`compiler/machine/wide230_vector.S`, `compiler/machine/wide230_unroll.S`.
Backend remains entirely assembly-native. CLI version/help and native hashes
were rebuilt through `compiler/native_driver/{commands165.S,driver75.S}` and
`compiler/machine/wide180.sha256`; no protocol changes or runtime dependencies.
The package includes `tests/r235/r234-reference` for independent output
comparisons, `tests/r235_cost_model.py`, optional QEMU matrix, paired
measurements and the complete inherited working kit.

**Not completed:** a general SSA-based SLP/vector-loop transformation engine,
source-wide HIR/SSA lowering for all aggregates and calls, calibrated
spill-weighted unroll profitability, guaranteed ownership and borrow proof
for the entire language, full mixed-aggregate/FFI ABI and link compatibility,
comprehensive cross-generation QEMU tests, ARM codegen, or production 1.0
hardening. These require new backend and language subsystems beyond these
bounded native cost fixes. No claim is made to have finished them.

### Suggested next architecture milestone

Move cost selection into verified SSA before machine lowering: construct a
normalized loop and alias graph, obtain verified def/use and dominance
relations, estimate dynamic trip counts (with a guarded fallback), quantify
new live ranges and spills under the actual allocator, score SIMD/unroll/LICM
alternatives for each target, then commit and reverify Machine IR. In parallel,
finish PHI lowering across all legal control flow and systematic ABI/ownership
coercion tests. This is a multi-release effort, not a completed feature here.
