# Kru R255 — CPU-adaptive SSA-wide backend migration

**Status:** built and regression-tested incremental Linux x86-64 native release.
**Retirement status:** RED; the mature compiler is preserved.
**Base:** Kru R254 full kit. **Implementation:** freestanding GNU assembly in
`compiler/machine/wide246_native_ir32.S`,
`compiler/machine/wide251_buffer_snippets.S`, with public CLI changes in
`compiler/native_driver/commands165.S` and native rebuild scripts.

## 1. What is actually implemented

The strict `ssa-wide-native` / `wide-native` paths previously emitted only
portable bit-count operations. R255 adds **runtime** multiversioning for:

| Operation | Fast ISA | Required runtime feature check | Portable fallback |
|---|---|---|---|
| `popcnt32`, `popcnt64` | POPCNT | `CPUID.1:ECX[23]` | SWAR popcount |
| `ctz32`, `ctz64` | BMI1/TZCNT | `CPUID.7.0:EBX[3]`, max-leaf checked | defined-on-zero `BSF` |
| `clz32`, `clz64` | LZCNT/ABM | `CPUID.80000001:ECX[5]`, max-leaf checked | defined-on-zero `BSR` |

Only used feature groups are probed; the startup code does not query leaf 7
or the extended leaves if the executable uses only POPCNT.  CPUID is executed
once before `main` (not once per operation).  Its result is stored in the
first eight bytes of the anonymous RW register arena; the actual logical
register base moves by eight bytes. The generated RX text is never patched.

For a single static bit-count use, fast/portable code is emitted inline, with
hardware as the preferred branch and no `CALL`/`RET`. If repeated static uses
would duplicate a large SWAR body, selected helpers are outlined. This is a
**code-size heuristic**, not whole-program loop multiversioning.  The native
backend is still freestanding, syscall-only Linux x86-64 and requires neither
C nor LLVM nor a Python runtime.

`--baseline` is supported by both public strict native commands and disables
all of R255's CPU feature machinery. The five specifically compared R254
samples (tiny, popcount, trailing-zero count, leading-zero count, mixed) are
byte-for-byte identical between R254 default and R255 forced baseline.
A tiny non-bitcount executable stays **354 bytes** in both R255 modes.

## 2. ISA safety constraints

* CPU feature flags are checked on the **runtime host**, not the compiling host.
* Unsupported CPU features fall back to the originally verified baseline
  instructions, including zero-input CTZ/CLZ behavior.
* `CPUID` max standard and extended leaves are checked before use.
* The feature-detection stub saves/restores RBX. Function frames, ownership
  descriptors, buffer slabs and recursive calls use their established bases.
* CPUID state is non-executable RW, the output program remains PIE, its
  LOAD segment is RX and the GNU_STACK is RW rather than executable.
* The `--baseline` output contains no generated CPUID stub or optional opcodes.
* AVX, AVX2 and AVX-512 are **not** enabled by this change; no unsafe AVX
  assumptions or missing XGETBV OS-state checks are introduced.

## 3. Verification

Latest post-refactor checks:

| Area | Outcome |
|---|---|
| New R255 adaptive/fallback test | **1,020 passed assertions** |
| R252 selective helper/CFG tests | 313 passed |
| R252 hardening suite | 1,815 passed |
| R251 migration suite | 381 passed |
| R253 IR32 mutation corpus | 3,200 exercised, 0 crashes/timeouts |
| R253 SSA identity suite | 304 passed |
| R254 IEEE migration suite | 86 differentials, 45 malformed rejects passed |
| Inherited R242–R250 scripts | All selected scripts passed |
| R255 retirement gate | Exit 1, RED as intended |

The R255 suite covers 252 source-level comparisons against mature and baseline
executables, 252 test-only missing-feature executions, 252 individual-feature
mask tests, all seven combinations of missing groups in a three-family ELF,
recursive calls, buffer ownership, zero/high-bit inputs, unknown-flag rejection,
and the absence of CPU probing from programs that need none. Test-only binary
patches replace feature-accumulator `OR` instructions with NOPs to exercise
software fallback **on this capable host**. No release binary is patched or
self-modified. This is not a replacement for old-host/QEMU validation.

R254's selected language retirement audit still reports **44 pass, one
blocked: nominal aggregate field access**. The gate does not treat those
selected behaviors as full-language parity.

## 4. Measured runtime and footprint

Host: **AMD EPYC 9V74**, Linux x86-64 virtual machine (not the user's own
Ryzen machine). Benchmark: one dynamic bit-count use inside a 50,000,000-
iteration source loop; paired wall-clock elapsed times, five measured runs
per mode after one warmup. Time includes executable startup; smaller is
better. These small differences are sensitive to host scheduling and CPU
frequency. Full data and reproduction script are in `benchmarks/r255/`.

| Workload | Adaptive median ms | Baseline median ms | Speed ratio baseline / adaptive | Adaptive ELF B | Baseline ELF B |
|---|---:|---:|---:|---:|---:|
| POPCNT32 | 163.970 | 182.388 | 1.112× | 718 | 673 |
| POPCNT64 | 162.425 | 190.440 | 1.172× | 761 | 715 |
| CTZ32 | 162.277 | 158.795 | 0.979× | 692 | 636 |
| CTZ64 | 166.332 | 157.511 | 0.947× | 699 | 642 |
| CLZ32 | 156.218 | 160.634 | 1.028× | 702 | 643 |
| CLZ64 | 166.157 | 169.432 | 1.020× | 709 | 649 |

The adaptive code wins for both tested POPCNT widths, but **does not always
win** for CTZ. CPU-adaptive opcode selection does not guarantee an overall
speedup; the dispatch branch and CPU pipeline matter. Prefer `--baseline`
when compact executables or lowest startup latency are critical, and benchmark
hot code on target hosts. The generated ELF grows by roughly 45–60 bytes in
single-feature examples and is unchanged for a program using no new feature.
For a ten-operation POPCNT example, the shared-code strategy generates a
**918-byte ELF** (the old portable R252 result was 874 bytes). No claim of
universal compression is made.

Native compiler file size: **131,792 B** versus R254's **123,600 B** (+8 KiB).
The public CLI is ~44.9 KiB. Extra emitter code and resident footprint must
be weighed against runtime benefits; this release does not solve all
compiler memory/resource ceilings.

## 5. Unfinished scope / retirement blocks

This is **not** universal CPU exploitation. The strict backend still lacks
AVX2/AVX-512/FMA/VNNI loop multiversioning, AVX XGETBV/XCR0 guard paths,
feature-specific vector tail masks, complete struct/aggregate and FFI ABI
lowering, unbounded general register spilling, verified full ownership and
reclamation parity, complete IEEE environment behavior, DWARF/unwind parity,
ARM/NEON/SVE targets and native self-hosting. Actual QEMU cross-generation
execution could not be performed in this environment (no qemu-x86_64 binary).

The mature compiler remains available and `kru build` stays on its established
production path. **No automatic or hidden fallback** was introduced in strict
SSA-wide mode. Legacy retirement remains expressly prohibited.

## 6. Reproduction

```sh
sh tools/development/rebuild_r255.sh
./kru ssa-wide-native program.kru adaptive.elf
./kru ssa-wide-native program.kru baseline.elf --baseline
python3 tests/r255/test_adaptive_cpu.py
python3 tests/r252/test_shared_codegen.py
python3 benchmarks/r255/cpu_adaptive.py
python3 tools/development/r255_retirement_gate.py   # must return nonzero
```
