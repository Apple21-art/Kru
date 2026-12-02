# Kru R247 — Typed multi-function IR32 native lowering

The native backend now accepts the existing `KRMIR242` / `KRMTYP42` format with more than one function. All production parser, verifier, emitter, ELF writer, and syscall work remains freestanding GNU x86-64 assembly. Python scripts in `tests/r247` and `benchmarks/r247` are **host-only evidence generators**, never runtime or production compiler dependencies.

## Direct source integration

```
./kru wide-native project.kru project.elf
./kru wide-native project.krir32 project.elf
```

For source input, the native source frontend first verifies the program and constructs typed IR32 in the compiler's output workspace, copies the complete checked packet into the independent input workspace (subject to the configured input budget), and then invokes the new IR32 backend. No intermediate user-visible packet is written, and only a successful executable is published. The source frontend is **not** yet widened beyond its existing per-function / legacy staging limits.

The narrow, more expressive `kru build` compiler remains available. `wide-native` is a deliberately restricted opt-in path, not a replacement for the full language backend.

## Verified native subset

- Entry function zero accepts no parameters and returns i32 or i64 (process exit uses the low eight bits).
- Additional functions accept 0–16 typed i32/i64 arguments and return one i32/i64 value.
- Call operation `5`: `{dst, a=callee_function_index, b=first_actual_virtual_register, imm=argc}`. All actual values are in a contiguous, typed caller range. Return class and each argument type must match the callee's metadata.
- Each function retains its own virtual registers; staging callee arguments does not overwrite caller values. Total slot allocation is one demand-paged anonymous `mmap` at program startup. Full-u32 record ordinals and register identifiers are used in the wide lowering path.
- To guarantee frame isolation without a recursive frame allocator, **calls are strictly to higher function indices**. Direct or indirect recursion and backward-index calls are rejected. This allows acyclic multi-function graphs and thousands of calls without overwritten local state.
- Tail-call lowering: a call directly followed by the function's matching final `RET` emits a native `jmp`, avoiding an extra stack frame and caller rebase. Other calls emit native `call`, rebase the caller's slot region and store the return value.
- Arithmetic, bitwise, copies, integer constants and guarded conditional/unconditional branches retain the R246 subset and its conservative preheader-defined read rule. Branch targets must remain inside the containing function.

## Packet layout and guards

R247 consumes unmodified `KRMIR242` with u32 function counts, record counts, first/count/argc directory entries, u32 vregs, 20-byte records and variable-length typed function entries. Each directory is contiguous, nonempty and ends in `RET`. Each typed entry is checked for return class, parameter tags, local tag cardinality, sentinel and exact packet length. Call targets, arities, operand ranges and type tags are checked **before** emitting or opening an output executable. The output limit is checked before worst-case call expansion. The native verifier rejects unsupported opcodes, malformed buffers and unsafe calls without publishing an executable.

Machine register values are stored in eight-byte slots and accessed by disp32 instructions, giving this path an implementation bound of `0x0fffffff` total virtual slots across all functions. Both the configured function-capacity profile and source input/output ceilings remain enforced. There is no arbitrary claim of unrestricted allocation.

## Verification

`tests/r247/test_wide_calls.py` checks 200 randomized repeated helper calls, two-to-500-function acyclic graphs, a real call after 70K records with a >65K virtual operand, 501 total functions built from ordinary Kru source, mixed i32/i64 parameters, two-stage vs direct-source byte-identical ELF, nine malformed/unsupported call cases, and 128 deterministic IR32 bit mutations. It also checks that unsupported source operations and all rejected packets publish no ELF.

The inherited `tests/r246/test_wide_native.py` suite checks 500 integer expression cases, 96 integer loops, 65K–150K record execution, 100K dependent instructions and 18 fail-closed cases. The historical full-language vectorizer and ABI suites are separate and still run as regressions.

## Remaining limitations

This is not a fully unified wide SSA or HIR compiler, a general register allocator, full SysV/FFI calling convention, recursion-safe stack-frame implementation, aggregate/floating-point/vector lowering in IR32, DWARF for the new path, FMV, ARM64, GPU or self-hosting. R247 significantly extends **native integer function calls**, not the entire Kru 1.0 checklist.
