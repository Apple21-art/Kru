# Kru R263 — Compact Native Instruction Encoding, Boundary Audits, and Migration Status

**Date:** 2026-11-17  
**Based on:** R262 complete native kit, untouched R262 compiler used for binary differential verification  
**Status:** Verified incremental native release; **not Kru v1**. Legacy retirement remains blocked.

## Executive result

R263 improves the strict SSA→IR32→x86-64 path's code density without modifying
program semantics or requiring a newer ISA extension. Two complementary changes
were implemented directly in freestanding GNU x86-64 assembly:

1. **Compact virtual-register addressing:** register IDs `0..15` have stack-bank
   offsets `0..120` bytes and now emit signed 8-bit displacements for scalar
   loads, stores, and ALU memory operands. IDs `16..0xffffffff` remain subject
   to their existing verified register-capacity conditions and use the old 32-bit
   displacement encoding. This does not change the IR32 format or truncate IDs.
2. **Compact immediate stores:** scalar `CONST` now emits a direct `C7 /0`
   memory-immediate store using the correct REX.W flag for 64-bit sign extension;
   zero is handled with `xor eax,eax` and the existing typed store. The compiler
   assembles 4-byte fixed instruction headers in one write rather than four
   individual byte writes, keeping compiler-side emission overhead low.

The previous codegen left the input/output buffer, SSA verifier, function ABI,
CPU-dispatch feature masks, and runtime traps unchanged. Both portable and
adaptive compilation modes remain supported.

## Measured output footprint

All measurements use **byte-for-byte identical input IR32 packets** and an
untouched R262 `kru-wide180` executable, with the R263 compiler rebuilt from
its included assembly sources.

| Tested IR32 source | R262 ELF | R263 ELF | Relative footprint |
|---|---:|---:|---:|
| 1,000 repeated i32 additions with low-ID operands | 24,367 B | 15,354 B | 37.0% smaller |
| 12,000 repeated i32 additions with low-ID operands | 288,367 B | 180,354 B | **37.5% smaller** |
| 12,000 repeated i32 additions with operands at ID 16 | 288,367 B | 288,363 B | essentially unchanged |

The high-ID case is intentionally unaffected: it retains full displacement
width. The savings are for particular instruction patterns and register IDs,
not a universal compiler-binary or program-size reduction.

### Runtime and compile time

In one interleaved test, an executed backward-edge loop with 64 additions per
iteration measured approximately **3.28 ms for R262 vs 3.10 ms for R263** on
this host. This is a single host/workload and not evidence of a universal
runtime speedup. Paired 25-run compilation medians in
`benchmarks/r263/compare_encoding.py` were in the same approximately
0.5–2.2 ms range and varied between runs; no consistent general compilation
speedup or regression is asserted. Larger or different kernels may show no
advantage. Direct memory-immediate instructions can have different throughput
on different microarchitectures.

Native compiler disk size remains **131,792 bytes**. The rebuilt public CLI is
**44,912 bytes** (version-string change included). Neither file adds a foreign
runtime or an LLVM dependency.

## New tests

`tests/r263/test_native_encoding.py` generated **223 independent typed IR32
packets**, including two deliberately malformed ones. With the unmodified R262
reference supplied using `KRU_R262_REFERENCE`, it passed **2,223 assertions**:

- **221 valid packets** were compiled and executed with matching exit code,
  standard output and standard error. An independent expected-value oracle was
  checked for every valid case, so two compilers cannot simply agree on an
  incorrect arithmetic result.
- Signed and unsigned i32/i64, high-bit constants, negative sign extension,
  the 15/16 offset threshold, raw virtual register IDs through 70,000, inplace
  arithmetic, bitwise and multiplication instructions were checked.
- A **70,003-record raw IR32 function** compiled through the strict native
  backend and executed. This is not a larger accepted *source-language* function:
  source lowering still relies on the old <=32,767-record contract.
- An IR32 backward-edge loop with 64 arithmetic instructions per iteration
  executed with the independently expected result.
- The two malformed cases were rejected and did not produce an ELF.
- The new output sizes were never larger than R262 for these selected cases.

Without an external R262 reference, the suite still runs the 223 packets and
independent arithmetic and rejection oracles; it reports **891 assertions**.

## Inherited tests

Across the development pass, the R242–R262 native test scripts were exercised,
including an additional post-optimization run of R251/R252/R254/R255/R256/R257
and R262. All the invoked scripts passed. The separate R253 deterministic fuzz
corpus was rerun to completion: **3,200 IR32 mutations, 118 accepted, 3,082
rejected, zero observed compiler signals or timeouts**. These are finite tests,
not a proof against all malformed inputs.

## Compatibility, limits, and retirement gate

`tools/development/r263_retirement_gate.py` runs the targeted safety and
capacity suites, and specifically checks a valid nominal `Point` struct example:

- Preserved `kru build`: compiles and returns 7.
- Strict `kru ssa-wide-native`: rejects the source and produces no executable.

The gate exits **1 by design**; the old production path stays intact.

**The remaining architectural work is substantial**: unified aggregate-aware
HIR/SSA; 32-bit source CFG/value identifiers rather than a 16-bit legacy
serialization bridge; unrestricted register allocation and spilling; complete
SysV aggregate and FFI ABI; full ownership, unwinding and debug-information
parity; general-loop SIMD autovectorization and profitable CPU multiversioning;
cross-generation CPU/QEMU execution; and native self-hosting.

The x86-64 baseline remains supported, with optional R255–R257 CPU feature
checks and R256 ERMS/AVX2/AVX-512 bulk-memory alternatives. This release does
not add universal vectorization or non-x86 backends. It would be misleading to
label R263 a completed Kru v1 compiler.

## Rebuild and validate

```sh
sh tools/development/rebuild_r263.sh
python3 tests/r263/test_native_encoding.py
KRU_R262_REFERENCE=/path/to/unmodified/R262/kru-wide180 \
  python3 tests/r263/test_native_encoding.py
python3 tools/development/r263_retirement_gate.py  # exit 1 means retirement is blocked
```

For reproducible paired compilation medians:

```sh
KRU_R262_REFERENCE=/path/to/unmodified/R262/kru-wide180 \
  python3 benchmarks/r263/compare_encoding.py
```

The compiler and its generated programs use native machine code and Linux
syscalls; Python is used only for development tests, benchmarks, and packaging.
