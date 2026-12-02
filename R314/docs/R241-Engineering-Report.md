# Kru R241 — Demand-Committed Native SSA Graph Arenas

**Base:** Kru R240 native Linux x86-64 freestanding assembly compiler.  
**Date:** November 16, 2026.  
**Status:** Implemented, rebuilt, and independently tested incremental release. **Not** a complete dynamic-IR redesign or Kru 1.0.

## Architecture and implementation

The R223–R240 SSA builder allocated its graph from separate large, fixed-size anonymous `mmap` regions. In R241, the native assembly implementation in `compiler/machine/wide223_ssa.S` instead:

- reserves a contiguous virtual range for SSA nodes and a second range for edges using Linux `mmap` with `PROT_NONE` and `MAP_NORESERVE`;
- makes 64 KiB segments writable with `mprotect` as new nodes and edges are appended;
- retains deterministic integer SSA IDs and stable base pointers for existing graph consumers, including PHI/dominance proof, serialization, and SSA-CFG lowering;
- retains the independent preexisting memo and dominator workspace mapping (budgeted conservatively as its whole reserved size);
- checks a developer-configured upper bound before making each new graph segment writable, producing an explicit diagnostic on exhaustion;
- exposes `nodes`, `edges`, `committed-node-bytes`, `committed-edge-bytes`, and `budget-bytes` via the opt-in native `--resource-report` flag.

**Important memory terminology:** `committed-node-bytes` and `committed-edge-bytes` count pages that have been made writable by the allocator, rounded to the configured segment size. They do **not** measure resident set size, physical backing, total compiler memory, or pages necessarily resident in RAM. This is also **not** a linked-list node/edge allocator and **not** an unbounded IR; addresses remain contiguous and capacity-limited.

The default `KRU_SSA_BUDGET_KIB` is **16,384 KiB**. The supported rebuild range is **2,048 to 65,536 KiB**, and out-of-range settings are rejected by the build script and assembly configuration. Budgets cover the reserved memo/dominator workspace and the capacity made writable for nodes and edges, not the complete process footprint. The R240 linked source-snapshot blocks and compiler's other resource profiles remain unchanged.

## Rebuild and use

```sh
sh tools/development/rebuild_r241.sh --functions 512 --input-mib 4 --output-mib 8 --string-bytes 32768 --locals 4096 --ssa-kib 16384
./kru version
./kru-wide180 source.kru program.elf --resource-report
python3 tests/r241_ssa_arena.py
```

For a larger SSA budget, use `--ssa-kib 32768`. This value affects the assembly compiler profile, not every generated program's memory footprint. The report is opt-in and writes to stderr.

Example 5,300-assignment stress result, from the included benchmark fixture:

```text
kru ssa arena: nodes=15905 edges=15903 committed-node-bytes=393216 committed-edge-bytes=196608 budget-bytes=16777216
```

**Both the compiled native compiler and the native public CLI are runnable without GCC, Clang, Python, or LLVM.** GNU assembler/linker are used to rebuild the compiler, and Python is used for testing/packaging.

## Verification performed

- **New R241 allocation tests:** 200, 1,500, 4,000, and 5,300 assignments; exact 64 KiB round-up of node/edge segments; executable exit codes; byte-for-byte ELF parity with the pinned R240 reference; SSA export and SSA-CFG source parity.
- **Strict budget tests:** a separate 2 MiB-profile compiler accepted smaller graphs and rejected 4,000- and 5,300-assignment graphs. Failed builds did not publish an executable. Invalid SSA budget values rejected during assembly.
- **Inherited resource and capacity tests:** R240 source-block boundaries/forced fallback; R239 resource profiles, large strings and locals; R238 configured function counts including 4,001 definitions.
- **SSA and CFG:** R223 graph suite emitted `166 checks passed` in the historical standalone execution; independently verified 2,500 R228 raw CFG Machine cases, 2,800 owned-buffer/view cases, and 768 generated CFG-lowering comparisons.
- **ABI/ownership:** 64 R205 SysV floating-point ABI and DWARF checks; 272 R217 owned-parameter ABI/cleanup checks.
- **SIMD:** R236 byte masks (7,892), R236 two-node chains (7,728), R237 three-node chains (25,557), R237 dual-buffer operations (2,652). Total **43,829 optimized-versus-scalar checks** passed. Source-versus-SSA-Machine replay preserves observables but not all vectorization opportunities (inherited R237 limitation).
- **Native baseline:** x86-64 ISA scan passed for both compiler and CLI; CLI reports R241, and a fresh rebuild and smoke test succeeded.

A prior combined historical test command exceeded the execution window and **is not counted as a completed suite**. Individual completed tests and their captured logs are in `evidence/r241/`. Nothing here establishes ARM64/QEMU runtime compatibility.

## Footprint and paired compile-time samples

| Synthetic source | R240 median compile+launch | R241 median compile+launch | R240 sampled peak RSS | R241 sampled peak RSS |
|---|---:|---:|---:|---:|
| Tiny return | 0.684 ms | 0.569 ms | 384 KiB | 384 KiB |
| 200 assignments | 0.849 ms | 0.880 ms | 512 KiB | 512 KiB |
| 1,500 assignments | 2.717 ms | 2.949 ms | 1,280 KiB | 1,280 KiB |
| 5,300 assignments | 8.938 ms | 8.689 ms | 3,456 KiB | 3,456 KiB |

15 measured compile-and-launch samples per configuration after three warmups; the sampled peak RSS was obtained from one `/usr/bin/time -f %M` execution per fixture. These are small tests with timing noise. **No meaningful compile-time or RSS gain is established.** The main value of R241 is bounded SSA allocation, capacity reporting, and stable graph addresses without making the entire node/edge virtual workspace writable up front.

Compiler native executable: **103,120 bytes**. CLI native executable: **44,424 bytes**. The linked-source inline scratch area continues to account for much of the R240-vs-R239 binary-size difference.

## What remains on the Kru 1.0 checklist

This is **not** a wide-index IR redesign. The Machine IR still uses 16-bit identifiers and retains its 16,383-record-per-function limit, and the SSA graph still has R223's `131072`-node and `524288`-edge bounds plus fixed-size auxiliary maps. The source language does not have the proposed `auto` resource directive. There is no unified fully dynamic HIR/SSA representation, general typed SLP vectorization, FMV/CPUID dispatch, FMA contraction semantics, non-temporal store policy, full register graph coloring, complete libm/aggregate FFI/escape analysis, completed standard libraries/crypto, ARM64/GPU backend, Kru self-hosting, or 186-generation fixed-point bootstrap proof.

The most valuable next dependency is a **versioned wide Machine IR format and deterministic reader/writer** with compatibility for existing packet fixtures, then migrating all consumers to dynamic handle-based node/edge/symbol arenas. That is a large, cross-cutting ABI and verifier change; it is not achieved by simply increasing `.bss` reservations or `mprotect` segments.

**Hardware caution:** even with `MAP_NORESERVE`, Linux may refuse page backing or kill a process when physical resources are exhausted. Strict budget mode is an intentional software ceiling, not a hard guarantee against host memory pressure, unless combined with OS-level memory controls.
