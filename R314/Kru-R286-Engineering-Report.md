# Kru R286 — Native SSA next-use operand allocation

**Status:** implemented and execution-tested as an opt-in experimental x86-64
Machine-SSA emitter. The installed R284 compiler and all seven selected native
release executables are **byte-for-byte preserved** from the supplied R285
archive. This is not a completed production SSA-to-Machine compiler or general
register allocator, and the legacy retirement gate remains blocked.

## Implementation in actual native assembly

`tools/experimental/r286/src/ssa_machine286.S` adds a compact, bounded
next-use-based physical operand allocator to the existing `KCFG284!` v2
machine-code path. The assembly tool is rebuilt with `as` and `ld`, with no
C, LLVM, Python, garbage collector, or VM dependency at compiler runtime.

* Integer results use RAX. The allocator assigns each verified immutable
  integer RHS value to either RCX or RDX; FP results use XMM0 with XMM1/XMM2
  as independently allocated RHS operand registers (baseline SSE2).
* Each predecessor block has independent register state; no allocation claim
  crosses a PHI edge or call boundary. PHI sources and successor-observed
  results remain in stable typed spill slots.
* A reverse linear scan of up to 256 typed scalar records computes the next
  RHS use per value, then each cache hit/miss and farthest-next-use eviction
  decision is O(1). No quadratic scanning in the emission hot path.
* Next-use **instruction positions** use 16 bits (0=never, max=256),
  reducing metadata by 16,904 bytes versus the first 32-bit-position draft.
  Full 32-bit SSA identity fields are unchanged.
* The x86-64 ModRM operand encoding is selected for RCX/RDX or XMM1/XMM2
  for integer add/sub/xor/and/or/multiply and scalar f64 arithmetic.
  Branches, critical-edge PHI transfers, verifier rules and nonexecutable
  stack flags are retained from R284/R285.

## Executed test suites

| Suite | Passed assertions |
|---|---:|
| R284 native Machine-SSA execution against R286 | 2,256 |
| R285 liveness and store-elision regression against R286 | 1,232 |
| R285 RHS cache and malformed packet regression against R286 | 2,116 |
| R286 independent next-use allocator oracle and mutation checks | 1,396 |
| **Total directly rerun** | **7,000** |

R286 tests execute the emitted ELF and compare exact 64-bit results to a
separate arithmetic interpreter (and the R285 compiler). Coverage includes
integer/FP operations, both branch choices, mixed GPR/XMM instructions,
cache resets, alternating 2/3/4 RHS values, long reuse distances,
32-bit SSA IDs, large 256-operation blocks and malformed inputs.

The original 35 historical production compiler scripts are inherited
unchanged and **were not rerun** for this opt-in experimental addition.
The selected native binaries are SHA-256 verified against the original
R285 package instead.

## Measured size and memory

| 256 operations per predecessor | R285 ELF | R286 ELF | Saving |
|---|---:|---:|---:|
| Alternating integer RHS | 13,519 B | 9,977 B | 3,542 B (26.2%) |
| Alternating f64 RHS | 14,543 B | 10,495 B | 4,048 B (27.8%) |
| Three-way integer RHS | 13,519 B | 11,755 B | 1,764 B (13.0%) |

In the first two fixtures, RHS stack loads fall from **510 to 4 across both
compiled predecessor blocks**. The improved count is measured directly in
emitted machine-code load encodings. This does not include the full function's
other stack traffic, startup, or runtime costs.

Static BSS for this separate experimental native executable increases from
2,204,984 to 2,221,896 bytes (**+16,912 bytes**), because the
bounded next-use tables are additional storage. The test ELF frame sizes are
not reduced; SSA locations are still spill-backed where observable.

The CLI compilation medians (48 subprocess executions per fixture after six
warmups, including startup and serialization) range from approximately
**1.29 to 1.38 ms** for these samples. Differences between R285 and R286
are small and noisy; **no generated-program runtime speedup is claimed**.
See `Kru-R286-Benchmark-Results.json` for per-fixture measurements.

## Reproduce from the kit root

```sh
sh tools/experimental/r286/run_regressions.sh
python3 tools/experimental/r286/benchmark_dual_rhs.py
```

The regression runner rebuilds the new native executable and checks the
existing R284/R285 execution baselines plus R286, then validates all root
archive manifest hashes, selected native pins and symlink inventory.

## Remaining architectural blockers

This tool only accepts the bounded `KCFG284!` machine packet. It cannot yet
lower arbitrary Kru source functions or general Machine CFGs, allocate all
GPR/XMM values across blocks, coalesce live ranges, perform ABI-aware spilling
around calls, or replace the IR32 production emitter. The remaining v1 gates
also include complete aggregate/FFI ABI semantics, ownership reclamation,
DWARF, vectorization, portability/CPU multiversioning and self-hosting.
Retain the mature compiler until verified parity exists.
