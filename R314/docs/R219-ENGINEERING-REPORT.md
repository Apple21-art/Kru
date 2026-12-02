# Kru R219 — Multi-subsystem native compiler engineering report

**Date:** 13 November 2026  
**Baseline:** R218, preserved unchanged as the reference implementation  
**Result:** Actual Linux x86-64 native compiler changes, driver changes, new typed Machine IR, runtime instructions, and tests. **Not full Kru 1.0.**

## Engineering changes

### 1. Native buffer/file-descriptor ABI

Added source-level `readfd64(buffer,fd:i64,count:i64)->i64` and `writefd64(buffer,fd:i64,count:i64)->i64`, typed Machine opcodes **104/105**, with direct Linux syscalls. Each operation verifies its revocable buffer/root is alive, verifies a full 64-bit nonnegative count fits within the buffer or zero-copy view, clamps transfer size to Linux `MAX_RW_COUNT`, returns raw signed result/`-errno`, and retries interrupted calls without hiding partial transfers. This provides practical I/O to arbitrary existing file descriptors without requiring an unsafe buffer-pointer cast or adding libc.

The source parser, strict raw packet validator, typed IR checker, definite-assignment analysis, optimization-effect barriers, DVE dependency scanner, third-operand classifier, stack slot coloring, GPR scoring, and native emitter were updated together. Both opcodes use the existing Linux x86-64 baseline and R213 ownership descriptors. In particular, the count operand in the low 16 bits of the Machine immediate is tracked throughout optimization; the high 16 bits must be zero.

Tests cover valid stdin-to-stderr copies through a nested view passed to another function, mutable loop writes, effects when a return value is unused, invalid descriptor `-EBADF`, use-after-release and overlength traps (101), six invalid raw packet classes, and malformed source types. No generated program uses Python, C, LLVM, libc, a GC, or a shared helper runtime.

### 2. Real CLI-wide pipeline consistency

The R218 ordinary commands `kru build` and `kru check` failed on valid `linux_syscall` source with `undefined function`, whereas the lower-level wide compiler supported it. This mismatch was reproduced on the untouched R218 kit. R219 recognizes the precise diagnostic as a candidate for verified wide retry; it also enables the same gated fallback for `unified-build` and `unified-check`. The pinned native binary must verify before the retry; the original diagnostic is preserved on failure; a failed retry never publishes an ELF. Both syscall and FD-native source now work through the normal CLI. This closes an integration defect, but does not replace the full legacy HIR/SSA lowering path.

### 3. IR correctness and optimizer effect/liveness coverage

Machine ops 104/105 have full type and value-ID checks, including no buffer/integer reinterpretation, bounded indices, reserved field validation, must-definition of the third operand, and fail-closed rejection of malformed packets. They are effectful even if their results are ignored. All compiler resource passes use the existing canonical third-operand classifier, avoiding the previously repaired R214 liveness bug pattern.

## Verification results

- **236 new R219 focused assertions passed** across optimized, debug, baseline-CPU and combined modes, including CLI parity and malformed input rejection.
- **Full inherited R218–R180 native regression chain passed**, including ownership, ABI/DWARF, register allocation, optimizer, 5 GiB sparse-memory test, baseline ISA scan, and fixed-point native bootstrap.
- **40/40 unchanged R218-to-R219 reference pairs matched behavior and compiled ELF bytes exactly** across four build modes.
- R218 wide compiler executable: **74,448 bytes**. R219 wide compiler executable: **74,448 bytes**. This unchanged ELF file size does not imply that added emitted code or text section is free.
- R218 native CLI executable: **42,312 bytes**. R219 CLI executable: **42,464 bytes** (+152 bytes).
- The compiler and native CLI are rebuilt with the GNU assembler and linker for development; normal production Kru compilation requires neither tool. The first-party driver pins the exact rebuilt backend SHA-256.

### Reproduction

```sh
sh tools/development/rebuild_r219_native.sh
sh tests/r219/native_multisystem.sh
python3 tests/r218/reference_differential.py /path/to/pristine/R218/kru-wide180 --new ./kru-wide180
```

Python is optional for development/reference fixture checks only, **not** the production Kru compiler or generated programs. The full source and test fixtures are in the working kit.

## Release limits / unimplemented architecture

**This is not complete Kru 1.0.** A truly finished generalized compiler still needs a unified full-language HIR/SSA pipeline, unrestricted global GPR+XMM allocation and spill handling, complete static borrow/escape analysis, aggregate SysV and extern-C FFI, comprehensive libm/IEEE behavior, AArch64 and other backends, and comprehensive QEMU cross-generation execution. None is represented as finished by these tests. Linux FD operations and an improved wide fallback do not solve those separate architectural requirements.
