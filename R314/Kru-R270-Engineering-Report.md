# Kru R270 — Verified Direct IR32 Two-Scalar Return ABI

**Date:** 2026-11-17  
**Release:** Incremental assembly-native compiler, **not** Kru v1. The legacy production compiler remains available and the retirement gate remains blocked.

## Scope and implementation

R269's source frontend supports local scalarized nominal structures, by-value parameters, one-field nominal returns, and inline aggregate constructor arguments. It does **not** support nominal functions returning two or more fields: the existing source Machine container and SSA lowering carry only one result.

R270 introduces **two genuine scalar results from a single native CALL** to the strict direct IR32 backend. The implementation is entirely GNU x86-64 assembly, with no LLVM, C, Python runtime, heap tuple allocations or double execution. The added instructions are `RET_PAIR` (110) and `CAPTURE_PAIR` (111), with the already-established first `CALL` result in RAX and the second returned in RDX. Callers copy both values to independently typed virtual slots. The ordinary one-result CALL and RET remain unchanged.

A new preflight in `compiler/machine/wide270_pair_returns.S` infers the second result's type from verified IR32 register tags. Every return site in a pair-result function must agree, and `RET_PAIR` and normal `RET` cannot coexist. The preflight is **only called for packets containing RET_PAIR**, so ordinary IR32 packets are not subjected to an additional full scan. Calls to paired functions require an immediately following `CAPTURE_PAIR`, which cannot be a branch target; ordinary calls cannot use that capture opcode. Both return operands are checked for definite assignment along all predecessor paths. The verifier accepts direct calls, forward calls, recursive frames, and typed i32/i64/u32/u64/f64 results; it rejects owner-bearing buffer handles in either pair-result slot until a complete transfer/unwind ABI is designed. Main still returns one scalar exit code.

`inspect-ir32` now recognizes the pair-return terminal **structurally**; inspecting a packet does not confer semantic validity. The strict wide-native verifier still runs before any ELF file is published. The default narrow importer still refuses unsupported opcodes rather than silently converting them.

**Important boundary:** a normal Kru source function `fn make()->Point { ... }` returning two fields **still fails** in the strict source path, even though direct IR32 can now express and lower the underlying two-value operation. This version does not implement source-to-IR32 aggregate-result construction, full-language HIR/SSA multi-results, external SysV aggregate classification, or arbitrary-size returns. In particular, this is **not** a source-level language-feature parity win and is **not** permission to retire the mature backend.

## Tests and verification

- **R270 pair ABI suite:** 1,291 passing assertions, including randomized two-value arithmetic, recursive returns, i64 and f64 second values, forced-baseline builds, exact generated ELF comparisons for scalar code, negative signature/return/capture cases, OS signal checks, and 320 deterministic untrusted IR32 mutations with no observed compiler crashes.
- **Inherited R242–R269:** 33 historical Python test scripts completed successfully on the rebuilt compiler. These include the 3,200-packet malformed IR32 corpus, large CFG/SSA capacity tests, CPU and OS feature masking, IEEE cases, old ABI/ownership tests, aggregate source features and the memory-safety preflight.
- **R269 executable compatibility:** nine preexisting IR32 cases tested with an untouched R269 compiler, including an 80,003-record program; nine generated ELF outputs byte-identical. No unsupported feature was silently routed through the mature compiler.
- **Retirement gate:** `tools/development/r270_retirement_gate.py` verifies the direct pair ABI and repeats the mature-vs-strict multi-field nominal source witness; it intentionally returns 1 while that witness remains unsupported in the strict source backend.

## End-to-end compilation timings

Paired, interleaved runs on the same virtualized Linux host (six warmups and 30 runs per version). End-to-end time includes compiler process startup and generated executable creation. Raw milliseconds fluctuate; these results do **not** establish a universal speedup.

| Packet | R269 median | R270 median | ELF size | Byte-identical |
|---|---:|---:|---:|---|
| Tiny | 0.4435 ms | 0.4333 ms | 347 B | Yes |
| Straight-line 80,003 records | 4.6281 ms | 4.6068 ms | 1,200,356 B | Yes |

The native compiler is 135,888 B in the default resource configuration; the public CLI is 44,928 B, with updated R270 version information. The new instruction contract did not require an additional 4 KiB linked image allocation step compared to R269. The compiler uses the R255–R257 CPU-adaptive routines when relevant; the paired return operations themselves require only baseline x86-64.

## Remaining work for v1

The high-priority architectural block is **source/HIR/SSA multi-result transport**, then a real aggregate return calling convention that supports more than two values and includes SysV ABI, alignment, classification, stack/memory returns, and ownership semantics. Other original v1 blockers remain: 32-bit source/CFG records beyond the 32,767-record ceiling; general register spilling; complete ownership cleanup and unwinding; DWARF and debugger parity; generalized vectorizer/unroller; cross-generation QEMU verification; complete native self-hosting. These are not claimed finished or fully tested by R270.

Kru v1 and legacy retirement must stay blocked until a comprehensive parity gate covers them. This is a **genuine foundation for a future return ABI**, not its completion.

## Usage

```sh
sh tools/development/rebuild_r270.sh
python3 tests/r270/test_pair_return_ir32.py
python3 tools/development/r270_retirement_gate.py   # intentionally returns 1
./kru wide-native payload.ir32 result.elf
./kru wide-native payload.ir32 portable.elf --baseline
```

For the binary opcode contract, see `compiler/machine/WIDE270.md`. For the compiler change, see `compiler/machine/wide270_pair_returns.S` plus updated `wide246_native_ir32.S`, `wide245_ir32_inspect.S`, and `wide179.S`. `benchmarks/r270/paired.py` reproduces the paired comparison when `KRU_R269_REFERENCE` identifies an untouched R269 `kru-wide180` binary.
