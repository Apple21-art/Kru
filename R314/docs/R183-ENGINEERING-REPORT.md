# Kru R183 — native wide-source repair, CFG scaling and integer source breadth

**Date:** 12 November 2026  
**Baseline:** R182  
**Target:** Linux x86-64 baseline (SSE2), syscall-only native compiler and executable  
**Status:** Verified improvements to the assembly-native `wide-build` path; **not** a complete migration of standard `build`/`fast-build` or all Kru language constructs.

## Why this release exists

R182 already parsed a limited `.kru` scalar source language into `KRMAC178` and optimized it directly in native assembly. It still had a 511-record body limit and a subtler source-level aliasing bug: binding a second local to the first local's virtual register also gave the two variables the same mutable storage. For example:

```kru
fn main()->i32 {let a:=17;var b:=a;b+=29;ret a;}
```

The original R182 wide compiler **returned 46**; R183 **returns 17**, agreeing with the complete narrow compiler. Every declaration now allocates a distinct typed value register and emits a type-preserving copy. This prevents mutation of an alias from changing the initializer's original source value. Lexical shadowing in nested blocks is also supported by checking duplicates only within the current declaration scope.

## Native compiler changes

| Item | R182 | R183 |
|---|---:|---:|
| Machine records per function | 511 | 4,095 |
| Wide virtual ID encoding | 16-bit | 16-bit, unchanged |
| Verified dense value-slot capacity | 2,048 bits per record | 8,192 bits per record, explicit rejection above that |
| CFG predecessor storage | 512 fixed predecessors per record | Sparse linked adjacency, at most two edges per instruction |
| Source `for`/`break`/`continue` | Not in wide parser | Bounded half-open ranges, correct tail on `continue` |
| Source integer `/`, `%`, shifts, bitwise | Not in wide parser | Typed lowering to existing native checked opcodes |
| Source block comments and BOM | Not supported in wide parser | UTF-8 BOM and nested `/*...*/` |
| Source local declaration alias isolation | Incorrect | Distinct typed register per binding |
| Normal `build`/`fast-build` binaries | R182 existing path | Same existing compiler stages |

### Resource and correctness design

The backend's per-function record limit is increased *together* in source construction, Machine input validation, control-flow verification, reachability, queue management and output generation. Simply changing the source constant would have been unsafe.

The native must-definite-assignment checker now has 1,024-byte rows (8,192 tracked dense slot bits). `reserve_slot179` rejects a slot-count overflow rather than allowing `bts` to touch a neighboring bitmap row. **Only active record rows are initialized** in both the IN and OUT tables. Keeping their initialization separate is required: the first widening attempt initialized a contiguous region containing only the IN table on small programs, causing valid loops to fail validation; that bug was found and corrected before release.

The predecessor verifier no longer allocates a 512-element array for *every* record. Its native two-edge-per-instruction CFG uses a 16-bit linked adjacency index, one head per record and bounded total edge arrays. This removes the arbitrary 512-predecessor fan-in limit and saves approximately 4 MiB of *virtual* BSS compared with the first wide-record implementation. It is not a persistent heap, background process or executable runtime dependency.

A dynamic, two-iteration loop with 4,000 repeated additions compiles and executes with status **224**, as independently expected from `3 * 4000 mod 256`. A separate function with 2,000 distinct source locals returns its 1,999th value, status **207**. A loop with 700 potential `break` edges compiles and exits as expected. Inputs exceeding the new bounded capacity are rejected without publishing output.

### Source syntax and semantics

- `for i in start..end { ... }` evaluates both bounds once, uses a half-open range, and supports `break`, `continue`, nested loops and lexical index shadowing. The loop index is immutable in source. The first wide implementation supports `i32`, `i64` and `u64` range operands; unsigned 32-bit range comparison still needs a matching native typed opcode.
- `/` and `%` lower to checked signed 32-bit, signed 64-bit or unsigned 64-bit division/remainder; divide-by-zero and signed overflow remain runtime status 101. The wide parser currently rejects unsupported `u32` division.
- `<<` and `>>` use checked integer shifts (invalid counts trap). The supported native opcode set currently lacks logical `u32` right shift, so that expression is rejected rather than silently arithmetic-shifted.
- `&`, `^` and `|` use the existing typed 32/64-bit Machine opcodes. The source precedence is primary, multiplicative, additive, shifts, comparisons, bitwise AND, bitwise XOR, bitwise OR.
- UTF-8 BOM and nested block comments are accepted. Unterminated block comments are rejected.

No new Machine instruction or second-stage language runtime is needed for these syntax features. R182's optimizer automatically processes their typed wide-Machine records, subject to the documented trap and floating-point restrictions.

## Verification and limits

The `tests/r183/native_source_growth.sh` release gate runs **91** focused checks: source/full-compiler differential cases, alias regression, typed operators, `for` flow and evaluation, negative cases, 60 generated loop comparisons, 800/2,000/4,000-operation dynamic functions, 2,000 distinct locals, 700 control-flow edges, and clean rejections. It is shell-driven but **all source compilation, verification and code generation run in the native assembly compiler**. The test driver is not part of the production compiler.

R182's 267-test native optimizer suite, R180's 17 native source tests and 120 source oracle comparisons, and R181's assembly-native dispatch test also passed. Native bootstrap was reconstructed from the pinned source images; SHA-256 pin checks and release manifest verification are required for packaging. Selected legacy `build`/`fast-build` outputs still match.

QEMU is not installed in this environment; the supplied `tests/r180/qemu_cpu_matrix.sh` remains an **unexecuted** portability gate. Static baseline ISA checks do not prove correctness on every Intel/AMD model or operating system. Older CPUs must still provide the x86-64 baseline instruction set and Linux syscall ABI.

### Footprint boundary

The extra verifier capacity reserves more *virtual* memory for worst-case functions, but ordinary Kru builds don't use the optional wide backend, and emitted programs do not contain verifier memory. The sparse CFG representation avoids about 4 MiB of unnecessary per-record fixed predecessor storage; touching the active IN/OUT rows scales with the number of records being compiled. High-register-pressure source is intentionally not made free: the stack-first wide backend remains slower than the optimized narrow allocator on some dynamic workloads.

## Important work that remains unfinished

- Regular `build`/`fast-build` still use the narrow typed HIR/SSA and are **not** end-to-end wide across all source features. `wide-build` remains an explicit command.
- The wide parser still handles a single scalar `main`, not arbitrary source-level multi-function calls, full aggregate SysV ABI, arrays, pointers, strings, source I/O, float syntax, or a source-level memory model.
- There is no general automatic vectorization or source-function multiversioning with AVX2/AVX-512 dispatch. The inherited `core181` runtime dispatches only its documented optional kernels.
- Current wide functions are capped at 4,095 Machine records; accepted modules remain capped at 65,535 total records. The 8,192-slot verifier limit and output buffer limits remain explicit.
- The emitted wide backend uses a conservative stack-first allocation strategy. Native register allocation, memory SSA, full debug metadata, and Linux/CPU emulation matrix coverage remain outstanding.

**R183 is a real, source-tested compiler correction and capacity improvement. It is not described as the final generalized Kru compiler.**
