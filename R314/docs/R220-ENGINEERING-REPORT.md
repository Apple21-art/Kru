# Kru R220 — Multi-subsystem assembly-native engineering report

**Release:** R220 | **Baseline:** R219 | **Target:** freestanding Linux x86-64-v1 | **Status:** complete and tested R220 release; **not** complete Kru 1.0.

## Scope and implementation

R220 changes three independent production compiler subsystems while preserving the direct assembly, freestanding Linux syscall model and the inherited R180–R219 language and ABI. It does not substitute new implementations for the remaining full-language IR, external FFI, and non-x86 backend work.

### 1. Compact register allocation lifetime representation

The R212 priority-queue global GPR allocator used five 16,384-byte byte occupancy maps. The new implementation uses five **2,048-byte bitmaps**, one bit per function-local record position, for the same 16,384-position limit and five candidate physical registers. Inclusive first/last masks make intervals spanning 64-bit word boundaries behave identically. Per-function global-to-local position conversion, fallback spills, liveness conservatism, and register constraints remain unchanged. R8/R9 and R10/R11 preservation is explicitly respected by the helper.

- Occupancy storage: **81,920 → 10,240 bytes (−71,680 bytes / −87.5%)**.
- Whole compiler static `.bss`: **19,995,472 → 19,929,936 bytes (−65,536 bytes)**; different alignment means the section change is not identical to the local table saving.
- Whole compiler `.text`: **62,939 → 63,184 bytes (+245 bytes)**.
- Stripped compiler ELF: **74,448 bytes** for both R219 and R220. No generated-program runtime change on programs that do not use the revised console operations.
- Differential test: **96/96 identical ELF pairs**, including optimizations/debugging/baseline configurations, along with identical exit codes and stdout. The intact reference binary and repeatable fixture generator are in `tests/r220/`.

### 2. Production postoptimization Machine IR audit

The R218 second typed-shape/type audit previously ran only in debug builds. R220 calls `r218_post_typecheck` after CFG threading, global facts, CSE and pruning for *all* modes, before publishing executable output. Initial raw Machine input remains strictly shape/type/definite-assignment verified *before* any optimizer rewrites. This update gives production outputs the same extra transformed-IR typed gate as debug builds.

This is **not** a claim of full post-DVE definite-assignment reconstruction: replaying the old verifier after sideband dead-value elimination falsely rejects some valid programs, so that experimental approach was not shipped. The R220 check is the correct existing independent typed verifier.

### 3. Direct native EINTR retry for generated console I/O

The generated `putc`, `puts`, and `getc` code now restarts a Linux syscall only when the actual kernel result is `-EINTR`. Every other kernel error is returned or handled as before, ordinary partial writes are not automatically repeated, and the retries add no external dependencies. `getc` reestablishes its Linux syscall number/argument registers before reentering the kernel. Exactly the same x86-64-v1 baseline and independent typed Machine frontend are used. The R219 `readfd64`/`writefd64` calls already had the analogous EINTR handling.

## Verification

- `tests/r220/native_multi_architecture.sh`: **52 checks** across optimized, debug, baseline and combined modes; actual compiled console output/exit semantics, baseline disassembly, invalid raw typed packet rejection.
- `tests/r220/native_allocator_differential.sh`: **480 checks**, including **96 byte-identical ELF pairs** against the pristine R219 reference and 96 pairs of matching results/stdout.
- Additional development fuzzing: **800 randomized malformed raw Machine packets** produced no compiler crashes/hangs; **250 generated branch/loop programs compiled/executed in four modes (1,000 outputs)** with matching behavior. Their deterministic scripts are included for optional development regression use, not production compilation.
- **Entire R219–R180 inherited native regression chain passed**, including R217 ownership ABI, R216 CFG ownership, R214 lexical cleanup/liveness, R212 allocation, R211 verifier, R205 mixed SysV floating-point ABI/DWARF, full optimizer regressions, a **5 GiB sparse-memory test**, baseline instruction checks and a **fixed-point native bootstrap**.
- Full clean extraction, manifest verification, rebuilt compiler/driver comparison are tracked in release verification logs.

### Performance qualification

On one generated 180-variable high-pressure source fixture, seven process-level compile runs per version returned byte-identical optimized executables. R219 wall times ranged from **0.02 to 0.14 s** and R220 runs were **0.02 s** at the tool's two-decimal resolution. Peak RSS in that fixture was **49,792 KiB for both versions**. Scheduler/cache variance and timer resolution prevent a universal speedup claim; the independently measurable gain is the compact allocator's reduced BSS footprint and identical allocation decisions.

## Exact limitations

R220 does **not** implement a unified full-language HIR/SSA pipeline, unrestricted global GPR/XMM allocation and spills, complete static borrowing/escape proofs, general SysV aggregate/extern-C ABI, full libm/IEEE math, AArch64 or other non-x86 backends, or cross-generation QEMU execution. QEMU is unavailable in this environment; cross-generation claims are not made. The `kru` driver retains its legacy narrow frontend with verified wide fallback rather than a fully consolidated source pipeline.

**Conclusion:** R220 is a tested multi-subsystem native compiler release. It improves allocator memory density and console syscall robustness while adding production-IR auditing. The broader Kru 1.0 architecture remains unfinished.
