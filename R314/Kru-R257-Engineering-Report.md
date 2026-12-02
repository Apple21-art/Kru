# Kru R257 — CPU Feature Correctness and Compact Checked Buffer Access

**Date:** November 17, 2026  
**Base:** R256 verified full working kit  
**Scope:** freestanding GNU-assembly x86-64 compiler and strict `ssa-wide-native` / `wide-native` path  
**Release state:** incremental, tested; full backend parity NOT attained  
**Legacy-retirement decision:** **RED**; the public `kru build` mature compiler is preserved

## 1. Changes to the real compiler

### 1.1 Correct ERMS probing independently of AVX OS support

R256 queried CPUID leaf 7, but it only set the **ERMS** (`CPUID.7.0:EBX[9]`) feature bit after successful CPUID.1 XSAVE/OSXSAVE/AVX and `XGETBV` checks. This incorrectly conflated a scalar enhanced REP-string capability with vector-register availability. Linux systems with ERMS support but disabled AVX state would silently fall back to a slower general REP implementation.

R257 changes the native reloc-free runtime probe in `compiler/machine/wide251_buffer_snippets.S`:

1. Check CPUID max standard leaf before touching leaf 7.
2. Query leaf 7 once and recognize ERMS independently of all AVX tests.
3. Cache leaf-7 EBX so CPUID.1 cannot destroy the AVX2/AVX-512 feature bits.
4. Only probe XCR0 if the CPU offers AVX2 and/or AVX-512F **and** CPUID.1 confirms XSAVE, OSXSAVE, and AVX.
5. Require XMM/YMM XCR0 state for AVX2 and the full opmask/ZMM state for AVX-512F. Retain the portable REP memory path always.

`--baseline` continues to emit no CPUID/XGETBV/AVX instructions for these operations. Generated executables perform CPU detection at runtime, not at compilation, and never modify executable text.

### 1.2 Selective shared checked `get`/`set` kernels

R256 copied the full checked byte-buffer get and set fragments into every static call site. Repeated checked accesses duplicated null/tag validation, root revocation/tombstone checks, bounds tests, and byte-value validation. R257 counts validated IR32 get/set opcodes 53 and 54 and, for two or more static uses, can emit one native checked helper with short rel32 calls instead. Each helper is skipped at process entry and ends with a native `RET`. Sparse uses remain inline; all existing checks and trap 101 semantics are retained.

The initial unconditional helper-outlining experiment improved size but **regressed a five-million-iteration loop** from roughly 44 ms to 49 ms on this host. R257 adds a conservative hot-path safeguard: **any backwards CFG edge or source-level call causes all checked byte-get/set sites to stay inline** in that executable. The demonstrated loop now generates exactly the same 1,436-byte ELF and SHA-256 as R256. This is a stopgap cost model; it is not precise loop-frequency analysis or profile-guided outlining.

### 1.3 Compiler and limits

The compiled wide-native compiler remains **131,792 bytes** in allocated file size; the public CLI is **44,952 bytes** after changing release/version/help text, versus 44,920 bytes in R256. Build budgets remain configurable (`--functions`, `--input-mib`, `--output-mib`, `--string-bytes`, `--locals`, and `--ssa-kib`), with unchanged defaults. There is no new executable dependency, garbage collector, JIT, Python runtime, or LLVM dependency. Python is used only by developer tests and packaging.

## 2. Correctness evidence

The new `tests/r257/test_cpu_probe_and_byte_outlining.py` reports **39 passing deliberate checks**:

| Case | Verified |
|---|---:|
| Mocked CPUID/OS-state combinations, checking that unsafe XGETBV is never called | 13 |
| Source adaptive/baseline/mature and staged-IR32 behavior | 6 |
| Repeated-access invalid-index and revoked-view runtime traps | 8 |
| Hot-loop and called-function execution parity across build paths | 6 |
| Malformed get/set IR32 register-ID rejection without partial ELF | 6 |

The R242–R256 inherited suites were rerun and passed, including >150,000-record IR32 tests, verified recursive floating-point calls, source/SSA integration, R252's 1,815 hardening cases and 313 outlining cases, R253's **3,200 deterministic mutated packets** and 304 SSA tests, R254's 86 IEEE differential tests plus 45 malformed packets, R255's 1,020 CPU-feature checks, and R256's 811 AVX bulk-memory checks. These are substantial regressions but **not exhaustive language or CPU proof**.

The release gate `tools/development/r257_retirement_gate.py` executes the new and R255/R256 regression suites, then deliberately returns **1**, even on passing tests, because complete replacement parity has not been demonstrated. The known nominal aggregate-field access example still fails the strict source/IR32 frontend.

## 3. Paired before/after measurements

Measured on an **AMD EPYC 9V74 Linux x86-64 virtual host**, not the user's desktop. Identical programs were compiled with the original extracted R256 CLI and the rebuilt R257 CLI; both executed with matching stdout and exit status. ELF size is exact; compile timings are medians of ten runs after three warmups per version and include CLI startup. Values can vary with scheduling.

| Static set/get pairs | R256 ELF bytes | R257 ELF bytes | Shrink |
|---:|---:|---:|---:|
| 1 | 1,008 | 1,008 | 0% |
| 2 | 1,347 | 1,217 | 9.7% |
| 4 | 2,025 | 1,601 | 20.9% |
| 8 | 3,381 | 2,369 | 29.9% |
| 16 | 6,093 | 3,905 | 35.9% |
| 24 | 8,805 | 5,441 | 38.2% |
| 32 | 11,517 | 6,977 | **39.4%** |

The 32-pair example compiled in **0.715 ms R256 / 0.647 ms R257** median, but this tiny difference is not a statistically established speedup. ELF reductions apply to repeated checked byte accesses, not all programs. For the tested hot loop, the final R257 generated executable exactly matches R256, avoiding the observed initial call overhead regression.

## 4. Work deliberately not claimed finished

- **Not** general loop SSA auto-vectorization or GPU/ARM targeting. The AVX2/AVX-512F bulk kernels from R256 remain, with conservative ERMS selection and exact vector tails.
- **Not** nominal aggregate and complete source HIR/SSA parity.
- **Not** full aggregate/FFI SysV ABI, ownership transfer, general register spilling, full DWARF/unwind, self-hosted bootstrap, or cross-generation QEMU testing. QEMU x86-64 was unavailable in this build environment.
- **Not** verified optimality on all AMD/Intel microarchitectures, especially non-ERMS CPUs and systems with AVX-512 frequency or resource trade-offs.
- **Not** permission to delete the legacy compiler, change `kru build` silently, or claim v1 is feature-complete.

## 5. Reproduce

```sh
sh tools/development/rebuild_r257.sh
./kru version
python3 tests/r257/test_cpu_probe_and_byte_outlining.py
python3 tests/r256/test_avx_bulk.py
python3 tests/r255/test_adaptive_cpu.py
python3 benchmarks/r257/compare.py --reference /path/to/clean/extracted/R256/root
python3 tools/development/r257_retirement_gate.py    # expected status 1
```

The full working kit retains all historical sources and developer tests. The compact development kit retains the native rebuild path, compiled binaries, the most recent migrations, test harnesses, and current documentation without pretending to be an equivalent archive of all history.
