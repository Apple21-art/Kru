# Kru R248 Engineering Report — Reentrant Wide-Native Functions and SSE2 f64

**Date:** 2026-11-16  
**Base:** Kru R247 verified native working kit  
**Implementation language:** GNU x86-64 assembly, Linux system calls; no LLVM/C/Python in the compiler or generated executable  
**Status:** Verified incremental release; **not** a completed full-language wide SSA compiler or Kru 1.0

## Summary

R248 extends the real IR32-to-native backend from R247 with **finite recursion and mutually recursive typed integer helpers**, recursion-safe per-activation virtual-register frames, earlier returns and basic-block-local definition tracking, native **SSE2 f64 scalar arithmetic** and ordered IEEE comparisons, and source-level examples using those paths. Unlike R247's acyclic forward-only call graph, the new path permits same-function and backwards calls. It still rejects invalid types, unsupported instructions, and potentially undefined control-flow reads without publishing a partial ELF.

The existing R247 acyclic fast path is retained. On a tested 501-function helper chain the executable is **byte-identical** to R247.

## Changes to native backend

| Area | Specific implementation |
|---|---|
| Call graph | Accepts forward, backward and self-calls; preflight recognizes backward/self edges |
| Recursion safety | Each potentially recursive activation gets a distinct local register bank; shared mapped storage stages only arguments |
| Fast acyclic calls | Legacy global disjoint per-function banks preserved when no nonforward call occurs; no per-call allocation or code-size growth |
| Hybrid frames | Small recursive frames allocate on stack while within a conservative 512 KiB stack budget; oversized/deeper frames use anonymous `mmap`, with `munmap` on return |
| Tail calls | Releases activation-local storage before a tail `jmp`; valid self tail recursion no longer grows register frames |
| CFG safety | Computes branch targets, finds an unconditional prefix and uses 32-bit definition epochs per local; a target/join invalidates unsafe local definitions while preserving verified prefix definitions |
| Early return | More than one `RET` can appear in a function, but its last record must remain `RET` |
| Scalar integer compare | Adds typed equality lowering for opcodes 9 and 14, allowing source-level recursive conditions |
| Floating-point | Adds f64 carrier type tag 10, SSE2 add/sub/mul/div (44–47), signed i32→f64 (56), ordered eq/lt/le (57–59), and typed f64 internal helper arguments/return values |
| Resource footprint | No giant fixed local register arrays are embedded in produced programs; large frames use demand-paged mappings |

The 32-bit IR32 wire format remains `KRMIR242`; packet fields and existing integer operation semantics are unchanged. The R248 verifier is a conservative block-local definite-assignment checker. It is not a full general dataflow/SSA proof or arbitrary-PHI lowering engine.

## Verification actually completed

- **144 R248-specific groups**: 120 randomized self/mutual recursion executions; 8 source-level recursion/float executions including 12,000-level non-tail recursion and 100,000-level tail recursion; 13 IEEE arithmetic/ordered comparison cases including NaNs and signed zero; 3 rejected unsafe CFG/type cases.
- R247 inherited wide-call suite: **348 groups**, including 501 ordinary source functions, 70K records with calls, and 128 deterministic packet mutations. The two intentionally non-terminating call shapes formerly rejected by design are removed from the negative list because R248 correctly permits recursion.
- R246 inherited wide-native suite: **500 randomized integer programs**, **96 randomized loops**, 70K/100K/150K-record native lowering and 100K dependent computations, malformed inputs and original source compatibility.
- R245 native IR32 inspection suite: 150K-record inspection, 220K register type entries, 23 malformed packet rejections and 128 mutations.
- R244 wide-CFG suite: 43 test groups. R242 source/IR32 arena and round-trip suite: passed, including 221 malformed packet rejections and 8 valid mutations.
- R237 two-load SSE2: 2,652 optimized/scalar executions passed; R237 three-operation SIMD: 25,557 executions passed.
- R205 SysV f64 ABI/DWARF regression for the **legacy backend**: 64 checks passed. This is not evidence of external SysV f64 FFI in the new wide path.

Tests were run against the rebuilt R248 native compiler/CLI in the kit.

## Paired acyclic compilation benchmark

Synthetic 501-function source helper chain; compile process launch included. Thirty interleaved timed samples each after five warmups on the container host:

| Metric | R247 | R248 |
|---|---:|---:|
| Median native compilation | 1.9343 ms | 1.9850 ms |
| Generated ELF bytes | 26,354 | 26,354 |
| ELF SHA-256 | `0f90fc0776f7fc5df6dc7e7455ddffdd8196afc343b55acc5bab9a7651b2fb5e` | Same |

Differences this small do not prove a reliable compile-speed regression or gain. The benchmark is not representative of large full-language applications. Recursive performance must be measured separately; frame depth and the stack→mmap transition influence syscall costs.

## How to use

```bash
sh tools/development/rebuild_r248.sh
./kru wide-native project.kru project.elf
./kru wide-native project.krir32 project.elf
python3 tests/r248/test_recursive_float.py
```

Example source:

```kru
fn count(n:i32)->i32 {
  if n == 0 { ret 0; }
  ret 1 + count(n-1);
}
fn twice(x:f64)->f64 { ret x * float64(2); }
fn main()->i32 { ret count(12); }
```

## Explicit remaining work

R248 is **not** the requested unified full-language dynamic HIR/SSA compiler. The source parser and the legacy Machine IR pipeline retain independent limits. The wide backend remains a typed scalar subset; full PHI lowering, general register allocation (GPR/XMM graph coloring), external SysV FFI/aggregate ABI, complete IEEE/libm, arbitrary vector operations, ownership and buffer operations, DWARF in the new path, CPU-specific multiversioning, ARM64, GPU, libraries, self-hosting and 186-generation bootstrap remain outstanding.

The current hybrid mapping policy conservatively activates per-call frames when any backwards/self call exists, even when such a graph happens to be acyclic. That is correct, but a later SCC analysis would be needed to avoid the extra overhead in those cases. The 512 KiB guard bounds register-frame stack use, not total process call-stack depth; excessively deep recursion still depends on OS stack and address-space limits.

**R248's result is functioning recursive and mixed scalar floating-point code generation through the existing wide path, with measured preservation of the established acyclic fast path; not completion of the entire compiler checklist.**
