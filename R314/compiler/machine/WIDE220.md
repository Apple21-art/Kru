# R220 — Multi-subsystem compiler correctness and footprint work

R220 continues R219's real freestanding Linux x86-64 assembly-native compiler.
Production compilation remains independent of Python, C, LLVM, and libc.

## Native register-allocator occupancy bitmaps

The R212 priority allocator previously reserved five 16,384-byte byte maps,
one for each allocatable GPR, to detect overlapping value lifetimes. R220
replaces these with five 2,048-byte bitmaps (one bit per function-local
record position), reducing the internal data structure from **80 KiB to 10
KiB** while preserving the same register selection, spill fallback, liveness
intervals, and CPU baseline. Bit-accurate first/last word masks cover the
inclusive interval, including word-boundary and 16,383 boundary cases.
The helper preserves loop/selector registers and has no runtime effect on
programs. A frozen R219 compiler is included in tests for byte-for-byte
comparisons against R220 on 24 high-pressure sources × 4 codegen modes.

## Post-optimizer typed IR gate in optimized/release builds

`r218_post_typecheck` previously ran only under `--debug`. R220 runs the
independent typed Machine IR type/shape audit after CFG threading, global
facts, CSE, and DVE in every mode, **before opening an output ELF**. The
original preoptimization definite-assignment verifier still protects every
input, and its correctness behavior is unchanged. The R218 audit is not a
second must-defined proof; naively replaying the original proof after DVE
would reject valid pruned programs. R220 does not claim otherwise.

## Generated console syscall robustness

`putc`, `puts`, and `getc` now retry only `-EINTR` from the Linux syscall.
They do not convert unrelated kernel errors into success and do not silently
retry partial writes. `getc` restores its syscall number/arguments before
retrying. The helpers use only baseline x86-64 instructions. The R219
checked FD operations already handle EINTR; these additions close the
remaining basic-console inconsistency without adding libc or a runtime.

## Verification

- `tests/r220/native_multi_architecture.sh`: actual compiled console I/O,
  correct outputs/exit codes, baseline machine instructions, and strict raw
  type rejection in optimized, debug, baseline, and combined modes.
- `tests/r220/native_allocator_differential.sh`: 24 seeded, shifted,
  >96-candidate functions across four modes; identical ELF bytes, matching
  exit results and stdout against packaged pristine R219 compiler.
- Full inherited R219–R180 native regression chain and fixed-point bootstrap
  run by `tools/development/rebuild_r220_native.sh`.

## Still incomplete

Kru 1.0's full-language HIR/SSA, unrestricted GPR/XMM allocation, static
borrow/escape proofs, general aggregate SysV/C FFI, full libm/IEEE coverage,
AArch64 and other backends, and QEMU cross-generation validation are not
provided by these changes. The R220 release is not complete Kru 1.0.
