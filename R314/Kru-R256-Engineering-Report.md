# Kru R256 — OS-safe AVX2/AVX-512F bulk memory migration

**Date:** 2026-11-17  
**Base:** R255 native working kit  
**State:** tested, incremental strict-backend migration  
**Legacy-retirement status:** **RED**. The mature compiler and public `kru build` remain unchanged.

## Summary

R256 extends the **real freestanding GNU-assembly x86-64 native compiler**. The strict `ssa-wide-native` and `wide-native` IR32 emitters now verify and lower `fillbuf(buffer,byte,count)` (IR32 opcode 64) and `copybuf(dst,src,count)` (opcode 65). R255 rejected these operations. This release also introduces runtime-selected AVX2 and AVX-512F bulk kernels, protected by CPU and operating-system checks; a correct portable path; overlapping-view memmove semantics; and automatically outlined shared bulk kernels to limit the generated ELF footprint.

This release does **not** implement general SSA loop auto-vectorization, FMA/VNNI numerical kernels, per-core autotuning, aggregate/FFI ABI parity, general register spilling, full DWARF parity, ARM, or self-hosting. A fast CPU instruction is not presumed faster for every transfer size.

## New native code

Code changes are directly in `compiler/machine/wide246_native_ir32.S` and `compiler/machine/wide251_buffer_snippets.S`, with R256 toolchain support in `compiler/native_driver/commands165.S`, `compiler/native_driver/driver75.S`, and `tools/development/rebuild_r256.sh`.

### Typed verification and memory semantics

- Both opcodes verify the exact destination type `i32` and three operand types; buffer handles are tag 9 and byte/count are tag 1 (`i32`). All register IDs are checked, initialized along incoming CFG paths, and constrained by the existing definite-assignment verifier.
- Runtime byte values must be `[0,255]`; counts must be `[0, 2^31-1]` and within each affected descriptor's length. Count zero is valid.
- Handles must carry the established descriptor tag and point to a live descriptor with a live root revocation marker. Double-release/use-after-release paths fail with status 101.
- Every destination/source extent is verified before any data access. `copybuf` uses forward copying where safe and a backward `rep movsb` path (with direction flag immediately restored) when a higher destination overlaps the source. Nested zero-copy views retain root lifetime semantics.
- All SIMD loops advance in fixed **32-byte AVX2** or **64-byte AVX-512F** units. Leftovers use scalar REP operations, including 1-byte and zero-byte tails; there are no speculative vector overreads at allocation boundaries.

### Runtime ISA detection, OS state, and fallback

The optional startup feature probe is generated **only when the executable contains bulk operations**, and `--baseline` eliminates the new optional probe and every AVX instruction. The probe reads CPUID on the machine actually running the executable, not the compilation machine:

1. Check the maximum supported standard CPUID leaf before querying leaf 7.
2. Check CPUID.1 `XSAVE`, `OSXSAVE`, and `AVX` before executing `XGETBV(0)`.
3. Require `XCR0 & 0x6 == 0x6` before activating AVX2 (`CPUID.7.0:EBX[5]`).
4. Require `XCR0 & 0xe6 == 0xe6` before AVX-512F (`CPUID.7.0:EBX[16]`). The new kernel uses ZMM `vpbroadcastd`/`vmovdqu64`, not BW/VL-only byte instructions.
5. CPUID.7.0 `ERMS` (`EBX[9]`) selects enhanced `rep stosb`/`rep movsb` instead of vector loops on qualifying hosts. Otherwise, guarded vector paths engage conservatively for at least 256B (AVX2) or 512B (AVX-512F).

The existing 1/2/4 POPCNT/BMI1/LZCNT flags remain unchanged; the vector flags are 8 (AVX2), 16 (AVX-512F), 32 (ERMS). All results are stored in the existing RW feature-mask prefix. The generated RX executable text is never rewritten, all branches and helper calls are emitted as checked reloc-free relative code, and `vzeroupper` returns from AVX execution to the SSE-friendly state.

### Footprint-aware outlining

When the verifier counts at least two static `fillbuf` uses or two `copybuf` uses, R256 emits one corresponding checked helper plus short rel32 call sites. Single-use operations remain inline. A separate entry jump safely skips the helper bodies. Selective outlining is applied to baseline and adaptive kernels; no extra permanent runtime dependencies or heap state are introduced.

## Correctness evidence

The R256-specific suite (`tests/r256/test_avx_bulk.py`) passes **811 deliberate checks**:

| Check family | Passing checks |
|---|---:|
| Native adaptive/baseline/mature/staged-IR32 differentials with explicit byte oracles | 154 |
| Test-only simulation of missing AVX2, AVX-512F, ERMS, and combinations | 336 |
| Test-only XCR0 denial (forcing portable path) | 48 |
| Runtime invalid byte/count, out-of-bounds, and revoked-view traps | 10 |
| Structural malformed-IR32 rejection without ELF publication | 7 |
| Deterministic IR32 packet mutations without compiler crash, hang, or partial ELF publication | 256 |

Tests include lengths and transfer amounts around 0, 1, 31/32/33, 63/64/65, 255/256/257, 511/512/513, 1024, and 8192, plus overlapping copies in both directions. The test runner changes only its own generated ELF copies to simulate missing CPU features or unavailable OS vector state; production binaries are never patched.

The following inherited suites were rerun successfully: R242 IR32 arenas, R243 native matrix, R244 allocator/CFG, R245 inspect, R246 native path, R247 calls, R248 recursive floating point, R249 SSA-wide, R250 CFG/PHI, R251 migration (381 checks), R252 hardening (1,815) and selective outlining (313), R253 SSA identity (304) and IR32 mutation corpus (3,200), R254 IEEE (86 source comparisons and 45 rejects), and R255 adaptive CPU (1,020 checks). **This does not constitute exhaustive language coverage.**

The R256 retirement gate runs R256, inherited R255, and the R254 selected feature audit. It intentionally returns **exit code 1**. The R254 audit remains **44 selected features passing, one nominal aggregate-field blocker**; this is not a complete list of remaining architectural gaps.

## Measurements and trade-offs

Test host: **AMD EPYC 9V74 Linux x86-64 virtual machine**. This is not the user's physical workstation. The host reports AVX2, AVX-512F, and ERMS. Results are medians of six measured runs after two warmups per mode and include process startup; scheduler/frequency effects can change results. More representative cross-host and hardware-counter benchmarking is still required.

| Bulk benchmark | Adaptive ms | Baseline ms | Adaptive / baseline ELF bytes |
|---|---:|---:|---:|
| Fill 256 KiB × 80 | 0.488 | 0.421 | 6091 / 5811 |
| Copy 256 KiB × 80 | 0.772 | 0.737 | 5760 / 5318 |
| Fill 2 MiB × 80 | 2.676 | 2.548 | 6091 / 5811 |
| Copy 2 MiB × 80 | 5.128 | 5.116 | 5760 / 5318 |
| Fill 4 MiB × 24 | 2.497 | 2.471 | 2563 / 2283 |
| Copy 4 MiB × 24 | 5.440 | 5.115 | 2960 / 2518 |

R256's ERMS-aware policy avoided the clearly slower *forced* vector transfer choices observed earlier on this host; adaptive is still **not uniformly faster** than forced baseline in the paired measurements. Do not interpret ISA adoption as a universal speedup. Repeat on Intel, older AMD, other Linux kernels, and real hardware before relying on the performance heuristic. The generated ELF is typically a few hundred bytes larger than pure baseline to provide portable, vector, and startup-dispatch code.

Before shared-kernel outlining, the 2 MiB × 80 adaptive examples were ~25.2 KB (fill) and ~31.5 KB (copy). After outlining, they are **6,091 B** and **5,760 B**, respectively, with unchanged behavior. The native compiler executable remains **131,792 B** and CLI remains **44,920 B**, unchanged in file-size allocation from R255. This is not a claim of constant resident RAM across all workloads.

## Limitations and retirement policy

- **This is ISA-adaptive bulk-memory lowering**, not a general AVX2/AVX-512 auto-vectorizer or an instruction scheduler tuned for every processor/microarchitecture. FMA, VNNI, AES, SHA and other CPU families are not auto-selected on this new strict path.
- The OS-check logic and feature-mask tests were exercised on this host, but **old CPU/QEMU and real Intel hardware execution remain unverified** here.
- Nominal aggregates, complete SysV/FFI ABI, general register allocation/spilling, full ownership transfer, debug/unwind parity, dynamic resource ceilings, ARM/NEON/SVE, and native self-hosting still require work and independent checks.
- `kru build` stays on the mature production backend. The strict `ssa-wide-native` path never hides unsupported operations behind a legacy fallback. **Do not remove the mature backend or declare Kru v1 complete based on this release.**

## Reproduction

```sh
sh tools/development/rebuild_r256.sh
./kru version
./kru ssa-wide-native example.kru optimized.elf
./kru ssa-wide-native example.kru portable.elf --baseline
python3 tests/r256/test_avx_bulk.py
python3 tests/r255/test_adaptive_cpu.py
python3 benchmarks/r256/bench_bulk.py
python3 tools/development/r256_retirement_gate.py  # deliberately exits 1
```
