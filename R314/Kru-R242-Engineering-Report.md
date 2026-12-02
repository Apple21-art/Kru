# Kru R242 — Versioned Wide Machine IR and Mapped Frontend Arenas

**Release:** R242, 2026-11-16  
**Parent:** Kru R241 native compiler kit  
**Target:** Linux x86-64, native freestanding GNU assembly compiler and pinned native CLI  
**Status:** Verified incremental foundation. **Not** a general wide-ID lowering implementation, unlimited compiler, or Kru 1.0.

## Executive summary

R242 introduces a native, checked, versioned 32-bit Machine IR **transport** (`KRMIR242`); migrates source function signature, argument, and temporary Machine record storage from fixed `.bss` arrays to independent Linux virtual memory mappings; commits temporary record storage in 64 KiB increments; and improves diagnostics for the still-present 16,383-record-per-function ceiling. Existing source compilation and native program behavior were preserved on tested cases. The IR32 importer rejects fields that cannot be represented by the legacy verifier/code generator rather than truncating them.

The exact wire contract and all limitations are in [`compiler/machine/WIDE242.md`](compiler/machine/WIDE242.md).

## Implemented changes

### 1. Machine IR32 export/import

- New exact 8-byte magic `KRMIR242`, followed by `u32` function and record counts, then `F` 16-byte directory entries and `N` 20-byte machine records.
- Native typed trailer magic `KRMTYP42` carries return/argument and virtual-register type information. Existing `KRMSTR87` string data can be retained.
- The native importer validates header and trailer lengths, continuity of function record ranges, reserved fields, each function's argument count, and representability before constructing an equivalent legacy typed IR packet. Existing typed/CFG verifiers still run on that packet.
- `kru emit-ir32` exports a source program to a versioned Machine packet; `kru wide-build` compiles the packet. The native `kru-wide180 --emit-ir32` path supports direct export and canonical re-export.
- R242 deliberately fails closed when it cannot lower a wide field (e.g. IDs beyond legacy 16-bit encodings, oversized legacy record counts). It never claims that the entire internal backend supports the wire's 32-bit range.

Example:

```sh
./kru emit-ir32 program.kru program.krir32
./kru wide-build program.krir32 program.elf
./program.elf
```

### 2. Native staging arenas

`compiler/machine/wide242_arenas.S` uses Linux syscalls directly, without libc. The source compiler allocates function signature entries and parameter metadata in separate anonymous read/write mappings sized by the chosen function-capacity profile; their pages are backed as touched. The source record staging range is reserved with `PROT_NONE`, then protected read/write in **64 KiB** increments via `mprotect` when the source emitter needs more records. The reservations do not enlarge generated Kru executables.

The resource report now includes committed staging record bytes and virtual reservations for function/argument metadata. **These are not process RSS measurements.** For the covered examples, the small source committed 65,536 bytes of record capacity and the 5,300-assignment source committed 196,608 bytes.

The source record staging reserve still has a fixed upper bound, and many downstream data structures remain static or 16-bit. This is not yet the fully linked unbounded block system described in the Kru 1.0 checklist.

### 3. Error and safety handling

When the source emitter exceeds the inherited **16,383 Machine records per function** ceiling, it identifies the offending function and reports the numeric limit. The failed compile does not publish an ELF. This is intentionally more honest than allowing overflow or silently emitting malformed code.

## Verification

The R242 regression suite is at `tests/r242/test_ir32_arenas.py`. It independently compares directly compiled R242 executables to the bundled R241 reference compiler and compares R242 IR32 packet replay to equivalent R241 legacy Machine IR replay. Inputs include:

- Small 17-exit-code program
- Control-flow branch
- String literal and console output
- 5,300 assignment statements in a single function
- 501 total function definitions and calls

All five compiled, executed with expected observable behavior, and passed **byte-for-byte executable parity** for their respective like-for-like paths; exported packets survived byte-exact canonical re-export. The test suite also deliberately attempted an over-capacity function and verified an informative failure with no partial executable. Public `kru emit-ir32` and `kru wide-build` were exercised through the pinned driver.

**Malformed packet campaign:** 229 altered packets were tested; 221 were rejected without compiler crashes or publishing executable output, while 8 randomized mutations remained valid according to the importer. The deliberately invalid structural cases were rejected.

Independently completed inherited suites:

| Suite | Result |
|---|---:|
| R236/R237 single, two-stage, three-stage, and dual-source byte SIMD differential cases | 43,829 pass |
| Raw Machine CFG oracle | 2,500 pass |
| Memory, owned views and overlap oracle | 2,800 pass |
| Generated CFG-lowering cases | 768 pass |
| SysV floating ABI and debug-location checks | 64 pass |
| Owned-parameter checks | 272 pass |
| R238 function capacity, R239 resource budgets, R240 source block arena, R241 SSA arena | Passed independently |
| Legacy-to-IR32 typed export/import and over-capacity safety | Passed |

This is broad regression evidence, **not** a formal correctness proof. QEMU cross-generation validation remains unverified in this environment. The older SSA replay optimizer-versus-source parity limitation persists: source-level optimized code need not be byte-identical to code emitted from canonical legacy IR replay.

## Build-time measurements

A saved, reproducible interleaved comparison is included in `benchmarks/r242/measure.py` and `benchmarks/r242/results.json`. Each variant received 4 warmups and 40 measured samples. Values include launching the native compiler and writing/closing its output ELF; they **exclude running** the compiled program.

| Source workload | R241 median | R242 median | Sample peak RSS R241/R242 | Generated ELF |
|---|---:|---:|---:|---:|
| Tiny source | 0.7054 ms | 0.6385 ms | 384 / 384 KiB | 319 bytes |
| 1,500 assignments | 2.6528 ms | 2.6272 ms | 1,280 / 1,280 KiB | 319 bytes |
| 5,300 assignments | 8.4245 ms | 8.7508 ms | 3,456 / 3,456 KiB | 319 bytes |
| 501 functions | 2.3572 ms | 2.3498 ms | 768 / 768 KiB | 22,326 bytes |

These figures fluctuate with scheduling overhead; there is **no reliable compile-time or application-runtime speedup claim** for this architecture update. The 5,300-assignment case was approximately 4% slower on this run. Both compared compiler binaries are 103,120 bytes, and the updated public driver is approximately 44.5 KiB. Mapped arena virtual address space is not the same thing as resident memory usage.

## Developer configuration

The resource configuration from R238–R241 is retained. Rebuild the compiler and pin the public driver with:

```sh
sh tools/development/rebuild_r242.sh --functions 4096 --ssa-kib 32768
./kru-wide180 project.kru project.elf --resource-report
```

The historical profiles for input, output, string and local limits remain available through the same resource-rebuild workflow. Confirm the generated compiler's profile before relying on memory budgets. The test scripts and assembler used to rebuild Kru are development tools; they are not compiled into Kru-produced executables.

## Remaining architectural work — not completed in R242

1. Convert internal HIR/SSA, Machine records, PHI and CFG-edge storage, register allocation and debug relocations to genuinely wide identifiers. The current native code generator and verifier still assume 16-bit record/register indices in multiple places.
2. Replace the finite per-function record reserve and remaining fixed compiler tables with truly growable, independently bounded arenas; add developer budget accounting for committed and high-water bytes.
3. Unify all source frontend paths into one full-language typed HIR/SSA program graph and close source-vs-packet optimization parity.
4. Build general typed dependence-aware vectorization, AVX2/AVX-512 FMV with correct XGETBV/CPUID checks, a real register-pressure profitability model, and IEEE-compliant FP lowering.
5. Finish SysV aggregate/external C ABI coverage, escape/ownership analysis, full libraries and crypto; add ARM64, GPU, self-hosted compiler bootstrap, and reproducible multi-generation fixed-point checks.

The key distinction: **R242 now transports 32-bit IR fields, but it does not yet lower programs that exceed the old internal Machine IR range**. Completing that migration requires coordinated changes to every verifier, optimizer and codegen consumer rather than changing the packet width alone.

## Reproduce

```sh
python3 tests/r242/test_ir32_arenas.py
python3 benchmarks/r242/measure.py
sh tools/development/rebuild_r242.sh --functions 512 --ssa-kib 16384
./kru version
```

After distribution, validate the extracted release with `sha256sum -c SHA256SUMS` from its root. Its `KIT.json` lists exact files and hashes.
