# Kru R247 Engineering Report — Typed multi-function wide-native compilation

**Date:** 16 November 2026  
**Baseline:** Kru R246 verified working kit  
**Production implementation:** freestanding GNU x86-64 assembly with Linux syscalls  
**Status:** tested incremental release; **not** complete unrestricted IR32 or Kru 1.0

## Executive result

R246 lowered a limited one-function, zero-argument integer subset of `KRMIR242`. R247 adds verified native lowering for multiple functions, 0–16 typed integer parameters, native calls, acyclic call chains, isolated per-function virtual-register storage, and direct `SOURCE.kru -> IR32 -> ELF` compilation inside the pinned native backend. It also recognizes immediate return-of-call shapes and emits a native tail jump.

The tests include **501 functions in ordinary Kru source**, **70,000-plus Machine records with a real wide-operand call**, and **500-function helper chains**. The original R246 single-function integer stress suite continues to pass.

## Implementation details

| Area | Specific change |
|---|---|
| IR32 packet parsing | Full u32 function directory, contiguous per-function record spans, variable typed metadata, exact lengths, per-function end-of-body `RET` |
| Type safety | Return and formal tags checked; `CALL` actuals must form a valid typed contiguous range; destination tag equals callee return tag |
| Call legality | Callee function index must exceed caller index; direct/indirect recursion is rejected before publication |
| Memory | One demand-paged anonymous runtime mapping, partitioned into disjoint function-local virtual-register banks; compile-time per-function definite-assignment bitmaps |
| Native machine code | Emits actual `call rel32`/`ret`, function-entry base rebasing, 64-bit argument transfers, and validated call/branch relocations |
| Tail calls | `CALL` immediately before matching final `RET` becomes `jmp rel32`; no extra return address or caller rebase |
| Source integration | `kru wide-native source.kru file.elf` builds the typed IR32 packet internally and compiles it without writing an intermediate packet |
| Existing features | Preserved legacy full-language compiler, SSA, SIMD byte maps, ABI routines and user-configured resource profiles |

The verifier remains conservative after a control transfer: reads must refer to values defined in the unconditional preheader. This is safe for the tested mutable-counter loops, but not yet arbitrary SSA PHI dataflow. R247 does not silently fall back from unsupported wide programs into unchecked emission.

## Correctness evidence

- R247 multi-function suite: **350 groups** including 200 randomized two-call oracles, nested call DAGs of 2/3/10/64/200/500 functions, 70K-record wide call, typed i32/i64 returns, a 501-function source chain, direct-source/packet ELF parity, 9 rejected call/CFG shapes and 128 mutated packets without compiler crashes or partial output publication.
- R246 suite: 500 randomized integer-expression cases, 96 randomized loop runs, >65K–150K executable records, a 100K dependent instruction chain and 18 rejected malformed/unsupported inputs.
- R245 IR32 structural inspection suite, R244 wide CFG and allocator parity suites, R243 widened native backend and R242 IR32/arena tests: passed independently on R247.
- Machine CFG oracle: 2,500 generated programs; ownership/view oracle: 2,800 executions; CFG lowering: 768 generated comparisons; all passed independently.
- Inherited SIMD differential suites: 7,892 + 7,728 + 25,557 + 2,652 = **43,829** comparisons passed.
- Inherited R205 floating-point ABI/DWARF checks: 64 passed. R238–R241 resource configuration/memory suites and R234–R235 mode/cost suites passed.
- An historical R236 byte-for-byte R235-debug allocator test still fails on the **unchanged R246 baseline**. The more relevant R244 allocator parity suite passed. No unsupported claim is made that the historical byte comparison was fixed.

## Performance and footprint

**Host:** Linux x86-64 AMD EPYC 9V74 virtual CPU. CPU affinity was pinned to a single permitted CPU for the paired timing run. All measurements below include process startup. Source: a 501-function acyclic helper chain with one i32 argument; runtime result 37.

| Quantity | Legacy `kru build` | New `kru wide-native SOURCE` |
|---|---:|---:|
| Median compile time, 120 paired samples | 4.11818 ms | **1.93578 ms** |
| Generated executable bytes | **19,309** | 26,354 |
| Median process execution, 400 paired samples | **0.12875 ms** | 0.13433 ms |
| Sampled compiler peak RSS, `/usr/bin/time` | 2,304 KiB | **384 KiB** |

These timings do **not** establish general runtime superiority. In this workload, R247 wide compilation is approximately 2.13x faster and consumes less measured peak memory, but its generated executable remains larger and runtime is similar. The tail-jump optimization reduced a separate 500-function packet chain from 33,325 bytes to 25,840 bytes in the checked test; these are different executable variants and should not be substituted for the source benchmark table above.

The pinned native backend remains **107,216 bytes on disk**. The public CLI is **44,808 bytes**. These file sizes do not equal resident memory usage.

The benchmark runner and individual timing samples are in `benchmarks/r247/bench_wide_calls.py` and `benchmarks/r247/r247_samples.csv`. Python is a host-only test/benchmark tool, not part of the compiler or compiled program.

## Reproduction

```
sh tools/development/rebuild_r247.sh
./kru wide-native source.kru executable.elf
./kru emit-ir32 source.kru source.krir32
./kru wide-native source.krir32 replay.elf
python3 tests/r247/test_wide_calls.py
python3 tests/r246/test_wide_native.py
python3 benchmarks/r247/bench_wide_calls.py --samples 120 --executions 400
```

The developer may change resource budgets with the inherited explicit capacity options to `rebuild_r247.sh`. Small builds retain their compact default profile.

## Still unfinished

Acyclic typed integer calls are not the full SysV ABI. **Recursion, arbitrary call direction, floats/vectors/aggregate values and external FFI through IR32 remain unsupported.** Ordinary Kru source still uses the existing bounded frontend/IR staging, so the wide packet backend alone does not make huge source functions unrestricted. Full wide SSA/PHI, graph register allocation, complete ownership and IEEE/libm semantics, general SLP, FMV/CPUID, non-temporal stores, cache-aware prefetching, ARM64, GPU, libraries, cryptography completion, native Kru self-hosting and 186-generation fixed-point bootstrap are **not** implemented by this release.

R247 is a genuine advance in executable multi-function IR32 lowering with a directly usable source command. It is not the completed 1.0 checklist.
