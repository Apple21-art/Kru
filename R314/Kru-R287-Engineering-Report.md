# Kru R287 — Native Four-Register SSA and Pure-Definition DCE

**Status:** Experimental native Machine-SSA development kit, built and executed on
x86-64 Linux. **Kru v1 and legacy retirement are NOT complete.**

## Summary

R287 extends the optional bounded `KCFG284!` v2 native assembler emitter. The
actual production compiler and its seven selected-generation executables are
**byte-for-byte unchanged** from the uploaded R286 kit; R287 is a separate native
executable and cannot silently replace the production compiler.

The implementation is in `tools/experimental/r287/src/ssa_machine287.S`,
assembled with GNU `as --64` and `ld`, with **no Python/C/LLVM dependency at
compiler runtime**. Python provides only independent regression oracles.

## Native implementation

1. **Four physical RHS locations per bank:** GPR RCX/RDX/R8/R9 and scalar
   binary64 XMM1/XMM2/XMM3/XMM4. RAX and XMM0 retain the result register role.
   Machine opcode ModRM/REX encodings are emitted for the actual chosen source
   register. No AVX requirement: the f64 path uses baseline x86-64 SSE2.
2. **Exact bounded next-use assignment:** one backward RHS-use pass followed by
   a maximum four-entry search per operation, preferring an empty register or
   one without future uses, then evicting the farthest next use. Values in
   predecessor-specific PHIs and the shared successor remain spill-backed.
   Caches are reset between the true and false basic blocks.
3. **Backward transitive SSA dead-definition elimination:** begin at the
   observable output and the active predecessor's PHI sources, walk the
   typed, validated SSA definitions in reverse order, and omit operations
   whose results are unreachable. The source packet is entirely verified
   BEFORE elimination, including dead instruction opcodes and provenance.
   This transformation applies **only** to the current pure scalar opcodes
   (MOV, integer arithmetic/bitwise, scalar binary64 arithmetic); it is not
   extended to calls, I/O, traps or volatile/ownership effects.
4. **Conservative spill rules retained:** PHI copies, critical-edge blocks,
   successor transfers, value ID width, checked packet layout, non-executable
   ELF stack, and existing one-result local store-elision rules are unchanged.

This is register assignment for immutable scalar RHS values *within the two
bounded predecessor blocks*, **not** general interference graph coloring,
coalescing, spill-slot reuse or call-aware allocation across full functions.

## Executed regression suites

| Suite run directly against R287 | Passed assertions |
|---|---:|
| R284 Machine-SSA/PHI executable reference | 2,256 |
| R285 last-use/store-elision | 1,232 |
| R285 RHS-cache and negative packets | 2,116 |
| R286 independent next-use, mixed-type and random oracle | 1,396 |
| **New** R287 three/four/five-way interference, both banks, randomized + malformed | 1,094 |
| **New** R287 pure SSA dead-definition semantics and invalid dead records | 506 |
| **Total passed** | **8,600** |

The differential tests invoke generated ELF programs and check the exact
observed 64-bit result against independent arithmetic expectations and/or the
R286 reference. Randomized tests, both branches, signed overflow behavior,
raw binary64 values, source-register reuse, and invalid packets are included.
Malformed inputs must exit 64 and emit **no partial ELF**.

The 35 historical R242–R271 compiler scripts were **not rerun** because the
production compiler generation is byte-identical to the uploaded R286 source.
That is preservation evidence, **not** a claim of fresh v1 regression parity.

## Measured output code size

| Two-branch, 256 operations each | R286 ELF | R287 ELF | Reduction |
|---|---:|---:|---:|
| Four-value GPR RHS working set | 12,359 B | 10,021 B | 18.9% |
| Four-value XMM RHS working set | 13,215 B | 10,543 B | 20.2% |
| Five-value GPR RHS working set | 12,653 B | 10,903 B | 13.8% |
| Five-value XMM RHS working set | 13,551 B | 11,551 B | 14.8% |
| Integer dead-middle-chain DCE | 9,961 B | 8,429 B | 15.4% |
| Binary64 dead-middle-chain DCE | 10,479 B | 8,439 B | 19.5% |

The program's ELF includes a 4,096-byte header/text offset and raw initial
value table, so these numbers are **whole executable bytes**, not counts of
only emitted ALU instruction bytes. They do not establish runtime speedups.

In the same local six-fixture benchmark, compilation latencies were
approximately **1.33–1.44 ms per invocation**, including process startup,
packet verification and ELF write. Differences in medians were small and
no statistically significant compilation/runtime acceleration is claimed.
The raw data is in `Kru-R287-Benchmark-Results.json`.

Native `size` reports R286 BSS of **2,221,896 bytes** and R287 BSS of
**2,230,112 bytes**, an increase of **8,216 bytes**, mainly for the
transitive liveness bitmap. Text increases 298 bytes. This is the new
*experimental helper's* storage footprint, not the Kru production compiler's
runtime memory or the generated ELF process's stack usage.

## Integrity and use

```sh
sh tools/experimental/r287/run_regressions.sh
# Or manually generate an executable from a validated KCFG284! v2 packet:
sh tools/experimental/r287/rebuild.sh
./tools/experimental/r287/kru-ssa-machine-r287 < input.kcfg > output.elf
```

The checked compiler source, native executable and test oracles are included
in the full kit. `SHA256SUMS` is a **local integrity manifest, not a signed
provenance attestation**. Existing native pins and selected releases are
preserved and verified. The `KCFG284!` packet specification is in
`compiler/machine/WIDE284.md`.

## Non-negotiable v1 blockers

1. **True full-language source -> HIR/SSA -> Machine IR:** replace the
   externally constructed, two-branch test packet with directly generated
   Machine basic blocks across arbitrary CFGs, loops, calls, aggregates,
   multi-result returns, effects and PHIs.
2. **General live ranges and physical allocation:** class-specific
   interference, coalescing, callee/caller-save modeling, fixed register
   constraints, spills/reloads and stack alignment; correct cycle-safe PHI
   placement on split edges.
3. **Semantics and ABI:** aggregate/FFI calling and return classifications,
   alignment, all integer/floating widths, mixed 64-bit/FP semantics,
   ownership reclamation and effects, unwind/stack restoration.
4. **Tooling and portability:** complete DWARF, diagnostics, CPU feature
   detection with safe x86-64 baseline fallbacks and measured multiversioning,
   auto-vectorization and loop transformations with code-size tradeoffs,
   cross-generation emulation, native self-hosting and bootstrap stability.
5. **Retirement gate:** differential tests against mature `kru build` with
   expected-result oracles, broad malformed-input fuzzing, determinism,
   ABI/ownership/debug tests, performance and memory measurements, clean
   self-hosted bootstrap, and parity before deleting the legacy path.

**Do not mark Kru v1 complete or remove the mature IR32 compiler yet.**
